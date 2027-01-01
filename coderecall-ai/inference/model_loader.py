"""Singleton model and LoRA adapter loader with concurrency and OOM protection."""

from __future__ import annotations

import asyncio
import logging
import os
import re
import time
from pathlib import Path
from typing import Optional

import torch
from peft import PeftModel
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig

logger = logging.getLogger("coderecall.inference")

BASE_DIR = Path(__file__).resolve().parent.parent


class ModelManager:
    """Loads Qwen3 + optional LoRA adapter once and serializes GPU generation."""

    def __init__(self) -> None:
        self.base_model_id: str = os.getenv("BASE_MODEL_ID", "Qwen/Qwen3-1.7B")
        adapter_env = os.getenv("ADAPTER_DIR", "output/coderecall-lora")
        adapter_path = Path(adapter_env)
        self.adapter_dir: Path = (
            adapter_path if adapter_path.is_absolute() else BASE_DIR / adapter_path
        )
        self.max_concurrent = max(1, int(os.getenv("MAX_CONCURRENT_REQUESTS", "1")))
        self.timeout_sec = max(10, int(os.getenv("INFERENCE_TIMEOUT_SEC", "120")))
        self.semaphore = asyncio.Semaphore(self.max_concurrent)

        self.tokenizer: Optional[AutoTokenizer] = None
        self.model = None
        self.adapter_loaded: bool = False
        self.use_lora_adapter: bool = (
            os.getenv("USE_LORA_ADAPTER", "false").strip().lower() in ("1", "true", "yes")
        )
        self.device_label: str = "unloaded"

    def load(self) -> None:
        """Load base model and LoRA adapter into memory once at server startup."""
        if self.model is not None:
            return

        has_cuda = torch.cuda.is_available()
        logger.info("Loading tokenizer %s (CUDA=%s)", self.base_model_id, has_cuda)
        self.tokenizer = AutoTokenizer.from_pretrained(self.base_model_id)
        if self.tokenizer.pad_token is None:
            self.tokenizer.pad_token = self.tokenizer.eos_token

        if has_cuda:
            compute_dtype = (
                torch.bfloat16 if torch.cuda.is_bf16_supported() else torch.float16
            )
            bnb_config = BitsAndBytesConfig(
                load_in_4bit=True,
                bnb_4bit_quant_type="nf4",
                bnb_4bit_compute_dtype=compute_dtype,
                bnb_4bit_use_double_quant=True,
            )
            base_model = AutoModelForCausalLM.from_pretrained(
                self.base_model_id,
                quantization_config=bnb_config,
                device_map="auto",
                torch_dtype=compute_dtype,
            )
            self.device_label = f"cuda:{torch.cuda.get_device_name(0)}"
        else:
            logger.warning("CUDA not available; falling back to CPU inference (slow).")
            base_model = AutoModelForCausalLM.from_pretrained(
                self.base_model_id,
                torch_dtype=torch.float32,
                device_map="cpu",
            )
            self.device_label = "cpu"

        adapter_cfg = self.adapter_dir / "adapter_config.json"
        if self.use_lora_adapter and adapter_cfg.exists():
            logger.info("Loading LoRA adapter from %s (USE_LORA_ADAPTER=true)", self.adapter_dir)
            self.model = PeftModel.from_pretrained(base_model, str(self.adapter_dir))
            self.adapter_loaded = True
        else:
            if adapter_cfg.exists():
                logger.info(
                    "Skipping LoRA adapter at %s (USE_LORA_ADAPTER=false); using base %s for higher accuracy and lower hallucination.",
                    self.adapter_dir,
                    self.base_model_id,
                )
            else:
                logger.warning(
                    "LoRA adapter not found at %s; running base model only.",
                    self.adapter_dir,
                )
            self.model = base_model
            self.adapter_loaded = False

        self.model.eval()
        logger.info("Model ready on %s (adapter_loaded=%s)", self.device_label, self.adapter_loaded)

    def _generate_sync(
        self,
        messages: list[dict[str, str]],
        max_new_tokens: int,
        temperature: float = 0.35,
    ) -> tuple[str, int]:
        if self.model is None or self.tokenizer is None:
            raise RuntimeError("Model is not loaded yet.")

        prompt_text = self.tokenizer.apply_chat_template(
            messages,
            tokenize=False,
            add_generation_prompt=True,
            enable_thinking=False,
        )
        inputs = self.tokenizer(prompt_text, return_tensors="pt").to(self.model.device)
        t0 = time.perf_counter()
        gen_kwargs = dict(
            max_new_tokens=max_new_tokens,
            repetition_penalty=1.1,
            pad_token_id=self.tokenizer.eos_token_id,
        )
        if temperature <= 0.0:
            gen_kwargs["do_sample"] = False
        else:
            gen_kwargs["do_sample"] = True
            gen_kwargs["temperature"] = temperature
            gen_kwargs["top_p"] = 0.9

        with torch.no_grad():
            outputs = self.model.generate(**inputs, **gen_kwargs)
        latency_ms = int((time.perf_counter() - t0) * 1000)
        generated_ids = outputs[0][inputs["input_ids"].shape[1] :]
        text = self.tokenizer.decode(generated_ids, skip_special_tokens=True).strip()
        text = re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL).strip()
        return text, latency_ms

    async def generate(
        self,
        messages: list[dict[str, str]],
        max_new_tokens: int,
        temperature: float = 0.35,
    ) -> tuple[str, int]:
        """Run bounded-concurrency generation with timeout and OOM recovery."""
        async with self.semaphore:
            try:
                return await asyncio.wait_for(
                    asyncio.to_thread(self._generate_sync, messages, max_new_tokens, temperature),
                    timeout=self.timeout_sec,
                )
            except torch.cuda.OutOfMemoryError as exc:
                torch.cuda.empty_cache()
                raise RuntimeError("GPU out of memory during inference. Try a shorter prompt.") from exc

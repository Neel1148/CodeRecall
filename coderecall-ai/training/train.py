"""QLoRA fine-tuning script for CodeRecall AI on Qwen3."""

from __future__ import annotations

import json
import logging
import os
import sys
from pathlib import Path

import torch
from datasets import load_dataset
from peft import LoraConfig, prepare_model_for_kbit_training
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig
from trl import SFTConfig, SFTTrainer

from config import TrainingConfig

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
logger = logging.getLogger("coderecall.train")


def verify_environment() -> torch.dtype:
    """Verify CUDA availability and choose the safest compute dtype."""
    if not torch.cuda.is_available():
        raise RuntimeError(
            "CUDA GPU is not available in this Python environment. "
            "Run training inside WSL2 Ubuntu 22.04 with PyTorch CUDA installed."
        )
    gpu_name = torch.cuda.get_device_name(0)
    total_vram_gb = torch.cuda.get_device_properties(0).total_memory / (1024**3)
    logger.info("Detected GPU: %s (%.2f GB VRAM)", gpu_name, total_vram_gb)

    if total_vram_gb < 3.5:
        raise RuntimeError(
            f"Only {total_vram_gb:.2f} GB VRAM detected; at least 4 GB is required."
        )

    use_bf16 = torch.cuda.is_bf16_supported()
    compute_dtype = torch.bfloat16 if use_bf16 else torch.float16
    logger.info("Using compute dtype: %s", compute_dtype)
    return compute_dtype


def load_tokenizer(model_id: str) -> AutoTokenizer:
    """Load the Qwen3 tokenizer and ensure a valid pad token."""
    logger.info("Loading tokenizer: %s", model_id)
    tokenizer = AutoTokenizer.from_pretrained(model_id, trust_remote_code=False)
    if tokenizer.pad_token is None:
        tokenizer.pad_token = tokenizer.eos_token
    tokenizer.padding_side = "right"
    return tokenizer


def load_quantized_model(model_id: str, cfg: TrainingConfig, compute_dtype: torch.dtype):
    """Load the base Qwen3 model in 4-bit NF4 for QLoRA training."""
    logger.info("Loading 4-bit quantized base model: %s", model_id)
    bnb_config = BitsAndBytesConfig(
        load_in_4bit=cfg.use_4bit,
        bnb_4bit_quant_type=cfg.bnb_4bit_quant_type,
        bnb_4bit_compute_dtype=compute_dtype,
        bnb_4bit_use_double_quant=cfg.bnb_4bit_use_double_quant,
    )
    model = AutoModelForCausalLM.from_pretrained(
        model_id,
        quantization_config=bnb_config,
        device_map="auto",
        dtype=compute_dtype,
        trust_remote_code=False,
    )
    model.config.use_cache = False
    model = prepare_model_for_kbit_training(model, use_gradient_checkpointing=True)
    return model


def format_examples(dataset, tokenizer: AutoTokenizer):
    """Convert chat messages into Qwen3 chat-template text strings."""

    def _to_text(example: dict) -> dict:
        text = tokenizer.apply_chat_template(
            example["messages"],
            tokenize=False,
            add_generation_prompt=False,
        )
        return {"text": text}

    return dataset.map(_to_text, remove_columns=dataset.column_names)


def main() -> None:
    cfg = TrainingConfig()
    cfg.output_dir.mkdir(parents=True, exist_ok=True)

    compute_dtype = verify_environment()
    tokenizer = load_tokenizer(cfg.base_model_id)

    logger.info("Loading dataset splits from %s", cfg.train_file.parent)
    raw_datasets = load_dataset(
        "json",
        data_files={
            "train": str(cfg.train_file),
            "validation": str(cfg.validation_file),
            "test": str(cfg.test_file),
        },
    )

    train_ds = format_examples(raw_datasets["train"], tokenizer)
    val_ds = format_examples(raw_datasets["validation"], tokenizer)
    test_ds = format_examples(raw_datasets["test"], tokenizer)
    logger.info(
        "Loaded splits - train: %d, val: %d, test: %d",
        len(train_ds),
        len(val_ds),
        len(test_ds),
    )

    model = load_quantized_model(cfg.base_model_id, cfg, compute_dtype)

    lora_config = LoraConfig(
        r=cfg.lora_r,
        lora_alpha=cfg.lora_alpha,
        lora_dropout=cfg.lora_dropout,
        bias="none",
        task_type="CAUSAL_LM",
        target_modules=list(cfg.target_modules),
    )

    sft_config = SFTConfig(
        output_dir=str(cfg.output_dir / "checkpoints"),
        per_device_train_batch_size=cfg.per_device_train_batch_size,
        per_device_eval_batch_size=cfg.per_device_eval_batch_size,
        gradient_accumulation_steps=cfg.gradient_accumulation_steps,
        learning_rate=cfg.learning_rate,
        max_steps=cfg.max_steps,
        warmup_steps=cfg.warmup_steps,
        logging_steps=cfg.logging_steps,
        eval_strategy="steps",
        eval_steps=cfg.eval_steps,
        save_strategy="steps",
        save_steps=cfg.save_steps,
        save_total_limit=2,
        optim=cfg.optim,
        lr_scheduler_type="cosine",
        bf16=(compute_dtype == torch.bfloat16),
        fp16=(compute_dtype == torch.float16),
        gradient_checkpointing=True,
        max_length=cfg.max_seq_length,
        dataset_text_field="text",
        report_to="none",
        seed=cfg.seed,
    )

    trainer = SFTTrainer(
        model=model,
        args=sft_config,
        train_dataset=train_ds,
        eval_dataset=val_ds,
        peft_config=lora_config,
        processing_class=tokenizer,
    )

    logger.info("Starting QLoRA training...")
    train_result = trainer.train()
    val_metrics = trainer.evaluate()

    logger.info("Saving LoRA adapter (separate from base model) to %s", cfg.output_dir)
    trainer.model.save_pretrained(str(cfg.output_dir))
    tokenizer.save_pretrained(str(cfg.output_dir))

    metrics_payload = {
        "base_model_id": cfg.base_model_id,
        "train_metrics": train_result.metrics,
        "validation_metrics": val_metrics,
        "max_vram_allocated_mb": round(
            torch.cuda.max_memory_allocated() / (1024**2), 2
        ),
    }
    metrics_path = Path(cfg.output_dir) / "training_metrics.json"
    metrics_path.write_text(json.dumps(metrics_payload, indent=2) + "\n", encoding="utf-8")
    logger.info("Saved training metrics to %s", metrics_path)

    from version_manager import AdapterVersionManager

    version_tag = os.getenv("ADAPTER_VERSION", "v2-hierarchical")
    version_dir = AdapterVersionManager(Path(cfg.output_dir)).register_version(
        version_tag=version_tag,
        base_model=cfg.base_model_id,
        train_examples=len(train_ds),
        eval_metrics=val_metrics,
    )
    logger.info("Registered adapter version %s at %s", version_tag, version_dir)


if __name__ == "__main__":
    try:
        main()
    except torch.cuda.OutOfMemoryError:
        logger.error(
            "CUDA Out of Memory! Lower MAX_SEQ_LENGTH=384 or switch BASE_MODEL_ID=Qwen/Qwen3-0.6B."
        )
        sys.exit(1)

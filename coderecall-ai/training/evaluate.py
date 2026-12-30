"""Compare base Qwen3 vs fine-tuned CodeRecall LoRA adapter across 10 mentor categories."""

from __future__ import annotations

import gc
import json
import time
from pathlib import Path

import psutil
import torch
from peft import PeftModel
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig

from config import TrainingConfig

SYSTEM_PROMPT = (
    "You are CodeRecall AI, a patient coding mentor for Flutter/Dart and MERN stack learners. "
    "Explain concepts simply, use practical examples, give hints before full solutions, "
    "and ask questions that help learners think."
)

EVAL_PROMPTS = [
    {"category": "1_dart_explanation", "prompt": "Explain null safety (? and ??) in Dart for a beginner."},
    {"category": "2_flutter_widget", "prompt": "When should I use StatelessWidget vs StatefulWidget in Flutter?"},
    {"category": "3_flutter_debug", "prompt": "My Flutter counter is not increasing when I tap the button. What should I check?"},
    {"category": "4_js_explanation", "prompt": "Explain async/await and Promises in JavaScript with a small example."},
    {"category": "5_react_component", "prompt": "Create a simple React counter component using useState."},
    {"category": "6_nodejs_debug", "prompt": "Why is req.body undefined in my Express POST route?"},
    {"category": "7_mongodb_query", "prompt": "How do Mongoose find() and indexes work together?"},
    {"category": "8_coding_challenge", "prompt": "Give me a beginner Dart coding challenge about reversing a list without giving the solution yet."},
    {"category": "9_recall_question", "prompt": "Ask me a 2-question recall quiz on Express middleware and JWT."},
    {"category": "10_hint_first", "prompt": "I can't get my React useEffect to stop fetching in an infinite loop. Don't give me the full code yet."},
]


def load_4bit_base(model_id: str):
    compute_dtype = torch.bfloat16 if torch.cuda.is_bf16_supported() else torch.float16
    bnb_config = BitsAndBytesConfig(
        load_in_4bit=True,
        bnb_4bit_quant_type="nf4",
        bnb_4bit_compute_dtype=compute_dtype,
        bnb_4bit_use_double_quant=True,
    )
    tokenizer = AutoTokenizer.from_pretrained(model_id)
    model = AutoModelForCausalLM.from_pretrained(
        model_id,
        quantization_config=bnb_config,
        device_map="auto",
        torch_dtype=compute_dtype,
    )
    return model, tokenizer


def run_suite(model, tokenizer, label: str) -> list[dict]:
    results = []
    proc = psutil.Process()
    for item in EVAL_PROMPTS:
        messages = [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": item["prompt"]},
        ]
        prompt_text = tokenizer.apply_chat_template(
            messages, tokenize=False, add_generation_prompt=True
        )
        inputs = tokenizer(prompt_text, return_tensors="pt").to(model.device)
        t0 = time.perf_counter()
        with torch.no_grad():
            outputs = model.generate(
                **inputs,
                max_new_tokens=220,
                do_sample=True,
                temperature=0.4,
                top_p=0.9,
                pad_token_id=tokenizer.eos_token_id,
            )
        elapsed = round(time.perf_counter() - t0, 2)
        generated_ids = outputs[0][inputs["input_ids"].shape[1] :]
        response = tokenizer.decode(generated_ids, skip_special_tokens=True).strip()

        results.append(
            {
                "model": label,
                "category": item["category"],
                "prompt": item["prompt"],
                "response": response,
                "latency_sec": elapsed,
                "vram_allocated_mb": round(torch.cuda.memory_allocated() / (1024**2), 1),
                "ram_rss_mb": round(proc.memory_info().rss / (1024**2), 1),
            }
        )
    return results


def main() -> None:
    cfg = TrainingConfig()
    if not torch.cuda.is_available():
        raise RuntimeError("CUDA GPU is required to run evaluation.")

    adapter_config = Path(cfg.output_dir) / "adapter_config.json"
    if not adapter_config.exists():
        raise FileNotFoundError(
            f"Trained LoRA adapter not found at {cfg.output_dir}. Run training/train.py first."
        )

    base_model, tokenizer = load_4bit_base(cfg.base_model_id)
    base_results = run_suite(base_model, tokenizer, f"base:{cfg.base_model_id}")

    lora_model = PeftModel.from_pretrained(base_model, str(cfg.output_dir))
    lora_results = run_suite(lora_model, tokenizer, "finetuned:coderecall-lora")

    report = {"base": base_results, "finetuned": lora_results}
    out_path = Path(cfg.output_dir) / "evaluation_report.json"
    out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"Evaluation complete. Report saved to {out_path}")

    del lora_model, base_model
    gc.collect()
    torch.cuda.empty_cache()


if __name__ == "__main__":
    main()

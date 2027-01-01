"""Compare base Qwen3 vs fine-tuned CodeRecall LoRA adapter across all 9 evaluation dimensions."""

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
    "You are CodeRecall AI, a hierarchical programming mentor. "
    "Teach concepts in prerequisite order, explain clearly with simple examples, "
    "break down code line by line, show expected output, and give a practice exercise."
)

EVAL_PROMPTS = [
    {
        "dimension": "1_concept_understanding",
        "prompt": "Explain Encapsulation in Java with private fields, getters, and setters.",
        "expected_keywords": ["private", "get", "set"],
    },
    {
        "dimension": "2_prerequisite_awareness",
        "prompt": "A beginner has not learned Classes or Inheritance yet and asks for Runtime Polymorphism in Java. What should you teach first?",
        "expected_keywords": ["class", "inheritance", "prerequisite"],
    },
    {
        "dimension": "3_code_correctness",
        "prompt": "Write a Dart function `int add(int a, int b)` and show its expected output for add(3, 4).",
        "expected_keywords": ["int add", "return", "7"],
    },
    {
        "dimension": "4_explanation_quality",
        "prompt": "Show a React useEffect code block with cleanup and explain why it is used.",
        "expected_keywords": ["useEffect", "return", "cleanup"],
    },
    {
        "dimension": "5_topic_classification",
        "prompt": "Classify the language, subject, and topic for: `db.users.createIndex({ email: 1 }, { unique: true })`.",
        "expected_keywords": ["mongodb", "index"],
    },
    {
        "dimension": "6_difficulty_classification",
        "prompt": "Classify the difficulty (beginner/intermediate/advanced/professional) of JavaScript Event Loop Microtasks vs Macrotasks and explain why.",
        "expected_keywords": ["advanced", "microtask"],
    },
    {
        "dimension": "7_debugging",
        "prompt": "My Express POST route has `req.body` as undefined. What middleware is missing and why?",
        "expected_keywords": ["express.json", "middleware"],
    },
    {
        "dimension": "8_exercise_generation",
        "prompt": "Generate a beginner CSS Flexbox centering exercise without giving away the full solution.",
        "expected_keywords": ["display", "flex", "center"],
    },
    {
        "dimension": "9_knowledge_relationships",
        "prompt": "List the learning prerequisites before teaching Flutter Riverpod state management.",
        "expected_keywords": ["widget", "state"],
    },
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


def score_response(response: str, expected_keywords: list[str]) -> float:
    lower = response.lower()
    hits = sum(1 for kw in expected_keywords if kw.lower() in lower)
    return round(hits / max(1, len(expected_keywords)), 2)


def run_suite(model, tokenizer, label: str) -> dict:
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
                max_new_tokens=256,
                do_sample=True,
                temperature=0.3,
                top_p=0.9,
                pad_token_id=tokenizer.eos_token_id,
            )
        elapsed = round(time.perf_counter() - t0, 2)
        generated_ids = outputs[0][inputs["input_ids"].shape[1] :]
        response = tokenizer.decode(generated_ids, skip_special_tokens=True).strip()
        keyword_score = score_response(response, item["expected_keywords"])

        results.append(
            {
                "model": label,
                "dimension": item["dimension"],
                "prompt": item["prompt"],
                "response": response,
                "keyword_score": keyword_score,
                "latency_sec": elapsed,
                "vram_allocated_mb": round(torch.cuda.memory_allocated() / (1024**2), 1),
                "ram_rss_mb": round(proc.memory_info().rss / (1024**2), 1),
            }
        )
    avg_score = round(sum(r["keyword_score"] for r in results) / len(results), 3)
    return {"model": label, "average_score": avg_score, "results": results}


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
    base_suite = run_suite(base_model, tokenizer, f"base:{cfg.base_model_id}")

    lora_model = PeftModel.from_pretrained(base_model, str(cfg.output_dir))
    lora_suite = run_suite(lora_model, tokenizer, "finetuned:coderecall-lora")

    report = {
        "comparison": {
            "base_average_score": base_suite["average_score"],
            "finetuned_average_score": lora_suite["average_score"],
            "improvement": round(lora_suite["average_score"] - base_suite["average_score"], 3),
        },
        "base": base_suite["results"],
        "finetuned": lora_suite["results"],
    }
    out_path = Path(cfg.output_dir) / "evaluation_report.json"
    out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"Evaluation complete. Report saved to {out_path}")

    del lora_model, base_model
    gc.collect()
    torch.cuda.empty_cache()


if __name__ == "__main__":
    main()

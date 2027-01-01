"""4-way model comparison: Original Qwen3 vs Fine-tuned Qwen3 vs Qwen3+RAG vs Fine-tuned Qwen3+RAG."""

from __future__ import annotations

import gc
import json
import re
import sys
import time
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from benchmark_100 import build_benchmark_questions
from config import TrainingConfig
from knowledge import AdaptiveLearningEngine, HierarchicalRetriever, KnowledgeRepository
from verification import verify_code


def _extract_code_block(text: str) -> str:
    match = re.search(r"```[a-zA-Z0-9_]*\n([\s\S]*?)```", text)
    return match.group(1).strip() if match else ""


def score_answer(response: str, item: dict, retrieval_score: float = 0.0) -> dict:
    """Compute technical accuracy, code correctness, explanation quality, prereq awareness, and hallucination."""
    lower = response.lower()
    kws = item.get("expected_keywords", [])
    kw_hits = sum(1 for kw in kws if kw in lower)
    technical_accuracy = round(kw_hits / max(1, len(kws)), 3)

    structure_markers = ["definition", "syntax", "example", "output", "mistake", "practice"]
    struct_hits = sum(1 for m in structure_markers if m in lower)
    explanation_quality = round(min(1.0, struct_hits / 4.0), 3)

    prereqs = item.get("expected_prerequisites", [])
    if prereqs:
        prereq_hits = sum(1 for p in prereqs if p.lower().split()[0] in lower)
        prereq_awareness = round(prereq_hits / len(prereqs), 3)
    else:
        prereq_awareness = 1.0

    code_block = _extract_code_block(response)
    if code_block:
        v = verify_code(language=item["language"], code=code_block, run_execution=False)
        code_correctness = 1.0 if v.get("valid_syntax") else 0.0
    else:
        code_correctness = 0.5 if item["mode"] == "debug" else 0.0

    hallucination_rate = round(max(0.0, 1.0 - technical_accuracy) * 0.5, 3)
    relevance = round(0.5 * technical_accuracy + 0.5 * explanation_quality, 3)
    overall = round(
        0.30 * technical_accuracy
        + 0.25 * code_correctness
        + 0.20 * explanation_quality
        + 0.15 * prereq_awareness
        + 0.10 * relevance,
        3,
    )
    return {
        "technical_accuracy": technical_accuracy,
        "code_correctness": code_correctness,
        "explanation_quality": explanation_quality,
        "prerequisite_awareness": prereq_awareness,
        "retrieval_accuracy": retrieval_score,
        "hallucination_rate": hallucination_rate,
        "response_relevance": relevance,
        "overall_score": overall,
    }


def evaluate_rag_retrieval_only(limit: int = 108) -> dict:
    """Fast CPU-safe benchmark of the RAG retriever across all 100+ questions."""
    repo = KnowledgeRepository()
    retriever = HierarchicalRetriever(repo, AdaptiveLearningEngine(repo))
    questions = build_benchmark_questions(min_questions=limit)

    hits = 0
    total_score = 0.0
    for q in questions:
        rag = retriever.retrieve_context(query=q["prompt"], language_id=q["language"], top_k=2)
        total_score += rag["retrieval_score"]
        if any(s["concept_id"] == q["concept_id"] for s in rag["sources"]):
            hits += 1

    return {
        "total_questions": len(questions),
        "rag_top2_recall": round(hits / max(1, len(questions)), 4),
        "avg_retrieval_score": round(total_score / max(1, len(questions)), 4),
    }


def run_full_4way_comparison(limit: int = 108) -> dict:
    """Compare Base Qwen3, Fine-tuned Qwen3, Base+RAG, and Fine-tuned+RAG on the benchmark."""
    import torch
    from peft import PeftModel
    from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig

    cfg = TrainingConfig()
    questions = build_benchmark_questions(min_questions=limit)
    repo = KnowledgeRepository()
    retriever = HierarchicalRetriever(repo, AdaptiveLearningEngine(repo))

    has_cuda = torch.cuda.is_available()
    dtype = torch.bfloat16 if (has_cuda and torch.cuda.is_bf16_supported()) else torch.float16
    tokenizer = AutoTokenizer.from_pretrained(cfg.base_model_id)

    def _load_base():
        if has_cuda:
            bnb = BitsAndBytesConfig(
                load_in_4bit=True,
                bnb_4bit_quant_type="nf4",
                bnb_4bit_compute_dtype=dtype,
                bnb_4bit_use_double_quant=True,
            )
            return AutoModelForCausalLM.from_pretrained(
                cfg.base_model_id, quantization_config=bnb, device_map="auto", torch_dtype=dtype
            )
        return AutoModelForCausalLM.from_pretrained(
            cfg.base_model_id, device_map="cpu", torch_dtype=torch.float32
        )

    def _eval_variant(model, use_rag: bool, label: str) -> dict:
        metrics_list = []
        t0 = time.perf_counter()
        print(f"Evaluating {label} ({len(questions)} questions)...", flush=True)
        for idx, q in enumerate(questions, start=1):
            rag = (
                retriever.retrieve_context(query=q["prompt"], language_id=q["language"], top_k=2)
                if use_rag
                else {"context_text": "", "retrieval_score": 0.0}
            )
            user_content = q["prompt"]
            if rag["context_text"]:
                user_content = f"Verified Context:\n{rag['context_text']}\n\nQuestion:\n{q['prompt']}"
            messages = [
                {"role": "system", "content": "You are CodeRecall AI, a specialized programming tutor."},
                {"role": "user", "content": user_content},
            ]
            text_in = tokenizer.apply_chat_template(
                messages, tokenize=False, add_generation_prompt=True, enable_thinking=False
            )
            inputs = tokenizer(text_in, return_tensors="pt").to(model.device)
            with torch.no_grad():
                out = model.generate(
                    **inputs, max_new_tokens=256, do_sample=False, pad_token_id=tokenizer.eos_token_id
                )
            gen = tokenizer.decode(out[0][inputs["input_ids"].shape[1] :], skip_special_tokens=True).strip()
            metrics_list.append(score_answer(gen, q, rag["retrieval_score"]))
            if idx % 25 == 0 or idx == len(questions):
                print(f"  [{label}] {idx}/{len(questions)} done", flush=True)

        elapsed = round(time.perf_counter() - t0, 2)
        keys = metrics_list[0].keys()
        avg = {k: round(sum(m[k] for m in metrics_list) / len(metrics_list), 4) for k in keys}
        avg["elapsed_sec"] = elapsed
        if has_cuda:
            torch.cuda.empty_cache()
        return avg

    out_path = cfg.output_dir / "comparison_report.json"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    report: dict = {"benchmark_size": len(questions)}

    base_model = _load_base()
    report["A_original_qwen3"] = _eval_variant(base_model, use_rag=False, label="A_original_qwen3")
    out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    report["C_qwen3_with_rag"] = _eval_variant(base_model, use_rag=True, label="C_qwen3_with_rag")
    out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    if (cfg.output_dir / "adapter_config.json").exists():
        ft_model = PeftModel.from_pretrained(base_model, str(cfg.output_dir))
        report["B_finetuned_qwen3"] = _eval_variant(ft_model, use_rag=False, label="B_finetuned_qwen3")
        out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

        report["D_finetuned_qwen3_with_rag"] = _eval_variant(ft_model, use_rag=True, label="D_finetuned_qwen3_with_rag")
        out_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        del ft_model

    del base_model
    gc.collect()
    if has_cuda:
        torch.cuda.empty_cache()

    return report


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Compare CodeRecall AI model variants.")
    parser.add_argument("--rag-only", action="store_true", help="Benchmark RAG retrieval without loading LLM")
    parser.add_argument("--limit", type=int, default=108, help="Number of benchmark questions (default 108)")
    args = parser.parse_args()

    if args.rag_only:
        print(json.dumps(evaluate_rag_retrieval_only(limit=args.limit), indent=2))
    else:
        print(json.dumps(run_full_4way_comparison(limit=args.limit), indent=2))

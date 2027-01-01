"""FastAPI inference, RAG, verification, training dashboard, and feedback server for CodeRecall AI."""

from __future__ import annotations

import json
import logging
import os
import subprocess
import sys
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Optional

import psutil
import torch
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

INFERENCE_DIR = Path(__file__).resolve().parent
BASE_DIR = INFERENCE_DIR.parent
for _p in (str(BASE_DIR), str(INFERENCE_DIR)):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from knowledge import AdaptiveLearningEngine, HierarchicalRetriever, KnowledgeRepository
from knowledge.feedback import FeedbackRepository
from model_loader import ModelManager
from prompts import SYSTEM_PROMPT, build_messages
from schemas import (
    EvaluateAnswerRequest,
    HealthResponse,
    InferenceRequest,
    InferenceResponse,
    RecommendRequest,
    TeachRequest,
    VerifyCodeRequest,
)
from verification import verify_code

load_dotenv()
logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("coderecall.api")

manager = ModelManager()
knowledge_repo = KnowledgeRepository()
adaptive_engine = AdaptiveLearningEngine(knowledge_repo)
retriever = HierarchicalRetriever(knowledge_repo, adaptive_engine)
feedback_repo = FeedbackRepository()

_training_proc: Optional[subprocess.Popen] = None
_training_log_path = BASE_DIR / "output" / "training_run.log"


class FeedbackReportRequest(BaseModel):
    user_id: str = Field(default="default-learner", min_length=1, max_length=120)
    question: str = Field(..., min_length=1, max_length=4000)
    ai_response: str = Field(..., min_length=1, max_length=8000)
    error_category: str = Field(default="inaccurate_explanation", max_length=80)
    language: str = Field(default="auto", max_length=40)
    topic: str = Field(default="", max_length=200)
    candidate_correction: str = Field(default="", max_length=8000)


class FeedbackValidateRequest(BaseModel):
    approved: bool
    corrected_answer: str = Field(default="", max_length=8000)
    reviewer_note: str = Field(default="", max_length=1000)


class SwitchVersionRequest(BaseModel):
    version: str = Field(..., min_length=1, max_length=100)


@asynccontextmanager
async def lifespan(_app: FastAPI):
    manager.load()
    yield


app = FastAPI(
    title="CodeRecall Local AI Server",
    version="2.0.0",
    lifespan=lifespan,
)


@app.get("/health", response_model=HealthResponse)
def health() -> HealthResponse:
    vram_mb = (
        round(torch.cuda.memory_allocated() / (1024**2), 2)
        if torch.cuda.is_available()
        else None
    )
    return HealthResponse(
        status="ok" if manager.model is not None else "loading",
        model="Qwen3",
        base_model=manager.base_model_id,
        adapter_loaded=manager.adapter_loaded,
        device=manager.device_label,
        vram_allocated_mb=vram_mb,
    )


SKIP_RAG_INTENTS = {
    "clarify_confusion",
    "simplify",
    "example",
    "another_example",
    "recheck",
    "explain_code",
    "why",
    "line_by_line",
}


async def _run_mode(mode: str, req: InferenceRequest) -> InferenceResponse:
    if manager.model is None:
        raise HTTPException(status_code=503, detail="AI model is still loading.")

    effective_mode = req.mode or mode
    intent = (req.intent or "").strip()
    allow_rag = (
        req.use_rag
        and intent not in SKIP_RAG_INTENTS
        and effective_mode not in ("clarify",)
    )
    rag_query = (req.rag_query or req.prompt).strip()
    rag = (
        retriever.retrieve_context(query=rag_query, language_id=req.language)
        if allow_rag and rag_query
        else {"context_text": "", "sources": [], "retrieval_score": 0.0}
    )
    temperature = req.temperature if req.temperature is not None else (
        0.2 if effective_mode in ("clarify", "followup") or intent in ("clarify_confusion", "simplify", "recheck") else 0.35
    )

    messages = build_messages(mode, req, rag_context=rag["context_text"])
    logger.info(
        "ai_request %s",
        json.dumps({
            "conversation_id": req.conversation_id or "",
            "mode": effective_mode,
            "intent": intent or "unspecified",
            "language": req.language,
            "history_count": len(req.history),
            "code_chars": len(req.code or ""),
            "rag_used": bool(rag["context_text"]),
            "rag_score": rag["retrieval_score"],
            "model": manager.base_model_id,
            "adapter_loaded": manager.adapter_loaded,
        }),
    )

    try:
        text, latency_ms = await manager.generate(
            messages,
            req.max_new_tokens,
            temperature=temperature,
        )
    except TimeoutError:
        raise HTTPException(status_code=504, detail="AI inference timed out.")
    except RuntimeError as exc:
        logger.exception("Inference error in mode=%s", mode)
        raise HTTPException(status_code=503, detail=str(exc))

    if not text or not text.strip():
        logger.warning("Empty generation returned for mode=%s intent=%s", effective_mode, intent)
        raise HTTPException(status_code=502, detail="AI returned an empty response. Please retry.")

    logger.info(
        "ai_response %s",
        json.dumps({
            "conversation_id": req.conversation_id or "",
            "mode": effective_mode,
            "intent": intent or "unspecified",
            "latency_ms": latency_ms,
            "response_chars": len(text),
            "sources_count": len(rag["sources"]),
        }),
    )

    return InferenceResponse(
        success=True,
        text=text,
        model="coderecall-qwen3",
        mode=effective_mode,
        latency_ms=latency_ms,
        sources=rag["sources"],
        retrieval_score=rag["retrieval_score"],
    )


@app.post("/generate", response_model=InferenceResponse)
async def generate(req: InferenceRequest) -> InferenceResponse:
    return await _run_mode("generate", req)


@app.post("/hint", response_model=InferenceResponse)
async def hint(req: InferenceRequest) -> InferenceResponse:
    return await _run_mode("hint", req)


@app.post("/explain", response_model=InferenceResponse)
async def explain(req: InferenceRequest) -> InferenceResponse:
    return await _run_mode("explain", req)


@app.post("/debug", response_model=InferenceResponse)
async def debug(req: InferenceRequest) -> InferenceResponse:
    return await _run_mode("debug", req)


@app.post("/challenge", response_model=InferenceResponse)
async def challenge(req: InferenceRequest) -> InferenceResponse:
    return await _run_mode("challenge", req)


@app.post("/verify-code")
def verify_code_endpoint(req: VerifyCodeRequest) -> dict:
    return verify_code(
        language=req.language,
        code=req.code,
        expected_output=req.expected_output,
        run_execution=req.run_execution,
    )


@app.post("/teach")
async def teach(req: TeachRequest) -> dict:
    try:
        plan = retriever.prepare_teaching_plan(
            user_id=req.user_id,
            query=req.query,
            language_id=req.language,
            concept_id=req.concept_id,
            learner_level=req.level,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    ai_coach_note = None
    if req.use_llm and manager.model is not None:
        context_prompt = (
            f"Teach '{plan['taught_concept_title']}' ({plan['identified_language']} / {plan['identified_topic']}, "
            f"level: {plan['learner_level']}).\n"
            f"Redirected to missing prerequisite: {plan['redirected_to_prerequisite']}.\n"
            f"Grounded Knowledge Explanation: {plan['explanation']}\n"
            f"Learner Question: {req.query}\n"
            "Follow the 11-part teaching structure concisely and strictly align with the grounded explanation."
        )
        messages = [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": context_prompt},
        ]
        try:
            ai_coach_note, _ = await manager.generate(messages, req.max_new_tokens)
        except Exception as exc:
            logger.warning("LLM enrichment skipped in /teach: %s", exc)

    return {**plan, "ai_coach_note": ai_coach_note}


@app.post("/evaluate-answer")
async def evaluate_answer(req: EvaluateAnswerRequest) -> dict:
    try:
        return retriever.evaluate_learner_answer(
            user_id=req.user_id,
            concept_id=req.concept_id,
            submitted_answer=req.submitted_answer,
        )
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc))


@app.get("/knowledge/tree")
def get_knowledge_tree(language: str | None = None) -> dict:
    if language:
        tree = knowledge_repo.get_language_tree(language.lower())
        if not tree:
            raise HTTPException(status_code=404, detail=f"Unknown language '{language}'")
        return tree
    return {"languages": knowledge_repo.list_languages()}


@app.get("/knowledge/concept/{concept_id}")
def get_knowledge_concept(concept_id: str) -> dict:
    concept = knowledge_repo.get_concept(concept_id)
    if not concept:
        raise HTTPException(status_code=404, detail=f"Concept '{concept_id}' not found")
    return concept


@app.post("/knowledge/recommend")
def recommend_next_topics(req: RecommendRequest) -> dict:
    return adaptive_engine.recommend_next(
        user_id=req.user_id,
        language_id=req.language.lower(),
        limit=req.limit,
    )


def _read_json_if_exists(path: Path) -> dict | list | None:
    if not path.exists():
        return None
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return None


@app.get("/training/status")
def training_status() -> dict:
    global _training_proc
    adapter_dir = manager.adapter_dir
    stats = _read_json_if_exists(BASE_DIR / "dataset" / "processed" / "stats.json") or {}
    trainer_state = _read_json_if_exists(adapter_dir / "trainer_state.json") or {}
    manifest = _read_json_if_exists(adapter_dir / "versions_manifest.json") or {}
    eval_report = _read_json_if_exists(adapter_dir / "evaluation_report.json") or {}

    log_history = trainer_state.get("log_history", []) if isinstance(trainer_state, dict) else []
    latest_train = next((x for x in reversed(log_history) if "loss" in x), {})
    latest_eval = next((x for x in reversed(log_history) if "eval_loss" in x), {})

    checkpoints_dir = adapter_dir / "checkpoints"
    checkpoints = (
        sorted(p.name for p in checkpoints_dir.iterdir() if p.is_dir())
        if checkpoints_dir.exists()
        else []
    )

    proc_status = "idle"
    if _training_proc is not None:
        poll = _training_proc.poll()
        proc_status = "running" if poll is None else ("completed" if poll == 0 else f"failed (exit {poll})")

    vm = psutil.virtual_memory()
    return {
        "foundation_model": manager.base_model_id,
        "current_version": manifest.get("active_version", "base"),
        "versions": manifest.get("versions", []),
        "dataset_size": stats.get("splits", {}),
        "training_status": proc_status,
        "epoch": trainer_state.get("epoch"),
        "global_step": trainer_state.get("global_step"),
        "training_loss": latest_train.get("loss"),
        "validation_loss": latest_eval.get("eval_loss"),
        "gpu_device": manager.device_label,
        "vram_allocated_mb": (
            round(torch.cuda.memory_allocated() / (1024**2), 2)
            if torch.cuda.is_available()
            else 0.0
        ),
        "ram_used_percent": vm.percent,
        "ram_used_gb": round(vm.used / (1024**3), 2),
        "ram_total_gb": round(vm.total / (1024**3), 2),
        "checkpoints": checkpoints,
        "adapter_path": str(adapter_dir),
        "evaluation_scores": eval_report.get("summary", {}),
    }


@app.post("/training/start")
def start_training() -> dict:
    global _training_proc
    if _training_proc is not None and _training_proc.poll() is None:
        raise HTTPException(status_code=409, detail="Training is already running.")
    _training_log_path.parent.mkdir(parents=True, exist_ok=True)
    log_fh = _training_log_path.open("w", encoding="utf-8")
    _training_proc = subprocess.Popen(
        [sys.executable, str(BASE_DIR / "training" / "train.py")],
        cwd=str(BASE_DIR),
        stdout=log_fh,
        stderr=subprocess.STDOUT,
    )
    return {"started": True, "pid": _training_proc.pid, "log_path": str(_training_log_path)}


@app.post("/training/stop")
def stop_training() -> dict:
    global _training_proc
    if _training_proc is None or _training_proc.poll() is not None:
        return {"stopped": False, "detail": "No active training process."}
    _training_proc.terminate()
    return {"stopped": True, "pid": _training_proc.pid}


@app.post("/training/evaluate")
def run_evaluation() -> dict:
    proc = subprocess.run(
        [sys.executable, str(BASE_DIR / "training" / "evaluate.py")],
        cwd=str(BASE_DIR),
        capture_output=True,
        text=True,
        timeout=600,
    )
    if proc.returncode != 0:
        raise HTTPException(status_code=500, detail=proc.stderr or "Evaluation failed")
    report = _read_json_if_exists(manager.adapter_dir / "evaluation_report.json") or {}
    return {"evaluated": True, "report": report}


@app.post("/training/switch-version")
def switch_adapter_version(req: SwitchVersionRequest) -> dict:
    manifest = _read_json_if_exists(manager.adapter_dir / "versions_manifest.json") or {}
    versions = manifest.get("versions", [])
    match = next((v for v in versions if v.get("version") == req.version), None)
    if not match:
        raise HTTPException(status_code=404, detail=f"Version '{req.version}' not found")
    target_path = Path(match["path"])
    if not (target_path / "adapter_config.json").exists():
        raise HTTPException(status_code=404, detail=f"Adapter files missing at {target_path}")
    manifest["active_version"] = req.version
    (manager.adapter_dir / "versions_manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )
    manager.adapter_dir = target_path
    manager.model = None
    manager.load()
    return {"switched": True, "active_version": req.version, "adapter_path": str(target_path)}


@app.post("/feedback/report")
def report_feedback(req: FeedbackReportRequest) -> dict:
    return feedback_repo.report_error(
        user_id=req.user_id,
        question=req.question,
        ai_response=req.ai_response,
        error_category=req.error_category,
        language=req.language,
        topic=req.topic,
        candidate_correction=req.candidate_correction,
    )


@app.get("/feedback/list")
def list_feedback(status: str | None = None, limit: int = 50) -> dict:
    return {"items": feedback_repo.list_feedback(status=status, limit=limit)}


@app.post("/feedback/validate/{feedback_id}")
def validate_feedback(feedback_id: int, req: FeedbackValidateRequest) -> dict:
    try:
        return feedback_repo.validate_feedback(
            feedback_id=feedback_id,
            approved=req.approved,
            corrected_answer=req.corrected_answer,
            reviewer_note=req.reviewer_note,
            export_jsonl_path=BASE_DIR / "dataset" / "raw" / "verified_feedback.jsonl",
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

"""FastAPI inference server for CodeRecall AI (Qwen3 + LoRA adapter)."""

from __future__ import annotations

import logging
import os
from contextlib import asynccontextmanager

import torch
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException

from model_loader import ModelManager
from prompts import build_messages
from schemas import HealthResponse, InferenceRequest, InferenceResponse

load_dotenv()
logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("coderecall.api")

manager = ModelManager()


@asynccontextmanager
async def lifespan(_app: FastAPI):
    manager.load()
    yield


app = FastAPI(
    title="CodeRecall Local AI Server",
    version="1.0.0",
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


async def _run_mode(mode: str, req: InferenceRequest) -> InferenceResponse:
    if manager.model is None:
        raise HTTPException(status_code=503, detail="AI model is still loading.")

    messages = build_messages(mode, req)
    try:
        text, latency_ms = await manager.generate(messages, req.max_new_tokens)
    except TimeoutError:
        raise HTTPException(status_code=504, detail="AI inference timed out.")
    except RuntimeError as exc:
        logger.exception("Inference error in mode=%s", mode)
        raise HTTPException(status_code=503, detail=str(exc))

    return InferenceResponse(
        success=True,
        text=text,
        model="coderecall-qwen3",
        mode=req.mode or mode,
        latency_ms=latency_ms,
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

"""Pydantic request and response schemas for the CodeRecall FastAPI inference server."""

from __future__ import annotations

from typing import Literal, Optional

from pydantic import BaseModel, Field

LanguageType = Literal[
    "auto",
    "dart",
    "flutter",
    "javascript",
    "react",
    "nodejs",
    "express",
    "mongodb",
    "html",
    "css",
    "html/css/js",
    "python",
]

SkillLevel = Literal["beginner", "intermediate", "advanced"]
InferenceMode = Literal["generate", "hint", "explain", "debug", "challenge"]


class InferenceRequest(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=8000)
    code: str = Field(default="", max_length=12000)
    language: str = Field(default="auto", max_length=40)
    level: SkillLevel = Field(default="beginner")
    mode: Optional[InferenceMode] = Field(default=None)
    topic: str = Field(default="", max_length=200)
    confirm_solution: bool = Field(default=False)
    max_new_tokens: int = Field(default=384, ge=32, le=1024)


class InferenceResponse(BaseModel):
    success: bool = True
    text: str
    model: str = "coderecall-qwen3"
    mode: str
    latency_ms: int


class HealthResponse(BaseModel):
    status: str
    model: str
    base_model: str
    adapter_loaded: bool
    device: str
    vram_allocated_mb: Optional[float] = None

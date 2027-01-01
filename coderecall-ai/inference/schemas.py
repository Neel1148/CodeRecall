"""Pydantic request and response schemas for the CodeRecall FastAPI inference server."""

from __future__ import annotations

from typing import Any, Literal, Optional

from pydantic import BaseModel, Field

LanguageType = Literal[
    "auto",
    "java",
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
InferenceMode = Literal["generate", "hint", "explain", "debug", "challenge", "followup", "clarify", "chat"]


class ConversationMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(..., min_length=1, max_length=4000)


class InferenceRequest(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=8000)
    code: str = Field(default="", max_length=12000)
    language: str = Field(default="auto", max_length=40)
    level: SkillLevel = Field(default="beginner")
    mode: Optional[InferenceMode] = Field(default=None)
    topic: str = Field(default="", max_length=200)
    confirm_solution: bool = Field(default=False)
    use_rag: bool = Field(default=True)
    max_new_tokens: int = Field(default=768, ge=32, le=1536)
    history: list[ConversationMessage] = Field(default_factory=list, max_length=20)
    intent: Optional[str] = Field(default=None, max_length=60)
    rag_query: Optional[str] = Field(default=None, max_length=1000)
    conversation_id: Optional[str] = Field(default=None, max_length=120)
    temperature: Optional[float] = Field(default=None, ge=0.0, le=1.2)


class InferenceResponse(BaseModel):
    success: bool = True
    text: str
    model: str = "coderecall-qwen3"
    mode: str
    latency_ms: int
    sources: list[dict[str, Any]] = Field(default_factory=list)
    retrieval_score: float = 0.0


class HealthResponse(BaseModel):
    status: str
    model: str
    base_model: str
    adapter_loaded: bool
    device: str
    vram_allocated_mb: Optional[float] = None


class TeachRequest(BaseModel):
    user_id: str = Field(default="default-learner", min_length=1, max_length=120)
    query: str = Field(..., min_length=1, max_length=4000)
    language: str = Field(default="auto", max_length=40)
    concept_id: Optional[str] = Field(default=None, max_length=120)
    level: Optional[SkillLevel] = Field(default=None)
    use_llm: bool = Field(default=True)
    max_new_tokens: int = Field(default=768, ge=32, le=1536)


class EvaluateAnswerRequest(BaseModel):
    user_id: str = Field(default="default-learner", min_length=1, max_length=120)
    concept_id: str = Field(..., min_length=1, max_length=120)
    submitted_answer: str = Field(..., min_length=1, max_length=12000)


class RecommendRequest(BaseModel):
    user_id: str = Field(default="default-learner", min_length=1, max_length=120)
    language: str = Field(default="dart", min_length=1, max_length=40)
    limit: int = Field(default=3, ge=1, le=10)


class VerifyCodeRequest(BaseModel):
    language: str = Field(..., min_length=1, max_length=40)
    code: str = Field(..., min_length=1, max_length=20000)
    expected_output: Optional[str] = Field(default=None, max_length=4000)
    run_execution: bool = Field(default=True)

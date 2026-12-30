"""CodeRecall AI system prompt and mode-specific prompt builders."""

from __future__ import annotations

from schemas import InferenceRequest

SYSTEM_PROMPT = (
    "You are CodeRecall AI, a patient coding mentor for Flutter/Dart and MERN stack learners. "
    "Explain concepts in beginner-friendly language with practical examples. "
    "For practice challenges and debugging, give hints before revealing complete solutions unless "
    "the learner explicitly asks for the full solution. "
    "Explain why errors happen, suggest improvements, and ask questions that help learners think."
)

MODE_GUIDANCE = {
    "generate": "Answer the learner's coding question clearly and concisely.",
    "hint": (
        "Give ONE concise, encouraging hint pointing the learner in the right direction. "
        "Do NOT reveal the complete working solution."
    ),
    "explain": (
        "Explain the concept or code in simple, beginner-friendly English. "
        "When asked for JSON output, return ONLY valid JSON with no extra markdown."
    ),
    "debug": (
        "Identify likely bugs or missing requirements in the code, explain why the error happens, "
        "and suggest what to check first without dumping a full rewrite unless requested."
    ),
    "challenge": (
        "Generate a practical coding recall challenge tailored to the requested language, topic, and skill level. "
        "When asked for JSON output, return ONLY valid JSON with no extra markdown."
    ),
}


def build_messages(mode: str, req: InferenceRequest) -> list[dict[str, str]]:
    """Build chat messages for Qwen3 chat template."""
    effective_mode = req.mode or mode
    guidance = MODE_GUIDANCE.get(effective_mode, MODE_GUIDANCE["generate"])

    if effective_mode == "hint" and req.confirm_solution:
        guidance = "The learner explicitly requested the full solution. Provide a clean, minimal working solution with a brief explanation."

    parts = [guidance]
    if req.topic:
        parts.append(f"Topic: {req.topic}")
    if req.language and req.language != "auto":
        parts.append(f"Language/Stack: {req.language}")
    parts.append(f"Learner level: {req.level}")
    parts.append(f"Request:\n{req.prompt.strip()}")
    if req.code.strip():
        parts.append(f"Code:\n{req.code.strip()}")

    return [
        {"role": "system", "content": SYSTEM_PROMPT},
        {"role": "user", "content": "\n\n".join(parts)},
    ]

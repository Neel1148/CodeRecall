"""Validate structured hierarchical JSONL training records and code syntax."""

from __future__ import annotations

import json
import shutil
import subprocess
import tempfile
from pathlib import Path

REQUIRED_HIERARCHICAL_FIELDS = (
    "language",
    "subject",
    "topic",
    "subtopic",
    "prerequisites",
    "difficulty",
    "instruction",
    "input_code",
    "expected_output",
    "correct_explanation",
    "code_example",
    "practice_question",
    "correct_solution",
    "messages",
)

VALID_DIFFICULTIES = {"beginner", "intermediate", "advanced", "professional"}
NODE_BIN = shutil.which("node")


def _balanced_delimiters(code: str) -> bool:
    """Check basic bracket/brace/paren balance outside string literals."""
    pairs = {"(": ")", "[": "]", "{": "}"}
    stack: list[str] = []
    in_single = False
    in_double = False
    escape = False
    for ch in code:
        if escape:
            escape = False
            continue
        if ch == "\\":
            escape = True
            continue
        if ch == "'" and not in_double:
            in_single = not in_single
            continue
        if ch == '"' and not in_single:
            in_double = not in_double
            continue
        if in_single or in_double:
            continue
        if ch in pairs:
            stack.append(pairs[ch])
        elif ch in pairs.values():
            if not stack or stack[-1] != ch:
                return False
            stack.pop()
    return len(stack) == 0


def check_code_syntax(code: str, language: str) -> tuple[bool, str]:
    """Validate code syntax using delimiter checks and runtime syntax checkers where available."""
    if not code or not code.strip():
        return True, "empty"

    # Skip delimiter check for HTML/CSS snippets with angle brackets or partial JSX
    if language not in {"html", "css"} and not _balanced_delimiters(code):
        return False, "unbalanced delimiters"

    if language in {"javascript", "nodejs"} and NODE_BIN and "import " not in code and "export " not in code:
        with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False, encoding="utf-8") as tmp:
            tmp.write(code)
            tmp_path = tmp.name
        try:
            proc = subprocess.run(
                [NODE_BIN, "--check", tmp_path],
                capture_output=True,
                text=True,
                timeout=5,
            )
            if proc.returncode != 0:
                return False, proc.stderr.strip() or "node --check failed"
        finally:
            Path(tmp_path).unlink(missing_ok=True)

    return True, "ok"


def validate_hierarchical_jsonl(path: Path, check_syntax: bool = False) -> dict:
    """Verify every record in a hierarchical JSONL file has valid required fields and no duplicates."""
    if not path.exists():
        raise FileNotFoundError(f"Dataset file not found: {path}")

    total = 0
    rejected = 0
    by_language: dict[str, int] = {}
    by_category: dict[str, int] = {}
    seen_prompts: set[str] = set()
    duplicates = 0

    with path.open("r", encoding="utf-8") as fh:
        for line_no, raw in enumerate(fh, start=1):
            line = raw.strip()
            if not line:
                continue
            rec = json.loads(line)
            for field in REQUIRED_HIERARCHICAL_FIELDS:
                if field not in rec:
                    raise ValueError(f"{path.name}:{line_no}: missing required field '{field}'")
            if rec["difficulty"] not in VALID_DIFFICULTIES:
                raise ValueError(f"{path.name}:{line_no}: invalid difficulty '{rec['difficulty']}'")
            if not isinstance(rec["prerequisites"], list):
                raise ValueError(f"{path.name}:{line_no}: 'prerequisites' must be a list")
            for text_field in ("instruction", "correct_explanation", "practice_question"):
                if not isinstance(rec[text_field], str) or not rec[text_field].strip():
                    raise ValueError(f"{path.name}:{line_no}: empty '{text_field}'")

            prompt_key = rec["messages"][1]["content"].strip().lower()
            if prompt_key in seen_prompts:
                duplicates += 1
                continue
            seen_prompts.add(prompt_key)

            if check_syntax and rec.get("code_example"):
                ok, reason = check_code_syntax(rec["code_example"], rec["language"])
                if not ok:
                    rejected += 1
                    continue

            total += 1
            lang = rec["language"]
            cat = rec.get("category", "general")
            by_language[lang] = by_language.get(lang, 0) + 1
            by_category[cat] = by_category.get(cat, 0) + 1

    return {
        "total_records": total,
        "duplicates_removed": duplicates,
        "syntax_rejected": rejected,
        "by_language": by_language,
        "by_category": by_category,
    }


if __name__ == "__main__":
    default_path = Path(__file__).resolve().parent.parent / "dataset" / "raw" / "hierarchical_curriculum.jsonl"
    summary = validate_hierarchical_jsonl(default_path, check_syntax=True)
    print("Validation passed:", json.dumps(summary, indent=2))

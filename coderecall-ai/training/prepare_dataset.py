"""Prepare, validate, deduplicate, and split the CodeRecall JSONL instruction dataset."""

from __future__ import annotations

import json
import random
from collections import Counter, defaultdict
from pathlib import Path

from validate_dataset import check_code_syntax

BASE_DIR = Path(__file__).resolve().parent.parent
RAW_DIR = BASE_DIR / "dataset" / "raw"
PROCESSED_DIR = BASE_DIR / "dataset" / "processed"
DATASET_DIR = BASE_DIR / "dataset"

VALID_ROLES = {"system", "user", "assistant"}


def validate_record(record: dict, source_name: str, line_no: int) -> dict:
    """Validate one JSONL conversation record and return normalized structure."""
    if not isinstance(record, dict) or "messages" not in record:
        raise ValueError(f"{source_name}:{line_no}: missing 'messages' key")

    messages = record["messages"]
    if not isinstance(messages, list) or len(messages) < 3:
        raise ValueError(f"{source_name}:{line_no}: 'messages' must have >= 3 turns")

    roles = []
    cleaned_messages = []
    for idx, msg in enumerate(messages):
        if not isinstance(msg, dict):
            raise ValueError(f"{source_name}:{line_no}: message {idx} is not an object")
        role = msg.get("role")
        content = msg.get("content")
        if role not in VALID_ROLES:
            raise ValueError(f"{source_name}:{line_no}: invalid role '{role}'")
        if not isinstance(content, str) or not content.strip():
            raise ValueError(f"{source_name}:{line_no}: empty content for '{role}'")
        roles.append(role)
        cleaned_messages.append({"role": role, "content": content.strip()})

    if roles[0] != "system" or roles[1] != "user" or roles[-1] != "assistant":
        raise ValueError(
            f"{source_name}:{line_no}: expected system -> user -> ... -> assistant, got {roles}"
        )

    category = str(record.get("category") or "general").strip()
    language = str(record.get("language") or "general").strip().lower()
    return {
        "category": category,
        "language": language,
        "code_example": str(record.get("code_example") or ""),
        "messages": cleaned_messages,
    }


def load_raw_examples() -> tuple[list[dict], dict[str, int]]:
    """Load, validate, syntax-check, and deduplicate all raw JSONL files."""
    raw_files = sorted(RAW_DIR.glob("*.jsonl"))
    if not raw_files:
        raise FileNotFoundError(f"No .jsonl files found in {RAW_DIR}")

    seen_prompts: set[str] = set()
    examples: list[dict] = []
    duplicates = 0
    syntax_rejected = 0

    for path in raw_files:
        with path.open("r", encoding="utf-8") as fh:
            for line_no, raw_line in enumerate(fh, start=1):
                line = raw_line.strip()
                if not line:
                    continue
                record = json.loads(line)
                validated = validate_record(record, path.name, line_no)
                user_prompt = validated["messages"][1]["content"].lower()
                if user_prompt in seen_prompts:
                    duplicates += 1
                    continue
                if validated["code_example"]:
                    ok, _ = check_code_syntax(validated["code_example"], validated["language"])
                    if not ok:
                        syntax_rejected += 1
                        continue
                seen_prompts.add(user_prompt)
                examples.append(validated)

    return examples, {"duplicates_removed": duplicates, "syntax_rejected": syntax_rejected}


def stratified_split(
    examples: list[dict],
    seed: int = 42,
) -> tuple[list[dict], list[dict], list[dict]]:
    """Split examples deterministically into ~80% train, ~10% val, ~10% test with zero test leakage."""
    rng = random.Random(seed)
    by_bucket: dict[str, list[dict]] = defaultdict(list)
    for item in examples:
        by_bucket[f"{item['category']}::{item['language']}"].append(item)

    train, val, test = [], [], []
    for key in sorted(by_bucket):
        bucket = by_bucket[key]
        rng.shuffle(bucket)
        n = len(bucket)
        if n >= 6:
            n_val = max(1, round(n * 0.1))
            n_test = max(1, round(n * 0.1))
        elif n >= 3:
            n_val = 1
            n_test = 1
        else:
            n_val = 0
            n_test = 0

        val.extend(bucket[:n_val])
        test.extend(bucket[n_val : n_val + n_test])
        train.extend(bucket[n_val + n_test :])

    # Verify zero overlap between test prompts and train/val prompts
    test_prompts = {item["messages"][1]["content"] for item in test}
    train = [item for item in train if item["messages"][1]["content"] not in test_prompts]
    val = [item for item in val if item["messages"][1]["content"] not in test_prompts]

    rng.shuffle(train)
    rng.shuffle(val)
    rng.shuffle(test)
    return train, val, test


def write_jsonl(path: Path, items: list[dict]) -> None:
    """Write clean {"messages": [...]} JSONL lines."""
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        for item in items:
            fh.write(json.dumps({"messages": item["messages"]}, ensure_ascii=False) + "\n")


def main() -> None:
    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    examples, quality_stats = load_raw_examples()
    train, val, test = stratified_split(examples)

    write_jsonl(DATASET_DIR / "train.jsonl", train)
    write_jsonl(DATASET_DIR / "validation.jsonl", val)
    write_jsonl(DATASET_DIR / "test.jsonl", test)

    stats = {
        "total_examples": len(examples),
        "splits": {
            "train": len(train),
            "validation": len(val),
            "test": len(test),
        },
        "quality": quality_stats,
        "categories": dict(Counter(item["category"] for item in examples)),
        "languages": dict(Counter(item["language"] for item in examples)),
    }
    stats_path = PROCESSED_DIR / "stats.json"
    stats_path.write_text(json.dumps(stats, indent=2) + "\n", encoding="utf-8")

    print("Dataset prepared and validated successfully:")
    print(json.dumps(stats, indent=2))


if __name__ == "__main__":
    main()

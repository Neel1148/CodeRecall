"""Continuous improvement feedback store with human/automated validation gate."""

from __future__ import annotations

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .database import DEFAULT_DB_PATH

FEEDBACK_SCHEMA = """
CREATE TABLE IF NOT EXISTS ai_feedback (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL,
    question TEXT NOT NULL,
    ai_response TEXT NOT NULL,
    error_category TEXT NOT NULL,
    language TEXT NOT NULL,
    topic TEXT NOT NULL DEFAULT '',
    candidate_correction TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'pending_validation',
    reviewer_note TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL,
    reviewed_at TEXT
);
"""


class FeedbackRepository:
    """Stores reported AI errors and validated candidate corrections in SQLite."""

    def __init__(self, db_path: Path = DEFAULT_DB_PATH) -> None:
        self.db_path = db_path
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(FEEDBACK_SCHEMA)
            conn.commit()

    def report_error(
        self,
        *,
        user_id: str,
        question: str,
        ai_response: str,
        error_category: str,
        language: str,
        topic: str = "",
        candidate_correction: str = "",
    ) -> dict[str, Any]:
        now = datetime.now(timezone.utc).isoformat()
        with sqlite3.connect(self.db_path) as conn:
            cur = conn.execute(
                """
                INSERT INTO ai_feedback
                    (user_id, question, ai_response, error_category, language, topic, candidate_correction, status, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'pending_validation', ?)
                """,
                (user_id, question, ai_response, error_category, language, topic, candidate_correction, now),
            )
            conn.commit()
            feedback_id = cur.lastrowid
        return {
            "id": feedback_id,
            "status": "pending_validation",
            "created_at": now,
        }

    def list_feedback(self, status: str | None = None, limit: int = 50) -> list[dict[str, Any]]:
        with sqlite3.connect(self.db_path) as conn:
            conn.row_factory = sqlite3.Row
            if status:
                rows = conn.execute(
                    "SELECT * FROM ai_feedback WHERE status = ? ORDER BY id DESC LIMIT ?",
                    (status, limit),
                ).fetchall()
            else:
                rows = conn.execute(
                    "SELECT * FROM ai_feedback ORDER BY id DESC LIMIT ?",
                    (limit,),
                ).fetchall()
        return [dict(r) for r in rows]

    def validate_feedback(
        self,
        *,
        feedback_id: int,
        approved: bool,
        corrected_answer: str = "",
        reviewer_note: str = "",
        export_jsonl_path: Path | None = None,
    ) -> dict[str, Any]:
        now = datetime.now(timezone.utc).isoformat()
        new_status = "approved" if approved else "rejected"
        with sqlite3.connect(self.db_path) as conn:
            conn.row_factory = sqlite3.Row
            row = conn.execute("SELECT * FROM ai_feedback WHERE id = ?", (feedback_id,)).fetchone()
            if not row:
                raise ValueError(f"Feedback #{feedback_id} not found")
            final_correction = corrected_answer.strip() or row["candidate_correction"].strip()
            if approved and not final_correction:
                raise ValueError("Approved feedback requires a non-empty corrected_answer")
            conn.execute(
                """
                UPDATE ai_feedback
                SET status = ?, candidate_correction = ?, reviewer_note = ?, reviewed_at = ?
                WHERE id = ?
                """,
                (new_status, final_correction, reviewer_note, now, feedback_id),
            )
            conn.commit()

        if approved and export_jsonl_path is not None:
            export_jsonl_path.parent.mkdir(parents=True, exist_ok=True)
            record = {
                "category": "error_correction",
                "language": row["language"],
                "topic": row["topic"] or "General",
                "messages": [
                    {
                        "role": "system",
                        "content": "You are CodeRecall AI, a specialized hierarchical programming tutor.",
                    },
                    {"role": "user", "content": row["question"]},
                    {"role": "assistant", "content": final_correction},
                ],
            }
            with export_jsonl_path.open("a", encoding="utf-8", newline="\n") as fh:
                fh.write(json.dumps(record, ensure_ascii=False) + "\n")

        return {"id": feedback_id, "status": new_status, "reviewed_at": now}

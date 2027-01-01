"""Adaptive learning engine with strict practice-based mastery & prerequisite routing."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from .database import DEFAULT_DB_PATH, KnowledgeRepository, _connect

MASTERY_THRESHOLD = 0.75


class AdaptiveLearningEngine:
    """Tracks learner mastery, weak concepts, and prerequisite-aware next-topic recommendations.

    IMPORTANT INVARIANT:
    Explaining a concept NEVER marks it as mastered. Mastery is updated exclusively
    from actual practice and assessment submissions.
    """

    def __init__(self, repo: KnowledgeRepository | None = None) -> None:
        self.repo = repo or KnowledgeRepository(DEFAULT_DB_PATH)

    def record_explanation_viewed(self, user_id: str, concept_id: str) -> None:
        """Record that the AI explained a concept without granting mastery."""
        with _connect(self.repo.db_path) as conn:
            conn.execute(
                """INSERT INTO learner_mastery (user_id, concept_id, mastery_score, is_mastered, explained_count)
                VALUES (?, ?, 0.0, 0, 1)
                ON CONFLICT(user_id, concept_id) DO UPDATE SET
                    explained_count = explained_count + 1""",
                (user_id, concept_id),
            )
            conn.commit()

    def record_practice_result(
        self,
        *,
        user_id: str,
        concept_id: str,
        submitted_answer: str,
        is_correct: bool,
        score: float,
        feedback: str,
        exercise_id: str | None = None,
    ) -> dict[str, Any]:
        """Update learner mastery strictly from actual practice/assessment results."""
        clamped_score = max(0.0, min(1.0, float(score)))
        now = datetime.now(timezone.utc).isoformat()

        with _connect(self.repo.db_path) as conn:
            conn.execute(
                """INSERT INTO practice_attempts
                (user_id, concept_id, exercise_id, submitted_answer, is_correct, score, feedback, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
                (
                    user_id,
                    concept_id,
                    exercise_id,
                    submitted_answer,
                    1 if is_correct else 0,
                    clamped_score,
                    feedback,
                    now,
                ),
            )

            existing = conn.execute(
                "SELECT * FROM learner_mastery WHERE user_id = ? AND concept_id = ?",
                (user_id, concept_id),
            ).fetchone()

            if existing:
                prev_mastery = float(existing["mastery_score"])
                correct_inc = 1 if is_correct else 0
                incorrect_inc = 0 if is_correct else 1
                new_correct = int(existing["correct_attempts"]) + correct_inc
                new_incorrect = int(existing["incorrect_attempts"]) + incorrect_inc
                new_total = int(existing["total_attempts"]) + 1
                # Weighted update: recent practice counts strongly, incorrect pulls down
                new_mastery = round(0.40 * prev_mastery + 0.60 * clamped_score, 4)
            else:
                new_correct = 1 if is_correct else 0
                new_incorrect = 0 if is_correct else 1
                new_total = 1
                new_mastery = round(clamped_score, 4)

            is_mastered = 1 if (new_mastery >= MASTERY_THRESHOLD and new_correct >= 1) else 0

            conn.execute(
                """INSERT INTO learner_mastery
                (user_id, concept_id, mastery_score, is_mastered, correct_attempts, incorrect_attempts, total_attempts, last_practiced_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(user_id, concept_id) DO UPDATE SET
                    mastery_score = excluded.mastery_score,
                    is_mastered = excluded.is_mastered,
                    correct_attempts = excluded.correct_attempts,
                    incorrect_attempts = excluded.incorrect_attempts,
                    total_attempts = excluded.total_attempts,
                    last_practiced_at = excluded.last_practiced_at""",
                (
                    user_id,
                    concept_id,
                    new_mastery,
                    is_mastered,
                    new_correct,
                    new_incorrect,
                    new_total,
                    now,
                ),
            )
            conn.commit()

        return self.get_concept_mastery(user_id, concept_id)

    def get_concept_mastery(self, user_id: str, concept_id: str) -> dict[str, Any]:
        with _connect(self.repo.db_path) as conn:
            row = conn.execute(
                "SELECT * FROM learner_mastery WHERE user_id = ? AND concept_id = ?",
                (user_id, concept_id),
            ).fetchone()
            if not row:
                return {
                    "user_id": user_id,
                    "concept_id": concept_id,
                    "mastery_score": 0.0,
                    "is_mastered": False,
                    "correct_attempts": 0,
                    "incorrect_attempts": 0,
                    "total_attempts": 0,
                    "explained_count": 0,
                }
            d = dict(row)
            d["is_mastered"] = bool(d["is_mastered"])
            return d

    def get_user_progress(self, user_id: str, language_id: str | None = None) -> dict[str, Any]:
        concepts = self.repo.list_concepts(language_id=language_id)
        with _connect(self.repo.db_path) as conn:
            rows = conn.execute(
                "SELECT * FROM learner_mastery WHERE user_id = ?",
                (user_id,),
            ).fetchall()
        mastery_map = {r["concept_id"]: dict(r) for r in rows}

        completed_ids: list[str] = []
        weak_concepts: list[dict[str, Any]] = []
        total_correct = 0
        total_incorrect = 0
        total_attempts = 0

        for c in concepts:
            cid = c["concept_id"]
            m = mastery_map.get(cid)
            if not m:
                continue
            total_correct += int(m["correct_attempts"])
            total_incorrect += int(m["incorrect_attempts"])
            total_attempts += int(m["total_attempts"])
            if bool(m["is_mastered"]):
                completed_ids.append(cid)
            elif int(m["total_attempts"]) > 0 and (
                float(m["mastery_score"]) < MASTERY_THRESHOLD or int(m["incorrect_attempts"]) > int(m["correct_attempts"])
            ):
                weak_concepts.append(
                    {
                        "concept_id": cid,
                        "title": c["title"],
                        "topic_title": c["topic_title"],
                        "mastery_score": float(m["mastery_score"]),
                        "incorrect_attempts": int(m["incorrect_attempts"]),
                    }
                )

        total_concepts = len(concepts)
        progress_pct = round((len(completed_ids) / total_concepts) * 100, 1) if total_concepts else 0.0

        return {
            "user_id": user_id,
            "language_id": language_id,
            "completed_concept_ids": completed_ids,
            "completed_count": len(completed_ids),
            "total_concepts": total_concepts,
            "progress_percent": progress_pct,
            "correct_answers": total_correct,
            "incorrect_answers": total_incorrect,
            "practice_attempts": total_attempts,
            "weak_concepts": weak_concepts,
        }

    def check_prerequisites(self, user_id: str, concept_id: str) -> dict[str, Any]:
        """Return satisfied and missing prerequisites for a concept."""
        concept = self.repo.get_concept(concept_id)
        if not concept:
            raise ValueError(f"Unknown concept_id: {concept_id}")

        missing: list[dict[str, Any]] = []
        satisfied: list[str] = []
        for prereq_id in concept["prerequisite_ids"]:
            m = self.get_concept_mastery(user_id, prereq_id)
            if m["is_mastered"]:
                satisfied.append(prereq_id)
            else:
                prereq_concept = self.repo.get_concept(prereq_id)
                missing.append(
                    {
                        "concept_id": prereq_id,
                        "title": prereq_concept["title"] if prereq_concept else prereq_id,
                        "mastery_score": m["mastery_score"],
                    }
                )
        return {
            "concept_id": concept_id,
            "ready": len(missing) == 0,
            "satisfied_prerequisites": satisfied,
            "missing_prerequisites": missing,
        }

    def recommend_next(self, user_id: str, language_id: str, limit: int = 3) -> dict[str, Any]:
        """Prerequisite-aware adaptive recommendation:
        1. Reinforce weak concepts (and their prerequisites) before advancing.
        2. Otherwise recommend the earliest unmastered concepts whose prerequisites are met.
        """
        progress = self.get_user_progress(user_id, language_id=language_id)
        mastered_set = set(progress["completed_concept_ids"])
        weak_list = progress["weak_concepts"]
        recommendations: list[dict[str, Any]] = []

        # Priority 1: Weak concepts that need reinforcement before moving on
        for w in weak_list[:limit]:
            recommendations.append(
                {
                    "concept_id": w["concept_id"],
                    "title": w["title"],
                    "topic_title": w["topic_title"],
                    "reason": f"Reinforce weak concept (mastery {int(w['mastery_score'] * 100)}%) before advancing.",
                    "priority": "reinforce",
                }
            )

        # Priority 2: Next unlocked concepts in curriculum order
        if len(recommendations) < limit:
            for c in self.repo.list_concepts(language_id=language_id):
                cid = c["concept_id"]
                if cid in mastered_set or any(r["concept_id"] == cid for r in recommendations):
                    continue
                if all(p in mastered_set for p in c["prerequisite_ids"]):
                    recommendations.append(
                        {
                            "concept_id": cid,
                            "title": c["title"],
                            "topic_title": c["topic_title"],
                            "reason": "All prerequisites mastered; ready for next step.",
                            "priority": "next_unlocked",
                        }
                    )
                    if len(recommendations) >= limit:
                        break

        return {
            "language_id": language_id,
            "progress_percent": progress["progress_percent"],
            "weak_concepts": weak_list,
            "recommendations": recommendations,
        }

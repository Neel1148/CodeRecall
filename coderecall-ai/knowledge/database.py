"""Hierarchical SQLite knowledge database & JSON graph exporter."""

from __future__ import annotations

import json
import sqlite3
from contextlib import contextmanager
from dataclasses import asdict
from pathlib import Path
from typing import Any, Iterator

from .curricula import build_all_languages
from .schema import Language, validate_knowledge_graph

DEFAULT_DB_DIR = Path(__file__).resolve().parent.parent / "knowledge_db"
DEFAULT_DB_PATH = DEFAULT_DB_DIR / "coderecall_knowledge.db"
DEFAULT_JSON_PATH = DEFAULT_DB_DIR / "knowledge_graph.json"

SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS languages (
    language_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS subjects (
    subject_id TEXT PRIMARY KEY,
    language_id TEXT NOT NULL REFERENCES languages(language_id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    order_index INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS topics (
    topic_id TEXT PRIMARY KEY,
    language_id TEXT NOT NULL REFERENCES languages(language_id) ON DELETE CASCADE,
    subject_id TEXT NOT NULL REFERENCES subjects(subject_id) ON DELETE CASCADE,
    parent_id TEXT NOT NULL,
    title TEXT NOT NULL,
    difficulty TEXT NOT NULL,
    order_index INTEGER NOT NULL,
    prerequisite_topic_ids TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE IF NOT EXISTS subtopics (
    subtopic_id TEXT PRIMARY KEY,
    language_id TEXT NOT NULL REFERENCES languages(language_id) ON DELETE CASCADE,
    subject_id TEXT NOT NULL REFERENCES subjects(subject_id) ON DELETE CASCADE,
    topic_id TEXT NOT NULL REFERENCES topics(topic_id) ON DELETE CASCADE,
    parent_id TEXT NOT NULL,
    title TEXT NOT NULL,
    order_index INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS concepts (
    concept_id TEXT PRIMARY KEY,
    language_id TEXT NOT NULL REFERENCES languages(language_id) ON DELETE CASCADE,
    subject_id TEXT NOT NULL REFERENCES subjects(subject_id) ON DELETE CASCADE,
    topic_id TEXT NOT NULL REFERENCES topics(topic_id) ON DELETE CASCADE,
    subtopic_id TEXT NOT NULL REFERENCES subtopics(subtopic_id) ON DELETE CASCADE,
    parent_id TEXT NOT NULL,
    title TEXT NOT NULL,
    difficulty TEXT NOT NULL,
    explanation TEXT NOT NULL,
    real_world_application TEXT NOT NULL,
    related_concepts TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE IF NOT EXISTS concept_prerequisites (
    concept_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    prerequisite_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    PRIMARY KEY (concept_id, prerequisite_id)
);

CREATE TABLE IF NOT EXISTS code_examples (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    concept_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    code TEXT NOT NULL,
    expected_output TEXT NOT NULL,
    line_by_line TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS exercises (
    exercise_id TEXT PRIMARY KEY,
    concept_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    prompt TEXT NOT NULL,
    starter_code TEXT NOT NULL,
    solution TEXT NOT NULL,
    expected_output TEXT NOT NULL,
    hints TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE IF NOT EXISTS learner_mastery (
    user_id TEXT NOT NULL,
    concept_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    mastery_score REAL NOT NULL DEFAULT 0.0,
    is_mastered INTEGER NOT NULL DEFAULT 0,
    correct_attempts INTEGER NOT NULL DEFAULT 0,
    incorrect_attempts INTEGER NOT NULL DEFAULT 0,
    total_attempts INTEGER NOT NULL DEFAULT 0,
    explained_count INTEGER NOT NULL DEFAULT 0,
    last_practiced_at TEXT,
    PRIMARY KEY (user_id, concept_id)
);

CREATE TABLE IF NOT EXISTS practice_attempts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT NOT NULL,
    concept_id TEXT NOT NULL REFERENCES concepts(concept_id) ON DELETE CASCADE,
    exercise_id TEXT,
    submitted_answer TEXT NOT NULL,
    is_correct INTEGER NOT NULL,
    score REAL NOT NULL,
    feedback TEXT NOT NULL,
    created_at TEXT NOT NULL
);
"""


@contextmanager
def _connect(db_path: Path = DEFAULT_DB_PATH) -> Iterator[sqlite3.Connection]:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(db_path))
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    try:
        yield conn
    finally:
        conn.close()


def build_knowledge_database(
    db_path: Path = DEFAULT_DB_PATH,
    json_path: Path = DEFAULT_JSON_PATH,
) -> dict[str, int]:
    """Populate SQLite knowledge DB and export knowledge_graph.json."""
    languages: list[Language] = build_all_languages()
    stats = validate_knowledge_graph(languages)

    with _connect(db_path) as conn:
        conn.executescript(SCHEMA_SQL)
        # Clear curriculum tables while preserving learner_mastery & practice_attempts
        conn.execute("DELETE FROM code_examples;")
        conn.execute("DELETE FROM exercises;")
        conn.execute("DELETE FROM concept_prerequisites;")
        conn.execute("DELETE FROM concepts;")
        conn.execute("DELETE FROM subtopics;")
        conn.execute("DELETE FROM topics;")
        conn.execute("DELETE FROM subjects;")
        conn.execute("DELETE FROM languages;")

        prereq_rows: list[tuple[str, str]] = []
        for lang in languages:
            conn.execute(
                "INSERT INTO languages (language_id, name, description) VALUES (?, ?, ?)",
                (lang.language_id, lang.name, lang.description),
            )
            for subj in lang.subjects:
                conn.execute(
                    "INSERT INTO subjects (subject_id, language_id, title, order_index) VALUES (?, ?, ?, ?)",
                    (subj.subject_id, subj.language_id, subj.title, subj.order_index),
                )
                for topic in subj.topics:
                    conn.execute(
                        """INSERT INTO topics
                        (topic_id, language_id, subject_id, parent_id, title, difficulty, order_index, prerequisite_topic_ids)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
                        (
                            topic.topic_id,
                            topic.language_id,
                            topic.subject_id,
                            topic.parent_id,
                            topic.title,
                            topic.difficulty,
                            topic.order_index,
                            json.dumps(topic.prerequisite_topic_ids),
                        ),
                    )
                    for sub in topic.subtopics:
                        conn.execute(
                            """INSERT INTO subtopics
                            (subtopic_id, language_id, subject_id, topic_id, parent_id, title, order_index)
                            VALUES (?, ?, ?, ?, ?, ?, ?)""",
                            (
                                sub.subtopic_id,
                                sub.language_id,
                                sub.subject_id,
                                sub.topic_id,
                                sub.parent_id,
                                sub.title,
                                sub.order_index,
                            ),
                        )
                        for concept in sub.concepts:
                            conn.execute(
                                """INSERT INTO concepts
                                (concept_id, language_id, subject_id, topic_id, subtopic_id, parent_id, title, difficulty, explanation, real_world_application, related_concepts)
                                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                                (
                                    concept.concept_id,
                                    concept.language_id,
                                    concept.subject_id,
                                    concept.topic_id,
                                    concept.subtopic_id,
                                    concept.parent_id,
                                    concept.title,
                                    concept.difficulty,
                                    concept.explanation,
                                    concept.real_world_application,
                                    json.dumps(concept.related_concepts),
                                ),
                            )
                            for prereq_id in concept.prerequisite_ids:
                                prereq_rows.append((concept.concept_id, prereq_id))
                            for ex in concept.code_examples:
                                conn.execute(
                                    """INSERT INTO code_examples
                                    (concept_id, title, code, expected_output, line_by_line)
                                    VALUES (?, ?, ?, ?, ?)""",
                                    (
                                        concept.concept_id,
                                        ex.title,
                                        ex.code,
                                        ex.expected_output,
                                        json.dumps(ex.line_by_line),
                                    ),
                                )
                            for exercise in concept.exercises:
                                conn.execute(
                                    """INSERT INTO exercises
                                    (exercise_id, concept_id, prompt, starter_code, solution, expected_output, hints)
                                    VALUES (?, ?, ?, ?, ?, ?, ?)""",
                                    (
                                        exercise.exercise_id,
                                        concept.concept_id,
                                        exercise.prompt,
                                        exercise.starter_code,
                                        exercise.solution,
                                        exercise.expected_output,
                                        json.dumps(exercise.hints),
                                    ),
                                )

        conn.executemany(
            "INSERT INTO concept_prerequisites (concept_id, prerequisite_id) VALUES (?, ?)",
            prereq_rows,
        )
        conn.commit()

    json_path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "stats": stats,
        "languages": [asdict(lang) for lang in languages],
    }
    json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return stats


class KnowledgeRepository:
    """Read/query interface over the SQLite hierarchical knowledge DB."""

    def __init__(self, db_path: Path = DEFAULT_DB_PATH) -> None:
        self.db_path = db_path
        if not self.db_path.exists():
            build_knowledge_database(db_path=self.db_path)

    def _conn(self) -> sqlite3.Connection:
        return _connect(self.db_path)

    def list_languages(self) -> list[dict[str, Any]]:
        with self._conn() as conn:
            rows = conn.execute("SELECT language_id, name, description FROM languages ORDER BY rowid").fetchall()
            return [dict(r) for r in rows]

    def get_concept(self, concept_id: str) -> dict[str, Any] | None:
        with self._conn() as conn:
            row = conn.execute("SELECT * FROM concepts WHERE concept_id = ?", (concept_id,)).fetchone()
            if row is None:
                return None
            return self._hydrate_concept(conn, dict(row))

    def _hydrate_concept(self, conn: sqlite3.Connection, row: dict[str, Any]) -> dict[str, Any]:
        cid = row["concept_id"]
        prereqs = [
            r["prerequisite_id"]
            for r in conn.execute(
                "SELECT prerequisite_id FROM concept_prerequisites WHERE concept_id = ?", (cid,)
            ).fetchall()
        ]
        examples = [
            {
                "title": r["title"],
                "code": r["code"],
                "expected_output": r["expected_output"],
                "line_by_line": json.loads(r["line_by_line"]),
            }
            for r in conn.execute("SELECT * FROM code_examples WHERE concept_id = ?", (cid,)).fetchall()
        ]
        exercises = [
            {
                "exercise_id": r["exercise_id"],
                "prompt": r["prompt"],
                "starter_code": r["starter_code"],
                "solution": r["solution"],
                "expected_output": r["expected_output"],
                "hints": json.loads(r["hints"]),
            }
            for r in conn.execute("SELECT * FROM exercises WHERE concept_id = ?", (cid,)).fetchall()
        ]
        subj_row = conn.execute("SELECT title FROM subjects WHERE subject_id = ?", (row["subject_id"],)).fetchone()
        topic_row = conn.execute("SELECT title FROM topics WHERE topic_id = ?", (row["topic_id"],)).fetchone()
        sub_row = conn.execute("SELECT title FROM subtopics WHERE subtopic_id = ?", (row["subtopic_id"],)).fetchone()

        return {
            **row,
            "subject_title": subj_row["title"] if subj_row else row["subject_id"],
            "topic_title": topic_row["title"] if topic_row else row["topic_id"],
            "subtopic_title": sub_row["title"] if sub_row else row["subtopic_id"],
            "related_concepts": json.loads(row["related_concepts"]),
            "prerequisite_ids": prereqs,
            "code_examples": examples,
            "exercises": exercises,
        }

    def list_concepts(self, language_id: str | None = None) -> list[dict[str, Any]]:
        with self._conn() as conn:
            if language_id:
                rows = conn.execute(
                    "SELECT * FROM concepts WHERE language_id = ? ORDER BY rowid", (language_id,)
                ).fetchall()
            else:
                rows = conn.execute("SELECT * FROM concepts ORDER BY rowid").fetchall()
            return [self._hydrate_concept(conn, dict(r)) for r in rows]

    def get_language_tree(self, language_id: str) -> dict[str, Any] | None:
        with self._conn() as conn:
            lang = conn.execute("SELECT * FROM languages WHERE language_id = ?", (language_id,)).fetchone()
            if lang is None:
                return None
            subjects = [
                dict(s)
                for s in conn.execute(
                    "SELECT * FROM subjects WHERE language_id = ? ORDER BY order_index", (language_id,)
                ).fetchall()
            ]
            for subj in subjects:
                topics = [
                    dict(t)
                    for t in conn.execute(
                        "SELECT * FROM topics WHERE subject_id = ? ORDER BY order_index", (subj["subject_id"],)
                    ).fetchall()
                ]
                for topic in topics:
                    topic["prerequisite_topic_ids"] = json.loads(topic["prerequisite_topic_ids"])
                    subtopics = [
                        dict(st)
                        for st in conn.execute(
                            "SELECT * FROM subtopics WHERE topic_id = ? ORDER BY order_index", (topic["topic_id"],)
                        ).fetchall()
                    ]
                    for sub in subtopics:
                        c_rows = conn.execute(
                            "SELECT * FROM concepts WHERE subtopic_id = ? ORDER BY rowid", (sub["subtopic_id"],)
                        ).fetchall()
                        sub["concepts"] = [self._hydrate_concept(conn, dict(c)) for c in c_rows]
                    topic["subtopics"] = subtopics
                subj["topics"] = topics
            return {**dict(lang), "subjects": subjects}

    def find_concept_by_query(self, query: str, language_id: str | None = None) -> dict[str, Any] | None:
        """Find best-matching concept by ID, title, or topic keywords."""
        q = query.strip().lower()
        if not q:
            return None
        concepts = self.list_concepts(language_id=language_id)
        for c in concepts:
            if c["concept_id"].lower() == q or c["title"].lower() == q:
                return c

        best_score = 0
        best: dict[str, Any] | None = None
        tokens = {tok for tok in q.replace("-", " ").replace("_", " ").split() if len(tok) > 1}
        for c in concepts:
            haystack = f"{c['title']} {c['topic_title']} {c['subtopic_title']} {c['explanation']}".lower()
            score = sum(3 if tok in c["title"].lower() or tok in c["topic_title"].lower() else 1 for tok in tokens if tok in haystack)
            if score > best_score:
                best_score = score
                best = c
        return best


if __name__ == "__main__":
    summary = build_knowledge_database()
    print("Built CodeRecall Knowledge DB:", json.dumps(summary))

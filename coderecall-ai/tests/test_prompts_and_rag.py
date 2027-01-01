"""Tests for multi-turn prompts, clarify mode, and RAG stopword/threshold filtering."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
INFERENCE_DIR = BASE_DIR / "inference"
for _p in (str(BASE_DIR), str(INFERENCE_DIR)):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from types import SimpleNamespace
from knowledge.adaptive import AdaptiveLearningEngine
from knowledge.database import KnowledgeRepository, build_knowledge_database
from knowledge.retriever import HierarchicalRetriever
from prompts import SYSTEM_PROMPT, TUTORIAL_SYSTEM_PROMPT, build_messages


class PromptsAndRagTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp_dir = tempfile.TemporaryDirectory()
        self.db_path = Path(self.tmp_dir.name) / "test_knowledge.db"
        self.json_path = Path(self.tmp_dir.name) / "test_graph.json"
        build_knowledge_database(db_path=self.db_path, json_path=self.json_path)
        self.repo = KnowledgeRepository(db_path=self.db_path)
        self.adaptive = AdaptiveLearningEngine(self.repo)
        self.retriever = HierarchicalRetriever(self.repo, self.adaptive)

    def tearDown(self) -> None:
        self.tmp_dir.cleanup()

    def test_rag_ignores_confusion_and_boilerplate_queries(self) -> None:
        rag = self.retriever.retrieve_context(
            query="i do not understand what are you saying please explain in simple english",
            language_id="auto",
        )
        self.assertEqual(rag["context_text"], "")
        self.assertEqual(rag["sources"], [])
        self.assertEqual(rag["retrieval_score"], 0.0)

    def test_rag_still_matches_specific_concept_query(self) -> None:
        rag = self.retriever.retrieve_context(
            query="inheritance extends super java",
            language_id="java",
        )
        self.assertTrue(len(rag["sources"]) >= 1)
        self.assertIn("inheritance", rag["context_text"].lower())

    def test_build_messages_preserves_history_and_avoids_tutorial_prompt_for_clarify(self) -> None:
        req = SimpleNamespace(
            prompt="i do not understand what are you saying",
            code="1: import 'package:flutter/material.dart';",
            language="dart",
            level="beginner",
            topic="",
            mode="clarify",
            intent="clarify_confusion",
            use_rag=False,
            confirm_solution=False,
            history=[
                SimpleNamespace(role="user", content="Why is line 1 used?"),
                SimpleNamespace(role="assistant", content="It imports Flutter Material widgets."),
                SimpleNamespace(role="user", content="i do not understand what are you saying"),
            ],
        )
        msgs = build_messages("clarify", req, rag_context="")
        self.assertEqual(msgs[0]["role"], "system")
        self.assertEqual(msgs[0]["content"], SYSTEM_PROMPT)
        self.assertNotEqual(msgs[0]["content"], TUTORIAL_SYSTEM_PROMPT)
        # Trailing duplicate user prompt must be removed so latest user message appears once
        self.assertEqual(msgs[1]["role"], "user")
        self.assertEqual(msgs[2]["role"], "assistant")
        self.assertEqual(msgs[3]["role"], "user")
        self.assertIn("INTENT: User is confused", msgs[3]["content"])
        self.assertEqual(len(msgs), 4)


if __name__ == "__main__":
    unittest.main()

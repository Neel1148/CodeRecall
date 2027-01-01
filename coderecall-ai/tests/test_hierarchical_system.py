"""Unit tests for CodeRecall hierarchical knowledge DB, adaptive engine, and retriever."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from knowledge.adaptive import AdaptiveLearningEngine
from knowledge.database import KnowledgeRepository, build_knowledge_database
from knowledge.retriever import HierarchicalRetriever


class HierarchicalSystemTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp_dir = tempfile.TemporaryDirectory()
        self.db_path = Path(self.tmp_dir.name) / "test_knowledge.db"
        self.json_path = Path(self.tmp_dir.name) / "test_graph.json"
        self.stats = build_knowledge_database(db_path=self.db_path, json_path=self.json_path)
        self.repo = KnowledgeRepository(db_path=self.db_path)
        self.adaptive = AdaptiveLearningEngine(self.repo)
        self.retriever = HierarchicalRetriever(self.repo, self.adaptive)

    def tearDown(self) -> None:
        self.tmp_dir.cleanup()

    def test_all_nine_languages_loaded(self) -> None:
        langs = {l["language_id"] for l in self.repo.list_languages()}
        expected = {"java", "javascript", "html", "css", "react", "nodejs", "mongodb", "dart", "flutter"}
        self.assertEqual(langs, expected)
        self.assertGreaterEqual(self.stats["topics"], 150)

    def test_explanation_never_marks_mastered(self) -> None:
        plan = self.retriever.prepare_teaching_plan(
            user_id="learner-1",
            query="Teach me Java main method",
            language_id="java",
            concept_id="java.fundamentals.main_method",
        )
        self.assertEqual(plan["taught_concept_id"], "java.fundamentals.main_method")
        mastery = self.adaptive.get_concept_mastery("learner-1", "java.fundamentals.main_method")
        self.assertFalse(mastery["is_mastered"])
        self.assertEqual(mastery["explained_count"], 1)
        self.assertEqual(mastery["total_attempts"], 0)

    def test_missing_prerequisite_redirects_first(self) -> None:
        # Asking for Java Inheritance before mastering Classes/Encapsulation
        plan = self.retriever.prepare_teaching_plan(
            user_id="learner-2",
            query="Explain inheritance in Java",
            language_id="java",
            concept_id="java.inheritance.extends_super",
        )
        self.assertTrue(plan["redirected_to_prerequisite"])
        self.assertEqual(plan["requested_concept_id"], "java.inheritance.extends_super")
        self.assertNotEqual(plan["taught_concept_id"], "java.inheritance.extends_super")
        self.assertGreaterEqual(len(plan["missing_prerequisites"]), 1)

    def test_practice_updates_mastery_and_weak_concepts(self) -> None:
        # Wrong answer marks concept weak, not mastered
        res_bad = self.retriever.evaluate_learner_answer(
            user_id="learner-3",
            concept_id="java.fundamentals.main_method",
            submitted_answer="wrong code",
        )
        self.assertFalse(res_bad["is_correct"])
        self.assertFalse(res_bad["mastery"]["is_mastered"])
        self.assertEqual(len(res_bad["weak_concepts"]), 1)

        # First correct attempt after failure improves score but still needs reinforcement
        concept = self.repo.get_concept("java.fundamentals.main_method")
        solution = concept["exercises"][0]["solution"]
        res_mid = self.retriever.evaluate_learner_answer(
            user_id="learner-3",
            concept_id="java.fundamentals.main_method",
            submitted_answer=solution,
        )
        self.assertTrue(res_mid["is_correct"])
        self.assertGreater(res_mid["mastery"]["mastery_score"], 0.5)

        # Second consecutive correct attempt achieves mastery (>= 0.75)
        res_good = self.retriever.evaluate_learner_answer(
            user_id="learner-3",
            concept_id="java.fundamentals.main_method",
            submitted_answer=solution,
        )
        self.assertTrue(res_good["is_correct"])
        self.assertTrue(res_good["mastery"]["is_mastered"])


if __name__ == "__main__":
    unittest.main()

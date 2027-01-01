"""12-Step Hierarchical AI Teaching Intelligence & Knowledge Retriever."""

from __future__ import annotations

from typing import Any

from .adaptive import AdaptiveLearningEngine
from .database import KnowledgeRepository

LANGUAGE_ALIASES = {
    "java": "java",
    "javascript": "javascript",
    "js": "javascript",
    "html": "html",
    "css": "css",
    "react": "react",
    "reactjs": "react",
    "node": "nodejs",
    "nodejs": "nodejs",
    "node.js": "nodejs",
    "express": "nodejs",
    "mongodb": "mongodb",
    "mongo": "mongodb",
    "mongoose": "mongodb",
    "dart": "dart",
    "flutter": "flutter",
}


STOPWORDS = {
    "a", "an", "the", "is", "are", "was", "were", "be", "been", "being",
    "i", "me", "my", "you", "your", "we", "our", "it", "its", "this", "that",
    "these", "those", "do", "does", "did", "not", "dont", "don't", "can", "could",
    "will", "would", "should", "may", "might", "to", "of", "in", "on", "at",
    "for", "with", "about", "from", "as", "by", "or", "and", "but", "if", "so",
    "what", "why", "how", "when", "where", "who", "which", "say", "saying",
    "understand", "confused", "mean", "please", "help", "explain", "simple",
    "english", "words", "again", "give", "show", "tell", "answer", "question",
    "follow", "followup", "focused", "line", "lines", "code", "snippet", "block",
    "learner", "sentences", "briefly", "example", "another", "different", "sure",
    "used", "use", "using", "need", "make", "work", "works", "there", "here",
    "more", "less", "just", "very", "really", "actually", "previous",
}


class HierarchicalRetriever:
    """Implements the 12-step AI Teaching Intelligence pipeline."""

    def __init__(
        self,
        repo: KnowledgeRepository | None = None,
        adaptive: AdaptiveLearningEngine | None = None,
    ) -> None:
        self.repo = repo or KnowledgeRepository()
        self.adaptive = adaptive or AdaptiveLearningEngine(self.repo)

    def detect_language(
        self,
        query: str,
        explicit_language: str = "auto",
        *,
        default_language: str | None = "dart",
    ) -> str | None:
        if explicit_language and explicit_language.lower() != "auto":
            normalized = LANGUAGE_ALIASES.get(explicit_language.lower().strip())
            if normalized:
                return normalized

        q = query.lower()
        for alias, lang_id in LANGUAGE_ALIASES.items():
            if alias in q.split() or f" {alias} " in f" {q} ":
                return lang_id
        return default_language

    def prepare_teaching_plan(
        self,
        *,
        user_id: str,
        query: str,
        language_id: str = "auto",
        concept_id: str | None = None,
        learner_level: str | None = None,
    ) -> dict[str, Any]:
        """Execute steps 1-4 & 12 of AI Teaching Intelligence using Knowledge DB + Adaptive Engine."""
        # 1. Identify language
        resolved_lang = self.detect_language(query, language_id)

        # 2. Identify subject, topic, and concept
        target_concept = (
            self.repo.get_concept(concept_id)
            if concept_id
            else self.repo.find_concept_by_query(query, language_id=resolved_lang)
        )
        if target_concept is None:
            all_lang_concepts = self.repo.list_concepts(language_id=resolved_lang)
            target_concept = all_lang_concepts[0] if all_lang_concepts else None

        if target_concept is None:
            raise ValueError(f"No concepts found for language '{resolved_lang}'")

        # 3. Identify user's learning level
        progress = self.adaptive.get_user_progress(user_id, language_id=resolved_lang)
        inferred_level = learner_level or (
            "advanced"
            if progress["progress_percent"] >= 65
            else "intermediate"
            if progress["progress_percent"] >= 25
            else "beginner"
        )

        # 4. Check prerequisite concepts
        prereq_check = self.adaptive.check_prerequisites(user_id, target_concept["concept_id"])
        taught_concept = target_concept
        redirected_to_prerequisite = False

        if not prereq_check["ready"] and prereq_check["missing_prerequisites"]:
            first_missing_id = prereq_check["missing_prerequisites"][0]["concept_id"]
            missing_concept = self.repo.get_concept(first_missing_id)
            if missing_concept is not None:
                taught_concept = missing_concept
                redirected_to_prerequisite = True

        # Record that AI explained this concept (does NOT mark as mastered!)
        self.adaptive.record_explanation_viewed(user_id, taught_concept["concept_id"])

        # 12. Recommend next topic
        recommendations = self.adaptive.recommend_next(user_id, resolved_lang, limit=3)

        example = taught_concept["code_examples"][0] if taught_concept["code_examples"] else None
        exercise = taught_concept["exercises"][0] if taught_concept["exercises"] else None

        return {
            "identified_language": resolved_lang,
            "identified_subject": taught_concept["subject_title"],
            "identified_topic": taught_concept["topic_title"],
            "identified_subtopic": taught_concept["subtopic_title"],
            "learner_level": inferred_level,
            "requested_concept_id": target_concept["concept_id"],
            "taught_concept_id": taught_concept["concept_id"],
            "taught_concept_title": taught_concept["title"],
            "redirected_to_prerequisite": redirected_to_prerequisite,
            "missing_prerequisites": prereq_check["missing_prerequisites"],
            "explanation": taught_concept["explanation"],
            "code_example": example["code"] if example else "",
            "line_by_line": example["line_by_line"] if example else [],
            "expected_output": example["expected_output"] if example else "",
            "real_world_application": taught_concept["real_world_application"],
            "practice_exercise": {
                "exercise_id": exercise["exercise_id"],
                "prompt": exercise["prompt"],
                "starter_code": exercise["starter_code"],
                "hints": exercise["hints"],
            }
            if exercise
            else None,
            "weak_concepts": recommendations["weak_concepts"],
            "next_recommendations": recommendations["recommendations"],
        }

    def retrieve_context(
        self,
        *,
        query: str,
        language_id: str = "auto",
        top_k: int = 2,
        min_score: float = 0.25,
    ) -> dict[str, Any]:
        """Retrieve grounded concepts only when the query contains meaningful matching terms."""
        import math
        import re

        resolved_lang = self.detect_language(
            query,
            language_id,
            default_language=None,
        )
        raw_tokens = re.findall(r"[a-z0-9_+#.]+", query.lower())
        q_tokens = [
            t for t in raw_tokens
            if len(t) > 1 and t not in STOPWORDS
        ]
        # Remove language name itself if it's the only token? Keep it for "What is JavaScript?"
        if not q_tokens:
            return {
                "language": resolved_lang or "auto",
                "context_text": "",
                "sources": [],
                "retrieval_score": 0.0,
            }

        concepts = (
            self.repo.list_concepts(language_id=resolved_lang)
            if resolved_lang
            else self.repo.list_concepts()
        )
        if not concepts:
            return {
                "language": resolved_lang or "auto",
                "context_text": "",
                "sources": [],
                "retrieval_score": 0.0,
            }

        # Compute IDF across candidate concepts
        n_docs = len(concepts)
        df: dict[str, int] = {}
        doc_texts: list[str] = []
        for c in concepts:
            text = (
                f"{c['title']} {c['title']} {c['topic_title']} {c['subtopic_title']} "
                f"{c['explanation']} {c['real_world_application']}"
            ).lower()
            doc_texts.append(text)
            for tok in set(q_tokens):
                if re.search(rf"(?<![a-z0-9_]){re.escape(tok)}(?![a-z0-9_])", text):
                    df[tok] = df.get(tok, 0) + 1

        scored: list[tuple[float, int, dict[str, Any]]] = []
        for c, text in zip(concepts, doc_texts):
            score = 0.0
            title_hits = 0
            topic_hits = 0
            body_hits = 0
            title_lower = c["title"].lower()
            topic_lower = c["topic_title"].lower()
            for tok in q_tokens:
                pattern = rf"(?<![a-z0-9_]){re.escape(tok)}(?![a-z0-9_])"
                tf = len(re.findall(pattern, text))
                if tf > 0:
                    idf = math.log(1.0 + (n_docs - df.get(tok, 0) + 0.5) / (df.get(tok, 0) + 0.5))
                    if re.search(pattern, title_lower):
                        title_hits += 1
                        weight = 3.0
                    elif re.search(pattern, topic_lower):
                        topic_hits += 1
                        weight = 2.0
                    else:
                        body_hits += 1
                        weight = 1.0
                    score += weight * idf * (1.0 + math.log(1.0 + tf))
            # Require at least one title/topic match or 2+ distinct body keyword matches
            if score > 0 and (title_hits >= 1 or topic_hits >= 1 or body_hits >= 2):
                scored.append((score, title_hits + topic_hits, c))

        scored.sort(key=lambda item: (item[0], item[1]), reverse=True)
        top_items = scored[:top_k]

        if not top_items:
            return {
                "language": resolved_lang or "auto",
                "context_text": "",
                "sources": [],
                "retrieval_score": 0.0,
            }

        max_possible = sum(3.0 * math.log(1.0 + n_docs) * 2.0 for _ in q_tokens) or 1.0
        top_score = min(1.0, round(top_items[0][0] / max_possible, 3))
        if top_score < min_score:
            return {
                "language": resolved_lang or "auto",
                "context_text": "",
                "sources": [],
                "retrieval_score": top_score,
            }

        sources: list[dict[str, Any]] = []
        context_blocks: list[str] = []
        for sc, _hits, c in top_items:
            prereq_titles = [
                (self.repo.get_concept(pid) or {}).get("title", pid)
                for pid in c.get("prerequisite_ids", [])
            ]
            ex = c["code_examples"][0] if c.get("code_examples") else None
            ex_code = ex["code"] if ex else ""
            ex_out = ex["expected_output"] if ex else ""

            sources.append(
                {
                    "concept_id": c["concept_id"],
                    "title": c["title"],
                    "language": c["language_id"],
                    "topic": c["topic_title"],
                    "prerequisites": prereq_titles,
                    "score": round(sc, 3),
                }
            )
            block = (
                f"[Verified Knowledge: {c['title']} ({c['language_id']} / {c['topic_title']})]\n"
                f"Prerequisites: {', '.join(prereq_titles) if prereq_titles else 'None'}\n"
                f"Explanation: {c['explanation']}\n"
                + (f"Verified Example:\n```{c['language_id']}\n{ex_code}\n```\nExpected Output: {ex_out}\n" if ex_code else "")
                + f"Real-World Use: {c['real_world_application']}"
            )
            context_blocks.append(block)

        return {
            "language": resolved_lang,
            "context_text": "\n\n---\n\n".join(context_blocks),
            "sources": sources,
            "retrieval_score": top_score,
        }

    def evaluate_learner_answer(
        self,
        *,
        user_id: str,
        concept_id: str,
        submitted_answer: str,
    ) -> dict[str, Any]:
        """Step 10-12: Evaluate user's answer, update mastery/weak concepts, recommend next."""
        concept = self.repo.get_concept(concept_id)
        if not concept:
            raise ValueError(f"Unknown concept_id: {concept_id}")

        exercise = concept["exercises"][0] if concept["exercises"] else None
        if not exercise:
            raise ValueError(f"No exercise found for concept '{concept_id}'")

        answer_norm = " ".join(submitted_answer.strip().lower().split())
        solution_norm = " ".join(exercise["solution"].strip().lower().split())

        if not answer_norm:
            is_correct = False
            score = 0.0
            feedback = "Please submit a code or conceptual answer before evaluating."
        elif answer_norm == solution_norm:
            is_correct = True
            score = 1.0
            feedback = "Exact match! You applied the concept accurately."
        else:
            # Token overlap heuristic for partial/equivalent solutions
            sol_tokens = {t for t in solution_norm.replace("(", " ").replace(")", " ").replace(";", " ").split() if len(t) > 1}
            ans_tokens = {t for t in answer_norm.replace("(", " ").replace(")", " ").replace(";", " ").split() if len(t) > 1}
            overlap = len(sol_tokens & ans_tokens) / max(1, len(sol_tokens))
            if overlap >= 0.6:
                is_correct = True
                score = round(min(0.95, 0.7 + overlap * 0.25), 2)
                feedback = "Good solution! Your answer covers the key syntax and logic."
            else:
                is_correct = False
                score = round(overlap * 0.6, 2)
                feedback = (
                    f"Not quite there yet. Hint: {exercise['hints'][0] if exercise['hints'] else 'Review the example.'}"
                )

        mastery = self.adaptive.record_practice_result(
            user_id=user_id,
            concept_id=concept_id,
            exercise_id=exercise["exercise_id"],
            submitted_answer=submitted_answer,
            is_correct=is_correct,
            score=score,
            feedback=feedback,
        )
        recommendations = self.adaptive.recommend_next(user_id, concept["language_id"], limit=3)

        return {
            "concept_id": concept_id,
            "is_correct": is_correct,
            "score": score,
            "feedback": feedback,
            "expected_output": exercise["expected_output"],
            "mastery": mastery,
            "weak_concepts": recommendations["weak_concepts"],
            "next_recommendations": recommendations["recommendations"],
        }

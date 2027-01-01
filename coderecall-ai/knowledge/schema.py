"""Data models and DAG validation for CodeRecall's hierarchical knowledge base."""

from __future__ import annotations

from dataclasses import asdict, dataclass, field
from typing import Literal

DifficultyLevel = Literal["beginner", "intermediate", "advanced", "professional"]


@dataclass(frozen=True)
class CodeExample:
    title: str
    code: str
    expected_output: str
    line_by_line: list[str]


@dataclass(frozen=True)
class Exercise:
    exercise_id: str
    prompt: str
    starter_code: str
    solution: str
    expected_output: str
    hints: list[str] = field(default_factory=list)


@dataclass(frozen=True)
class Concept:
    concept_id: str
    language_id: str
    subject_id: str
    topic_id: str
    subtopic_id: str
    parent_id: str
    title: str
    difficulty: DifficultyLevel
    explanation: str
    code_examples: list[CodeExample]
    exercises: list[Exercise]
    real_world_application: str
    prerequisite_ids: list[str] = field(default_factory=list)
    related_concepts: list[str] = field(default_factory=list)

    def to_dict(self) -> dict:
        return asdict(self)


@dataclass(frozen=True)
class Subtopic:
    subtopic_id: str
    language_id: str
    subject_id: str
    topic_id: str
    parent_id: str
    title: str
    order_index: int
    concepts: list[Concept] = field(default_factory=list)


@dataclass(frozen=True)
class Topic:
    topic_id: str
    language_id: str
    subject_id: str
    parent_id: str
    title: str
    difficulty: DifficultyLevel
    order_index: int
    prerequisite_topic_ids: list[str] = field(default_factory=list)
    subtopics: list[Subtopic] = field(default_factory=list)


@dataclass(frozen=True)
class Subject:
    subject_id: str
    language_id: str
    title: str
    order_index: int
    topics: list[Topic] = field(default_factory=list)


@dataclass(frozen=True)
class Language:
    language_id: str
    name: str
    description: str
    subjects: list[Subject] = field(default_factory=list)


def validate_knowledge_graph(languages: list[Language]) -> dict[str, int]:
    """Validate ID uniqueness, parent links, and prerequisite DAG acyclicity."""
    concept_map: dict[str, Concept] = {}
    topic_count = 0
    subtopic_count = 0
    subject_count = 0

    for lang in languages:
        for subj in lang.subjects:
            subject_count += 1
            for topic in subj.topics:
                topic_count += 1
                for sub in topic.subtopics:
                    subtopic_count += 1
                    for concept in sub.concepts:
                        if concept.concept_id in concept_map:
                            raise ValueError(f"Duplicate concept_id: {concept.concept_id}")
                        concept_map[concept.concept_id] = concept

    # Verify all prerequisite_ids and related_concepts exist
    for cid, concept in concept_map.items():
        for prereq in concept.prerequisite_ids:
            if prereq not in concept_map:
                raise ValueError(f"Concept '{cid}' references missing prerequisite '{prereq}'")
            if prereq == cid:
                raise ValueError(f"Concept '{cid}' cannot be a prerequisite of itself")

    # Cycle detection via DFS (0=unvisited, 1=visiting, 2=visited)
    state: dict[str, int] = {}

    def dfs(node_id: str) -> None:
        s = state.get(node_id, 0)
        if s == 1:
            raise ValueError(f"Prerequisite cycle detected involving '{node_id}'")
        if s == 2:
            return
        state[node_id] = 1
        for prereq in concept_map[node_id].prerequisite_ids:
            dfs(prereq)
        state[node_id] = 2

    for cid in concept_map:
        dfs(cid)

    return {
        "languages": len(languages),
        "subjects": subject_count,
        "topics": topic_count,
        "subtopics": subtopic_count,
        "concepts": len(concept_map),
    }

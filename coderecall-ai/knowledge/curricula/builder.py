"""Concise factory helpers for building hierarchical language curricula."""

from __future__ import annotations

from ..schema import (
    CodeExample,
    Concept,
    DifficultyLevel,
    Exercise,
    Language,
    Subject,
    Subtopic,
    Topic,
)


def make_concept(
    *,
    language_id: str,
    subject_id: str,
    topic_id: str,
    subtopic_id: str,
    slug: str,
    title: str,
    difficulty: DifficultyLevel,
    explanation: str,
    code: str,
    expected_output: str,
    line_by_line: list[str],
    exercise_prompt: str,
    starter_code: str,
    solution: str,
    exercise_output: str,
    real_world_application: str,
    prerequisite_ids: list[str] | None = None,
    related_concepts: list[str] | None = None,
    hints: list[str] | None = None,
) -> Concept:
    concept_id = f"{language_id}.{topic_id}.{slug}"
    return Concept(
        concept_id=concept_id,
        language_id=language_id,
        subject_id=subject_id,
        topic_id=f"{language_id}.{topic_id}",
        subtopic_id=f"{language_id}.{topic_id}.{subtopic_id}",
        parent_id=f"{language_id}.{topic_id}.{subtopic_id}",
        title=title,
        difficulty=difficulty,
        explanation=explanation.strip(),
        code_examples=[
            CodeExample(
                title=f"{title} Example",
                code=code.strip(),
                expected_output=expected_output.strip(),
                line_by_line=line_by_line,
            )
        ],
        exercises=[
            Exercise(
                exercise_id=f"{concept_id}.ex1",
                prompt=exercise_prompt.strip(),
                starter_code=starter_code.strip(),
                solution=solution.strip(),
                expected_output=exercise_output.strip(),
                hints=hints or ["Review the syntax in the example above and check your prerequisites."],
            )
        ],
        real_world_application=real_world_application.strip(),
        prerequisite_ids=prerequisite_ids or [],
        related_concepts=related_concepts or [],
    )


def build_language_from_specs(
    *,
    language_id: str,
    name: str,
    description: str,
    subject_specs: list[dict],
) -> Language:
    """Build a full Language -> Subject -> Topic -> Subtopic -> Concept tree from compact specs."""
    subjects: list[Subject] = []
    for s_idx, s_spec in enumerate(subject_specs, start=1):
        subj_id = f"{language_id}.{s_spec['id']}"
        topics: list[Topic] = []
        for t_idx, t_spec in enumerate(s_spec["topics"], start=1):
            raw_topic_id = t_spec["id"]
            full_topic_id = f"{language_id}.{raw_topic_id}"
            subtopics: list[Subtopic] = []
            for st_idx, st_spec in enumerate(t_spec["subtopics"], start=1):
                raw_sub_id = st_spec["id"]
                full_sub_id = f"{full_topic_id}.{raw_sub_id}"
                concepts = [
                    make_concept(
                        language_id=language_id,
                        subject_id=subj_id,
                        topic_id=raw_topic_id,
                        subtopic_id=raw_sub_id,
                        **c_spec,
                    )
                    for c_spec in st_spec["concepts"]
                ]
                subtopics.append(
                    Subtopic(
                        subtopic_id=full_sub_id,
                        language_id=language_id,
                        subject_id=subj_id,
                        topic_id=full_topic_id,
                        parent_id=full_topic_id,
                        title=st_spec["title"],
                        order_index=st_idx,
                        concepts=concepts,
                    )
                )
            topics.append(
                Topic(
                    topic_id=full_topic_id,
                    language_id=language_id,
                    subject_id=subj_id,
                    parent_id=subj_id,
                    title=t_spec["title"],
                    difficulty=t_spec["difficulty"],
                    order_index=t_idx,
                    prerequisite_topic_ids=[
                        f"{language_id}.{p}" if "." not in p else p
                        for p in t_spec.get("prerequisites", [])
                    ],
                    subtopics=subtopics,
                )
            )
        subjects.append(
            Subject(
                subject_id=subj_id,
                language_id=language_id,
                title=s_spec["title"],
                order_index=s_idx,
                topics=topics,
            )
        )
    return Language(
        language_id=language_id,
        name=name,
        description=description,
        subjects=subjects,
    )

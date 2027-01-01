"""Generate validated 10-category hierarchical JSONL datasets from the Knowledge DB."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from knowledge.database import KnowledgeRepository, build_knowledge_database

SYSTEM_PROMPT = (
    "You are CodeRecall AI, a specialized hierarchical programming tutor for Java, JavaScript, "
    "HTML, CSS, React, Node.js, MongoDB, Dart, and Flutter. "
    "Never invent syntax, libraries, or APIs. Respect prerequisites and the user's selected language. "
    "For explanations, follow the 11-part structure: Topic name, Simple definition, Why it is used, "
    "How it works, Syntax, Code example, Line-by-line explanation, Expected output, Real-world application, "
    "Common mistakes, and Practice question. "
    "For debugging, follow the 6-part structure: Identify the problem, Explain why it happens, "
    "Identify the incorrect code, Provide corrected code, Explain the correction, and Show expected output."
)

OUTPUT_PATH = BASE_DIR / "dataset" / "raw" / "hierarchical_curriculum.jsonl"
CATEGORIES_DIR = BASE_DIR / "dataset" / "categories"

COMMON_MISTAKES_BY_LANG = {
    "java": "Forgetting semicolons, mismatched class/file names, using `==` instead of `.equals()` for Strings, or accessing null references without checks.",
    "javascript": "Using `==` instead of `===`, forgetting `await` on Promises, mutating state directly, or misbinding `this`.",
    "html": "Unclosed tags, skipping heading levels, omitting `alt` attributes on images, or using `<div>` instead of semantic landmarks.",
    "css": "Forgetting `box-sizing: border-box`, conflicting specificity rules, or omitting flex/grid container declarations.",
    "react": "Mutating state directly instead of using the setter, missing `key` props in lists, or omitting `useEffect` dependency arrays.",
    "nodejs": "Forgetting `app.use(express.json())` before POST routes, not handling async errors, or blocking the event loop with sync I/O.",
    "mongodb": "Embedding unbounded arrays, querying unindexed fields on large collections, or forgetting `await` on Mongoose queries.",
    "dart": "Ignoring null-safety (`?` / `!` / `??`), forgetting `await` on `Future`s, or omitting `const` on immutable constructors.",
    "flutter": "Mutating state outside `setState()`, forgetting to dispose controllers in `dispose()`, or causing unbounded height errors inside `Column`.",
}


def _extract_syntax_hint(code: str, language: str) -> str:
    lines = [ln.strip() for ln in code.splitlines() if ln.strip() and not ln.strip().startswith(("//", "/*", "*", "#"))]
    preview = "\n".join(lines[:3]) if lines else code.strip()
    return f"```{language}\n{preview}\n```"


def _make_buggy_variant(code: str, language: str) -> tuple[str, str, str] | None:
    """Create a deterministic, realistic bug from verified code for debugging/error-correction."""
    if language == "java" and "System.out.println" in code:
        buggy = code.replace("System.out.println", "System.out.printn", 1)
        return (
            buggy,
            "Misspelled method `System.out.printn` instead of `System.out.println`.",
            "Compilation error: `cannot find symbol: method printn(...)` because `PrintStream` only defines `print` and `println`.",
        )
    if language in {"javascript", "nodejs", "react"} and "await " in code:
        buggy = code.replace("await ", "", 1)
        return (
            buggy,
            "Missing `await` keyword before an asynchronous call.",
            "Without `await`, the expression evaluates to a pending `Promise` instead of the resolved value, causing downstream property access or logic to fail.",
        )
    if language == "dart" and "final " in code:
        buggy = re.sub(r"\bfinal\s+", "const ", code, count=1)
        if buggy != code:
            return (
                buggy,
                "Using `const` for a runtime-computed value instead of `final`.",
                "`const` requires compile-time constants in Dart; runtime values must use `final`.",
            )
    if language == "flutter" and "setState(" in code:
        buggy = code.replace("setState(", "// Missing setState wrapper\n(", 1)
        return (
            buggy,
            "State variable updated without calling `setState()`.",
            "Flutter only schedules a widget rebuild when state mutations occur inside `setState(() { ... })`.",
        )
    if language == "css" and ";" in code:
        buggy = code.replace(";", "", 1)
        return (
            buggy,
            "Missing semicolon `;` at the end of a CSS declaration.",
            "In CSS, omitting `;` merges the declaration with the next property and causes the browser to ignore both rules.",
        )
    if language == "html" and "</" in code:
        match = re.search(r"</([a-zA-Z0-9]+)>", code)
        if match:
            tag = match.group(1)
            buggy = code.replace(f"</{tag}>", "", 1)
            return (
                buggy,
                f"Unclosed `<{tag}>` element (missing `</{tag}>`).",
                "Unclosed HTML tags break DOM nesting and cause layout or accessibility bugs.",
            )
    if language == "mongodb" and "db." in code:
        buggy = code.replace("db.", "database.", 1)
        return (
            buggy,
            "Using `database.` instead of `db.` in MongoDB shell syntax.",
            "In `mongosh`, the active database handle is bound to `db`, not `database`.",
        )
    if ";" in code:
        buggy = code.replace(";", "", 1)
        return (
            buggy,
            "Missing statement-terminating semicolon `;`.",
            "Removing `;` causes a syntax error when parsing consecutive statements.",
        )
    return None


def _base_record(
    *,
    category: str,
    concept: dict,
    instruction: str,
    input_code: str,
    expected_output: str,
    correct_explanation: str,
    code_example: str,
    practice_question: str,
    correct_solution: str,
    user_prompt: str,
    assistant_response: str,
) -> dict:
    return {
        "category": category,
        "language": concept["language_id"],
        "subject": concept["subject_title"],
        "topic": concept["topic_title"],
        "subtopic": concept["subtopic_title"],
        "prerequisites": concept["prerequisite_ids"],
        "difficulty": concept["difficulty"],
        "instruction": instruction,
        "input_code": input_code,
        "expected_output": expected_output,
        "correct_explanation": correct_explanation,
        "code_example": code_example,
        "practice_question": practice_question,
        "correct_solution": correct_solution,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_prompt},
            {"role": "assistant", "content": assistant_response},
        ],
    }


def build_records_for_concept(concept: dict, repo: KnowledgeRepository) -> list[dict]:
    """Generate structured records across the 10 training categories for one concept."""
    lang = concept["language_id"]
    example = concept["code_examples"][0] if concept["code_examples"] else {}
    exercise = concept["exercises"][0] if concept["exercises"] else {}
    code = example.get("code", "").strip()
    expected_out = example.get("expected_output", "").strip()
    line_by_line = example.get("line_by_line", [])
    lbl_text = "\n".join(f"- {ln}" for ln in line_by_line) or "- Executes the core statement cleanly."
    ex_prompt = exercise.get("prompt", f"Write a minimal {lang} example demonstrating {concept['title']}.").strip()
    ex_starter = exercise.get("starter_code", "").strip()
    ex_solution = exercise.get("solution", code).strip()
    ex_output = exercise.get("expected_output", expected_out).strip()

    prereq_titles = [
        (repo.get_concept(pid) or {}).get("title", pid)
        for pid in concept["prerequisite_ids"]
    ]
    prereq_text = ", ".join(prereq_titles) if prereq_titles else "None (entry-level)"
    common_mistakes = COMMON_MISTAKES_BY_LANG.get(lang, "Check syntax, types, and edge cases carefully.")
    syntax_hint = _extract_syntax_hint(code, lang)

    # 1. Concept Explanations (11-part structure)
    eleven_part = (
        f"1. **Topic Name:** {concept['title']} ({lang.upper()} — {concept['topic_title']})\n"
        f"2. **Simple Definition:** {concept['explanation']}\n"
        f"3. **Why It Is Used:** {concept['real_world_application']}\n"
        f"4. **How It Works:** Prerequisites ({prereq_text}) establish the foundation; "
        f"this concept applies {concept['subtopic_title'].lower()} at the {concept['difficulty']} level.\n"
        f"5. **Syntax:**\n{syntax_hint}\n"
        f"6. **Code Example:**\n```{lang}\n{code}\n```\n"
        f"7. **Line-by-Line Explanation:**\n{lbl_text}\n"
        f"8. **Expected Output:**\n```\n{expected_out}\n```\n"
        f"9. **Real-World Application:** {concept['real_world_application']}\n"
        f"10. **Common Mistakes:** {common_mistakes}\n"
        f"11. **Practice Question:** {ex_prompt}"
    )

    records = [
        _base_record(
            category="concept_explanations",
            concept=concept,
            instruction=f"Explain '{concept['title']}' in {lang} using the 11-part structured format.",
            input_code=code,
            expected_output=expected_out,
            correct_explanation=concept["explanation"],
            code_example=code,
            practice_question=ex_prompt,
            correct_solution=ex_solution,
            user_prompt=f"Explain {concept['title']} in {lang} (Topic: {concept['topic_title']}).",
            assistant_response=eleven_part,
        ),
        # 2. Code Understanding
        _base_record(
            category="code_understanding",
            concept=concept,
            instruction=f"Trace the given {lang} code line by line and state its expected output.",
            input_code=code,
            expected_output=expected_out,
            correct_explanation="\n".join(line_by_line) if line_by_line else concept["explanation"],
            code_example=code,
            practice_question=ex_prompt,
            correct_solution=ex_solution,
            user_prompt=f"Explain what this {lang} code does line by line and what it outputs:\n```{lang}\n{code}\n```",
            assistant_response=(
                f"**Concept:** {concept['title']}\n\n"
                f"**Line-by-Line Explanation:**\n{lbl_text}\n\n"
                f"**Expected Output:**\n```\n{expected_out}\n```"
            ),
        ),
        # 3. Code Generation
        _base_record(
            category="code_generation",
            concept=concept,
            instruction=f"Generate clean, idiomatic {lang} code for '{concept['title']}'.",
            input_code=ex_starter,
            expected_output=ex_output,
            correct_explanation=concept["explanation"],
            code_example=ex_solution,
            practice_question=ex_prompt,
            correct_solution=ex_solution,
            user_prompt=f"Write a {lang} code example for {concept['title']}: {ex_prompt}",
            assistant_response=(
                f"Here is a verified {lang} implementation for **{concept['title']}**:\n\n"
                f"```{lang}\n{ex_solution}\n```\n\n"
                f"**Expected Output:**\n```\n{ex_output}\n```"
            ),
        ),
        # 6. Practical Exercises
        _base_record(
            category="practical_exercises",
            concept=concept,
            instruction=f"Solve the practical {lang} exercise for '{concept['title']}' with explanation.",
            input_code=ex_starter,
            expected_output=ex_output,
            correct_explanation=concept["explanation"],
            code_example=code,
            practice_question=ex_prompt,
            correct_solution=ex_solution,
            user_prompt=(
                f"Exercise ({lang} - {concept['title']}): {ex_prompt}\n"
                + (f"Starter code:\n```{lang}\n{ex_starter}\n```" if ex_starter else "")
            ),
            assistant_response=(
                f"**Solution:**\n```{lang}\n{ex_solution}\n```\n\n"
                f"**Why it works:** {concept['explanation']}\n\n"
                f"**Expected Output:**\n```\n{ex_output}\n```"
            ),
        ),
        # 8. Real-World Examples
        _base_record(
            category="real_world_examples",
            concept=concept,
            instruction=f"Show a real-world {lang} application of '{concept['title']}'.",
            input_code=code,
            expected_output=expected_out,
            correct_explanation=concept["real_world_application"],
            code_example=code,
            practice_question=ex_prompt,
            correct_solution=ex_solution,
            user_prompt=f"How is {concept['title']} used in real-world {lang} applications?",
            assistant_response=(
                f"**Real-World Application ({concept['title']}):**\n{concept['real_world_application']}\n\n"
                f"**Example Implementation:**\n```{lang}\n{code}\n```\n\n"
                f"**Expected Output:**\n```\n{expected_out}\n```"
            ),
        ),
    ]

    # 4. Debugging & 5. Error Correction
    bug_variant = _make_buggy_variant(code, lang)
    if bug_variant is not None:
        buggy_code, problem_desc, why_desc = bug_variant
        debug_response = (
            f"1. **Identify the Problem:** {problem_desc}\n"
            f"2. **Why It Happens:** {why_desc}\n"
            f"3. **Incorrect Code:**\n```{lang}\n{buggy_code}\n```\n"
            f"4. **Corrected Code:**\n```{lang}\n{code}\n```\n"
            f"5. **Explanation of Correction:** {concept['explanation']}\n"
            f"6. **Expected Output:**\n```\n{expected_out}\n```"
        )
        records.append(
            _base_record(
                category="debugging",
                concept=concept,
                instruction=f"Debug the broken {lang} code using the 6-part debugging format.",
                input_code=buggy_code,
                expected_output=expected_out,
                correct_explanation=why_desc,
                code_example=code,
                practice_question=ex_prompt,
                correct_solution=code,
                user_prompt=f"Debug this {lang} code for {concept['title']}:\n```{lang}\n{buggy_code}\n```",
                assistant_response=debug_response,
            )
        )
        records.append(
            _base_record(
                category="error_correction",
                concept=concept,
                instruction=f"Fix the syntax/runtime error in this {lang} snippet.",
                input_code=buggy_code,
                expected_output=expected_out,
                correct_explanation=why_desc,
                code_example=code,
                practice_question=ex_prompt,
                correct_solution=code,
                user_prompt=f"Fix the error in this {lang} snippet:\n```{lang}\n{buggy_code}\n```",
                assistant_response=f"**Fix:** {problem_desc}\n\n```{lang}\n{code}\n```\n\n**Expected Output:**\n```\n{expected_out}\n```",
            )
        )

    # 7. Programming Interviews & 9. Advanced Programming
    if concept["difficulty"] in {"intermediate", "advanced", "professional"}:
        records.append(
            _base_record(
                category="programming_interviews",
                concept=concept,
                instruction=f"Answer a technical interview question on {lang} '{concept['title']}'.",
                input_code=code,
                expected_output=expected_out,
                correct_explanation=concept["explanation"],
                code_example=code,
                practice_question=ex_prompt,
                correct_solution=ex_solution,
                user_prompt=f"Interview Question ({lang}): Explain {concept['title']}, when to use it, and common pitfalls.",
                assistant_response=(
                    f"**Core Concept:** {concept['explanation']}\n\n"
                    f"**When & Why to Use It:** {concept['real_world_application']}\n\n"
                    f"**Code Example:**\n```{lang}\n{code}\n```\n\n"
                    f"**Common Pitfall to Mention:** {common_mistakes}"
                ),
            )
        )
    if concept["difficulty"] in {"advanced", "professional"}:
        records.append(
            _base_record(
                category="advanced_programming",
                concept=concept,
                instruction=f"Provide an advanced {lang} architectural breakdown for '{concept['title']}'.",
                input_code=code,
                expected_output=expected_out,
                correct_explanation=concept["explanation"],
                code_example=code,
                practice_question=ex_prompt,
                correct_solution=ex_solution,
                user_prompt=f"Deep dive into {concept['title']} in {lang} (prerequisites: {prereq_text}).",
                assistant_response=eleven_part,
            )
        )

    # 10. Step-by-Step Tutorials (prerequisite-aware routing)
    if concept["prerequisite_ids"]:
        first_prereq = repo.get_concept(concept["prerequisite_ids"][0])
        if first_prereq:
            prereq_ex = first_prereq["code_examples"][0] if first_prereq["code_examples"] else {}
            prereq_code = prereq_ex.get("code", "").strip()
            prereq_out = prereq_ex.get("expected_output", "").strip()
            records.append(
                _base_record(
                    category="step_by_step_tutorials",
                    concept=concept,
                    instruction="Check prerequisites and teach the missing prerequisite step-by-step before the target concept.",
                    input_code=prereq_code,
                    expected_output=prereq_out,
                    correct_explanation=first_prereq["explanation"],
                    code_example=prereq_code,
                    practice_question=ex_prompt,
                    correct_solution=ex_solution,
                    user_prompt=(
                        f"I haven't learned {first_prereq['title']} yet, but I want to learn "
                        f"{concept['title']} in {lang}. Guide me step by step."
                    ),
                    assistant_response=(
                        f"**Step 1 — Prerequisite Check:** Before learning **{concept['title']}**, "
                        f"you need **{first_prereq['title']}**.\n\n"
                        f"**Step 2 — Learn {first_prereq['title']}:** {first_prereq['explanation']}\n"
                        f"```{lang}\n{prereq_code}\n```\nExpected Output:\n```\n{prereq_out}\n```\n\n"
                        f"**Step 3 — Next, {concept['title']}:** {concept['explanation']}\n"
                        f"**Practice:** {ex_prompt}"
                    ),
                )
            )

    return records


def generate_dataset(output_path: Path = OUTPUT_PATH) -> dict[str, int]:
    """Build SQLite knowledge DB and export combined + per-category JSONL datasets."""
    build_knowledge_database()
    repo = KnowledgeRepository()

    all_records: list[dict] = []
    by_category: dict[str, list[dict]] = {}

    for lang in repo.list_languages():
        concepts = repo.list_concepts(language_id=lang["language_id"])
        for concept in concepts:
            recs = build_records_for_concept(concept, repo)
            all_records.extend(recs)
            for rec in recs:
                by_category.setdefault(rec["category"], []).append(rec)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8", newline="\n") as fh:
        for rec in all_records:
            fh.write(json.dumps(rec, ensure_ascii=False) + "\n")

    CATEGORIES_DIR.mkdir(parents=True, exist_ok=True)
    for cat, recs in sorted(by_category.items()):
        cat_path = CATEGORIES_DIR / f"{cat}.jsonl"
        with cat_path.open("w", encoding="utf-8", newline="\n") as fh:
            for rec in recs:
                fh.write(json.dumps(rec, ensure_ascii=False) + "\n")

    return {"total": len(all_records), **{k: len(v) for k, v in sorted(by_category.items())}}


if __name__ == "__main__":
    summary = generate_dataset()
    print("Generated 10-category hierarchical dataset:", json.dumps(summary, indent=2))

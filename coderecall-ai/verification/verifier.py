"""Isolated, resource-limited code verification for supported programming languages."""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from typing import Any

TIMEOUT_SECONDS = 5
MAX_OUTPUT_CHARS = 8192

NODE_BIN = shutil.which("node")
JAVAC_BIN = shutil.which("javac")
JAVA_BIN = shutil.which("java")
DART_BIN = shutil.which("dart")


def _check_balanced_delimiters(code: str) -> tuple[bool, str]:
    pairs = {"(": ")", "[": "]", "{": "}"}
    stack: list[str] = []
    in_single = False
    in_double = False
    escape = False
    for ch in code:
        if escape:
            escape = False
            continue
        if ch == "\\":
            escape = True
            continue
        if ch == "'" and not in_double:
            in_single = not in_single
            continue
        if ch == '"' and not in_single:
            in_double = not in_double
            continue
        if in_single or in_double:
            continue
        if ch in pairs:
            stack.append(pairs[ch])
        elif ch in pairs.values():
            if not stack or stack[-1] != ch:
                return False, f"Unexpected closing delimiter '{ch}'"
            stack.pop()
    if stack:
        return False, f"Unclosed delimiter(s), expected {stack[-1]}"
    return True, "ok"


def _run_sandboxed(cmd: list[str], cwd: Path) -> dict[str, Any]:
    """Execute a command in an isolated temp directory with stripped env and timeout."""
    safe_env = {"PATH": os.environ.get("PATH", ""), "SystemRoot": os.environ.get("SystemRoot", "")}
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(cwd),
            env=safe_env,
            capture_output=True,
            text=True,
            timeout=TIMEOUT_SECONDS,
        )
        return {
            "exit_code": proc.returncode,
            "stdout": proc.stdout[:MAX_OUTPUT_CHARS],
            "stderr": proc.stderr[:MAX_OUTPUT_CHARS],
            "timed_out": False,
        }
    except subprocess.TimeoutExpired:
        return {
            "exit_code": 124,
            "stdout": "",
            "stderr": f"Execution timed out after {TIMEOUT_SECONDS}s",
            "timed_out": True,
        }


def verify_code(
    *,
    language: str,
    code: str,
    expected_output: str | None = None,
    run_execution: bool = True,
) -> dict[str, Any]:
    """Verify syntax, compilation, runtime execution, and optional expected output."""
    lang = language.strip().lower()
    if not code or not code.strip():
        return {"valid_syntax": False, "compiled": False, "executed": False, "error": "Empty code"}

    if lang not in {"html", "css"}:
        ok, msg = _check_balanced_delimiters(code)
        if not ok:
            return {"valid_syntax": False, "compiled": False, "executed": False, "error": msg}

    with tempfile.TemporaryDirectory(prefix="coderecall_verify_") as tmp:
        tmp_path = Path(tmp)

        if lang in {"javascript", "nodejs"}:
            if not NODE_BIN:
                return {"valid_syntax": True, "compiled": True, "executed": False, "runtime_available": False}
            script = tmp_path / "snippet.mjs"
            script.write_text(code, encoding="utf-8")
            syntax = _run_sandboxed([NODE_BIN, "--check", str(script)], tmp_path)
            if syntax["exit_code"] != 0:
                return {
                    "valid_syntax": False,
                    "compiled": False,
                    "executed": False,
                    "stderr": syntax["stderr"],
                }
            if not run_execution:
                return {"valid_syntax": True, "compiled": True, "executed": False}
            res = _run_sandboxed([NODE_BIN, str(script)], tmp_path)
            out_match = (
                expected_output.strip() in res["stdout"].strip()
                if expected_output and expected_output.strip()
                else None
            )
            return {
                "valid_syntax": True,
                "compiled": True,
                "executed": res["exit_code"] == 0,
                "stdout": res["stdout"],
                "stderr": res["stderr"],
                "exit_code": res["exit_code"],
                "output_matches_expected": out_match,
            }

        if lang == "java":
            if not JAVAC_BIN or not JAVA_BIN:
                return {"valid_syntax": True, "compiled": False, "executed": False, "runtime_available": False}
            cls_match = re.search(r"public\s+class\s+([A-Za-z_][A-Za-z0-9_]*)", code)
            cls_name = cls_match.group(1) if cls_match else "Main"
            java_file = tmp_path / f"{cls_name}.java"
            java_file.write_text(code, encoding="utf-8")
            comp = _run_sandboxed([JAVAC_BIN, str(java_file)], tmp_path)
            if comp["exit_code"] != 0:
                return {
                    "valid_syntax": False,
                    "compiled": False,
                    "executed": False,
                    "stderr": comp["stderr"],
                }
            if not run_execution or "main(" not in code:
                return {"valid_syntax": True, "compiled": True, "executed": False}
            res = _run_sandboxed([JAVA_BIN, "-Xmx128m", "-cp", str(tmp_path), cls_name], tmp_path)
            out_match = (
                expected_output.strip() in res["stdout"].strip()
                if expected_output and expected_output.strip()
                else None
            )
            return {
                "valid_syntax": True,
                "compiled": True,
                "executed": res["exit_code"] == 0,
                "stdout": res["stdout"],
                "stderr": res["stderr"],
                "exit_code": res["exit_code"],
                "output_matches_expected": out_match,
            }

        if lang in {"dart", "flutter"}:
            if not DART_BIN:
                return {"valid_syntax": True, "compiled": False, "executed": False, "runtime_available": False}
            dart_file = tmp_path / "main.dart"
            dart_file.write_text(code, encoding="utf-8")
            analyze = _run_sandboxed([DART_BIN, "analyze", str(dart_file)], tmp_path)
            if analyze["exit_code"] != 0:
                return {
                    "valid_syntax": False,
                    "compiled": False,
                    "executed": False,
                    "stderr": analyze["stderr"] or analyze["stdout"],
                }
            if not run_execution or lang == "flutter" or "main(" not in code:
                return {"valid_syntax": True, "compiled": True, "executed": False}
            res = _run_sandboxed([DART_BIN, "run", str(dart_file)], tmp_path)
            return {
                "valid_syntax": True,
                "compiled": True,
                "executed": res["exit_code"] == 0,
                "stdout": res["stdout"],
                "stderr": res["stderr"],
                "exit_code": res["exit_code"],
            }

        return {"valid_syntax": True, "compiled": True, "executed": False, "note": f"Static validation for {lang}"}

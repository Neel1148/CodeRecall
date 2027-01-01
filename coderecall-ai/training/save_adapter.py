"""Save, version, and promote LoRA adapters only when evaluation improves."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from training.config import TrainingConfig
from training.version_manager import AdapterVersionManager


def save_and_version_adapter(
    *,
    version_tag: str,
    eval_report_path: Path | None = None,
    promote_only_if_better: bool = True,
) -> dict:
    """Register a versioned LoRA adapter snapshot and optionally gate promotion on eval score."""
    cfg = TrainingConfig()
    adapter_cfg = cfg.output_dir / "adapter_config.json"
    if not adapter_cfg.exists():
        raise FileNotFoundError(
            f"No trained adapter found at {cfg.output_dir}. Run training/train.py first."
        )

    eval_metrics: dict = {}
    if eval_report_path and eval_report_path.exists():
        eval_metrics = json.loads(eval_report_path.read_text(encoding="utf-8"))

    stats_path = BASE_DIR / "dataset" / "processed" / "stats.json"
    train_examples = 0
    if stats_path.exists():
        stats = json.loads(stats_path.read_text(encoding="utf-8"))
        train_examples = int(stats.get("splits", {}).get("train", 0))

    vm = AdapterVersionManager(cfg.output_dir)
    manifest = vm._load_manifest()
    prev_active = manifest.get("active_version")
    prev_score = None
    for v in manifest.get("versions", []):
        if v.get("version") == prev_active:
            prev_score = v.get("eval_metrics", {}).get("overall_score")

    new_score = eval_metrics.get("overall_score")
    if promote_only_if_better and prev_score is not None and new_score is not None:
        if float(new_score) < float(prev_score):
            return {
                "promoted": False,
                "reason": f"New score {new_score} < previous active score {prev_score}",
                "active_version": prev_active,
            }

    target_dir = vm.register_version(
        version_tag=version_tag,
        base_model=cfg.base_model_id,
        train_examples=train_examples,
        eval_metrics=eval_metrics,
    )
    return {
        "promoted": True,
        "version": version_tag,
        "path": str(target_dir),
        "eval_metrics": eval_metrics,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Save and version a trained CodeRecall LoRA adapter.")
    parser.add_argument("--version", default="v1.0.0", help="Semantic version tag, e.g. v1.1.0")
    parser.add_argument(
        "--eval-report",
        default=str(BASE_DIR / "output" / "coderecall-lora" / "evaluation_report.json"),
    )
    parser.add_argument("--force", action="store_true", help="Promote even if eval score is lower")
    args = parser.parse_args()

    result = save_and_version_adapter(
        version_tag=args.version,
        eval_report_path=Path(args.eval_report),
        promote_only_if_better=not args.force,
    )
    print(json.dumps(result, indent=2))

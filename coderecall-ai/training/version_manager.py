"""LoRA adapter version manager for CodeRecall AI."""

from __future__ import annotations

import json
import shutil
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


class AdapterVersionManager:
    """Manages versioned QLoRA adapter snapshots and active pointer."""

    def __init__(self, base_output_dir: Path) -> None:
        self.base_output_dir = base_output_dir
        self.versions_dir = base_output_dir / "versions"
        self.manifest_path = base_output_dir / "versions_manifest.json"

    def _load_manifest(self) -> dict[str, Any]:
        if not self.manifest_path.exists():
            return {"active_version": None, "versions": []}
        return json.loads(self.manifest_path.read_text(encoding="utf-8"))

    def register_version(
        self,
        *,
        version_tag: str,
        base_model: str,
        train_examples: int,
        eval_metrics: dict[str, Any] | None = None,
    ) -> Path:
        """Snapshot current adapter directory into versions/<version_tag> and update manifest."""
        self.versions_dir.mkdir(parents=True, exist_ok=True)
        target_dir = self.versions_dir / version_tag
        if target_dir.exists():
            shutil.rmtree(target_dir)
        target_dir.mkdir(parents=True, exist_ok=True)

        for item in self.base_output_dir.iterdir():
            if item.name in {"versions", "checkpoints", "versions_manifest.json"}:
                continue
            dest = target_dir / item.name
            if item.is_file():
                shutil.copy2(item, dest)

        manifest = self._load_manifest()
        entry = {
            "version": version_tag,
            "base_model": base_model,
            "train_examples": train_examples,
            "eval_metrics": eval_metrics or {},
            "created_at": datetime.now(timezone.utc).isoformat(),
            "path": str(target_dir),
        }
        manifest["versions"] = [v for v in manifest["versions"] if v["version"] != version_tag]
        manifest["versions"].append(entry)
        manifest["active_version"] = version_tag
        self.manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        return target_dir

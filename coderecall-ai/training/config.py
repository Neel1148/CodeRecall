"""Hardware-aware QLoRA training configuration for CodeRecall AI."""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


@dataclass(frozen=True)
class TrainingConfig:
    """QLoRA hyperparameters tuned for an NVIDIA RTX 3050 Laptop GPU (4 GB VRAM)."""

    base_model_id: str = os.getenv("BASE_MODEL_ID", "Qwen/Qwen3-1.7B")
    train_file: Path = BASE_DIR / "dataset" / "train.jsonl"
    validation_file: Path = BASE_DIR / "dataset" / "validation.jsonl"
    test_file: Path = BASE_DIR / "dataset" / "test.jsonl"
    output_dir: Path = BASE_DIR / os.getenv("ADAPTER_DIR", "output/coderecall-lora")

    # 4-bit QLoRA quantization settings
    use_4bit: bool = True
    bnb_4bit_quant_type: str = "nf4"
    bnb_4bit_use_double_quant: bool = True

    # LoRA adapter hyperparameters
    lora_r: int = 16
    lora_alpha: int = 16
    lora_dropout: float = 0.05
    target_modules: tuple[str, ...] = field(
        default=(
            "q_proj",
            "k_proj",
            "v_proj",
            "o_proj",
            "gate_proj",
            "up_proj",
            "down_proj",
        )
    )

    # Memory-safe training schedule for 4 GB VRAM
    learning_rate: float = float(os.getenv("LEARNING_RATE", "2e-4"))
    per_device_train_batch_size: int = int(os.getenv("BATCH_SIZE", "1"))
    per_device_eval_batch_size: int = 1
    gradient_accumulation_steps: int = int(os.getenv("GRAD_ACCUM_STEPS", "8"))
    max_seq_length: int = int(os.getenv("MAX_SEQ_LENGTH", "1024"))
    max_steps: int = int(os.getenv("MAX_STEPS", "180"))
    warmup_steps: int = 12
    logging_steps: int = 10
    eval_steps: int = 30
    save_steps: int = 60
    optim: str = "paged_adamw_8bit"
    seed: int = 42

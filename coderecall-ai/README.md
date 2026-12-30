# CodeRecall AI — Local Coding Mentor (Qwen3 + QLoRA)

CodeRecall AI replaces paid cloud LLM APIs (Gemini / OpenAI) with a locally hosted **Qwen3-1.7B** model fine-tuned using **4-bit QLoRA** for **Flutter/Dart** and **MERN** mentoring.

## Architecture

```text
Flutter App
   │  (HTTP JSON + JWT)
   ▼
Node.js / Express Backend (AI_PROVIDER=local)
   │  (HTTP POST to 127.0.0.1:8000)
   ▼
Python FastAPI Server (coderecall-ai/inference/main.py)
   │  (loads once at startup)
   ▼
Qwen3-1.7B (4-bit NF4) + LoRA Adapter (output/coderecall-lora/)
```

## Key Concepts
- **Qwen3**: Open-weight causal language model family by Alibaba Cloud. `Qwen/Qwen3-1.7B` was selected for your **NVIDIA GeForce RTX 3050 Laptop GPU (4 GB VRAM)** because 4-bit weights (~1.2 GB) fit comfortably within the ~2.85 GB free VRAM under Windows WDDM.
- **LoRA (Low-Rank Adaptation)**: Freezes the base model weights and trains small rank-decomposition adapter matrices (`output/coderecall-lora/`), keeping the adapter tiny and separate from the base model.
- **QLoRA (Quantized LoRA)**: Loads the frozen base model in 4-bit NF4 precision (`bitsandbytes`) while training LoRA adapters in FP16/BF16, cutting training VRAM dramatically so 1.7B fine-tuning fits on 4 GB VRAM.

## Project Structure

```text
coderecall-ai/
├── dataset/
│   ├── raw/coderecall_seed.jsonl
│   ├── processed/stats.json
│   ├── train.jsonl
│   ├── validation.jsonl
│   └── test.jsonl
├── training/
│   ├── config.py
│   ├── prepare_dataset.py
│   ├── train.py
│   └── evaluate.py
├── inference/
│   ├── main.py
│   ├── model_loader.py
│   ├── prompts.py
│   ├── schemas.py
│   └── requirements.txt
├── output/coderecall-lora/
├── .env.example
└── requirements.txt
```

## Guides
- [SETUP.md](SETUP.md) — Hardware verification & WSL2 Ubuntu 22.04 setup
- [TRAINING_GUIDE.md](TRAINING_GUIDE.md) — Dataset preparation, QLoRA training & evaluation
- [INFERENCE_GUIDE.md](INFERENCE_GUIDE.md) — Running the FastAPI server & endpoints
- [INTEGRATION_GUIDE.md](INTEGRATION_GUIDE.md) — Connecting Node.js & Flutter (emulator/device/Pinggy)
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Common CUDA, OOM, WSL2, and networking fixes

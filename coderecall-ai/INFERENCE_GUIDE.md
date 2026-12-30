# Inference Guide — Python FastAPI Server

## 1. Start the Server
Inside WSL2 Ubuntu 22.04:
```bash
cd /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai
source .venv/bin/activate
cd inference
uvicorn main:app --host 0.0.0.0 --port 8000
```
The model and LoRA adapter load **once** on startup (via FastAPI `lifespan`) and use an `asyncio.Semaphore(1)` so concurrent requests do not OOM the 4 GB GPU.

## 2. Endpoints
- `GET /health` — Returns model status, `adapter_loaded`, device, and VRAM usage.
- `POST /generate` — General coding mentor response.
- `POST /hint` — Hint-first guidance (only returns full solution when `confirm_solution: true`).
- `POST /explain` — Explains concepts or code (supports strict JSON output for `/ai/explain`).
- `POST /debug` — Bug analysis and next debugging steps.
- `POST /challenge` — Generates recall challenges.

## 3. Example Health Check
```bash
curl http://127.0.0.1:8000/health
```
Expected response:
```json
{
  "status": "ok",
  "model": "Qwen3",
  "base_model": "Qwen/Qwen3-1.7B",
  "adapter_loaded": true,
  "device": "cuda:NVIDIA GeForce RTX 3050 Laptop GPU",
  "vram_allocated_mb": 1450.2
}
```

> **Security**: Keep port `8000` bound locally and never expose FastAPI directly to the public internet. All mobile traffic should go through the authenticated Node.js backend.

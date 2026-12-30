# Troubleshooting Guide

## 1. `CUDA Out of Memory` during Training
- Close GPU-heavy apps (browsers with many tabs, games, Android Studio emulator) to free WDDM VRAM.
- Lower `MAX_SEQ_LENGTH=384` in `.env` or `training/config.py`.
- As a last resort on 4 GB VRAM, set `BASE_MODEL_ID=Qwen/Qwen3-0.6B`.

## 2. `nvidia-smi` fails or `torch.cuda.is_available()` is `False` in WSL2
- Update your Windows NVIDIA Game Ready / Studio driver (do **not** install a separate Linux NVIDIA driver inside WSL2).
- Verify you installed the CUDA wheel of PyTorch (`--index-url https://download.pytorch.org/whl/cu124`), not the CPU-only wheel.

## 3. `Local AI server is unavailable at http://127.0.0.1:8000`
- Ensure `uvicorn main:app --host 0.0.0.0 --port 8000` is running inside `coderecall-ai/inference/`.
- Test `curl http://127.0.0.1:8000/health` from Windows PowerShell.

## 4. Flutter Emulator Cannot Reach Node.js Backend
- Use `http://10.0.2.2:4000` on Android emulator (not `localhost` or `127.0.0.1`).
- On a physical phone, verify Windows Firewall allows inbound TCP on port `4000` on your Private Wi-Fi profile.

## 5. Inference Timeout on First Request
- The first prompt after server startup can take longer while CUDA kernels warm up. `backend/src/services/localAiService.js` uses a 120s timeout (`AbortSignal.timeout(120000)`), and Flutter's `ApiClient` uses a 90s timeout.

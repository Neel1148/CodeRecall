# Setup Guide — Hardware Verification & WSL2 Environment

## 1. Verify Hardware on Windows
```powershell
nvidia-smi
```
Observed hardware for this project:
- **GPU**: NVIDIA GeForce RTX 3050 Laptop GPU (4096 MiB VRAM, ~2848 MiB free on WDDM)
- **RAM**: 16 GB
- **Storage**: 130+ GB free on `C:`

Because 4 GB VRAM cannot train `Qwen3-4B`, `Qwen/Qwen3-1.7B` with **4-bit QLoRA** is used (with `Qwen/Qwen3-0.6B` as an ultra-low-VRAM fallback).

## 2. Install WSL2 Ubuntu 22.04 (Windows)
Run in PowerShell:
```powershell
wsl --install -d Ubuntu-22.04
```
If prompted, reboot Windows and create your Linux username/password when Ubuntu opens.

## 3. Verify GPU Inside Ubuntu 22.04
```bash
nvidia-smi
```
You should see your `NVIDIA GeForce RTX 3050 Laptop GPU` listed inside WSL2.

## 4. Install Python & Training Dependencies
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y python3 python3-venv python3-pip git

cd /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip

# Install PyTorch with CUDA 12.4
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124

# Install training & inference dependencies
pip install -r requirements.txt
pip install -r inference/requirements.txt
```

Verify PyTorch sees CUDA:
```bash
python -c "import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

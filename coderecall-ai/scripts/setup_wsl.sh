#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y python3-venv python3-pip git ca-certificates
update-ca-certificates

python3 -m venv /root/coderecall-venv
source /root/coderecall-venv/bin/activate
python -m pip install --upgrade pip

pip install torch==2.5.1 torchvision==0.20.1 torchaudio==2.5.1
pip install -r /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai/requirements.txt
pip install -r /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai/inference/requirements.txt

python -c "import torch, transformers, peft, trl, bitsandbytes; print('CUDA:', torch.cuda.is_available(), torch.cuda.get_device_name(0))"

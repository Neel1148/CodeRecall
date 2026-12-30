# Training Guide — Dataset, QLoRA Fine-Tuning & Evaluation

## 1. Prepare & Validate the Dataset
Add or edit conversation examples in `dataset/raw/*.jsonl` using the format:
```json
{
  "category": "flutter",
  "messages": [
    {"role": "system", "content": "You are CodeRecall AI..."},
    {"role": "user", "content": "..."},
    {"role": "assistant", "content": "..."}
  ]
}
```
Run the validator and splitter:
```bash
python training/prepare_dataset.py
```
This validates every JSONL line, deduplicates prompts, and generates:
- `dataset/train.jsonl`
- `dataset/validation.jsonl`
- `dataset/test.jsonl`
- `dataset/processed/stats.json`

## 2. Run QLoRA Fine-Tuning
Inside your activated WSL2 `.venv`:
```bash
cd /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai
source .venv/bin/activate
python training/train.py
```
Key memory-safe defaults in `training/config.py`:
- `BASE_MODEL_ID=Qwen/Qwen3-1.7B`
- 4-bit NF4 double quantization + `paged_adamw_8bit`
- `lora_r=16`, `lora_alpha=16`, `lora_dropout=0.05`
- `per_device_train_batch_size=1`, `gradient_accumulation_steps=4`
- `max_seq_length=512`, `max_steps=60`, `gradient_checkpointing=True`

## 3. Adapter Output
The trained LoRA adapter is saved separately from the base model in:
`output/coderecall-lora/`
along with `training_metrics.json`.

## 4. Evaluate Base vs Fine-Tuned Model
```bash
python training/evaluate.py
```
This tests both the base model and `output/coderecall-lora/` across all 10 categories (Dart, Flutter, JS, React, Node/Express, MongoDB, debugging, challenges, recall, hint-first behavior) and saves `output/coderecall-lora/evaluation_report.json`.

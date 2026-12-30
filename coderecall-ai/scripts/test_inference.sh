#!/usr/bin/env bash
set -euo pipefail

cd /mnt/c/Users/neelb/Desktop/CodeRecall/coderecall-ai/inference
/root/coderecall-venv/bin/uvicorn main:app --host 127.0.0.1 --port 8000 > /tmp/uvicorn_test.log 2>&1 &
PID=$!
trap "kill $PID 2>/dev/null || true" EXIT

for i in $(seq 1 60); do
  if curl -sf http://127.0.0.1:8000/health > /dev/null; then
    break
  fi
  sleep 1
done

echo "=== GET /health ==="
curl -sf http://127.0.0.1:8000/health
echo ""

echo "=== POST /hint ==="
curl -sf -X POST http://127.0.0.1:8000/hint -H "Content-Type: application/json" \
  -d '{"prompt":"My Flutter counter is not increasing.","language":"dart","level":"beginner","topic":"StatefulWidget"}'
echo ""

echo "=== POST /explain ==="
curl -sf -X POST http://127.0.0.1:8000/explain -H "Content-Type: application/json" \
  -d '{"prompt":"What does final mean in Dart?","language":"dart","level":"beginner"}'
echo ""

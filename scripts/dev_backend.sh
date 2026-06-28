#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -x ".venv/bin/python" ]; then
  echo "Missing .venv. Run scripts/setup_local.sh first."
  exit 1
fi

export PYTHONPATH=backend
.venv/bin/python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

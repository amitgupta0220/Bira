#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../frontend"

if [ ! -d "node_modules" ]; then
  echo "Missing frontend/node_modules. Run npm install in frontend/ first."
  exit 1
fi

npm run dev

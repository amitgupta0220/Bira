#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
env PYTHONPATH=backend python3 -m unittest discover backend/tests

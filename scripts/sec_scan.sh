#!/usr/bin/env bash
set -euo pipefail
python3 -m venv .venv
. .venv/bin/activate
pip install -U pip bandit safety -q
bandit -q -r modules || true
safety check --full-report || true

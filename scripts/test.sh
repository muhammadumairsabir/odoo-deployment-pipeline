#!/usr/bin/env bash
set -euo pipefail
python3 -m venv .venv
. .venv/bin/activate
pip install -U pip pytest pytest-cov -q
pytest -q --maxfail=1 --disable-warnings
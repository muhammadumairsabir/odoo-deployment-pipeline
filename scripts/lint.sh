#!/usr/bin/env bash
set -euo pipefail
python3 -m venv .venv
. .venv/bin/activate
pip install -U pip black isort pylint -q
black --check .
isort --check-only .
pylint modules/t29_custom_1 modules/t29_custom_2 modules/t29_custom_3
#!/usr/bin/env bash
set -euo pipefail
# Usage: smoke_test.sh <host>
HOST="${1:?usage: smoke_test.sh <host>}"
: "${DEPLOY_USER:=odoo-deploy}"

echo "==> Smoke testing ${HOST}"
# 1) Web responds
ssh "${DEPLOY_USER}@${HOST}" "curl -fsS http://localhost:8069/web | grep -q '<html'"

# 2) No obvious errors in recent logs
ssh "${DEPLOY_USER}@${HOST}" "docker logs odoo --tail=200 | grep -i 'ERROR\\|Traceback' && (echo 'Errors found' && exit 1) || echo 'No errors detected'"

echo '==> Smoke OK'
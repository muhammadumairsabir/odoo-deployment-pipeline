#!/usr/bin/env bash
set -euo pipefail
# Usage: integration_test.sh <host>
HOST="${1:?usage: integration_test.sh <host>}"
: "${DEPLOY_USER:=odoo-deploy}"
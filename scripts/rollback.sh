#!/usr/bin/env bash
set -euo pipefail
# Usage: rollback.sh <host> <image_tag>
HOST="${1:?usage: rollback.sh <host> <image_tag>}"
IMAGE_TAG="${2:?usage: rollback.sh <host> <image_tag>}"
DEPLOY_USER="${DEPLOY_USER:-odoo-deploy}"

echo "==> Rolling back ${HOST} to ${IMAGE_TAG}"

ssh "${DEPLOY_USER}@${HOST}" bash -s <<EOSSH
set -euo pipefail
docker pull "${IMAGE_TAG}"
docker stop odoo || true
docker rm odoo || true
docker run -d --name odoo --env-file /tmp/odoo.env \
  --network host \
  "${IMAGE_TAG}"
EOSSH

echo "==> Rollback complete on ${HOST}"

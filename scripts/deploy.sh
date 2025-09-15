#!/usr/bin/env bash
set -euo pipefail
# Usage: deploy.sh <host> <envfile>
HOST="${1:?usage: deploy.sh <host> <envfile>}"
ENVFILE="${2:?usage: deploy.sh <host> <envfile>}"

: "${DEPLOY_USER:=odoo-deploy}"
: "${IMAGE_TAG:?set IMAGE_TAG env var to the image you built and pushed}"

echo "==> Deploying ${IMAGE_TAG} to ${HOST} using ${ENVFILE}"

# ship envfile and run the container with it
scp "${ENVFILE}" "${DEPLOY_USER}@${HOST}:/tmp/odoo.env"

ssh "${DEPLOY_USER}@${HOST}" bash -s <<'EOSSH'
set -euo pipefail
IMAGE_TAG="${IMAGE_TAG}"
echo "Pulling image: \$IMAGE_TAG"
docker pull "\$IMAGE_TAG"
# stop & remove previous
docker stop odoo || true
docker rm odoo || true
# run new
docker run -d --name odoo --env-file /tmp/odoo.env \
  --network host \
  "\$IMAGE_TAG"
EOSSH

echo "==> Deployed to ${HOST}"
#!/usr/bin/env bash
set -euo pipefail
cp -n ./env/dev.env.example dev.env || true
docker compose up -d --build
echo "Waiting for Odoo to be ready..."
sleep 10
docker compose exec odoo odoo -d ${POSTGRES_DB:-odoo_dev} --stop-after-init -u t29_custom_1,t29_custom_2,t29_custom_3 || true
echo "Odoo available at http://localhost:8069"
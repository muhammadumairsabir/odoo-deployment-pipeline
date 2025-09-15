# Odoo Deployment Pipeline

This is mono repo contains three interdependent Odoo modules (`t29_custom_1`, `t29_custom_2`, `t29_custom_3`) and a production-grade pipeline. It follows a two-week release cycle and deploys Odoo as Docker containers while pointing to a single, external PostgreSQL DB across respective dev, staging, and production envs.

## Why this setup?

- **Fast local dev** with docker-compose and live-mounted modules.
- **Reproducible releases**: a single Docker image with modules baked in.
- **Environment-agnostic**: DB host/user/password are passed in via env files.
- **Safe rollouts**: staging gets integration + smoke tests; prod gets smoke on each node and immutable image tags for simple rollback.

## 🖥️ Environments

- **Dev:** integration for developers, pointed to external dev DB. Pipeline runs lint, unit tests, security scan, deploy, optional smoke.
- **Staging:** pre-prod with near-prod data. Pipeline runs lint, unit, **integration**, **smoke**, security, then a **manual UAT gate**.
- **Production:** multi-node Odoo workers behind a load balancer, connected to the shared DB cluster. Pipeline deploys image to all nodes and smoke-checks each one, then tags the release.

## 📦 Workflow

1. Developers create feature branches from `main`.
2. Merge into `development` → triggers dev pipeline.
3. Merge into `staging` → triggers staging deployment.
4. Merge into `main` → triggers production deployment (manual approval required).

## 🔐 Credentials & Secrets Management

We never commit real secrets to Git. Instead, Jenkins Credentials Manager is used:

- **docker-registry-creds** (Username + Password)  
  Used for authenticating to the private Docker registry to push/pull images.
- **pg_password_dev**, **pg_password_stg**, **pg_password_prod** (Secret Text)  
  PostgreSQL database passwords for each environment.
- **odoo_admin_dev**, **odoo_admin_stg**, **odoo_admin_prod** (Secret Text)  
  Odoo admin passwords for each environment.
- **ssh-to-servers** (SSH Username with private key)  
  Public key installed on all app servers (dev/staging/prod).

### ⚙️ How it works

- Jenkins injects the credentials into the pipeline with `withCredentials`.
- At deploy time, the pipeline generates an `env/*.env` file dynamically with these secrets, ships it to the target server, and starts the Odoo container with `--env-file`.
- After deployment, the temporary env file is deleted.

### For local development

- Developers can use `env/dev.env` with safe, non-sensitive defaults (e.g., `PGPASSWORD=odoo`).
- This file is in `.gitignore` and must never be committed.

### For staging & production

- Secrets only live in Jenkins and on the running containers.
- If a secret needs rotation (e.g., DB password), update it in Jenkins and re-run the pipeline.

## Local Development

```bash
# start Odoo + Postgres
docker compose up -d --build

# initialize DB once
docker compose exec odoo odoo -d odoo_dev --init=base --stop-after-init

# upgrade the modules
docker compose exec odoo odoo -d odoo_dev --stop-after-init \
  -u t29_custom_1,t29_custom_2,t29_custom_3

# open http://localhost:8069
```

Local image uses Dockerfile.local, mounts ./modules into /mnt/extra-addons, and reads config from odoo.conf. It connects to the local db service.

## 🔁 CI/CD Overview

1. Build & push an immutable image (Dockerfile.deploy) to the registry.
2. DEV (branch: development)
   - Lint, unit tests, security scans → deploy to dev → optional smoke.
3. STAGING (branch: staging or release/*)**
   - Lint, unit tests, security scans → deploy to staging → integration tests (XML-RPC flow) → smoke tests → UAT gate.
4. PRODUCTION (branch: main)
   - Deploy same image to all nodes (loop) → smoke test per node → tag release.

## 🚀 Deploy 

- The container is launched with --env-file to pass DB connection and admin password:
   - env/dev.env for dev
   - env/staging.env for staging
   - env/prod.env for prod
- The odoo.conf is minimal; Odoo gets DB creds via PG* env vars (psycopg2 defaults).
- Scaling Odoo: set ODOO_WORKERS in env file (e.g., 8 in prod).
- Multiple prod nodes: Jenkins iterates through PROD_HOSTS and deploys the same image to each node.

## 🧪 Tests

- Lint: `pylint`, `black`, `isort`.
- Unit: `pytest` (add or expand tests under modules/**/tests/).
- Security: `bandit` (code), `safety` (deps).
- Integration (staging).
- Smoke: HTTP check and log scan for errors.

## 🔐 Access & Security
- Deploy user: `odoo-deploy` via SSH key; no root logins.
- Jenkins credentials are scoped to release managers for production deploys.
- Secrets live in env files on the target hosts or a secrets manager; never bake them into images.

## 🔄 Rollback Procedure

The deployment use **immutable Docker images**. Each build is uniquely tagged and pushed to the container registry. This guarantees that rollback is simply a matter of re-deploying a **previously known-good image tag**.

## ⚠️ Limitations & Next Steps
- This uses a stop/start rollout. To make sure there is zero-downtime, we can add blue/green with a reverse proxy flip.
- Heavy DB migrations should be planned during a maintenance window.
- Monitoring/alerting are assumed (logs, uptime, error rates) but are not included here.
- Rollback does not undo database migrations.
  - If the new release upgraded DB schema, rolling back the container won’t downgrade the DB.
  - In that case, restore the DB from backup alongside rollback.
- Rollback only changes the application container, not the Postgres cluster.
# platform-shared-services

The shared services server for AI Platform Lab. It runs sign-in and monitoring for the whole platform with Docker
Compose, behind Caddy on port 443.

| Service | What it does |
|---|---|
| Caddy | HTTPS front door. Port 443 is the only port open to the internet |
| Keycloak and Postgres | Single sign-on for Grafana, JupyterHub, MLflow, ArgoCD and the GPU training API |
| Grafana | Dashboards, with sign-in through Keycloak |
| Prometheus | Metrics from this server and from the cluster |
| Loki | Logs from this server and from the cluster |

The stack is still being built. The open issues in this repo list what's left.

## How it connects

- `infra-terraform` builds the server, and the `shared-services` role in `infra-ansible` deploys this repo to it.
- The cluster's Grafana Alloy agent sends metrics and logs here over Tailscale.
- The Keycloak admin pages and the metrics and log endpoints only work over Tailscale.

## Working on it

You need pre-commit, sops and age. Install the git hooks once after cloning:

```bash
pre-commit install
```

Secrets live in files named `*.enc.env`, encrypted with SOPS for the age key in `.sops.yaml`. To create or edit one:

```bash
sops secrets.enc.env
```

Never commit a decrypted file. `.gitignore` blocks every other `*.env` file, and gitleaks checks each commit.

## Checks

CI runs pre-commit on every push and PR, and gitleaks over the whole git history. Actions are pinned by commit SHA,
and the workflow token can only read. Dependabot keeps the actions up to date.

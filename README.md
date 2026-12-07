# infra

Deploys AI Platform Lab's shared services with Ansible: to a Lima VM on your Mac for local development, and to a cloud
server later.

| Service | What it does |
|---|---|
| nginx | HTTPS front door |
| Keycloak and Postgres | Single sign-on for Grafana and the model API |
| MLflow | Tracks training runs and models |
| Prometheus and Grafana | Metrics and dashboards |

The stack is still being built. The open issues in this repo list what's left.

## How it connects

- `training` logs its runs and models to MLflow.
- `model-service` loads models from MLflow and accepts only Keycloak tokens.
- Prometheus collects metrics from nginx and the model service.

## Working on it

You need pre-commit. Install the git hooks once after cloning:

```bash
pre-commit install
```

While the stack runs locally, secrets live in a `.env` file that git ignores. Never commit it: `.gitignore` blocks every
`*.env` file, and gitleaks checks each commit. Encrypted secrets with SOPS come back before the first server deploy.

## Checks

CI runs pre-commit on every push and PR, and gitleaks over the whole git history. Actions are pinned by commit SHA,
and the workflow token can only read. Dependabot keeps the actions up to date.

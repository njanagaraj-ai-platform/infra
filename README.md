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

## Run it locally

You need Docker. Copy the settings and start the stack:

```bash
cp .env.example .env
docker compose up --detach --build
```

Open https://localhost in Chrome or Firefox. Your browser warns about the certificate, because Caddy signs it with its
own local authority. To stop the warning, export Caddy's root certificate and trust it on your Mac:

```bash
docker compose cp caddy:/data/caddy/pki/authorities/local/root.crt caddy-root.crt
```

```bash
sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain caddy-root.crt
```

Stop the stack with `docker compose down`. Add `--volumes` to also delete its data.

## How it connects

- `infra-terraform` builds the server, and the `shared-services` role in `infra-ansible` deploys this repo to it.
- The cluster's Grafana Alloy agent sends metrics and logs here over Tailscale.
- The Keycloak admin pages and the metrics and log endpoints only work over Tailscale.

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

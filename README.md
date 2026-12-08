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

## Run it locally

You need Lima, Ansible and mkcert. On a Mac, install them with Homebrew:

```bash
brew install lima ansible mkcert
```

Let your Mac trust mkcert's certificates. You only do this once:

```bash
mkcert -install
```

Start the VM, then set it up with the playbook:

```bash
limactl start --name platform lima/platform.yaml
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml
```

Open https://localhost:8443. You should see a test page and no certificate warning. Run the playbook again whenever
you change something. It only changes what differs.

To stop the VM, run `limactl stop platform`. To delete it, run `limactl delete platform`.

## Layout

| Path | What it holds |
|---|---|
| `lima/platform.yaml` | The local VM |
| `site.yml` | The playbook. It runs the roles in `roles/` |
| `roles/` | One role per service. Each role holds its tasks and the files it deploys, as the [Ansible docs](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_reuse_roles.html) lay out roles. The nginx role puts its files in `/opt/platform/nginx/` on the host |
| `inventory/` | The hosts to set up. Today that's only the Lima VM |

The playbook makes the site certificate on your Mac and copies only that certificate and its key to the VM. mkcert's
root key never leaves your Mac. The VM shares no folders with the Mac, and only port 8443 reaches the Mac, on
127.0.0.1.

## Working on it

You need pre-commit. Install the git hooks once after cloning:

```bash
pre-commit install
```

While the stack runs locally, secrets live in a `.env` file that git ignores. Never commit it: `.gitignore` blocks every
`*.env` file, and gitleaks checks each commit. Encrypted secrets with SOPS come back before the first server deploy.

## Checks

CI runs pre-commit on every push and PR. It runs yamllint and ansible-lint, plus two security scanners: zizmor
checks the workflows and Dependabot config, and KICS checks the Ansible and Compose files. CI also runs gitleaks over
the whole git history. Actions are pinned by commit SHA, and images by digest. The workflow token can only read. Dependabot
keeps the actions and images up to date.

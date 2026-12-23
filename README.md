# infra

Deploys AI Platform Lab's shared services with Ansible: to a Lima VM on your computer for local development, and to a
cloud server later.

| Service | What it does |
|---|---|
| nginx | Serves every site over HTTPS. The only way in |
| Keycloak and Postgres | Tokens for the model API, and sign-in for Grafana and MLflow. Postgres also holds MLflow's runs |
| MLflow and oauth2-proxy | MLflow tracks training runs and models. oauth2-proxy adds the sign-in through Keycloak |
| Prometheus | Collects metrics from nginx and the model service |
| Grafana | Dashboards of those metrics, with sign-in through Keycloak |

## How it connects

- `training` logs its runs and models to MLflow.
- `model-service` loads models from MLflow and accepts only Keycloak tokens.
- Prometheus collects metrics from nginx and the model service, and Grafana shows them.

## Run it locally

You need Lima, Ansible and mkcert. On a Mac, install them with Homebrew:

```bash
brew install lima ansible mkcert
```

Let your Mac trust mkcert's certificates. You only do this once:

```bash
mkcert -install
```

Make a vault password and keep it in your Keychain. You only do this once. Ansible Vault encrypts the playbook's
secrets with it, and `vault-pass-client.sh` reads it when Ansible needs it. This makes a random password, so you never
see it:

```bash
security add-generic-password -a "$USER" -s ai-platform-lab-vault -w "$(openssl rand -base64 32)"
```

Start the VM, then set it up with the playbook:

```bash
limactl start --name platform lima/platform.yaml
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml
```

Open https://localhost:8443. You should see a test page and no certificate warning. Run the playbook again whenever
you change something. It only changes what differs.

Keycloak's admin console is at https://auth.localhost:8443. Sign in as `admin`. This copies the password to your
clipboard without showing it:

```bash
ansible-vault view inventory/group_vars/local/vault.yml | awk -F'"' '/^vault_keycloak_admin_password:/ {printf "%s", $2}' | pbcopy
```

Keycloak's `platform` realm has two clients. Programs use `model-api-client`'s ID and secret to get a token, with
the client credentials grant, and send the token with each request to the model API. The token's audience is
`model-api`, which the model API checks. The
[model-service README](https://github.com/njanagaraj-ai-platform/model-service#call-it) shows how to get a token and
call the API. People sign in to Grafana through the `grafana` client.

MLflow is at https://mlflow.localhost:8443. It opens Keycloak's sign-in page first, and only members of Keycloak's
`admins` group, such as `alice`, get in. MLflow has no Keycloak support of its own, so
[oauth2-proxy](https://oauth2-proxy.github.io/oauth2-proxy/) in front of it does this. Training and the model service
reach MLflow inside Docker, without a sign-in.

The model API is at https://api.localhost:8443, once you start it from the
[model-service](https://github.com/njanagaraj-ai-platform/model-service) repo.

Grafana is at https://grafana.localhost:8443. Choose **Sign in with Keycloak**. Grafana's own login form, sign-up and
basic auth are off. Members of Keycloak's `admins` group are Grafana admins, and everyone else can only view. The
realm has one test user, `alice`, in `admins`. This copies her password to your clipboard:

```bash
ansible-vault view inventory/group_vars/local/vault.yml | awk -F'"' '/^vault_keycloak_test_user_password:/ {printf "%s", $2}' | pbcopy
```

The **Model API** dashboard shows the model service's requests, errors and response times.

To stop the VM, run `limactl stop platform`. To delete it, run `limactl delete platform`.

Lima copies `lima/platform.yaml` when it creates the VM, so a later change to the file doesn't reach a VM that already
exists. Stop the VM, make the same change with `limactl edit platform`, then start it again.

## On Linux

The commands in this README are for a Mac. On Linux, install the same tools with Homebrew, plus `qemu`, which
[Lima needs](https://lima-vm.io/docs/installation/) there. Install `secret-tool` and `wl-copy` with your package
manager. Then swap these commands:

| On a Mac | On Linux |
|---|---|
| `security add-generic-password -a "$USER" -s <name> -w "$(openssl rand -base64 32)"` | `openssl rand -base64 32 \| secret-tool store --label=<name> service <name> account "$USER"` |
| `security add-generic-password -U -a "$USER" -s <name> -w` | `secret-tool store --label=<name> service <name> account "$USER"` |
| `security find-generic-password -a "$USER" -s <name> -w` | `secret-tool lookup service <name> account "$USER"` |
| `pbcopy` | `wl-copy` |

`secret-tool` keeps secrets in your desktop's keyring, such as GNOME Keyring, KWallet or KeePassXC, so the keyring must
be on. To refuse incoming Tailscale connections, run `sudo tailscale up --shields-up`.

`mkcert -install` also needs `certutil`, as [mkcert's README](https://github.com/FiloSottile/mkcert#linux) says. It
can't reach a browser from Flathub. In that browser's certificate settings, import `rootCA.pem` as an authority that can
identify websites. `mkcert -CAROOT` prints the folder it is in. Never import or share `rootCA-key.pem`, next to it.

The VM takes 8 GiB of memory. On a computer with 16 GB, give it 5 GiB when you create it:

```bash
limactl start --name platform --memory 5 lima/platform.yaml
```

## Sign in with Microsoft Entra ID

This is optional. Without it, people sign in to Grafana as `alice`. With it, Keycloak's sign-in page also offers
**Microsoft Entra ID**, through Keycloak's
[identity brokering](https://www.keycloak.org/docs/latest/server_admin/index.html#_identity_broker_oidc). Members of one
Entra group get Keycloak's `admins` group, and so Grafana's Admin role and MLflow. Everyone else in the tenant can only
view Grafana.

Use a personal Entra tenant, never an employer's. A free Azure account comes with one. In the
[Entra admin center](https://entra.microsoft.com):

1. [Register an app](https://learn.microsoft.com/en-us/entra/identity-platform/quickstart-register-app) for a single
   tenant. Under **Authentication**, add this redirect address, of type **Web**:
   `https://auth.localhost:8443/realms/platform/broker/entra/endpoint`
2. Under **Token configuration**, add a
   [groups claim](https://learn.microsoft.com/en-us/entra/identity-platform/optional-claims) for **Security groups**.
3. Create a security group for the admins and add its members.
4. Under **Certificates & secrets**, make a client secret and copy its **Value**. Entra shows it only once, and it
   expires, so note the date.

Then run `ansible-vault edit inventory/group_vars/local/vault.yml` and add the four values:

```yaml
vault_keycloak_entra_tenant_id: "<Directory (tenant) ID>"
vault_keycloak_entra_client_id: "<Application (client) ID>"
vault_keycloak_entra_client_secret: "<the client secret's Value>"
vault_keycloak_entra_admin_group_id: "<the group's Object ID>"
```

Run the playbook. A new realm gets the provider when Keycloak imports it. If the realm already exists, bring the change
in as [Working on it](#working-on-it) says. To keep the realm's users, use a
[partial import](https://www.keycloak.org/server/importExport#_importing_and_exporting_by_using_the_admin_console) of
`identityProviders` and `identityProviderMappers` instead.

Keycloak checks the group at every sign-in, so a change in Entra applies the next time the person signs in.

## Layout

| Path | What it holds |
|---|---|
| `lima/platform.yaml` | The local VM |
| `site.yml` | The playbook. It runs the roles in `roles/` |
| `roles/` | One role per service. Each role holds its tasks and the files it deploys, as the [Ansible docs](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_reuse_roles.html) lay out roles. Each role puts its files in `/opt/platform/<role>/` on the host |
| `inventory/` | The hosts to set up. `hosts.yml` holds only the Lima VM, in the `local` group, and `cloud.yml` only the cloud test server, in the `cloud` group. `group_vars/` holds the variables they share in `all/`, and each group's secrets in its own encrypted `vault.yml` |
| `vault-pass-client.sh` | Gives Ansible the vault password from your Keychain, or your keyring on Linux |
| `tofu/github/` | The settings of the org's public repos on GitHub, as [OpenTofu](https://opentofu.org/docs/) code |
| `tofu/hetzner/` | A short-lived cloud server at Hetzner, as OpenTofu code |

The playbook makes the site certificate on your Mac and copies only that certificate and its key to the VM. mkcert's
root key never leaves your Mac. The VM shares no folders with the Mac, and only port 8443 reaches the Mac, on
127.0.0.1.

Postgres, Keycloak, MLflow, Prometheus and Grafana publish no ports. Other containers on the `platform` Docker network
reach Postgres at `postgres:5432` and MLflow at `http://mlflow:5000`. Each service gets its own database and login role,
listed in `postgres_databases` in `vars.yml`.

nginx passes the requests for `auth.localhost` to Keycloak at `keycloak:8080`. It passes only the paths Keycloak's
[reverse proxy guide](https://www.keycloak.org/server/reverseproxy) says to expose, plus the admin console.
It passes the requests for `api.localhost` to the model service at `model-service:8000`, except `/metrics`, which
only Prometheus reads, inside Docker.

Prometheus collects metrics every 15 seconds, and deletes them after 15 days or once they take 1 GB. It publishes no
port, and Grafana reads from it inside Docker. nginx has no Prometheus endpoint of its own, so the official
[NGINX Prometheus Exporter](https://github.com/nginx/nginx-prometheus-exporter) reads nginx's
[status page](https://nginx.org/en/docs/http/ngx_http_stub_status_module.html) on port 8080, which nginx serves only
on the platform network. To see whether Prometheus reaches both, run this in the VM, from `/opt/platform/prometheus`:

```bash
sudo docker compose exec prometheus wget -qO- http://localhost:9090/api/v1/targets
```

Each target should show `"health":"up"`. The model service shows `down` until you start it.

nginx passes the requests for `grafana.localhost` to Grafana at `grafana:3000`. Grafana keeps its users and settings
in the `grafana_data` Docker volume. It loads the Prometheus connection and the dashboards from `roles/grafana/files/`,
and checks the dashboards for changes every 10 seconds. Change a dashboard in its file. Grafana can't save changes
made in the browser back to the file, so it doesn't let you save them.

MLflow keeps runs in its Postgres database and model files in the `mlflow_artifacts` Docker volume. Clients send
and fetch model files through MLflow, so they need no access to the volume.

Docker keeps at most 100 MB of logs per container, with its
[`local` log driver](https://docs.docker.com/engine/logging/drivers/local/). The playbook sets this in
`/etc/docker/daemon.json` and restarts Docker when the file changes, before it starts the services. As Docker's
[logging guide](https://docs.docker.com/engine/logging/configure/) says, the change reaches only containers created
after it. So when you change `roles/docker/files/daemon.json`, run the playbook, then recreate the running containers
in the VM, the model service's too:

```bash
for d in /opt/platform/{nginx,postgres,keycloak,mlflow,prometheus,grafana} ~/model-service; do (cd "$d" && sudo docker compose up --detach --force-recreate --wait); done
```

## Working on it

You need pre-commit. Install the git hooks once after cloning:

```bash
pre-commit install
```

Secrets, such as database passwords, live in `inventory/group_vars/<group>/vault.yml`, encrypted with
[Ansible Vault](https://docs.ansible.com/ansible/latest/vault_guide/index.html). Only encrypted secrets go in git, and
gitleaks checks each commit for plain ones. Each secret's name starts with `vault_`, and `group_vars/all/vars.yml` says
where the playbook uses it, as the
[Ansible tips](https://docs.ansible.com/ansible/latest/tips_tricks/ansible_tips_tricks.html#keep-vaulted-variables-safely-visible)
suggest. Change a secret with `ansible-vault edit inventory/group_vars/local/vault.yml`. Make each new password with
`openssl rand -hex 32`. Hex needs no escaping in any file the playbook writes. `vault_mlflow_cookie_secret` is the
exception: oauth2-proxy wants exactly 32 characters, so use `openssl rand -hex 16`.

The realm comes from `roles/keycloak/templates/platform-realm.json.j2`. Ansible fills in the client secrets and
`alice`'s password from the vault, and Keycloak imports the file when it starts. As Keycloak's [import
guide](https://www.keycloak.org/server/importExport) says, it skips the import if the realm already exists. So a change
to the file, or to a secret in it, doesn't reach a running realm. Delete the realm in the admin console, then run the
playbook and restart Keycloak in the VM, from `/opt/platform/keycloak`:

```bash
sudo docker compose restart
```

Keycloak doesn't save changes made in the admin console to the file, so make them in the file.

A new MLflow version can change its database tables. MLflow then won't start until you upgrade them, as its
[backend store guide](https://mlflow.org/docs/latest/self-hosting/architecture/backend-store/) says. Run this in
the VM, from `/opt/platform/mlflow`:

```bash
sudo docker compose run --rm mlflow mlflow db upgrade postgresql://mlflow@postgres/mlflow
```

The vault files are encrypted with the repo owner's vault passwords, so a fresh clone can't decrypt them. Make your own.
Delete the file, run `ansible-vault create` on the same path, and set each `vault_` variable that `vars.yml` uses.

`vault-pass-client.sh` reads one vault password per computer. The repo owner runs the local VM from one computer and the
cloud server from another, so the two files have different passwords. To run both from one computer, encrypt both files
with the same password.

## GitHub settings

`tofu/github/` holds the settings of the org's public repos: how PRs merge, Dependabot, secret scanning, and the
ruleset that protects each `main`, with the checks a PR must pass. OpenTofu is the open-source fork of Terraform. You
need to own the org and be signed in with `gh auth login`. Install OpenTofu once:

```bash
brew install opentofu
```

From `tofu/github/`, see how GitHub differs from the code. This changes nothing, and it also shows any setting someone
changed by hand:

```bash
export GITHUB_TOKEN=$(gh auth token) TF_VAR_state_passphrase=$(../../vault-pass-client.sh)
tofu init
tofu plan
```

To change a setting, edit it here and open a PR. After the merge, `tofu apply` shows the plan again and asks before it
changes GitHub. When you're done, clear the secrets from your terminal, or every program you start from it can read them:

```bash
unset GITHUB_TOKEN TF_VAR_state_passphrase
```

OpenTofu records what it manages in `terraform.tfstate`. The file stays on your Mac,
[encrypted](https://opentofu.org/docs/language/state/encryption/) with the vault password, and git ignores it. If you
lose it, the next `tofu apply` imports the repos and rulesets again and changes nothing on GitHub.

GitHub lets you change the org's two-factor rule only in its settings page, so each plan just warns if it's off.

## Cloud test server

`tofu/hetzner/` creates a server at Hetzner for a short test, and deletes it afterwards. Its firewall blocks every
connection from the internet. On first boot the server joins your [Tailscale](https://tailscale.com/kb/1293/cloud-init)
network, a private network between your own devices, and you reach it only from there.
[#39](https://github.com/njanagaraj-ai-platform/infra/issues/39) tracks the first test.

The default size, `cpx32`, has 8 GB of memory and cost about €0.05 an hour before VAT in December 2026. Hetzner
[bills for a server](https://docs.hetzner.com/cloud/billing/faq) until you delete it, even while it's switched off, and
rounds up to a full hour.

You need OpenTofu, a Hetzner Cloud project, and Tailscale on your Mac. In the Tailscale app, turn off **Allow incoming
connections**, so the server can't connect to your Mac. Then make two secrets:

- In the Hetzner project, an API token that can read and write.
- In Tailscale's admin console, an [auth key](https://tailscale.com/kb/1085/auth-keys) that isn't reusable, is
  ephemeral and expires after a day. Tailscale then drops the server from your network soon after you delete it. Each
  new server needs a new key.

Save them in your Keychain. Each command asks for the secret, so it stays out of your shell history:

```bash
security add-generic-password -U -a "$USER" -s ai-platform-lab-hetzner -w
security add-generic-password -U -a "$USER" -s ai-platform-lab-tailscale -w
```

From `tofu/hetzner/`, see what OpenTofu would create. This creates nothing:

```bash
export HCLOUD_TOKEN=$(security find-generic-password -a "$USER" -s ai-platform-lab-hetzner -w)
export TF_VAR_tailscale_auth_key=$(security find-generic-password -a "$USER" -s ai-platform-lab-tailscale -w)
export TF_VAR_ssh_public_key=$(cat ~/.ssh/id_ed25519.pub)
export TF_VAR_state_passphrase=$(../../vault-pass-client.sh)
tofu init
tofu plan
```

`tofu apply` creates the server, and you start paying. After a minute or two, sign in with `ssh root@platform`. If
Hetzner has no `cpx32` left, pick another size with 8 GB, such as `-var server_type=cx33`.

Then set the server up from the repo's main folder. `inventory/cloud.yml` holds only this server, so the playbook never
runs on the local VM at the same time:

```bash
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i inventory/cloud.yml site.yml
```

nginx listens only on 127.0.0.1 on the server too. To open the sites, stop the local VM, which uses the same port, and
leave this tunnel running:

```bash
ssh -N -L 8443:127.0.0.1:8443 root@platform
```

The addresses are then the same as for the local VM, such as https://grafana.localhost:8443.

Each new server has a new SSH host key. If SSH warns that the key changed, remove the old one with
`ssh-keygen -R platform`.

`tofu destroy` deletes the server and its IP addresses, and you stop paying. Check in Hetzner's console that the
project is empty. If you lose `terraform.tfstate`, delete the server there instead. Then clear the secrets from your
terminal, or every program you start from it can read them:

```bash
unset HCLOUD_TOKEN TF_VAR_tailscale_auth_key TF_VAR_state_passphrase
```

## Checks

CI runs pre-commit on every push and PR. It runs yamllint, ansible-lint and two security scanners. zizmor checks the
workflows and Dependabot config, and KICS checks the Ansible, Compose and OpenTofu files. CI also runs `tofu validate`,
the tests in `tofu/hetzner/`, which use a fake Hetzner, and gitleaks over the whole git history. Actions are pinned by
commit SHA, and images by digest. The workflow token can only read. Dependabot keeps the actions, images and OpenTofu
providers up to date.

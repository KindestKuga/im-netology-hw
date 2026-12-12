# Deployment guide

[Project overview](../README.md) · [Русская версия руководства](deploy.ru.md) · [TLS](tls.md)

## Try it locally

Open the project directory in Bash. You'll need Docker with Compose, OpenSSL, curl and jq. Leave port 18080 free. Use a separate checkout from any cloud deployment: this run creates its own MySQL volume and test passwords.

### Prepare local files

Run this once in a fresh checkout:

```bash
umask 077
mkdir runtime
mkdir -m 0755 runtime/acme

openssl rand -hex 32 > runtime/db-password
openssl rand -hex 32 > runtime/mysql-root

chmod 0444 runtime/db-password runtime/mysql-root
chmod 0644 db/init.sql deploy/mission.html
chmod 0755 db/local-init.sh
```

The directory keeps the test passwords private on the host. The processes in the containers still need to read the files mounted into them.

### Run and check the stack

Start the stack. The smoke test checks that a request is stored in MySQL and stays there after the app container is replaced.

```bash
opts=(-p netology-062-local --env-file env.local.sample
  -f compose.yaml -f compose.local.yaml)
docker compose "${opts[@]}" up -d --build --wait

SMOKE_RECREATE=1 bash tests/smoke.sh http://127.0.0.1:18080 "${opts[@]}"
```

Open [the Nginx demo](http://127.0.0.1:18080/demo). When you're done, remove the local stack and its test database volume. The password files stay in the checkout.

```bash
docker compose "${opts[@]}" down -v
```

## Deploy Standalone

| On the workstation | In Yandex Cloud |
| --- | --- |
| Bash, Terraform 1.15.9, YC CLI, jq, Docker, AWS CLI for the S3 preflight | A target folder, sufficient quota, an allowed SSH source CIDR and a public SSH key |
| A private directory outside Git for local state, inputs and saved plans | An operator who can provision resources and push to Cloud Registry |

Commands start in the project directory unless a step says VM. Confirm the folder, quota and budget before applying. Use the [Standalone inputs](../terraform/environments/standalone/lab.tfvars.example) to set the VM and database sizes and zones. Later plans can propose replacing the VM when the Ubuntu image family changes.

### 1. Bootstrap state and credentials

Workstation. Confirm the folder before using its ID in both Terraform input files:

```bash
FOLDER_ID=$(yc config get folder-id)
yc resource-manager folder get --id "$FOLDER_ID"
```

Use a private lab directory for state, inputs and plans:

```bash
set +x
umask 077
LAB="$HOME/.local/state/netology-062/standalone"
install -d -m 0700 "$LAB"
```

Copy the [bootstrap inputs](../bootstrap/standalone.tfvars.example) to `bootstrap.tfvars` in that directory. Copy the [local backend example](../bootstrap/standalone.local.hcl.example) to `bootstrap.local.hcl` and set its path to the lab directory's `bootstrap.tfstate`.

Keep the same shell for `boot` and the following Terraform commands. The first plan should propose a new bucket, its backend credentials and the first Lockbox version.

```bash
TF_BIN=$(command -v terraform)
YC_TOKEN=$(yc iam create-token)
export TF_BIN YC_TOKEN
boot() { TF_DATA_DIR="$LAB/bootstrap-data" "$TF_BIN" -chdir=bootstrap "$@"; }

boot init -lockfile=readonly -backend-config="$LAB/bootstrap.local.hcl"
boot plan -input=false -var-file="$LAB/bootstrap.tfvars" -out="$LAB/bootstrap.tfplan"
```

Read the plan. For a new environment, stop if it proposes to change or destroy an existing resource. Apply the saved plan only after review:

```bash
boot apply -input=false "$LAB/bootstrap.tfplan"
```

Capture outputs in the same shell without printing the credentials. Keep the bootstrap state outside Git with mode 0600 until teardown; it is the working state and contains the S3 key.

```bash
BUCKET=$(boot output -raw bucket_name)
LOCKBOX_ID=$(boot output -raw db_secret_id)
LOCKBOX_VERSION=$(boot output -raw db_secret_version_id)

AWS_ACCESS_KEY_ID=$(boot output -raw access_key_id)
AWS_SECRET_ACCESS_KEY=$(boot output -raw secret_key)
unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_SESSION_TOKEN
export LOCKBOX_ID LOCKBOX_VERSION AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
```

For a fresh environment, confirm that bucket versioning is on and anonymous access is off. For the state prefix, expect no versions or delete markers. A 403 or a truncated listing is not proof that the prefix is empty.

```bash
yc storage bucket get --name "$BUCKET"

aws s3api list-object-versions --region ru-central1 \
  --endpoint-url https://storage.yandexcloud.net --bucket "$BUCKET" \
  --prefix standalone/terraform.tfstate
```

### 2. Plan and provision the workload

Workstation. Copy the [S3 backend template](../terraform/backend.local.hcl.example) to `backend.local.hcl` under `$LAB`. Set `bucket` to the bootstrap output `bucket_name`. The Terraform root already sets the state key and lock. Copy the [Standalone inputs](../terraform/environments/standalone/lab.tfvars.example) to `lab.tfvars` for the resource settings. Keep passwords out of both files.

Generate a separate password of at least 12 characters for the SQL setup user. Use the same password for plan, apply and the MySQL prompt. Keep it until you remove the setup user.

```bash
ROOT=terraform/environments/standalone
export TF_DATA_DIR="$LAB/standalone-data"

read -rsp 'Schema setup password: ' TF_VAR_schema_password; printf '\n'
export TF_VAR_schema_password

terraform -chdir="$ROOT" init -lockfile=readonly \
  -backend-config="$LAB/backend.local.hcl"
terraform -chdir="$ROOT" validate

./scripts/terraform-lockbox standalone plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=true \
  -out="$LAB/standalone.tfplan"
```

The [launcher](../scripts/terraform-lockbox) reads the pinned Lockbox version and passes the password as an ephemeral variable. It also checks the version and environment before applying a saved plan. Check the resources, SSH source, public ports and private database before applying:

```bash
./scripts/terraform-lockbox standalone apply "$LAB/standalone.tfplan"
```

### 3. Build the image and initialise MySQL

#### Workstation: read outputs and publish the image

Read the public IP, database settings and Lockbox version for use on the VM. Your account needs permission to push to [Cloud Registry](https://yandex.cloud/en/docs/cloud-registry/operations/docker/push).

```bash
terraform -chdir="$ROOT" output

REGISTRY_ID=$(terraform -chdir="$ROOT" output -raw registry_id)
IMAGE="registry.yandexcloud.net/$REGISTRY_ID/web:$(git rev-parse --short HEAD)"

(
  set -euo pipefail
  export DOCKER_CONFIG=$(mktemp -d)
  trap 'rm -rf -- "$DOCKER_CONFIG"' EXIT
  printf '%s\n' '{"auths":{"registry.yandexcloud.net":{}}}' > "$DOCKER_CONFIG/config.json"
  yc iam create-token | docker login --username iam --password-stdin registry.yandexcloud.net

  docker build --platform linux/amd64 -t "$IMAGE" .
  docker push "$IMAGE"
)
```

Save the full digest printed when the push completes, including its `sha256:` prefix. It goes after the @ in the app image reference in step 4. Do not use the local image ID.

Copy the Compose files, deploy and tests directories, db/init.sql and the [cloud env sample](../env.cloud.sample) to /opt/netology-final on the VM. Root should own the deployment directory. Leave Terraform state, plans and credentials on the workstation.

#### VM: initialise the database schema

In this SSH session, set `DB_HOST` and `DB_NAME` from the Terraform outputs. On Ubuntu 24.04 use the MySQL 8.0 client so you can verify the server's hostname.

```bash
sudo -v
sudo cloud-init status --wait
sudo docker compose version
sudo apt-get install mysql-client-8.0

cd /opt/netology-final
sudo chmod 0644 db/init.sql deploy/mission.html

sudo install -d -m 0700 runtime
sudo curl -fsS https://storage.yandexcloud.net/cloud-certs/CA.pem \
  -o runtime/mysql-ca.pem
sudo chmod 0644 runtime/mysql-ca.pem

sudo mysql --host="$DB_HOST" --user=schema_init --ssl-mode=VERIFY_IDENTITY \
  --ssl-ca=runtime/mysql-ca.pem -p "$DB_NAME" < db/init.sql
```

Enter the same setup password at the prompt.

#### Workstation: remove the temporary schema user

Create a fresh plan in the workstation shell you used for Terraform:

```bash
./scripts/terraform-lockbox standalone plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=false \
  -out="$LAB/remove-schema-user.tfplan"
```

Apply it only if the sole planned action is deletion of `schema_init`. If the plan shows any other change, stop and investigate.

```bash
./scripts/terraform-lockbox standalone apply "$LAB/remove-schema-user.tfplan"
```

The app user keeps SELECT and INSERT. Clear the temporary password once the setup user is gone.

#### Find the database

In the Yandex Cloud console, open Managed Service for MySQL and look for the name you gave the environment with the `-mysql` suffix. Use the `db_host` Terraform output to connect: it gives the private host name in Standalone and the read-write endpoint in Cluster.

Standalone can also use a [host alias](https://yandex.cloud/en/docs/managed-mysql/operations/hosts-aliases) created in the web console under Hosts. Use the full DNS name only after verifying TLS and a query against it from the VPC. The pinned Terraform provider does not manage this alias. Keep the read-write endpoint in Cluster and never turn off hostname verification to make an alias work.

### 4. Start Compose and enable HTTPS

#### VM: start on loopback

In /opt/netology-final, create a root-owned .env.cloud with mode 0600 from the [sample](../env.cloud.sample). Fill in the database settings, replace the registry ID and digest below with the values from step 3, and keep the proxy on loopback for the initial check:

```ini
APP_IMAGE=registry.yandexcloud.net/<registry-id>/web@<digest>
WEB_BIND=127.0.0.1
```

In the VM shell, set `LOCKBOX_ID` from bootstrap and `LOCKBOX_VERSION` from the workload output. The helper pulls the app image and prepares the password file without passing a password on the command line. Keep this SSH session for the rest of step 4.

```bash
sudo install -d -m 0755 runtime/acme
dc=(docker compose -p netology-062 --env-file .env.cloud
  -f compose.yaml -f compose.cloud.yaml)

APP_IMAGE=$(sudo "${dc[@]}" config --images web)
sudo bash deploy/prepare-vm.sh "$LOCKBOX_ID" "$LOCKBOX_VERSION" "$APP_IMAGE"

sudo "${dc[@]}" pull proxy
sudo "${dc[@]}" up -d --pull never --wait

curl -fsS http://127.0.0.1/readyz
```

#### VM: open HTTP

Check the security groups first: public HTTP must reach the VM for validation, but MySQL must stay private. Change the bind address in .env.cloud:

```ini
WEB_BIND=0.0.0.0
```

Recreate the proxy with the new bind address and put a test file in the HTTP-01 webroot:

```bash
sudo "${dc[@]}" up -d --no-deps --pull never --wait proxy

sudo install -d -m 0755 runtime/acme/.well-known/acme-challenge
printf '%s\n' ok | sudo tee runtime/acme/.well-known/acme-challenge/preflight >/dev/null
sudo chmod 0644 runtime/acme/.well-known/acme-challenge/preflight
```

#### Workstation: check DNS and HTTP

Point the DNS A record at the static IPv4 or use an IP-based name from sslip.io for a temporary demo. Set `NAME` to that hostname in both shells, without a scheme or port. From the workstation, check the app and the challenge path. The second request should print `ok`.

```bash
curl -fsS "http://$NAME/readyz"
curl -fsS "http://$NAME/.well-known/acme-challenge/preflight"
```

#### VM: issue the TLS certificate

Continue after both HTTP checks pass. Install Certbot on Ubuntu and rehearse issuance. Use a team address if you supply a contact email.

```bash
sudo apt-get install certbot

sudo certbot certonly --webroot -w "$PWD/runtime/acme" \
  --cert-name netology-final --no-eff-email -d "$NAME" --dry-run
```

If the rehearsal passes, issue the real certificate:

```bash
sudo certbot certonly --webroot -w "$PWD/runtime/acme" \
  --cert-name netology-final --no-eff-email -d "$NAME"
```

#### VM: enable HTTPS

Add the TLS overlay and check the Nginx configuration:

```bash
dc+=(-f compose.tls.yaml)
sudo "${dc[@]}" run --rm --no-deps --pull never proxy nginx -t
```

If the check passes, update the running proxy:

```bash
sudo "${dc[@]}" up -d --no-deps --pull never --wait proxy
```

#### Workstation: verify HTTPS

Check readiness and the demo page with certificate validation enabled:

```bash
curl -fsS "https://$NAME/readyz"
curl -fsS -o /dev/null "https://$NAME/demo"
```

/readyz checks the app and database. /demo is a static Nginx page; with the TLS overlay, open it over HTTPS. See the [TLS guide](tls.md) for the reload hook, a renewal rehearsal and using your own certificate.

## Cluster

The Cluster configuration was checked locally with Terraform mocks and Swarm config. No live apply, failover or restore was run.

Use a separate cloud folder and bucket. Run the bootstrap commands from the project directory, but set `LAB` to a separate directory with its own bootstrap.tfstate. Use the [Cluster bootstrap inputs](../bootstrap/cluster.tfvars.example), [local backend](../bootstrap/cluster.local.hcl.example) and [workload inputs](../terraform/environments/cluster/lab.tfvars.example).

In the S3 preflight, use `cluster/terraform.tfstate` instead of the Standalone key. Set the Terraform root to terraform/environments/cluster and pass cluster to the launcher.

### Where to look when a request fails

| Symptom | First check |
| --- | --- |
| No TCP connection from outside | NLB listener, target status and the manager security group. The NLB probes /readyz on port 80; a DB failure can mark targets unhealthy too. |
| TCP works but HTTPS fails | Check Nginx and the certificate secrets on the managers. The NLB does not terminate TLS. |
| Nginx returns 502 | Check the FastAPI service tasks and overlay connectivity. The proxy on one manager is not tied to the app task on that manager. |
| Readiness returns 503 | Check the MySQL read-write hostname, CA, credentials and schema from a manager. |
| Swarm commands cannot update the cluster | Check whether two managers can still reach each other. Quorum loss is a control-plane issue, not a MySQL writer failover. |

### Deploy the stack

#### Workstation: provision the Cluster and stage the release

Use the [Standalone plan and apply steps](#2-plan-and-provision-the-workload) as a template, not as commands to copy verbatim. Use the Cluster backend, inputs and data directory, and the Cluster root and launcher argument from above. Enable the temporary schema user in the first plan. Get the bastion, manager addresses and database endpoint from the [Cluster outputs](../terraform/environments/cluster/outputs.tf).

Follow the [image build and push steps](#workstation-read-outputs-and-publish-the-image) with the Cluster Terraform root. Push to the Cluster registry, not the Standalone registry: the managers can pull only from their own project registry. Save the resulting image reference with its digest.

Set `BASTION_IP` from the outputs, then set `MANAGER_IP` to each private manager address in turn. Run this from the project directory for each manager:

```bash
ssh -J "lab@$BASTION_IP" "lab@$MANAGER_IP" 'mkdir -p ~/netology-062'
scp -J "lab@$BASTION_IP" -r stack.yaml deploy db/init.sql env.cluster.sample \
  "lab@$MANAGER_IP:netology-062/"
```

#### Managers: initialise Swarm and prepare the images

Reach the private managers through the bastion. On the first manager, set `MANAGER_IP` to that node's private address and initialise Swarm:

```bash
sudo docker swarm init --advertise-addr "$MANAGER_IP"
```

Join the other two as managers, then check the node list. Keep join tokens out of logs and Git.

```bash
sudo docker node ls
```

On each manager, open ~/netology-062 and set `APP_IMAGE` to the Cluster image reference. Pull that image and the Nginx image pinned in [stack.yaml](../stack.yaml):

```bash
cd ~/netology-062
sudo bash deploy/prepare-swarm.sh pull "$APP_IMAGE"
sudo docker pull nginx:1.28-alpine
```

#### Initialise the schema and remove the setup user

On one manager in ~/netology-062, set `DB_HOST` to the Cluster read-write endpoint and `DB_NAME` to the database name from the Cluster outputs. Enter the setup password from the first Cluster plan when MySQL prompts for it:

```bash
sudo apt-get install mysql-client-8.0
curl -fsS https://storage.yandexcloud.net/cloud-certs/CA.pem -o mysql-ca.pem

mysql --host="$DB_HOST" --user=schema_init --ssl-mode=VERIFY_IDENTITY \
  --ssl-ca=mysql-ca.pem -p "$DB_NAME" < init.sql
```

After schema setup succeeds, return to the Cluster Terraform shell on the workstation and save a fresh plan:

```bash
./scripts/terraform-lockbox cluster plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=false \
  -out="$LAB/remove-schema-user.tfplan"
```

Apply it only if the sole action is deletion of `schema_init`. Stop if it proposes any other change.

```bash
./scripts/terraform-lockbox cluster apply "$LAB/remove-schema-user.tfplan"
```

#### Manager: create the secrets and deploy

On one manager, set `LOCKBOX_ID` and `LOCKBOX_VERSION` for this deployment and create the database secret:

```bash
sudo bash deploy/prepare-swarm.sh db-secret "$LOCKBOX_ID" "$LOCKBOX_VERSION"
```

Create the external MySQL CA config and the TLS certificate and key secrets. Use the names in [env.cluster.sample](../env.cluster.sample) and export its deployment variables in the same Bash session. Pass only those variables through sudo.

Review the rendered stack:

```bash
stack_env=APP_IMAGE,DB_HOST,DB_NAME,DB_USER,DB_PASSWORD_SECRET
stack_env+=,MYSQL_CA_CONFIG,TLS_CERT_SECRET,TLS_KEY_SECRET

sudo --preserve-env="$stack_env" docker stack config -c stack.yaml
```

If it matches the intended deployment, apply it and check the services:

```bash
sudo --preserve-env="$stack_env" docker stack deploy --resolve-image never -c stack.yaml netology-062
sudo docker stack services netology-062
```

Test HTTPS through the NLB. Use DNS-01 for certificates in this layout and update both TLS secrets together. A new node needs an image pull before it can host this release.

## Operate the deployment

| Task | What to check |
| --- | --- |
| Roll out or roll back | Keep the previous image digest, pull before changing Compose, and check readiness and a database write. Neither Compose nor a Swarm rollback reverts schema or credentials. |
| Rotate the database password | Plan with the new Lockbox version. Stop if the app user's `password_wo_version` does not change. After apply, update the runtime using the exact version in the workload output, as described below. |
| Restore data | MySQL defaults to seven days of backups and a 03:00 UTC window. Check that a backup exists; restore to a new private cluster and check TLS and data before switching. For Terraform state, pause writers, retain the current version, and compare lineage and serial before restoring an older version. |
| Tear down | Remove project DNS records and registry artefacts as needed. Review and apply a saved Terraform destroy plan for this root, then verify the cloud resources are gone. Remove only this deployment's state/lock versions and delete markers before destroying its bootstrap. Keep the other layout's separate state intact. |

To roll back the app service on a Swarm manager:

```bash
sudo docker service rollback netology-062_web
```

For a Standalone password rotation, use the existing Compose array on the VM, including the TLS overlay if enabled. Set `LOCKBOX_VERSION` to the applied version, then prepare the password file before recreating the web container:

```bash
APP_IMAGE=$(sudo "${dc[@]}" config --images web)
sudo bash deploy/prepare-vm.sh "$LOCKBOX_ID" "$LOCKBOX_VERSION" "$APP_IMAGE"

sudo "${dc[@]}" up -d --no-deps --pull never --force-recreate --wait web
```

Check /readyz from the workstation. On Cluster, create a new versioned Swarm secret and deploy the stack with the new secret name. Schedule the change: after MySQL switches passwords, clients with the old value can fail until the runtime update finishes.

Do not share real user data, private keys, contact addresses, raw plans or state in screenshots, issues or review comments.

## Reuse the Terraform modules

The [Standalone root](../terraform/environments/standalone/main.tf) shows which outputs go where. Reuse the wiring, not the state or credentials.

- [Network](../terraform/modules/network/): pass zones, CIDRs and the IP range allowed to use SSH. Skip this module if you already have a suitable VPC.
- [Compute](../terraform/modules/compute/): pass the subnet, security group and public SSH key. Review cloud-init; it creates the lab SSH user and can install Docker.
- [Managed MySQL](../terraform/modules/mysql/): pass the network, client security group, host placement and matching password version. Use `db_host` in the app.
- [Registry and IAM](../terraform/modules/registry/): pass the cloud folder and Lockbox secret ID. Attach the returned service account to the VM.

Keep the module directory intact and match the Terraform and provider constraints. If you pin a Git revision, use a reviewed one. The MIT notice covers the [original app sample](../source/), not the Terraform modules. For a general-purpose VM module, see [Compute Instance from Yandex Cloud Terraform Modules][1].

[1]: https://github.com/terraform-yc-modules/terraform-yc-compute-instance

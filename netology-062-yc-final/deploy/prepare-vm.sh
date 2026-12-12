#!/usr/bin/env bash
set +x
set +a
set -euo pipefail

if [[ $# != 3 ]]; then
    printf 'Usage: %s LOCKBOX_ID LOCKBOX_VERSION CLOUD_REGISTRY_IMAGE_DIGEST\n' "$0" >&2
    exit 2
fi
if (( EUID != 0 )); then
    printf '%s\n' 'Run as root on the deployment VM' >&2
    exit 2
fi

secret=$1
version=$2
image=$3

if [[ ! $secret =~ ^[a-z0-9]+$ || ! $version =~ ^[a-z0-9]+$ ]]; then
    printf '%s\n' 'Expected Lockbox secret ID and exact version ID' >&2
    exit 2
fi
if [[ ! $image =~ ^registry\.yandexcloud\.net/[a-z0-9]+/web@sha256:[a-f0-9]{64}$ ]]; then
    printf '%s\n' 'Expected registry.yandexcloud.net/REGISTRY_ID/web@sha256:DIGEST' >&2
    exit 2
fi

# Install next to the Compose files, in a root-owned deployment directory.
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
runtime=$root/runtime
if [[ -L $runtime ]]; then
    printf '%s\n' 'Runtime must not be a symlink' >&2
    exit 2
fi
umask 077
install -d -o 0 -g 0 -m 0700 -- "$runtime"
staging=$(mktemp -d -- "$runtime/.prepare.XXXXXX")
trap 'rm -rf -- "$staging"' EXIT

if ! token=$(curl -q --noproxy '*' -fsS --max-time 8 -H 'Metadata-Flavor: Google' \
    http://169.254.169.254/computeMetadata/v1/instance/service-accounts/default/token | \
    jq -er '.access_token | strings | select(length > 0)') || [[ ! $token =~ ^[A-Za-z0-9._~-]+$ ]]; then
    printf '%s\n' 'No usable IAM token from VM metadata' >&2
    exit 1
fi

if ! password=$(printf 'header = "Authorization: Bearer %s"\n' "$token" | \
    curl -q --noproxy '*' -fsS --max-time 10 --config - \
        "https://payload.lockbox.api.cloud.yandex.net/lockbox/v1/secrets/$secret/payload?versionId=$version" | \
    jq -er --arg version "$version" 'select(.versionId == $version) |
        [.entries[] | select(.key == "password") | .textValue] |
        select(length == 1) | .[0] | strings') || [[ ! $password =~ ^[A-Za-z0-9]{20,128}$ ]]; then
    printf '%s\n' 'No usable password in the specified Lockbox version' >&2
    exit 1
fi

# Keep the temporary login out of the user's default credential store.
unset DOCKER_HOST DOCKER_CONTEXT DOCKER_TLS_VERIFY DOCKER_CERT_PATH DOCKER_AUTH_CONFIG
registry=registry.yandexcloud.net
local_docker=(docker --host unix:///var/run/docker.sock --config "$staging")
printf '{"auths":{"%s":{}}}\n' "$registry" > "$staging/config.json"
printf '%s\n' "$token" | "${local_docker[@]}" login --username iam --password-stdin "$registry"
unset token
"${local_docker[@]}" pull "$image"

# Leave the previous password in place if either operation fails.
printf '%s' "$password" > "$staging/db-password"
chown 0:10001 "$staging/db-password"
chmod 0440 "$staging/db-password"
mv -fT -- "$staging/db-password" "$runtime/db-password"

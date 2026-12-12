#!/usr/bin/env bash
set +x
set +a
set -euo pipefail

usage() {
    printf 'Usage: bash %s pull CLOUD_REGISTRY_IMAGE_DIGEST\n       bash %s db-secret LOCKBOX_ID LOCKBOX_VERSION\n' "$0" "$0" >&2
    exit 2
}

case ${1-} in
    pull)
        [[ $# == 2 && $2 =~ ^registry\.yandexcloud\.net/[a-z0-9]+/web@sha256:[a-f0-9]{64}$ ]] || usage
        ;;
    db-secret)
        [[ $# == 3 && $2 =~ ^[a-z0-9]+$ && $3 =~ ^[a-z0-9]+$ ]] || usage
        ;;
    *) usage ;;
esac

if (( EUID != 0 )); then
    printf '%s\n' 'Run as root on the intended Swarm node' >&2
    exit 2
fi

unset DOCKER_HOST DOCKER_CONTEXT DOCKER_TLS_VERIFY DOCKER_CERT_PATH DOCKER_AUTH_CONFIG
unset iam_token db_password
local_docker=(docker --host unix:///var/run/docker.sock)
umask 077

# Check manager access before attempting to fetch a Lockbox payload.
if [[ $1 == db-secret ]]; then
    state=$("${local_docker[@]}" info --format '{{.Swarm.LocalNodeState}} {{.Swarm.ControlAvailable}}')
    if [[ $state != 'active true' ]]; then
        printf '%s\n' 'Create the secret only on the selected active Swarm manager' >&2
        exit 1
    fi
fi

if ! iam_token=$(curl -q --noproxy '*' -fsS --max-time 8 -H 'Metadata-Flavor: Google' \
    http://169.254.169.254/computeMetadata/v1/instance/service-accounts/default/token | \
    jq -er '.access_token | strings | select(length > 0)') || [[ ! $iam_token =~ ^[A-Za-z0-9._~-]+$ ]]; then
    printf '%s\n' 'No usable IAM token from VM metadata' >&2
    exit 1
fi

if [[ $1 == pull ]]; then
    # Avoid the persistent Docker config and automatic credential-helper detection.
    staging=$(mktemp -d)
    trap 'rm -rf -- "$staging"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    registry=registry.yandexcloud.net
    printf '{"auths":{"%s":{}}}\n' "$registry" > "$staging/config.json"
    printf '%s\n' "$iam_token" | "${local_docker[@]}" --config "$staging" login --username iam --password-stdin "$registry"
    unset iam_token
    "${local_docker[@]}" --config "$staging" image pull "$2"
    exit
fi

# Keep the validated payload in unexported shell memory, never in argv or a file.
# Validate before invoking Docker: a failed fetch must not create an empty secret.
if ! db_password=$(printf 'header = "Authorization: Bearer %s"\n' "$iam_token" | \
    curl -q --noproxy '*' -fsS --max-time 10 --config - \
        "https://payload.lockbox.api.cloud.yandex.net/lockbox/v1/secrets/$2/payload?versionId=$3" | \
    jq -er --arg version "$3" 'select(.versionId == $version) |
        [.entries[] | select(.key == "password") | .textValue] |
        select(length == 1) | .[0] | strings | select(test("^[A-Za-z0-9]{20,128}$"))'); then
    printf '%s\n' 'No usable password in the specified Lockbox version' >&2
    exit 1
fi
unset iam_token

name=netology-062-db-password-$3
printf '%s' "$db_password" | "${local_docker[@]}" secret create "$name" - >/dev/null
unset db_password
printf 'DB_PASSWORD_SECRET=%s\n' "$name"

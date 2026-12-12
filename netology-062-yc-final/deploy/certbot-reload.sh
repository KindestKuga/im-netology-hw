#!/bin/sh
set -eu

# Certbot runs every deploy hook after renewal. Only this lineage belongs to our proxy.
[ "${RENEWED_LINEAGE:-}" = /etc/letsencrypt/live/netology-final ] || exit 0
cd /opt/netology-final
set -- docker compose -p netology-062 --env-file .env.cloud \
    -f compose.yaml -f compose.cloud.yaml -f compose.tls.yaml
"$@" exec -T proxy nginx -t
"$@" exec -T proxy nginx -s reload

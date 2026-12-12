#!/usr/bin/env bash
set -euo pipefail

url=${1:?Expected base URL without trailing slash}
shift
dc=(docker compose "$@")

ready=$(curl -sS --max-time 10 -w '\n%{http_code}' "$url/readyz")
status=${ready##*$'\n'}
body=${ready%$'\n'*}
if [[ $status != 200 ]] || ! jq -e '.status == "ready"' <<< "$body" >/dev/null; then
    printf 'Readiness check failed: HTTP %s\n' "$status" >&2
    exit 1
fi

row=$(curl -fsS --max-time 10 "$url/" | jq -ce '
    select(.id > 0 and (.id | type == "number" and floor == .)
        and (.ip | type == "string") and (.time | type == "string"))
')

for path in /debug /requests; do
    test "$(curl -sS --max-time 10 -o /dev/null -w '%{http_code}' "$url$path")" = 404
done

probe_args=()
if [[ ${SMOKE_DB_TLS:-0} = 1 ]]; then
    probe_args+=(--tls)
fi

check_row() {
    "${dc[@]}" exec -T web python - "$row" "${probe_args[@]}" < tests/probe.py
}

check_row
if [[ ${SMOKE_RECREATE:-0} = 1 ]]; then
    "${dc[@]}" up -d --no-deps --force-recreate --pull never --wait web
    for attempt in {1..8}; do
        if curl -fsS --max-time 3 "$url/readyz" >/dev/null; then
            break
        fi
        sleep 2
    done
    curl -fsS --max-time 10 "$url/readyz" >/dev/null
    check_row
fi

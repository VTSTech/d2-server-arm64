#!/bin/bash
# bootstrap-accounts.sh — idempotently ensure default realm accounts exist.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
[ -f .env ] && . ./.env
TOKEN="${REALMD_ADMIN_TOKEN:-realmd-local-admin}"
HOST="${D2_LAN_IP:?set D2_LAN_IP in .env}:18080"
ensure() {
  code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "http://$HOST/admin/accounts" \
    -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
    -d "{\"name\":\"$1\",\"password\":\"$2\"}")
  [ "$code" = 200 ] && echo "account $1: created" || echo "account $1: exists (HTTP $code)"
}
ensure test test
ensure VTSTech VTSTech

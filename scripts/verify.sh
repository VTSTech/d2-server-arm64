#!/bin/bash
# verify.sh — one clientless e2e round: login → charlist → create/join → world entry.
#
# Uses a throwaway account. NOTE: under qemu emulation (arm64 host running the i386
# engine) the probe client can time out where a real client succeeds — trust the real
# client and the `ENTERED the world` line in `docker logs deploy-gs-native-1`.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
[ -f .env ] && . ./.env
LAN="${D2_LAN_IP:?set D2_LAN_IP in .env}"
ARCH=$(uname -m)
E2E="$ROOT/bin/stress-e2e-$ARCH"
[ -x "$E2E" ] || E2E="$ROOT/bin/stress-e2e-aarch64"
[ "$ARCH" = x86_64 ] && [ -x "$ROOT/d2-dedicated-server/zig-out/bin/stress-e2e" ] && \
  E2E="$ROOT/d2-dedicated-server/zig-out/bin/stress-e2e"
[ -x "$E2E" ] || { echo "no verifier for $ARCH — see docs/build.md"; exit 1; }
NAME="vfy$(date +%H%M%S)$RANDOM"
code=$(curl -s -o /dev/null -w '%{http_code}' -X POST "http://$LAN:18080/admin/accounts" \
  -H "Authorization: Bearer ${REALMD_ADMIN_TOKEN:-realmd-local-admin}" \
  -H "Content-Type: application/json" -d "{\"name\":\"$NAME\",\"password\":\"$NAME\"}")
[ "$code" = 200 ] || { echo "account create failed (HTTP $code)"; exit 1; }
exec "$E2E" --host "$LAN" --bnet-port 6112 --gs-port 4000 \
  --rounds 1 --clients 1 --runs 1 --account "$NAME:$NAME" --chars "Vfy${RANDOM}:1" --wait-ms 60000

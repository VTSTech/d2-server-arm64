#!/bin/bash
# up.sh — start the private realm (build on x86, or pre-loaded images with --pi).
#
#   scripts/up.sh          x86_64: compose build + up
#   scripts/up.sh --pi     arm64:  use images loaded by scripts/pi-setup.sh
#
# Always goes through `down` first: gs-native's fleet id derives from the container
# hostname, so an in-place recreate can leave a stale fleet entry in redis that routes
# creates to a dead server. down/up wipes that state; PG data survives via pg-data.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[ -f .env ] || { cp .env.example .env; echo "==> wrote .env — set D2_LAN_IP to this host's LAN IP, then rerun!"; }
FILES=(--env-file "$ROOT/.env" -f deploy/compose.yaml -f deploy/compose.override.yaml)
if [ "${1:-}" = "--pi" ]; then FILES+=(-f deploy/compose.pi.yaml); fi
docker compose "${FILES[@]}" --profile native down
docker compose "${FILES[@]}" --profile native up -d
echo "==> waiting for healthy..."
for i in $(seq 1 60); do
  ok=$(docker compose "${FILES[@]}" --profile native ps --format '{{.Health}}' 2>/dev/null | grep -c healthy || true)
  [ "$ok" -ge 2 ] && break
  sleep 2
done
docker compose "${FILES[@]}" --profile native ps
"$ROOT/scripts/bootstrap-accounts.sh"

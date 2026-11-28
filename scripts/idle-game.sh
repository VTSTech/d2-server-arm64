#!/bin/bash
# idle-game.sh — host an idle CHARACTER in game "e2estress" so a real client can join
# as player 2 and see it in the world.
#
#   scripts/idle-game.sh [seconds] [game-name]     (default 600, "e2estress")
#
# Uses the clientless CLI directly (no probe phase, no e2e round): one login, create
# (or join if the name is taken), enter the world, idle with keepalives until the
# dwell ends or Ctrl-C. Works against slow (qemu-emulated) engines.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
[ -f .env ] && . ./.env
LAN="${D2_LAN_IP:?set D2_LAN_IP in .env}"
SECS="${1:-600}"
GAME="${2:-e2estress}"
ARCH=$(uname -m)
CL="$ROOT/bin/clientless-$ARCH"
[ -x "$CL" ] || CL="$ROOT/bin/clientless-aarch64"
[ -x "$CL" ] || { echo "no clientless binary for $ARCH — see docs/build.md"; exit 1; }
NAME="idlehost$(date +%H%M%S)$RANDOM"
PW="idle$(date +%H%M%S)"

echo "==> hosting game '$GAME' for ${SECS}s (host $NAME) — Ctrl-C to stop"
trap 'echo "==> stopped"; exit 0' INT
exec "$CL" --host "$LAN" \
  --create "$NAME:$PW" \
  --login "$NAME:$PW" \
  --new-char "Idle$RANDOM" \
  --game "$GAME" \
  --dwell "$SECS"
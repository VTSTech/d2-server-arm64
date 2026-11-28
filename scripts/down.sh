#!/bin/bash
# down.sh — stop the realm. PG data survives (pg-data volume).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
FILES=(--env-file "$ROOT/.env" -f deploy/compose.yaml -f deploy/compose.override.yaml)
[ "${1:-}" = "--pi" ] && FILES+=(-f deploy/compose.pi.yaml)
docker compose "${FILES[@]}" --profile native down

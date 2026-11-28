#!/bin/bash
# backup.sh — pg_dump the realm (accounts, chars, ladders) into backups/<date>.sql.gz
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/backups/$(date +%Y%m%d-%H%M%S)-realmd.sql.gz"
mkdir -p "$ROOT/backups"
docker exec deploy-postgres-1 pg_dump -U realmd -d realmd | gzip > "$OUT"
echo "backed up: $OUT ($(du -h "$OUT" | cut -f1))"

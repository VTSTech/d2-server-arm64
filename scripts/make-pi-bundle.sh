#!/bin/bash
# make-pi-bundle.sh — build the Raspberry Pi deployment zip from this repo.
# Run on an x86_64 box with the arm64 images present:
#   deploy-realmd:latest / deploy-gs-native:latest built as arm64 (see README "Build for Pi")
#   plus arm64 redis:7-alpine / postgres:16-alpine pulled by digest (see README note).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
B="$ROOT/pi-bundle"; rm -rf "$B"; mkdir -p "$B"/{images,scripts,tools,apps/realmd/assets}
# images must be arm64 — refuse otherwise
for img in deploy-realmd:latest deploy-gs-native:latest; do
  arch=$(docker image inspect "$img" --format '{{.Architecture}}')
  [ "$arch" = arm64 ] || { echo "$img is $arch — build arm64 first (README: Build for Pi)"; exit 1; }
done
for img in deploy-realmd:latest deploy-gs-native:latest redis:7-alpine postgres:16-alpine; do
  arch=$(docker image inspect "$img" --format '{{.Architecture}}')
  [ "$arch" = arm64 ] || { echo "$img is $arch — pull the arm64 variant (README note)"; exit 1; }
  docker save "$img" | gzip > "$B/images/$(echo $img | tr '/:' '--')-arm64.tar.gz"
done
cp -r "$ROOT/apps" "$B/apps"
cp "$ROOT"/deploy/{compose.yaml,compose.override.yaml,compose.pi.yaml} "$B/"
printf '%s\n' "D2_LAN_IP=192.168.1.10" > "$B/.env.example"
cp "$ROOT"/scripts/{up.sh,down.sh,verify.sh,backup.sh,bootstrap-accounts.sh} "$B/scripts/"
cp "$ROOT"/tools/{reset-password.sh,xsha1.py} "$B/tools/"
cp "$ROOT"/bin/stress-e2e-aarch64 "$B/scripts/stress-e2e"
sed 's|images/\*.tar.gz|images/*.tar.gz|; s|scripts/pi-setup.sh||' "$ROOT/scripts/pi-setup.sh" > "$B/setup.sh"
chmod +x "$B/setup.sh" "$B/scripts/"*.sh "$B/tools/"*.sh
( cd "$ROOT" && rm -f d2-server-pi.zip && zip -rq d2-server-pi.zip pi-bundle )
echo "bundle: $ROOT/d2-server-pi.zip ($(du -h "$ROOT/d2-server-pi.zip" | cut -f1))"

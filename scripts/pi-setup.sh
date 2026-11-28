#!/bin/bash
# pi-setup.sh — on the Raspberry Pi: load the pre-built arm64 images and check qemu binfmt.
set -euo pipefail
docker info >/dev/null 2>&1 || { echo "docker is not running:"; echo "  sudo systemctl enable --now docker"; exit 1; }
echo "==> loading images"
for t in images/*.tar.gz; do [ -f "$t" ] && { echo "  load $t"; docker load -i "$t" >/dev/null; }; done
if ! ls /proc/sys/fs/binfmt_misc/qemu-i386 >/dev/null 2>&1; then
  echo "==> qemu-i386 binfmt NOT registered — the engine needs it:"
  echo "    sudo apt-get install -y qemu-user-static"
  exit 0
fi
echo "==> qemu-i386 binfmt OK — next: cp .env.example .env (set D2_LAN_IP) then scripts/up.sh --pi"

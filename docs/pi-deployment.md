# d2-private-server — Raspberry Pi (arm64) deployment

Everything is pre-built: no compiler, no game files, no network needed beyond Docker Hub
for nothing — all four images ship in `images/`. The engine inside `gs-native` is 1.14d's
own i386 code, run transparently by qemu-user on the Pi.

## Bring up

```sh
sudo apt-get install -y docker.io qemu-user-static curl python3
bash setup.sh                    # loads the images; verifies qemu-i386 binfmt
cp .env.example .env             # set D2_LAN_IP to THIS Pi's LAN IP
scripts/up.sh                    # start + health wait + bootstrap accounts
scripts/verify.sh                # optional: clientless e2e round (login→game→world)
```

Client (Windows box on the LAN): realm list server = the Pi's LAN IP. Ports 6112 + 4000
must be reachable. Admin/web UI: http://<pi-ip>:18080 (accounts test/test, VTSTech/VTSTech —
change passwords: `tools/reset-password.sh <account> <newpass>`).

## Files

| | |
|-|-|
| `images/*.tar.gz` | arm64 images: realmd, gs-native (engine baked in), redis, postgres |
| `compose.pi.yaml` | pins the loaded image tags; project name `deploy` (container names match the scripts) |
| `apps/realmd/assets/` | ToS + realm ini served over BNFTP (bind-mounted) |
| `scripts/stress-e2e` | aarch64 clientless verifier (native, no qemu needed) |

## Ops

- Data (accounts/chars) lives in the `deploy_pg-data` docker volume — survives `down`/reboot.
  Backups: `scripts/backup.sh` → `backups/*.sql.gz`.
- After a reboot: `scripts/up.sh` again (or a systemd unit calling it).
- gs-native's fleet id changes if its container is recreated — `up.sh` goes through `down`
  first, which is what keeps the fleet state clean (see UPSTREAMS.md in the source repo).

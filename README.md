# d2-server-arm64

A private **Diablo II closed realm** that runs **natively on Linux — no Wine** — on
**x86_64 and Raspberry Pi (arm64)**. Login, character storage, chat and the game-traffic
edge are served by `realmd`, a static Zig binary; the game server is 1.14d's own engine
(the macOS i386 Mach-O from your own install) mapped and executed headless by
`d2gs-native` — one process, ~20 MB RSS, no Xvfb, no wine prefix.

```
   client (D2 1.14d / D2VP)
         │  :6112 bnet (login, chat, chars)
   ┌─────▼─────┐
   │  realmd   │  static Zig binary — bnetd + d2cs + d2dbs + game edge in one
   └─────┬─────┘
         │  :4000 game traffic (token-routing edge, spliced to the GS)
   ┌─────▼──────┐
   │ gs-native  │  1.14d engine, headless, no wine   ← the Mach-O is yours
   └─────┬──────┘
   postgres (accounts/chars) + redis (sessions/fleet)
```

Everything in this repo is MIT-licensed orchestration. No Blizzard code or game data is
included — the engine binary and game archives are loaded from your own installation
(see [LEGAL.md](LEGAL.md)).

## Quick start — Raspberry Pi (arm64)

```sh
sudo apt-get install -y docker.io qemu-user-static curl python3
git clone https://github.com/VTSTech/d2-server-arm64 && cd d2-server-arm64
# download the release images into images/ (or build them yourself — docs/build.md)
bash scripts/pi-setup.sh        # loads arm64 images, checks qemu-i386 binfmt
cp .env.example .env            # set D2_LAN_IP to THIS Pi's LAN IP
scripts/up.sh --pi
```

Real client on the LAN: realm list server = the Pi's LAN IP (ports 6112 + 4000).
Admin/web UI: `http://<pi-ip>:18080` — log in with a realm account in `REALMD_ADMINS`.

## Quick start — x86_64

```sh
git clone https://github.com/VTSTech/d2-server-arm64 && cd d2-server-arm64
# build images from the pinned upstream (docs/build.md) or load release images
cp .env.example .env            # set D2_LAN_IP
scripts/up.sh
scripts/verify.sh               # clientless e2e: login → charlist → game → world entry
```

## Scripts

| | |
|-|-|
| `scripts/up.sh [--pi]` | deterministic down → up (fresh fleet state; PG data survives), health wait, account bootstrap |
| `scripts/down.sh [--pi]` | stop (PG data survives) |
| `scripts/verify.sh` | one clientless e2e round with a throwaway account |
| `scripts/backup.sh` | `pg_dump` → `backups/*.sql.gz` |
| `scripts/bootstrap-accounts.sh` | idempotent default accounts (`test/test`, `VTSTech/VTSTech` — change them) |
| `scripts/pi-setup.sh` | Pi: `docker load` the release images + qemu binfmt check |
| `scripts/make-pi-bundle.sh` | build the Pi deployment zip from local arm64 images |
| `tools/reset-password.sh` | set a realm account's password (no upstream endpoint exists) |

## Why no PvPGN

`realmd` replaces bnetd + d2cs + d2dbs **and** the game-traffic ingress in one static
binary, speaks the same wire protocols, stores chars in Postgres, and cross-compiles to
arm64 in seconds. PvPGN is GPL, adds three daemons and its own char-store format — and
still requires a D2GS underneath, which is exactly the part this stack already provides.

## Known issues / status

See [docs/PHASE1.md](docs/PHASE1.md) (§ risks) and [UPSTREAMS.md](UPSTREAMS.md). Highlights:

- The native GS has an upstream **admission shortfall above 1 concurrent game**
  (~half of parallel creates refused). This repo pins `D2GS_MAX_GAMES=2`.
- gs-native's fleet id derives from container hostname: **after recreating the GS
  container, go through `down`/`up`** (up.sh does) or creates route to a dead fleet entry.
- The clientless verifier's probe is unreliable under qemu emulation (arm64) — real
  clients are the source of truth; `ENTERED the world clients=1` in the gs-native log is
  the ground-truth line.

## Credits & upstream

- [jaenster/d2-dedicated-server](https://github.com/jaenster/d2-dedicated-server) — realmd,
  d2gs-native, the compose stack (MIT). Pinned: `b661cac`.
- [VTSTech/D2VP-QoL](https://github.com/VTSTech/D2VP-QoL) (`linux` branch) — `d2linux`, the
  open-source native port of the 1.14d engine; the Phase 3 track replaces the Mach-O with
  decompiled source (MIT).
- [pvpgn](https://github.com/pvpgn/pvpgn-server) — protocol reference.

Diablo® II and Diablo® II: Lord of Destruction® are trademarks of Blizzard Entertainment.
This is an unofficial, fan-made project, not affiliated with or endorsed by Blizzard.

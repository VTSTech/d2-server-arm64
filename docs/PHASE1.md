# Phase 1 — Wine-free playable realm (d2gs-native bridge) — log

Date: 2026-11-27. Status: **x64 complete — real-client test pending (user)**.
Plan: [plan.md](plan.md). Phase 0: [PHASE0.md](PHASE0.md).

## Result

`docker compose --profile native up -d` in `d2-dedicated-server/deploy` (with
`compose.override.yaml`) brings up the private realm **with zero Wine**:

- **realmd** — BNCS :6112, embedded game edge :4000, health/admin :18080.
  Advertises realm + game at `192.168.0.16` (LAN IP).
- **gs-native** — the macOS i386 Mach-O engine running headless, no Wine, no Xvfb.
  Publishes to the realm store, hosts games (`QSERVER running=1 on :4000`).
- **redis** (sessions/fleet) + **postgres** (accounts/chars, now on a real volume).

Verified: clientless e2e `2/2 rounds clean` — login → charlist → charlogon → create-game →
join → token → world entry (`CreatePlayer`, `LoadAct`, `units=37`). Accounts persist across
restarts. Old PvPGN/Wine containers removed.

## Deploy shape (compose.override.yaml, this host)

- `REALMD_REALM_ADDR` / `REALMD_GAME_ADDR` = **192.168.0.16** — advertised to clients; never 127.0.0.1.
- `REALMD_ADMINS=VTSTech` — admin API/web UI at http://192.168.0.16:18080 (log in with the realm
  account's own password; bearer token also works: `realmd-local-admin`).
- `D2GS_MAX_GAMES=2` — upstream has a documented admission shortfall above 1 concurrent game
  (~half of parallel creates refused, `native-vs-wine.md`); single-client play fully green.
- `postgres.volumes: pg-data:/var/lib/postgresql/data` — **upstream declares the volume but never
  mounts it**; without this, accounts/chars wipe on every `down`.

## Debug findings (for the record)

1. **Stale fleet entries**: gs-native's gsid = FNV over container hostname+port → recreating the
   container changes the gsid; the old entry stays in redis AND realmd's in-memory fleet → creates
   routed to the corpse (`gs N did not answer in time` → 0x20). Fix: clean `down`/`up` (wipes redis,
   keeps PG volume), don't just `restart` realmd after swapping GS containers.
2. **The readiness probe seats the round's char** (stress-e2e probes with the same account/char);
   a probe game lingering in "waiting" holds the char lock → the round's create refused
   (`character X is held by game:N`). Self-inflicted only when the probe can't confirm; on a clean
   stack the probe confirms on attempt 1 and stops.
3. **Upstream compose gap**: postgres had no volume mount (fixed in our override, see above).
4. The old `realmd-data` volume is a leftover from a previous era (holds an old `/data/bnftp` dir,
   not a PG cluster) — left untouched; PG now uses `pg-data`.
5. Diagnostics that worked: gdb watchpoints (Phase 0 pattern), `docker export` + engine logs
  (`game/logs/D2*.txt`), tcpdump via `--network container:` (needs `--cap-add NET_ADMIN,NET_RAW`),
  and `compose.e2e.yaml`'s CI topology for A/B testing (its images + fixed subnet pass — used to
  prove the images/source were never the problem).

## Known limitations (upstream, not ours)

- `D2GS_MAX_GAMES > 1` admission shortfall (upstream, unresolved).
- Real-client charlist display was a known open item in the handoff — **pending user field test**.

## Client connection (for the field test)

- Realm list server: `192.168.0.16` (port 6112; game traffic :4000 must also be reachable).
- Accounts: `test/test`, `VTSTech/<password>` (admin), or create your own via the web UI.
- The D2VP client must report patch family `vb:14` → mapped to engine `1.14d` in compose.

## Next

- User field test (real client, charlist, game play) — the Phase 1 exit gate.
- Phase 2: package (systemd/compose polish), or Phase 3 d2linux server track; arm64 pass later per plan.

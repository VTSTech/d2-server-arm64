# Plan: a private, open-source Diablo II server, native on Linux x64 then Pi arm64

Status: draft for review. Date: 2026-11-27.
Supersedes the first draft (which assumed no native port existed — it does, on `D2VP-QoL` branch `linux`).

## 0. Decisions locked in

- **"Native on arm64"** = runs without Wine is the near bar; true arm64-native is the stretch.
  → We ship on x64 first, Pi arm64 second (Pi via qemu-i386 is acceptable for v1).
- **Order:** Linux x64 first, then Raspberry Pi arm64.
- **v1 outcome:** a **playable private realm soon**. The fully-open-source native engine is the
  destination, but Phases 1–2 get us playing; Phase 3 is the real port, already underway.

## 1. Goal and constraints

**Goal.** A private Diablo II realm we control, open-source / reverse-engineered, that runs
**natively on Linux x64 and arm64** — no Wine.

**Hard constraints.**

- No Wine. Prior attempts die at D2GS; Wine's process tree exhausts this host
  (3 cores, 9.2 GiB RAM, no swap).
- Prefer **completely open source, reverse-engineered** server source.
- Build and run on **x86_64 and aarch64**.
- Private closed realm (server-side characters) for v1; open-BNet is a stretch.

## 2. What already exists (verified on this host)

| Source | License | What it gives us | Role |
|-|-|-|-|
| **`D2VP-QoL` branch `linux`** (`d2linux`) | MIT | **A native Linux ELF port already in progress**: SDL3 host + Win32→POSIX shim, game logic i386. Milestone **M2 round 3** (MPQ file routing), field-proven on the owner's VM. Contains the full server engine (`Fog/Src/QServer`, `D2Game/GAME/Server.cpp`). | **The primary vehicle.** This is the open-source native track. |
| `D2VP-QoL` branch `main` | MIT | 1.14d decompiled + Vanilla+ QoL; 32-bit PE; shared-stash server logic in `Source/D2Game/PLAYER/VanillaPlusStash.cpp`. x64 cast work landed upstream (907 casts left, all 464 files compile x64). | Source of the decomp + QoL; x64 prep. |
| `redivivus/` (upstream) | MIT | The clean decomp `D2VP-QoL` forks. 60.7% byte-identical. | Upstream of the fork. |
| `d2-dedicated-server/` | MIT | Runs the **macOS i386 Mach-O** as a headless GS via a Zig loader — no Wine, 1 process, ~22 MiB RSS. arm64 via qemu-i386. | **Fallback / bridge** if `d2linux` server path stalls. |
| `D2VP-D2GS/` | MIT | PvPGN + Wine D2GS; documents the 39 `d2server.dll` patches, D2Game relocation, the shared-stash 0x4F hook. | RE reference; Wine path we're leaving. |
| `pvpgn/pvpgn-server` | GPL-2.0 | bnetd/d2cs/d2dbs; `feature-d2gs`/`feature-multigs` branches. | Realm half only — **does not replace D2GS**. |
| `d2-114d-mac/` | — | `DiabloII_macho` (Mach-O i386), game data. | Binary for the fallback loader. |
| `r2-portable.zip` | — | Working radare2 (system r2 is broken: missing `libr_util.so`). | RE tooling. |

**Key insight:** the "fully open-source + native" server is not hypothetical — it is
`d2linux` on your `linux` branch, currently at M2 (offline single player). The gap to a
*server* is: (a) finish the offline milestones, (b) build the **server** configuration of the
same engine (CONNECTIONTYPE_SERVER) and a **headless** host (no SDL/graphics/audio), (c) wire it
to a realm. The `d2-dedicated-server` loader is the proof that the *same engine* runs headless
on Linux today — `d2linux` is the open-source route to the same place.

## 3. Target architecture

```
   client (D2 1.14d / D2VP)
         │  :6112 bnet
   ┌─────▼─────┐
   │  realmd   │  login / char select / create-join   (d2-dedicated realmd, or PvPGN native)
   └─────┬─────┘
         │  game traffic :4000
   ┌─────▼─────┐
   │   D2GS    │  the game server — the hard part
   └─────┬─────┘
         │
   char / ladder store (file, or redis/pg)
```

Two interchangeable D2GS builds behind one realm protocol:

- **D2GS-A (bridge, near-term):** `d2gs-native` Mach-O loader — works today, Wine-free.
- **D2GS-B (destination):** `d2linux` server build — open source, native ELF, no loader.

## 4. Phases

### Phase 0 — Environment and baseline

1. Working r2: extract `r2-portable.zip` to its own dir; run via `r2.sh` (sets `LD_LIBRARY_PATH`).
   Do not use `~/.local/bin/radare2` (broken libs).
2. Install `qemu-user-static` (for arm64); verify `qemu-i386` runs a trivial i386 ELF.
3. Record resource baseline (`free -h`, `nproc`, cgroup).
4. Check out `D2VP-QoL` branch `linux`; init the SDL3 submodule; build `d2linux` (i386,
   multilib) and run `--smoke` + `--mpq-check` to confirm the M2-R5 state on this box.

Exit: r2 works; qemu-i386 works; baseline recorded. **`d2linux --smoke` NOT green** — the
committed `linux` branch is mid-M2: all 318 TUs compile but the link is blocked on 28 undefined
globals from the deliberately-excluded `globals.cpp` closure (the next rung, not on the branch).
See `PHASE0.md`. This re-sequences the plan: **Phase 1 (bridge) is now the critical path to a
playable realm**; Phase 3 (`d2linux`) resumes when the branch advances or we do the globals rung.

### Phase 1 — Wine-free playable realm (D2GS-A bridge)

Goal: a real client logs in and plays, **zero Wine**, on x64.

1. `zig build d2gs-native` in `d2-dedicated-server`; `--dry-run` against
   `d2-114d-mac/DiabloII_macho` (works on any host; validates the load path).
2. Bring up `deploy` with the `native` profile (realmd + gs-native + redis + pg).
3. Verify the `handoff.md` checklist: account/login, ToS + `bnserver-D2DV.ini` via BNFTP,
   version check, realm logon, charlist, create/join, world entry.
4. `stress-e2e` to green (note the `--no-compress` gotcha).
5. Real client test. Known open item: real client's charlist may not display though server
   answers it — diagnose/document.
6. arm64: run the image under qemu-i386 (or on a Pi with binfmt); same e2e green.

Exit: real client creates/joins/enters world on x64 and arm64, no Wine.

### Phase 2 — Make the realm layer open and native

1. Keep `d2-dedicated-server`'s Zig realmd, or switch to natively-built PvPGN — decide by
   feature gap (closed realm, ladders, char format).
2. Pin game files (md5 set in `D2VP-D2GS/gamefiles/`, or the stripped set from
   `d2-dedicated-server`). Do not use the retail `D2_MPQ` set.
3. Package as one `docker compose up` / systemd, env-var config, no Wine image.

Exit: one-command bring-up, data survives restarts, arm64 image builds.

### Phase 3 — True-native open-source engine (D2GS-B, the destination)

Goal: a D2GS compiled from open source to a **native ELF**, no loader, no emulation.

`d2linux` already proves the game logic runs on Linux i386 (M2). The server is the same
engine in a different mode. Work:

1. **Finish the offline ladder** on `linux` (M2→M3: playable offline single player). This
   validates the shim (sockets, threads, file/MPQ, crash) that the server also needs.
2. **Add a headless host mode.** The server never reaches AGL/audio/video; add a `d2linux`
   host variant with no SDL window — reuse `d2-dedicated-server`'s import map (which imports
   must bind vs. stay thunks) and its `QSERVER_*` host loop (`tickGames`, forced
   `QSERVER_DispatchAndCleanup`).
3. **Select the server connection type.** The host path is "one integer":
   `geClientConnectionType = CONNECTIONTYPE_SERVER (0)` instead of SINGLEPLAYER (1). The
   `mac-tcpip-host-path.md` doc proves the shape on the Mac build; the same globals exist in
   `Source/` (`geClientConnectionType`, `QSERVER_CreateAndInit`, `pfModes_*`).
4. **Bind to the realm.** Make D2GS-B speak the same redis/realmd protocol as D2GS-A so it
   drops into the Phase 1/2 stack unchanged.
5. **64-bit (stretch).** Upstream has reduced pointer-width casts to 907 and all 464 files
   compile x64; a 64-bit `d2linux` (x86_64 + aarch64, no qemu) is the final form. Large;
   stage after the i386 server works.

Exit: D2GS-B builds to a native ELF, hosts a game a real client joins, x64 native; arm64 via
qemu (i386) or native (64-bit).

### Phase 4 — Harden and operate

- Concurrency: raise `D2GS_MAX_GAMES` beyond 1 only after the admission shortfall in
  `native-vs-wine.md` is understood.
- Persistence, backups, observability (`docs/OBSERVABILITY.md`, `PERFORMANCE.md`).
- Shared stash (D2VP `VanillaPlusStash.cpp`): the `linux`/server build can host it natively —
  no DLL hook needed (the hook exists only because the Wine D2GS can't be rebuilt). Defer
  until D2GS-B is stable.

## 5. Open-source / license posture

- `D2VP-QoL`, `redivivus`, `d2-dedicated-server`, `D2VP-D2GS` are MIT; PvPGN is GPL-2.0 (keep
  it a separate process, or accept GPL for the realm layer).
- No Blizzard source included; the Mach-O and MPQs are the user's own game data. Reuse
  `d2-dedicated-server/LEGAL.md`'s abandonware/interop stance.
- `d2linux` (MIT, clean-room RE for interoperability) is the strongest open-source footing —
  and it is *ours*.

## 6. Risks

- **`d2linux` is at M2 (offline), not M5 (networking).** The server needs M5-class sockets +
  the server mode. Mitigation: Phase 1 (bridge) gives a playable realm now; Phase 3 advances
  `d2linux` incrementally behind it.
- **64-bit is large** (907 casts + x86 ABI). Mitigation: ship i386 server first; 64-bit is a
  research track.
- **qemu-i386 on arm64 is not "native."** Acceptable for v1 per your decision; 64-bit is the
  only literal-native arm64.
- **D2GS-A depends on Blizzard's Mach-O** — Wine-free and open-tooling, but not open logic.
  A bridge, not the destination.
- **This host** (3 cores / 9.2 GiB) is fine for a private realm of a few players; not public.
- **Client charlist display** quirk may be unfixable server-side.

## 7. Immediate next actions (Phase 0, no decisions needed)

- [ ] Extract `r2-portable.zip`; verify `r2.sh`; use it for all RE.
- [ ] Install `qemu-user-static`; verify `qemu-i386` on a test i386 ELF.
- [ ] `git checkout linux` in `D2VP-QoL`; init SDL3 submodule; build `d2linux` (i386);
      `./build-i386/d2linux --smoke` and `--mpq-check` green.
- [ ] Record resource baseline.
- [ ] In parallel: `zig build d2gs-native` + `--dry-run` against `DiabloII_macho`; capture the
      import-resolution report (this is the bridge's feasibility gate).
---

## Phase 2 status (2026-11-27) — DONE

- **Realm decision: keep the Zig realmd** (rationale in README.md).
- **Repo-ified**: git repo, README, UPSTREAMS.md (pins: d2-dedicated-server b661cac, D2VP-QoL
  linux 930302f), scripts (up/verify/down/backup/bootstrap-accounts), tools (reset-password).
- **Game data pinned**: `d2-dedicated-server/game-data/mac/d2-1.14d-minimal-mac.tgz`
  (sha256 `9fb67ea5...`, file dates match the user's own install — provenance = own data);
  Dockerfile patched to bake LOCAL game data, no mirror dependency.
- **arm64 images build**: `deploy/compose.arm64.yaml` overlay → aarch64 realmd (2.3MB, boots
  under qemu-aarch64) + arm64-labeled gs-native (engine stays i386 for the Pi/qemu path).
  Compose's builder handles --platform (no buildx CLI needed).
- **One command**: `scripts/up.sh` (deterministic down→up, health wait, account bootstrap),
  `scripts/verify.sh` (clientless e2e round), `scripts/backup.sh` (pg_dump).
- **Known**: stress-e2e's readiness probe transiently seats+leaves, can steal the round char's
  seat-lock for ~20s (upstream clientless quirk) — verify.sh may need one retry after idle.
  Real clients are unaffected (field-tested: login + charlist + game create ✓).

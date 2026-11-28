# Phase 0 — progress log (COMPLETE)

Work folder: `this repo` (will become a repo once something works).
Plan: [plan.md](plan.md). Started 2026-11-27.

## Final state: ALL GREEN

- `d2linux` (i386 native ELF) **builds, links, and passes the full smoke**:
  - `user32 self-test OK`, `ddraw self-test OK`,
    `mpq self-test OK (missing-MPQ clean null + fixture open/read/close + case-fold boundary)`,
    `smoke OK (3 frames, dummy video/audio)`, exit 0.
- `d2linux --mpq-check` against the real install: 5/7 retail MPQs open (absent ones boot-tolerant), `patch_d2.mpq OK` through the case-fold.
- `d2gs-native --dry-run` PASSES against `DiabloII_macho` (bridge feasibility proven).

## Done

- Work folder + plan; portable r2 6.1.5 in `tools/` (system r2 broken — missing `libr_util.so`).
- Zig 0.16.0 in `toolchain/`; `d2gs-native` built; `--dry-run` green (626 imports = 230 host + 396 thunks).
- Deps installed (user ran sudo): multilib, `qemu-i386` 10.2.1, SDL3 dev libs.
- `D2VP-QoL` branch `linux` cloned to `d2vp-qol/` (commit `930302f`); SDL3 submodule (`release-3.4.18`).
- **Merge-conflict markers fixed** in `Redivivus/d2_crt_impl.cpp` + `Redivivus/d2_crt_support.cpp`
  (`support/` vs `Redivivus/` include paths; kept HEAD). After this all 318 TUs compile.
- **Globals rung done by us** (was the blocker): 28 undefined symbols resolved —
  20 verbatim string globals + `lpDefault` added to `platform/linux/d2_linux_globals_step1.cpp`
  (weak, verbatim from `globals.cpp`); `MISC_OperatorNewShim` moved to `Game::Main` namespace;
  `3rdparty/crashy/Report.cpp` + `Source/globals/crashy.cpp` added to the slice (`platform/linux/build.cmake`).
- **Heap-placement bug found and fixed** (see below) → smoke green.

## The heap-placement bug (root cause of the smoke failure)

Symptom: `SFileOpenFileEx("d2vp_fix.txt")` on the fixture returned "not found"; `SFILE_SearchHashTable`
was never reached. Trace: gdb watchpoint + walk disasm showed the TSList walk's SIGNED end-of-list
check (`pNext <= 0`, `cmovs`) classifying a LIVE record pointer as the end marker.

Root cause: retail x86 user space ends at 2 GB, so Storm's TSList encoding relies on pointers being
positive (`~(int)&terminator` = negative end marker). The shim's `d2_mmap_64k_aligned` used
`mmap(NULL)`, and this kernel places mappings in the 3 GB region (`0xf6ba0088` — high bit set =
negative) → Storm's heaps (via `SMEM_AllocateHeap`'s VirtualAlloc ladder) got high addresses →
every archive search saw an "empty" list. The owner's box mapped lower, so it passed there.

Fix (host-side, `platform/linux/d2_linux_shim_win32.cpp`): `d2_mmap_64k_aligned` now prefers a
bumping low cursor (`0x58000000` upward) under `MAP_FIXED_NOREPLACE`, falling back to the kernel's
choice only if the low window is exhausted. Also deterministic run-to-run. Comment in the code
explains the encoding rationale.

## Notes / gotchas

- `qemu-i386` can't run `d2gs-native` (it's a 64-bit host ELF; qemu is for the i386 game code).
  On this >4 GiB host the loader's 32-bit fixup slots can't be written (`fixups skipped`), so a
  real bridge run needs a 32-bit host/container or qemu around an i386 build.
- gdb on PIE i386: symbol breakpoints slide correctly; raw addresses need base+off
  (base deterministic 0x56555000 under gdb, ASLR off).
- Resource baseline: 3 cores, 9.2 GiB RAM, no swap.

## Next: Phase 1 — Wine-free playable realm (d2gs-native bridge)

Bring up `d2-dedicated-server/deploy` with the `native` profile (realmd + gs-native + redis + pg),
verify the handoff checklist, `stress-e2e` to green, then a real client.

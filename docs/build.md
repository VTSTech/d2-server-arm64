# Building the images and the verifier

Everything cross-compiles with zig — no emulation needed for compilation. The pinned
upstream (see [UPSTREAMS.md](UPSTREAMS.md)) is cloned beside this repo as
`d2-dedicated-server/` at commit `b661cac`, and this repo's `deploy/dockerfile.patch` is
applied on top (it adds realmd cross-target args and local-first game data).

## One-time setup

```sh
git clone https://github.com/jaenster/d2-dedicated-server
cd d2-dedicated-server && git checkout b661cac
git apply ../d2-server-arm64/deploy/dockerfile.patch
mkdir -p game-data/mac && cp /path/to/d2-1.14d-minimal-mac.tgz game-data/mac/
#   ^ the stripped headless tree from YOUR OWN install (upstream tools/make-minimal.sh
#     builds it; the file dates/sha in the release notes identify the pinned copy)
```

## Images

```sh
# x86_64 (the usual deploy shape)
docker compose -f deploy/compose.yaml --profile native build realmd gs-native

# arm64 (Pi) — zig cross-compiles; only the alpine gamedata step runs emulated
cp ../d2-server-arm64/deploy/compose.arm64.yaml deploy/
docker compose -f deploy/compose.yaml -f deploy/compose.arm64.yaml --profile native \
  build realmd gs-native
```

Notes:
- BuildKit required (`DOCKER_BUILDKIT=1`) — the plain legacy builder cannot parse
  `$BUILDPLATFORM`.
- `docker pull --platform linux/arm64` is ignored by some daemons; for arm64 redis/postgres,
  resolve the arm64 digest via the registry API and pull `image@sha256:...` (see
  `scripts/make-pi-bundle.sh`'s checks).
- An arm64 build overwrites the shared `:latest` tag — retag (`:arm64`) and rebuild x86
  afterwards; both builds are cached, so restoring is instant.

## Verifier binaries

```sh
export PATH=/path/to/zig-0.16.0:$PATH
zig build stress-e2e                            # x86_64 → bin/stress-e2e-x86_64
zig build -Dtarget=aarch64-linux-musl stress-e2e  # → bin/stress-e2e-aarch64 (vendored)
```

## Game data provenance

The baked tree in the release images is the stripped headless subset (media archives
emptied) assembled by upstream's `tools/make-minimal.sh` from a legitimately owned
install. Its sha256 is pinned beside the artifact; file mtimes match the source install.

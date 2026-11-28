# Legal / disclaimer

## No game data, no Blizzard code

This repository contains **no Diablo II game files and no Blizzard code**. The game engine
(`DiabloII` Mach-O) and the MPQ archives are loaded from **your own legitimately owned
installation** at runtime; the pre-built images likewise embed only a stripped, headless
subset of that data (media archives emptied). You are responsible for complying with the
Diablo II EULA and applicable law in your jurisdiction.

## Reverse engineering

The addresses, offsets and struct layouts used by the upstream projects were obtained by
reverse engineering for the purpose of **interoperability** (running the binary's own
server engine in a dedicated configuration). No Blizzard source code is included anywhere.

## Trademarks / affiliation

Diablo® II and Diablo® II: Lord of Destruction® are trademarks and/or copyright of
Blizzard Entertainment, Inc. This is an unofficial, fan-made project, not affiliated with,
endorsed by, sponsored by or supported by Blizzard Entertainment.

## No warranty

The code is provided "as is", without warranty of any kind. Use at your own risk.

## Licenses of included components

- This repo's orchestration: MIT (see LICENSE).
- `jaenster/d2-dedicated-server` (realmd, d2gs-native): MIT.
- `VTSTech/D2VP-QoL` / `jaenster/redivivus` (decompiled engine source): MIT.
- Vendored `tools/xsha1.py`: the Battle.net broken-SHA-1 variant, reimplemented from the
  MIT upstream implementation, validated against realmd's own hash.
- `apps/realmd/assets/`: the ToS text and realm ini that the game server itself serves to
  connecting clients (shipped by the MIT upstream repository).

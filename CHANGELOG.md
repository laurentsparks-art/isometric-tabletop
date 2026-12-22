# Changelog

## 0.1.3 - 2026-12-22

- Draws OGM's pit tag (`&`), which rendered as nothing at all: a hole one tile deep, its far sides cut from the skin's own wall block and its bottom from the skin's own floor, in shade. Pits side by side are one hole. A hidden pit is still ordinary floor in what OGM sends a player, so nothing new is revealed.
- A creature standing in a pit is drawn down in it. One that flies stays level with the floor.
- No artwork was added and no approved source hash changed. Works with all 27 skins, in all four rotations, under fog and the dim tint.

## 0.1.2 - 2026-12-20

- Draws OGM's mirror canyon tags, which rendered as holes: the drop (`_`) as a dark void with cliff faces in the skin's rock colour, a found unseen platform (`=`) as the drop under a faint cyan see-through floor, a found unseen wall (`*`) as a faint wall over its ground, a mirror wall (`%`) as the skin's wall silvered with glints, and a mirror pool (`:`) as the skin's water turned dark glassy water with a sky sheen and a silver shore. OGM sends `=` and `*` to players only once their party has found them, so nothing new is revealed.
- Tokens on or beside a mirror pool, or in front of a mirror wall's visible face, are reflected into it: a flipped, faded copy clipped to the mirror.
- Every look is built from each skin's existing floor, wall and water with shaders and procedural drawing. No artwork or approved source hash changed. Works in all four rotations, under fog and the dim tint.
- The renderer is rebuilt with Godot 4.7.2. `release:audit` checks the rebuilt `index.pck`, `index.html` and `runtime.json` against the recorded checksums and keeps every other runtime file pinned to the approved bytes.

## 0.1.1 - 2026-12-16

- Removed the Windows-only manifest restriction. Tested on Windows with ODM 0.28.1 and Linux with OGM 0.47.0. macOS compatibility is expected but untested.
- QA scripts follow current hosts: a walk is confirmed by a second tap on the same tile, and a fight ends with one of the host's outcomes (`truce`).
- `npm run package:addon` names the ZIP after the manifest version.

## 0.1.0 — 2026-10-18

- Optional sandboxed Godot board view using ODM API v1; no gameplay server or permissions.
- 27 approved skins, original pixel artwork, standees and upright token names.
- Four-way animated rotation, north arrow, global-audio-aware swish, pan/zoom and reduced motion.
- Authorized fog, reachability, shared drawings, tile/token interaction and host action-ring anchors.
- Prebuilt single-thread Web export and independently reproducible source/build tooling.

Known: measurement/advanced targeting/private pictures use Board. Requires official ODM 0.28.1; PR #399 supplies the framework support. Windows Chrome verified; other platforms and desktop unverified. Published at https://github.com/laurentsparks-art/isometric-tabletop/releases/tag/v0.1.0.

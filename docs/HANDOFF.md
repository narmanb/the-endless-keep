# Phase 2 handoff

- Branch `develop/endless-keep`
- Verified playable commit `383d35a601c7182906c31c114df1f41aaa968627`
- Reference `narmanb/the-unwritten-path` at `71c3752ba4019ed105fc6db8639972906f2d3c63`
- Next phase is **3 · Dungeon generation and navigation** on **Sol 6.2 High**.

## What landed

Last Hearth, Gatehouse and Dry Cistern are the visual samples. The other three rooms use the shared kit with lighter dressing. The same playable route still leads to the Oath Token and back. Look for the gold broken sun at checkpoints.

- `game/art/` builds the eight-tile pigment atlas, indexed masonry, props, room lighting, baked contact masks, sky, fire and dust.
- `game/world/barracks.gd` and `barracks_layout.gd` compose the rooms. The cistern is now 12 m wide and 10.5 m tall. Stable IDs, Z boundaries and v1 checkpoints carry over.
- `game/ui/interface.gd` centers the reticle on the camera ray and outlines the HUD.
- `tests/gallery.gd` captures world and HUD views. The [art bible](ART_BIBLE.md) compares the running donor and three playable spaces. [Provenance](ASSET_PROVENANCE.md) records the two reference screenshots and the original runtime work.

## Verification

Godot 4.7.2 on Linux. All 46 smoke checks passed headlessly and with Compatibility OpenGL on Mesa llvmpipe. The test traverses the closed gate, token, both checkpoints, backtracking, pause, settings and reload. Controller and multitouch events are synthetic. Run the last two commands with a graphics display.

```sh
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 1152x648 tests/smoke.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 1152x648 --script res://tests/gallery.gd
```

The pinned donor rendered at 320 × 180 with Painted, Close Grain and Ground Original. Inspected moving frames for the three Keep samples at 180p and 360p. On a 1280 × 576 window the settings button produced 400 × 180, 800 × 360, 1200 × 540 and 1280 × 576. Checked the touch overlay at 125% scale. Real Android input, Windows, exports and device frame pacing remain unverified. Fine nearest-sampled detail can shimmer during motion. Contact masks approximate shadows and the courtyard stairs are decorative.

## Start Phase 3

Read [phase status](PHASE_STATUS.md), [architecture](ARCHITECTURE.md) and the [master plan](MASTER_PLAN.md). Replace the fixed Z chain with a validated, seeded graph. Keep the three sample compositions and sanctuary stable. Current room dressing and shader light positions use world coordinates. Transform these together with collision, socket directions and spawns when rotating a template. Update the capture poses and walk tests to follow stable IDs. Preserve old checkpoints through an explicit layout migration or the v1 path. Validate reachable keys, objectives and return routes, then add the discovery map and repeatable multi-seed tests. Stop at the next requested gate.

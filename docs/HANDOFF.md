# Phase 6 handoff

- Branch `develop/endless-keep`
- Barracks milestone `c6b5d64ec94d835b3ee5c6f73e5a38f8108f4f4a`
- Playable commit `a4c3f160350e9490158848691fed3b1e2226bd06`
- Next phase is **7 · Dungeon laws and safe variation** on **Sol 6.2 High**.

## What landed

New Game includes Last Hearth, twelve Forgotten Barracks rooms and two optional **three-room prototypes**. Continue keeps the saved geography. The [route guide](GENERATION.md) covers the belfry, hidden reliquary, deserter cache, enlarged Watch Post and the Oath Token gate in Counterweight Hall. [Art bible and captures](ART_BIBLE.md) and [asset provenance](ASSET_PROVENANCE.md) record the original work.

- `game/world/belfry.gd`, `game/art/barracks_kit.gd` and `game/world/barracks.gd` add the bell sequence and Bellheart, sun inlays, armament displays, candle shrines, arena and optional Sentry Ward encounter.
- `game/world/wings.gd`, `game/art/tide.gdshader`, `game/art/combat_models.gd` and `game/combat/` add wading, the Blind Chorister, the revolving Index, the Censor, creature poses, material batching and synthesized ambience. The Cathedral and Archive need more routes, encounters and pacing work. Hollow Village and Inverted Keep remain unbuilt.
- `game/world/expedition_layout.gd`, `barracks_layout.gd`, `game/keep.gd`, `game/ui/interface.gd`, `game/progression/journal.gd` and `game/persistence/checkpoints.gd` connect the puzzles, rewards and map. Checkpoint v3 accepts layout v1 through v4. Keep earlier graphs and gate requirements intact.

## Verify

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --script tests/atmosphere.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 1152x648 --script res://tests/gallery.gd
godot --path . --fixed-fps 60 --resolution 800x450 tests/combat.tscn -- --seed=314159 --capture-combat
```

Linux Godot 4.7.2 passed 516 generated seeds, all 16 representative walking routes, 11 atmosphere and puzzle checks, 132 navigation and input checks on seed 314159, and 72 combat and progression checks. The movement suite isolates navigation by disabling combat. Combat tests stage individual encounters with simulated controls. The rendered combat test and 180p/360p gallery ran on Compatibility OpenGL using Mesa llvmpipe and dummy audio. The tests cover audio samples and logic. Audible balance, pacing through an uninterrupted live expedition, real phone and controller input, performance and platform exports remain unverified.

## Start Phase 7

Integrate two laws with costs, gameplay explanations, persistent state and combination tests. Silence can use the Cathedral’s splash detection. Passage needs a prevalidated optional link. Retain every discovered route, original retreat path, required gate and quest item. See the [master plan](MASTER_PLAN.md).

# Phase 3–4 handoff

- Branch `develop/endless-keep`
- Verified Phase 3 implementation `7f94da96bf483909d1ab26cf8079aeec36c24b8a`
- Verified Phase 4 playable implementation `1696195762d3dc3ead1572c5631257bca61c327f`
- Next phase is **5 · Sanctuary, inventory and progression** on **Sol 6.2 Medium**.

## What landed

- `game/world/expedition_layout.gd` persists a twelve-room seeded graph with an Iron Key branch, a loop, a hidden reliquary and a shorter return route. `barracks.gd` assembles oriented rooms and collision-backed passages. `game/ui/automap.gd` distinguishes visited rooms, unexplored neighbors, open and closed passages, and locks. [Generation guide and map capture](GENERATION.md)
- `game/combat/` owns weapon timing, stamina, guard, dodge, damage, bolts, draughts, four creature archetypes, the Counterweight Hall trap and original procedural effects. `game/art/combat_models.gd` builds the blade, shield and creature silhouettes. The hearth tender gives directions. The Warden guards the Oath Token. [Combat guide and rendered Warden](COMBAT.md)
- `game/persistence/checkpoints.gd` keeps graph decisions, map discovery, gate states, pickups, defeats, health and remaining supplies in the checkpoint. Version one saves restore the original route and spawns. Last Hearth restores health and supplies. Watch Post saves remaining supplies. Death resumes the last checkpoint.

## Verification

On Linux with Godot 4.7.2, a clean staged tree passed 516 generation seeds across 16 graph layouts, all 83 navigation and persistence checks, and all 32 combat checks. The route smoke passed headlessly on a seed representative of each graph layout. Combat passed on eight additional seeds. Rendered Compatibility OpenGL runs covered both the navigation route and the combat test. The capture script also verified the two world render heights and independent HUD after room transforms. The GL checks used Mesa llvmpipe and dummy audio.

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 1024x576 tests/combat.tscn -- --seed=314159 --capture-combat
```

The navigation smoke disables combat to isolate collision, layout and save regressions. The combat smoke uses live encounters with repeatable staging and simulated input. Real Android touch, physical controllers, audible mix, Windows and hardware performance need playtesting. The short expedition is a systems slice. The 10–20 minute target still needs content and combat pacing work. Foes use local detours and stay in their assigned rooms.

## Start Phase 5

Use the existing two checkpoints and stable item and creature IDs. Replace the simple supplies and objective labels with inventory, equipment, upgrades and hub interactions. Maintain checkpoint compatibility for both the original route and the seeded graph. Define death consequences and progression retention across the expedition and sanctuary, then verify a discover–fight–loot–return–upgrade–repeat loop.

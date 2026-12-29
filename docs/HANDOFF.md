# Phase 5 handoff

- Development branch `develop/endless-keep`
- Phase 5 playable commit `628973eaec0f9bd22b1725e1769eac9366b8e2f8`
- Next phase is **6 · Content production and atmosphere** on **Astra 6.3 High**.

## What landed

Last Hearth now has a storage chest and Mara’s forge. Defeated creatures drop ember marks. Spend them on the Ash Longblade and tempering, or bank them in the chest. Open the inventory to equip, unequip and inspect gear. Rescue Iven in the Quartermaster’s Stores to unlock Kindled Bolt at Last Hearth. Claim the Oath Token to activate two-way gateway travel and optional re-mustering of ordinary foes.

Checkpoint version 3 stores progression with the existing layout, gate, quest and combat state. Version 1 and 2 saves migrate on load. Death returns the player to Last Hearth, charges half their loose marks and saves the remaining state. Inventory transactions at the sanctuary save immediately. See the [progression guide and forge capture](PROGRESSION.md).

- `game/progression/journal.gd` owns item descriptions, prices, weapon and ability modifiers, advancement state, and seeded loot rewards.
- `game/keep.gd`, `game/ui/interface.gd` and `game/world/barracks.gd` connect the inventory, sanctuary, rescue, death and travel through fixtures and menus.
- `game/persistence/checkpoints.gd` handles the journal migration and validation. `game/combat/` spawns and restores loot and applies equipped weapon bonuses.
- `tests/combat.gd` covers defeating the Warden, gathering marks, saving, purchasing and improving a weapon, storage, rescuing and learning, re-mustering, fighting with the upgrade, death, Continue from a fresh game instance, migration and corrupt journal rejection.

## Verify

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 800x450 tests/combat.tscn -- --seed=314159 --capture-progression
```

Linux Godot 4.7.2 verified 516 generation seeds, 83 navigation checks and 60 combat and progression checks. The headless combat suite also passed on seeds 0, 3 and 9. The 800 × 450 rendered run used Compatibility OpenGL with Mesa llvmpipe and dummy audio. Control events were simulated. Real phone and controller ergonomics, audible mix, Windows exports and expedition pacing remain open.

## Start Phase 6

Use the original castle kit and [art bible](ART_BIBLE.md) to finish the Forgotten Barracks as a coherent playable region. Keep fixture IDs, authored landmarks and checkpoint compatibility as art and content expand. Add environmental storytelling, ambience, encounter variety and a meaningful puzzle before expanding the other regions. Capture the region in play and record provenance.

# Phase 7 handoff

- Development branch `develop/endless-keep`
- Playable commit `4c561cb68c95fe8cc46ab0c748a5d301ac708166`
- Next phase is **8 · Performance, Android builds and QA** on **Sol 6.2 Medium**.

## What landed

Learn Silence at the Drowned Cathedral Font to spend a bolt charge on 12 seconds of quiet movement and attacks. Eight seconds of recovery follow. The HUD shows both timers. The audio accessibility setting restores player feedback while preserving the in-game effect on detection. Enemy warning sounds are unaffected.

Learn Passage at the Apse of Tears. Spend ten loose marks at the blue seal in the nave to open the Chorister’s Vault permanently and reveal it on the automap. The vault is an optional dead end whose side is fixed when a new expedition generates. The Tide Pearl can fund the opening. Checkpoints preserve the learned laws, open passage and discoveries. A world rebuild clears Silence’s timers. Continue preserves layout versions 1–4. The new content appears in layout 5. Continuity, Hunger and Reversal remain future work. [Player guide](LAWS.md)

- `game/world/expedition_layout.gd` validates the new optional link and preserves the older graph formats. `game/world/wings.gd` places the law items, seal and reward.
- `game/combat/arena.gd`, `game/keep.gd` and `game/ui/interface.gd` connect player audio, hearing, input, HUD and persistence.

## Verify

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --script tests/atmosphere.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 800x450 tests/combat.tscn -- --seed=314159 --capture-laws
```

Linux Godot 4.7.2 passed 516 generation seeds, 32 representative walking routes, 11 atmosphere and puzzle checks, 151 navigation checks on seed 314159, and 90 combat checks. The preceding commit also produced 512 layout 4 checkpoints which this build accepted, with identical prior room and link decisions. The navigation suite disables combat, and combat tests stage encounters with simulated inputs. Rendered combat used Mesa llvmpipe and dummy audio. Physical control feel, audible balance and real Android performance remain unverified.

## Start Phase 8

Build and verify the Android debug APK and Windows export, establish performance baselines, and document Galaxy S25 Plus and Retroid checks. Keep the 180p default and compare controls, safe areas, rendering and resume behavior before changing settings. [Master plan](MASTER_PLAN.md)

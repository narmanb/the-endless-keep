# The Endless Keep

An original first-person dark-fantasy dungeon crawler built in Godot 4. Enter the Forgotten Barracks from Last Hearth and explore twelve seeded dungeon rooms beyond the sanctuary. The [visual guide](docs/ART_BIBLE.md) compares the three Phase 2 sample spaces at 180p and 360p.

Open `project.godot` and run the main scene, or run `godot --path .`. Start a new game, raise the Barracks gate, and find the Iron Key on a side path before retrieving the Oath Token at the Watch Post. The token opens a return shortcut. At the Four Arches, follow the hanging sun to the optional belfry and match the marks on the overhead beam for an enduring healing bonus. Save at the Watch Post shrine or backtrack to the Last Hearth marker and interact to save. **Continue** restores your last checkpoint, collected items, opened gates, and discovered map.

The map shows your next objective. With a checkpoint on disk, **New Game** offers a choice of replaying the seed or starting a different route. Either choice replaces the save. Use **Continue** to keep your progress.

After claiming the token, revisit Counterweight Hall to explore the Drowned Cathedral and Infinite Archive prototypes. New expeditions include the laws of Silence and Passage. Continue preserves the layout stored in your checkpoint. [Routes and puzzles](docs/GENERATION.md) · [Dungeon laws](docs/LAWS.md)

| Action | Keyboard and mouse | Controller | Touch |
| --- | --- | --- | --- |
| Move and look | WASD or arrows, mouse | Left and right sticks | Drag left and right halves independently |
| Sprint | Left or right Shift | Left stick click | |
| Interact | E | South face button | ACT |
| Light and heavy strike | Left click, right click or F | RB, RT | Tap or hold STRIKE |
| Guard and dodge | Q, Space | LB, B | GUARD, DODGE |
| Bolt and healing | R, H | X, D-pad Up | BOLT, HEAL |
| Silence | G | D-pad Down | HUSH after learning |
| Inventory | I | Pause menu | Pause menu |
| Automap | M | Y | MAP |
| Pause and resume | Esc | Start | PAUSE and Resume |
| Fullscreen | F11 | Settings | |

Rest at the Last Hearth checkpoint to refill draughts and bolts. Spend ember marks at Mara’s forge, store gear and marks in the sanctuary chest, and learn Kindled Bolt from Iven after his rescue. [Progression guide](docs/PROGRESSION.md) See the [combat guide](docs/COMBAT.md) for enemy tells and recovery. Mobile shows touch controls by default. Desktop lets you enable the touch overlay in Settings. Settings also offers look sensitivity, camera sway, interface scale, and 180p, 360p, 540p, and native world rendering. The HUD renders separately at window resolution.

## Verification

Run the smoke scene from the project directory.

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --script tests/atmosphere.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/impact.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/garrison.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/inverted.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/campaign.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/expedition.tscn -- --seed=180013
godot --headless --path . --fixed-fps 60 tests/expedition.tscn -- --seed=314159
```

For a reproducible in-game run, launch with `godot --path . -- --seed=314159` and select New Game. Continue uses the seed stored in the checkpoint. The seed chooses the route shape, room placements, and dressing. See [generation and navigation](docs/GENERATION.md).

See [phase status](docs/PHASE_STATUS.md) and [handoff](docs/HANDOFF.md) for the implementation gate and platform verification.
For Android and Windows export instructions and device checks, see [Platform QA](docs/PLATFORM_QA.md).

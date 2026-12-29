# Phase 0–1 handoff

**Branch** `develop/endless-keep`

**Verified implementation commit** `be5bf2987656c55ee7e5428c4746d0824ede198b`

**Donor reference** `narmanb/the-unwritten-path` at `71c3752ba4019ed105fc6db8639972906f2d3c63`

The playable foundation includes Last Hearth, five connected Barracks templates, capsule collision, first-person look, a ray-operated gate, the Oath Token, and save points at Last Hearth and Watch Post. Continue restores the last checkpoint, gate and token. Desktop and mobile input use the same player actions, with independent movement and look fingers on touch. The 180p default renders the world through a Compatibility SubViewport while the HUD and menus render in the main window.

## Changed files

- `project.godot`, `game/keep.tscn`, and `game/keep.gd` establish the project, application lifecycle, input routing and settings.
- `game/player/`, `game/world/`, `game/presentation/` and `game/ui/` implement movement, room templates, interactions, the render target and menus.
- `game/persistence/` stores versioned checkpoints and preferences. `game/combat/` provides temporary intent feedback.
- `tests/smoke.tscn` and `tests/smoke.gd` exercise the slice.
- `docs/` contains the supplied plan, architecture, donor inventory, art notes, asset provenance and phase status.

## Verification

On Linux with Godot 4.7.2, ran startup and all 46 smoke assertions from a clean archive of the implementation commit. The smoke scene walks the full collision route, checks the closed and raised gate, collects the token, saves at both checkpoints, backtracks to Last Hearth, reloads into a fresh scene and rejects a truncated checkpoint. It also tests controller axes and multitouch input with synthetic events.

```sh
godot --headless --path . --quit-after 10
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
```

A separate X11 run using the Compatibility renderer on Mesa llvmpipe rendered the title and gameplay. Native keyboard and mouse input started a run, walked to the gate, raised it, and entered the Armory. Donor startup was checked headless from a scratch snapshot. Android and Windows exports, real Android touch, and hardware performance are pending. Export templates are absent from the Cloud machine.

## Next gate

Switch to **Astra 6.3 High** for Phase 2. Compare the running donor's Painted / Close Grain / Native 180p / Ground Original baseline at the pinned revision. Build an original modular castle kit, then evaluate and capture Last Hearth, Gatehouse and Dry Cistern at 180p and a higher preset. Update the art bible with measured settings, screenshots and provenance. The current walls, fixtures, light and props are intentional greyboxes. The room order is authored and the debug seed affects dressing. Graph generation lands in Phase 3.

No donor source or assets entered this project. Verify authorization before directly transferring any donor file.

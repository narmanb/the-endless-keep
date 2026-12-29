# Asset provenance

| Material | Origin and use |
| --- | --- |
| Stone, paving, chipped rock, wood, iron, brass, tapestry, moss | Original six-swatch ramps and seeded brush generator in `game/art/pigments.gd`. The runtime builds the atlas in memory. |
| Castle kit and set dressing | Original procedural geometry in `game/art/masonry.gd` and `game/art/keep_kit.gd`. Room compositions, skyline, cistern wheel, gate, candle checkpoints and Oath Token live in `game/world/barracks.gd` and the kit. |
| Surface paint, sky, fire, sparks and dust | Original Godot shaders in `game/art/`. Light falloff, contact masks and grain were tuned against the running donor. |
| HUD, menus, touch controls | Original Godot controls. Engine fallback and locally available system fonts. |
| Game captures | Godot world and root viewport PNGs in `docs/captures/` from `tests/gallery.gd`, default seed 180013. |
| Donor comparison | `reference-path.png` and `reference-castle.png` are documentation screenshots of narmanb's [The Unwritten Path](https://github.com/narmanb/the-unwritten-path/tree/71c3752ba4019ed105fc6db8639972906f2d3c63), rendered from a scratch snapshot of that revision. The captures directory has a Godot import exclusion. Donor source, levels, textures and audio stay outside the runtime. |
| Audio | Silence for this phase. |

The reference tree has no license file at the pinned commit. Record authorization, source path, revision, modifications and attribution before transferring any donor resource in a later phase.

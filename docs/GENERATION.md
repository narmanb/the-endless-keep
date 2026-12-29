# Forgotten Barracks generation

New expeditions use a versioned graph of twelve authored rooms. The sanctuary stays at the original coordinates. The seed mirrors the route, assigns the Empty Armory and Collapsed Cells to the junction and key branch, places the concealed reliquary, and selects whether the Stores have a second route to the key chamber. The layout includes the nodes, their quarter turns, links and the key location.

- Raise the first gate from Last Hearth. From the Gatehouse, the main passage and the Shield Gallery loop both reach the junction.
- Find the Iron Key in the chamber beside the Four Arches. Use it on the gate to the Dry Cistern, then continue through the Counterweight Hall to the Watch Post.
- The Oath Token opens the return shortcut through the Sentry Ward. The original route remains open for retreat. Loose masonry near the key chamber conceals a reliquary with a collectible seal.
- Open the automap with **M**, **Y**, the touch **MAP** button, or the pause menu. It shows rooms you visited and their visible neighbors. Dashed routes are closed and crosses mark locks. Secret rooms enter the map when their entrance opens.

![Automap at the Four Arches showing a locked gate and several unexplored rooms](captures/automap.png)

## Constraints

Template bounds fit inside 16 m spacing. Centered sockets connect across one cardinal axis at floor height. The builder fills the gap with a collision-backed passage. Room-local shader lighting, fixtures and entry points rotate with the room. The graph validator rejects overlapping placements, incompatible or reused sockets, duplicate IDs, cyclic key dependencies and inaccessible rooms. It verifies that the objective can be reached with the key, the original route permits return, and the shortcut takes fewer connections. The authored six-room route is the fallback.

Checkpoint v2 stores the chosen graph, collected items, opened gates and visited room IDs. Discovery persists when the player uses a checkpoint. Load rejects a checkpoint whose saved gate states make its respawn unreachable. Version one checkpoints continue on the original route and retain both original spawn positions. The first successful checkpoint write upgrades the format. Keep layout version 2 template dimensions and fixture locations compatible, or add a migration when they change.

## Checks

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
```

The graph suite checks 516 seeds, serialization, dependencies, deterministic layout and malformed layouts. The movement smoke uses the real capsule, fixtures, keyboard input and checkpoint UI. The 16 layout representatives can be exercised with seeds `0 1 2 3 5 6 7 8 9 10 11 13 16 18 19 30`. This is a short validation expedition. The 10–20 minute target requires later encounter and content tuning.

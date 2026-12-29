# Forgotten Barracks generation

New expeditions use a versioned graph of twelve authored Barracks rooms and Last Hearth. The sanctuary stays at the original coordinates. The seed mirrors the route, assigns the Empty Armory and Collapsed Cells to the junction and key branch, places the concealed reliquary, and selects whether the Stores have a second route to the key chamber. The layout includes the nodes, their quarter turns, links and the key location.

- Raise the first gate from Last Hearth. From the Gatehouse, the main passage and the Shield Gallery loop both reach the junction.
- Find the Iron Key in the chamber beside the Four Arches. Use it on the gate to the Dry Cistern, then continue through the Counterweight Hall to the Watch Post.
- The Oath Token opens the return shortcut through the Sentry Ward. The original route remains open for retreat. Loose masonry near the key chamber conceals a reliquary with a collectible seal.
- Open the automap with **M**, **Y**, the touch **MAP** button, or the pause menu. It shows rooms you visited and their visible neighbors. Dashed routes are closed and crosses mark locks. Secret rooms enter the map when their entrance opens.

![Automap at the Four Arches showing a locked gate and several unexplored rooms](captures/automap.png)

## The last roll

A new expedition connects the Four Arches to the belfry. Pull four chains in the order on the timber beam. Each success lights a line beneath the next tablet. An error resets just this sequence. Read the sun grille behind the pulls for a text clue. Completing the roll opens the alcove permanently. Collect the Bellheart to raise each draught from 42 to 57 health. In the Sentry Ward a scratched shield hides a desertion order with twelve loose marks. Taking it wakes an Ash Guard. Neither detour is required for the Oath Token or the trip home.

## Constraints

Template bounds fit inside 16 m spacing. Centered sockets connect across one cardinal axis at floor height. The builder fills the gap with a collision-backed passage. Room-local shader lighting, fixtures and entry points rotate with the room. The graph validator rejects overlapping placements, incompatible or reused sockets, duplicate IDs, cyclic key dependencies and inaccessible rooms. It verifies that the objective can be reached with the key, the original route permits return, and the shortcut takes fewer connections. The authored six-room route is the fallback.

Since checkpoint v2 the game stores the chosen graph, collected items, opened gates and visited room IDs. Discovery persists when the player uses a checkpoint. Load rejects a checkpoint whose saved gate states make its respawn unreachable. Version one checkpoints continue on the original route and retain both original spawn positions. The first successful checkpoint write upgrades the format. Checkpoint v3 keeps the two older layout formats intact. Layout v2 uses the original eleven Barracks rooms and 7 × 9 m Watch Post. Layout v3 adds the belfry and 11 × 12 m Watch Post with the same local shrine, spawn and token coordinates. Optional journal field `tolls` records zero to three successful pulls. Quest `last_roll` opens the grille even if a player saved before claiming the Bellheart. Inventory entries `bellheart` and `sentry_pay` prevent duplicate rewards.

## Checks

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
```

The graph suite checks 516 seeds, serialization, dependencies, deterministic layout and malformed layouts. The movement smoke uses the real capsule, fixtures, keyboard input and checkpoint UI. The 16 layout representatives can be exercised with seeds `0 1 2 3 5 6 7 8 9 10 11 13 16 18 19 30`. This is a short validation expedition. The 10–20 minute target requires later encounter and content tuning.

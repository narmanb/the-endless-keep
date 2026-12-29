# Architecture

The application scene in `game/keep.tscn` owns the run state, checkpoints, pause, scene lifetime and input routing. The world subtree stops during pause. The menu and input router continue processing. The world renders through a Compatibility SubViewport with nearest-neighbor scaling. The application window renders the UI independently.

| Module | Owner and interface |
| --- | --- |
| Player | `game/player/` owns input actions, capsule movement, sprint stamina, view rotation and the interaction ray. The controller emits attack and guard intent. |
| World and templates | `game/world/` validates a seeded graph of versioned authored templates. Rooms have stable IDs, bounds and aligned sockets. The fixed path remains available for older checkpoints. The world builds geometry and emits fixture interactions with stable IDs. |
| Combat | `game/combat/` owns attack and guard states, bounded creature behavior, sight and hit tests, room budgets, traps, and synthesized effects. The player emits intent and the arena reports outcomes to the UI. |
| Persistence | `game/persistence/` validates a versioned checkpoint, writes to an adjacent temporary file, then renames into place. Settings have their own versioned document. |
| Presentation | `game/presentation/` owns the render target and resolution. The castle kit in `game/art/` batches static geometry per room and shades it from a shared atlas, a room contact mask and four local light slots. Dynamic fixtures have separate meshes. |
| UI | `game/ui/` owns title, pause, settings, checkpoint feedback, HUD and touch target layout. The application routes touch using independent finger IDs. |
| Content | Versioned authored template definitions live in `game/world/barracks_layout.gd` for this slice. The progression journal and combat encounter tables define equipment and creature properties. The belfry and optional regional fixtures live in `game/world/belfry.gd` and `game/world/wings.gd`. |

## Data contracts

- **Rooms and sockets v1.** The template record has `id`, display `name`, box `size` in meters, `tone`, and `dress`. A resolved room adds boundary and center Z coordinates and seeded dressing side. Sockets are centered in permitted X or Z faces, with zero floor offset, 2.4 m width, and a 2.75 m lintel. Hearth has an exit, Watch Post has an entry, and other rooms have both. The saved node holds a quarter turn and placement. Each link determines the two local sockets. Template metadata records the landmark, difficulty, route role and elevation.
- **Items v1.** An item definition uses a stable string `id`, a display name, and a category. World placements refer to that ID and have their own transform. The Oath Token uses `barracks_oath_token`. Saves keep quest item IDs in `items` and equipment, storage, rewards and upgrades under `progress`.
- **Encounters v1.** Room difficulty determines budget. A room’s ordered archetype roster determines spawn IDs. Physics validates each candidate’s position. The checkpoint keeps defeated actor IDs and remaining combat supplies.
- **Checkpoints v3.** JSON object with `version`, integer `seed`, checkpoint ID `checkpoint`, collected item IDs `items`, opened door IDs `doors`, layout `layout`, and discovered room IDs `visited`. The progression journal records equipment, rank, banked and loose currency, rescue, skills, quests, gateway unlocks and loot claims. New Game writes the starting checkpoint. The Last Hearth and Watch Post fixtures commit the current state. Continue resolves the saved ID to an authored spawn and restores consumed fixtures. Unsupported or malformed saves leave Continue unavailable. Menu confirmation protects an existing file when starting over.
- **Preferences v1.** JSON object with world height, look sensitivity, interface scale, camera sway, touch HUD override and fullscreen. Separate from expedition state.

The built scene reads saved placements and links directly. Lighting uses room coordinates so translated and rotated geometry keeps its original material response.

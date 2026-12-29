# The Endless Keep — Codex master development plan

Repository: `the-endless-keep`
Reference project: `the-unwritten-path` (read-only donor project)
Target: Godot 4, native Android and Windows; optional browser development preview if practical.
Goal: Build a playable original first-person dark-fantasy dungeon crawler, with a persistent sanctuary and a procedural keep that feels deliberately authored rather than like a random maze.

## How Justin should run this plan

Attach this file to a Codex session connected to the new repository. Say: "Execute Phase 0 and Phase 1 from the attached master plan. Commit and push the verified work to the development branch, update the handoff, and stop at the phase gate."

Use the following recommendations as a spending strategy, not claims about the exact billing or capabilities of any model. Choose the nearest available model/reasoning level if the UI names differ.

| Phase | Recommended model | Reasoning | Why |
|---|---|---|---|
| 0 — Reference repo and architecture | Sol 6.2 | Medium | Inventory and reuse decisions |
| 1 — Playable technical foundation | Sol 6.2 | Medium | Familiar Godot implementation |
| 2 — Visual foundation and lighting | Astra 6.3 | High | Art direction, visual coherence, rendering tradeoffs |
| 3 — Dungeon generator | Sol 6.2 | High | Graph constraints and procedural correctness |
| 4 — Combat and creatures | Sol 6.2 | High | Interacting gameplay systems |
| 5 — Sanctuary, inventory, progression | Sol 6.2 | Medium | Relatively conventional systems |
| 6 — Content production and atmosphere | Astra 6.3 | High | Consistent new assets and environment design |
| 7 — Dungeon laws and world variation | Sol 6.2 | High | Persistence, generation and softlock prevention |
| 8 — Android performance, builds, regression tests | Sol 6.2 | Medium; High for difficult failures | Build and profiling work |
| 9 — Final integrated art/performance polish | Astra 6.3 | High | Holistic review and tradeoffs |

Use Extra High only for a genuinely difficult architectural or debugging task if cheaper attempts fail. Do not default every routine implementation to High. If using a different model in a fresh session, attach this plan and the latest handoff, rather than pasting the entire development conversation. Complete one or two compatible phases per session; stop at each requested gate. Do not pretend to switch your own model; Justin selects it.

## Global engineering instructions for Codex

- Verify repository identity, branch, working tree and remote before editing. Read all applicable AGENTS.md files.
- Treat the donor repository as strictly read-only. Never push to or change its branches. Copy only relevant, authorized code/assets into the new repo, preserving required attribution and license terms.
- Work in a tracked development branch, suggested `develop/endless-keep`. If the new repository is empty, establish a minimal initial commit/branch first, then establish the development branch. Preserve existing work; never force-push, overwrite unrelated files or merge without approval.
- Build a real playable game, not a collection of design documents, menus, mockups or disconnected prototypes.
- Use Godot's Compatibility renderer as a starting candidate for Android unless profiling the donor or current implementation justifies another renderer. Verify the actual Godot version and export support, don't guess.
- Android touch and controller support are design requirements, not an afterthought. Landscape orientation, safe areas, independent look/move controls, scalable UI, remapping where practical, and pause/resume.
- No paid services, external asset purchases, or secrets without approval. Use original or appropriately licensed material. Do not fetch commercial game music or recreate protected music, characters, levels or distinctive game assets. Use original ambience, authorized assets, and silence where needed.
- Do not invoke image-generation tools unless Justin explicitly authorizes generating images; new art can be authored using mesh, texture, material, sprite and procedural art workflows, or legally sourced and documented compatible assets. Do not claim temporary placeholders are finished art.
- Use existing local tooling first. Run expensive tests/build jobs through existing/new GitHub Actions when appropriate for repeatability; avoid repeated unnecessary builds and do not assume CI reduces AI usage.
- Test each meaningful change. Use reproducible scenes and seeded tests. No fabricated benchmark results, APK claims or device testing.
- End each phase with a playable commit where possible, clear tests and a handoff. Push only the verified development branch. Do not merge to main automatically.
- Maintain `docs/MASTER_PLAN.md` (copy this brief), `docs/PHASE_STATUS.md`, `docs/HANDOFF.md`, `docs/ART_BIBLE.md`, and `docs/ASSET_PROVENANCE.md`. Keep handoff concise: phase completed, exact commit/branch, changed files, decisions, commands, test results, open issues and next phase. Avoid endlessly rereading the entire repository or historical logs; use targeted inspection.

## Game vision and non-negotiable design

The Endless Keep is an ancient, impossible castle that extends into underground regions and other realities. First-person dungeon exploration combines close-quarters combat, terrifying atmosphere, environmental puzzles, secrets, RPG progression and risk/reward expeditions. It is not a recreation of any existing commercial game.

### Core loop
Start at the Last Hearth sanctuary, choose an expedition route, explore and fight or evade enemies, collect items/knowledge/unlocks, decide whether to push deeper or return, then spend resources and prepare for the next expedition. Returning alive is always a meaningful option. Death does not erase all progression.

### World stability
Never make a room disappear after leaving it. Preserve discovered paths, landmarks, quests, bosses, exits and essential items. The keep can rearrange unexplored optional content or generate new expedition sections, but must never cut a player off from required paths, sanctuary access, or reachable quest objects. Do not mutate visited rooms during an expedition. Map/discovery state persists. Any regeneration must operate under explicit constraints and be validated before activation.

### Last Hearth
A permanent handcrafted medieval courtyard/small sanctuary with firelight, safe rest, storage, a map/expedition interface and initially sparse inhabitants. Later add a merchant, blacksmith, unlockable travel gateways and rescued inhabitants. Hub improvements are optional, useful and visibly reflected in the space. No elaborate settlement-management system required.

### Major regions (expand gradually)
- Forgotten Barracks: stone corridors, old armories, guard posts, collapsed cells, undead soldiers. First region and vertical slice.
- Drowned Cathedral: floodwater, gothic vaults, dark lower passages, sound-sensitive creatures.
- Infinite Archive: tall shelves, forbidden texts, shifting mechanisms and knowledge puzzles.
- Inverted Keep: surreal gravity, impossible connections, cosmic entities; keep traversal readable and constrained.
- Hollow Village: underground inhabitants, trade, dialogue and mysteries, with non-hostile encounters.

### Presentation
Use the Native 180p look from The Unwritten Path as the principal visual reference. Entire scene has a cohesive painterly/pixelated appearance: materials, geometry, lighting, atmosphere, silhouettes, fog, effects and creatures. Not simply a pixel filter over a modern scene. Low-res internal rendering is adjustable, with crisp readable HUD independent of world resolution. Each region has a distinctive color palette within the same art style. The project's own artistic identity comes from worn stone, strange proportions, torchlight, environmental history and unsettling architecture.

## Phase 0 — Inventory and architecture

Inspect the actual source repository `the-unwritten-path` at a verified commit. If inaccessible, document the blocker; do not assume file paths, fabricate code or stall unrelated work.
- Inventory its project configuration, runtime, player controls, camera, scene/renderer pipeline, internal resolution settings (especially Native 180p), shaders/post-processing, mobile UI, input, materials, texture assets, audio, packaging and tests.
- Classify each reusable candidate: reuse as-is, adapt, or reject. Explain dependencies, portability, attribution/assets ownership, size and observed behavior.
- Copy select transferable files/resources only after validating imports and dependencies. Record donor path, revision, destination, permissions/provenance and modifications.
- Do not bring in unrelated forest/castle levels, gameplay logic, bulky unused assets, repository history or secrets just because they exist.
- Establish module boundaries for player, world generation, room templates, combat, persistence, presentation, content and UI.
- Establish data formats for rooms, sockets, encounter definitions, items and saves. Choose a versioned format that can evolve.

Gate: concise donor inventory, architectural decisions, initialized Godot project, development branch and handoff. Note what is actually reusable versus what still needs construction.

## Phase 1 — Playable technical foundation

- Implement/adapt first-person character controller, solid collision, camera sway with comfort options, interact ray, doors, stamina-ready movement and pause behavior.
- Add keyboard/mouse, controller and Android touch mappings. Touch has a left movement zone, right look zone and reachable context action/attack/guard controls; allow UI scaling and adjustable sensitivity.
- Build basic title screen, new game/continue, pause/settings, fullscreen where meaningful, graphics/resolution controls and independent HUD.
- Set up a tiny greybox sanctuary connected to 4–6 room templates, with one interaction, one pick-up, return-to-hub route and save/load checkpoint.
- Provide deterministic debug seed and a fast smoke-test scene. Use placeholders deliberately and mark them in the asset inventory.

Gate: a player can start, move, look, interact, leave sanctuary, explore, return and resume. Verify in available runtime; document untested Android input.

## Phase 2 — Art style, lighting and reusable visual library

Astra should directly compare the donor style in the running project or available screenshots, not merely describe it.
- Reuse compatible pixel/painterly materials, textures, shaders, fog, resolution controls and camera settings from the donor where appropriate.
- There will NOT be enough donor art to build this game. Create a modular original asset library for the castle: stone walls, arches, columns, stairs, doorframes, gates, rubble, floors, ceilings, iron fixtures, torches, furniture and props. Reuse geometry/materials efficiently without making rooms visually identical.
- Establish consistent texture density/resolution, texel scale, color palette, edge treatment, silhouette language, material response, light color/intensity, fog ranges, shadow style, animation cadence and effects. Document concrete settings and reference captures in the art bible.
- Establish low-res render presets with Native 180p as a key reference; optionally provide 144p/240p/360p/540p/native device presets based on implementation feasibility. Render UI separately and verify text legibility.
- Use baked/local lighting when appropriate, budget dynamic lights, and ensure torches and enemies remain readable. Avoid indiscriminate screen-space effects that harm mobile performance.
- Make at least three polished test spaces using different compositions: sanctuary, narrow barracks corridor, tall ruined chamber. Inspect them under normal play at low and higher resolutions. Include screenshot comparison and asset provenance.
- Establish creature appearance and animation standards before mass production. Sprites vs low-poly models are an architectural/art decision based on consistency and performance, not a fixed requirement.

Gate: a coherent visual sample, working graphics settings, reusable visual kit and art bible with actual captures. Do not polish all regions before validating this baseline.

## Phase 3 — Dungeon generation and navigation

Use a graph-first, constrained modular room generator (not arbitrary maze tiles).
- Model rooms as nodes with stable IDs, connection sockets, region/theme, geometry bounds, required/optional tags, difficulty, landmarks and vertical traversal metadata.
- Build a connected critical path from expedition entry to objective/boss and return route. Add optional loops, secret dead ends, shortcuts and meaningful side paths. Avoid impossible overlaps, blocked sockets, excessive identical corridors and arbitrary vertical discontinuities.
- Select compatible authored room templates, connect world geometry, validate collision/nav and preserve graph connectivity. Use deterministic seeds and save graph decisions independent of scene instances.
- Verify landmarks, return routes, objectives, keys/locks, quest items and save/respawn positions. Run reachability checks that account for key dependencies, not just connectivity.
- If generation fails, retry deterministically within a bounded budget or use a known-safe layout. Never load a broken layout.
- Add an automap that distinguishes visited, connected, locked and unexplored locations; avoid revealing all secrets.
- Provide fast headless generation tests for hundreds of seeds when practical, with reproducible failure seeds and tests for path stability, locks, bounds and valid sockets.
- Aim for first-region expeditions of roughly 10–20 minutes, tuning after actual play tests.

Gate: multiple seeds produce distinct, valid, playable layouts; no dead-end objective or unreachable sanctuary return.

## Phase 4 — Combat, creatures and encounter design

- Implement responsive melee attacks (light/heavy or directional variants as appropriate), stamina, guards, perfect-timing dodge/guard, readable attack windups, damage/health, hit feedback, fair recovery and interrupt rules.
- Support a basic ranged or spell attack and a limited healing resource. Design touch controls to avoid overloaded buttons.
- Add a few deliberate enemies with distinct behaviors: slow armored undead, fast scavenger and territorial watcher, plus an original mini-boss. Use telegraphs, line of sight, sound detection, patrol, investigation, retreat, and bounded navigation.
- Give creature attacks clear range, cooldown and response windows. Avoid untelegraphed damage and enemies attacking through walls.
- Implement non-hostile actors and encounter avoidance where meaningful. Include one environmental trap that affects enemies and player.
- Make encounter tables budgeted by room, difficulty and player progress. Guarantee fair spawn placement and prevent mob stacking.
- Add original sounds/authorized effects and readable visual feedback; don't imitate protected audiovisual assets.

Gate: satisfying combat across touch, mouse and controller where testable, with at least three enemy archetypes and one boss encounter. Record tuning knobs, test cases and unresolved feel issues.

## Phase 5 — Hub, progression and persistence

- Flesh out Last Hearth with rest/heal, persistent storage, a merchant/blacksmith, NPC rescue and map/gateway interactions. Add simple dialogue data.
- Inventory, equip/unequip, item descriptions, weapon upgrades, resource drops and fair loot tables. Keep item UI usable on a phone.
- Save learned abilities, currency, equipment, rescued NPCs, unlocks, discovered maps, stable IDs, completed quests and seed/state. Write atomically where supported, version saves, handle missing/corrupt data safely.
- Define recoverable death consequences (e.g., lose some expedition resources; retain major upgrades, discoveries and permanent unlocks). Death returns to sanctuary without destroying essential items or blocking progress. Clearly communicate consequences before the first expedition.
- Allow retreat, optional shortcuts and post-objective safe return. No mandatory suicide/death to reset an expedition.

Gate: complete discover-fight-loot-return-upgrade-repeat loop; save, relaunch, load, die and recover tests.

## Phase 6 — Content production and atmosphere

Use the art bible and Phase 2 kit as the mandatory reference for all new original art. The donor is a supplement, not the entire asset library.
- Complete the Forgotten Barracks as the first polished region: a target of 12–18 genuinely distinct reusable room templates, a few landmarks, 2–3 secrets, boss arena and at least one meaningful environmental puzzle. Tune scope to quality rather than raw counts.
- Add new modular pieces, prop sets, enemy art, animation, environmental details, decals, lighting compositions and ambience. Record provenance and ensure consistent scale/palette/filtering.
- Build Drowned Cathedral and Infinite Archive after the first region works, each with a distinct visual kit, room types, original encounters and a region-specific mechanic. Then expand to Hollow Village and Inverted Keep in later commits if time and quality permit.
- Design intentionally recurring architectural motifs so rooms belong to one castle. Make water, bookshelves, unusual stairs and silhouettes distinctive rather than merely recoloring Barracks.
- Use representative visual captures at each region's entry, core room, combat arena and landmark; inspect against the art bible. Revise mismatched assets or effects. Avoid expensive dynamic lighting and giant textures where smaller assets work.
- Content quality beats claiming all five regions are done. If a region is not playable and polished, label it prototype or unfinished in the handoff.

Gate: first region stands alone as a coherent playable dungeon. Additional regions must meet the same standard before being declared finished.

## Phase 7 — Dungeon laws and safe variation

Introduce collectible magical rules as exploration/puzzle tools, not just stat bonuses. Implement gradually:
- Continuity: lock eligible future layout decisions, stabilize optional future paths or protect an expedition's planned variation. Never remove already discovered rooms or routes.
- Silence: suppress appropriate sound events temporarily, affecting detection and player audio feedback; include an understandable visual indicator and accessibility option.
- Passage: reveal prevalidated optional secret connections; no arbitrary holes through invalid geometry.
- Hunger: alter faction hostility in a bounded encounter without breaking quest actors.
- Reversal: enter an authored historical variant of a room via a dedicated doorway, with persistent return portal. Never globally rewind or erase progress.
- Each law should have a cost/constraint, tutorials via gameplay and a meaningful puzzle/combat use. Define interactions, save semantics, cooldown and softlock protections.
- Optional layout refreshes apply only to unvisited content or explicitly new expeditions; preserve canonical geography, essential quest destinations and route reachability. Validate before swapping.

Gate: at least two well-tested laws integrated into actual dungeon challenges; expand the rest after verification. Test combinations and save/reload.

## Phase 8 — Performance, Android builds and QA

- Profile representative low-res and high-res gameplay, combat, transitions, long sessions, memory, frame pacing, loading and GPU/CPU cost where available. Compare with documented baseline; do not fake device metrics.
- Prioritize mobile frame stability, bounded memory, low draw calls, batching, efficient material varieties, compact textures, culling, reasonable AI counts and controlled effects. Preserve art quality and default settings unless explicitly agreed.
- Test keyboard/mouse, gamepad, touch, aspect ratios, safe areas, UI sizes, suspend/resume, focus loss, audio behavior, saves and offline play.
- Configure repeatable Windows and Android export, and GitHub Actions jobs for tests and APK artifacts if needed. Verify tools, signing/debug configurations and build logs. Never store secrets in source. Provide a directly usable debug/test APK artifact when possible, not just a claim it exists.
- Target 60 FPS on capable devices with a stable 30 FPS fallback; this is an engineering goal, not a verified result. Include manual checklists for Justin's Galaxy S25 Plus and lower-power Retroid handheld.
- Ensure resolution settings, fullscreen where available, controller mapping and performance settings work without restarting unnecessarily.

Gate: passing reproducible tests, verified build/artifact links where available, performance evidence, deployment instructions and honest real-device testing limitations.

## Phase 9 — Integrated polish and release candidate

Astra reviews the running experience as a player: opening, sanctuary, navigation, exploration, combat feel, pacing, rewards, visual consistency, lighting, atmosphere and mobile usability. Prioritize concrete fixes over broad redesign.
- Compare final visual captures against the Native 180p reference and art bible. Fix inconsistent scale, assets, light/fog, UI readability, awkward silhouettes and repeated room composition.
- Play full expeditions on representative seeds; examine progression, deaths, retreats, pickups, shortcuts and end-of-region rewards.
- Resolve critical regressions, rerun tests, record known issues, update credits and asset licenses.
- Produce a versioned candidate build and concise final report with branch/commit, playable content, actual test results and remaining work. No automatic merge to main.

## Phase-gate message for later sessions

"Read The Endless Keep master plan and the current docs/HANDOFF.md and PHASE_STATUS.md. Verify branch and previous commit/test status. Execute the next incomplete requested phase, preserve the existing art direction and gameplay, run appropriate acceptance tests, commit and push the development branch, update the handoff and stop at the phase gate. Do not modify the reference repository or merge into main. If blocked, document exactly what failed and continue independent work where safe."

## Definition of a successful first release

A coherent playable vertical slice with a small persistent sanctuary, a polished Forgotten Barracks with seeded interconnected rooms, satisfying combat, exploration, loot, upgrades, save/load, a meaningful exit/return loop, usable mobile controls, consistent painterly 180p presentation and an installable Android test build. Other regions and laws extend it in later releases; never sacrifice the core loop to tick every long-term checkbox.

# Phase 9 handoff · 0.9.0-rc1

- Development branch `develop/endless-keep`
- Candidate source `c91b9ee60158c9c14baa6f055e8e50b448255e3e`
- Candidate status is **ready for device testing**. Main and the reference project remain unchanged.

## Playable content

Last Hearth, twelve Forgotten Barracks rooms, the Warden, rescue, forge, storage, checkpoints and two dungeon laws are playable. The Cathedral and Archive remain prototypes. New Game offers a different route when replacing an existing save. Continue preserves the old route. Only one save slot is available.

## Changes

- `game/keep.gd` and `game/ui/interface.gd` frame the title beside the gate, reuse the untouched starting world, fit touch hints above stamina, add map objectives and include engine credits. [Rendered captures](ART_BIBLE.md#release-candidate-review)
- `game/combat` keeps the Warden's active warning intact across a hit and reserves the last bolt charge during casting. The HUD separates windup cues from hit feedback.
- `export_presets.cfg` and `scripts/export.sh` use Godot's Gradle source template. `scripts/verify_apk.sh` detects the duplicated provider authorities seen in 0.8.0. The reported chat file-opening failure happened before installation. ZIP downloads are available alongside both APKs.

## Verification

Run the [README commands](../README.md#verification), then `godot --script tests/display.gd` on a graphics display. Godot 4.7.2 on Linux passed 516 seeds across 32 layouts, 11 atmosphere, 155 navigation and 94 combat checks. Display checks passed for three window shapes at 125% scale, including pause and resume. The integrated runner used default damage and enemy placement with scripted movement, targeting and guard timing. It retreated for a save, fought seven enemies, took the Oath Token, opened the shortcut, tempered the Hearthblade and restored the checkpoint.

| Seed | Key room | Checks | Loose marks after upgrade |
| --- | --- | --- | --- |
| 180013 | Collapsed Cells west of the crossing | 40 passed | 29 |
| 314159 | Empty Armory east of the crossing | 40 passed | 33 |

The direct scripted routes took about 102 and 107 seconds of simulation. These runs skip searching and use precise timing. Human pacing against the 10–20 minute target remains open. The separate combat suite covers death and recovery. The navigation suite includes optional regions.

[Platform QA](PLATFORM_QA.md) covers rebuilds, installation and device tests. Both signed Android exports passed SDK and archive checks. The compact export changes only the ABI selection. The Windows ZIP passed integrity checks and its game pack started under matching Linux Godot. The Windows executable was inspected as x86-64 PE.

## Remaining gate

Verify the signed-in phone download, install, launch, safe areas, physical touch and gamepad controls, audio, suspend and thermal behavior on Galaxy S25 Plus and Retroid. Run the executable on Windows. There is no on-device FPS result or production signing key. Keep release and merge decisions separate from candidate testing.

## 0.9.1-test1 · sword feedback

Justin's screen recording showed the sword moving sideways with an awkward grip. The test build enlarges the blade, adds a forearm, changes the light and heavy strike poses and aligns the follow-through with damage timing. A wall ray pulls the weapon grip inward when obstructed. Melee damage and reach remain unchanged pending a play test. The player-wall clipping in his screenshot has not been reproduced. A scripted push into one passage wall stopped the player, which does not rule out clipping elsewhere.

Run `godot --headless --fixed-fps 60 --script tests/passage_wall.gd` for that single wall check. The candidate still needs physical phone testing. Continue investigating the screenshot before declaring wall clipping fixed.

## 0.9.1-test2 · edge profile and first passage

The Hearthblade uses a tapered steel mesh with a diamond cross-section, narrow guard and dark grip. The held blade sits low and angled. A quick forward attack selects a thrust, including with the touch movement zone. Slower movement selects a slash. Both attacks still support the existing light and heavy inputs. The thrust aims more narrowly, and regular sword attacks have a shorter reach than in test1.

The weapon fit uses checks along the blade, guard and hand to keep the visible sword on the near side of solid geometry. The passage roof and portal lintels now have separate undersides to avoid flicker where they overlap. The first-passage test pushes the player into both walls in the Hearth-to-Gatehouse connector and verifies the two attack selections. The Android appearance of the reported wall and ceiling issues still needs a phone test.

## 0.9.1-test3 · sword handling

Android version code 5. The new Hearthblade uses a 1.27 m blade, a recessed fuller, swept guard and a separate gloved wrist and sleeve. The point and guard extend beyond the frame at level aim. Looking down reveals the guard. The slash passes through the aim point from high right to low left and recovers below the target. Moving quickly forward still selects a thrust, now with a straight withdrawal before the wrist turns.

Light attacks reach contact at 0.32 s and take 0.89 s in total. Heavy attacks reach contact at 0.54 s and take 1.31 s in total. Touch measures these times from release. Damage, target selection, reach and save format are unchanged from test2.

Run `godot --headless --fixed-fps 60 --script tests/passage_wall.gd` to check framing, edge travel, thrust recovery, input selection, attack lockout and both passage walls. The two expedition seeds, 96 combat checks, navigation, generation, atmosphere and display tests passed. A 1040 × 480 Godot capture shows the pitch change, light and heavy cuts, and a forward thrust. Physical Android testing remains open, including the first passage and the feel of combat against live opponents.

## 0.9.1-test4 · arm reach

Android version code 6. The previous sleeve stretched from a fixed elbow to the sword grip. The new camera-space elbow calculation holds the forearm at 35 cm and lets the elbow bend. At contact, the hand stays 14 cm closer during a light slash and 16 cm closer during a heavy slash or a thrust. Carry, blade length, hit range and timing are unchanged.

The first-passage test now samples 61 poses per attack variant and checks forearm length, wrist attachment, maximum forward extension and elbow framing. It passed along with the 96 combat checks. Godot captures compare both builds with the same inputs. Check the appearance on Android, especially the transition back from a running thrust.

## 0.9.1-test5 · impact and graphics options

Android version code 7. The owner accepted the test4 arm and asked for hits that can be seen and felt on both sides, no hit text, and the graphics options from The Unwritten Path. [Combat](COMBAT.md#impact) describes the reactions. The messages for hits, blocks, perfect guards, evasions and ordinary defeats are gone. "Strike incoming" above the enemy remains. Swing, hit, hurt and fall sounds are new and still synthesized in `foley.gd`. Base damage, reach, stamina costs and attack timing are unchanged. Knockback is new, so spacing after a heavy blow or thrust will feel different.

Settings → Graphics cycles resolution (144p to 1080p and Native), Style, Art, Render and Paint blend, with the live scene beside the menu. **Restore the Keep look** returns to the default, which is pixel-identical to test4 in the four rooms compared. As in the original, a multisampled Render replaces the Soft Painted, Dreamy, Brushwork and Near 72p effects. `game/presentation/looks.gd` holds the lists and [asset provenance](ASSET_PROVENANCE.md#adapted-from-the-unwritten-path) the sources.

Left out: Calm Distance and the Ground modes only affect outdoor distances, and FX Check and Flat are diagnostics. Voxel Paint, ASCII World, Living Painting and the paper, glass, woodblock and ink styles are separate renderers tied to the valley, most of them not in Godot.

Run `godot --headless --fixed-fps 60 tests/impact.tscn -- --seed=314159` for reactions and `godot --fixed-fps 60 --script tests/looks.gd` on a display for graphics. Pass `--capture` to the first on a display to write frames. 4x renders and Van Gogh are the heaviest options. Nothing here has been measured on a phone.

## 0.9.1-test6 · garrison, Inverted Keep and depth

Android version code 8. The owner asked for more content in general.

- Four new foes including a final boss, a Warden lunge, marked foes and mixed garrisons after a rally. [Combat](COMBAT.md#later-foes)
- Three weapons, six lessons, seven charms and seeded coffers. The mid-swing sword block is the Sword Ward lesson. [Progression](PROGRESSION.md#weapons-lessons-and-charms)
- The Inverted Keep, layout 6, and an endless loop through **Turn the Keep**. [Generation](GENERATION.md#the-inverted-keep)

Automated tests cover rules and reachability. Balance is untested by a person, especially the King, marks income and depth scaling. The sandbox build uses the package `com.narmanb.endlesskeep.test` and a throwaway key, so it installs beside builds signed with the original key.

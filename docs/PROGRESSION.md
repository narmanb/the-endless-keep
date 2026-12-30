# Last Hearth and progression

Open Inventory with **I** or from the pause menu. Read item descriptions, equip a carried weapon or fight unarmed. Quest items stay in the pack. Returning to the Last Hearth shrine saves and restores health, draughts and bolts.

- Pick up the ember marks left by defeated foes. Their rewards vary deterministically by seed and creature. Each defeated creature leaves one claimable reward. Checkpoints retain both collected rewards and outstanding drops.
- Free Iven in the Quartermaster’s Stores. On the original six-room route, find him in the Empty Armory. Speak to him at Last Hearth to learn Kindled Bolt, which adds 14 damage to ember bolts.
- Mara in the courtyard sells the Ash Longblade for 18 marks. It adds 7 melee damage and 0.25 m reach at a cost of 4 extra stamina per strike. Mara can temper either carried weapon three times. Each rank adds 6 damage and costs 12, 24 or 36 marks.
- The sanctuary chest holds weapons and banked marks. Take a stored weapon back before equipping it. Trade and tempering use loose marks. Successful sanctuary inventory and service changes save immediately.
- Claim the Oath Token to awaken both oath gateways and complete the Barracks quest. Use either gateway to travel between Last Hearth and the Watch Post. The Last Hearth gateway can rally ordinary encounters for another expedition. This resets their defeat and loot records while preserving the Warden victory, quest items, exploration and equipment. You can also leave or return overland.

![Mara’s forge and a tempered Longblade during the rendered progression test](captures/forge.png)

## Weapons, lessons and charms

- Mara also sells the Vigil Spear (34 marks) and the Gallows Maul (52). The King's crown yields the Kingsbrand.
- Iven sells six lessons once rescued: Sword Ward 20, Long Breath 22, Riposte 24, Opportunist 28, Ember Thirst 32 and Third Draught 38. Kindled Bolt stays free.
- Five of ten possible corners hold a coffer. Two of the five hold a charm until all seven are found. Wear one charm at a time from Inventory. Coffers stay open after a rally.

## Turning the Keep

Take the unlit crown to the Last Hearth gateway and choose **Turn the Keep**. This saves a new route one depth further down. Marks, bank, weapons, ranks, lessons, charms, Iven, both laws and the Bellheart carry over. Keys, relics, doors, quests, defeats and the map reset. Each depth allows two more temper ranks. A save on an older layout can turn once it holds both the Tide Pearl and the last page.

Optional journal fields `depth`, `charms` and `charm` default to zero and empty, so older version 3 checkpoints load unchanged.

## Recovery and saves

Falling returns you to Last Hearth at full strength. Lose half your loose marks, rounded down. Banked marks, gear, skills, rescued NPCs, quest items, discovered routes and defeats carry forward. A failed recovery write leaves the recovery screen available for retry without applying a second penalty.

Checkpoint version 3 adds the progression journal to the existing atomic-write checkpoint. Version 1 and 2 files are read with starter gear and their existing routes, items and discoveries. An existing Oath Token unlocks the gateway when the old file is loaded. The next save writes the new format.

## Verify

```sh
godot --headless --path . --script tests/generation.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
```

The combat suite stages known encounters, fights, claims loot, rescues Iven, returns through the gateway, buys and tempers a weapon, saves equipment and storage, rallies the Barracks, fights with the upgrade, recovers after death and reloads the checkpoint. It also tests migration of a version 2 checkpoint. The navigation suite covers legacy version 1 and collision-backed travel on the seeded route.

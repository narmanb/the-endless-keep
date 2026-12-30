# Forgotten Barracks combat

Light strikes give you a quick opening. Heavy strikes spend more stamina and interrupt ordinary windups. Guard facing the threat, or dodge out of the attack. Raising guard just before impact costs less stamina and staggers the attacker. Use ember bolts to fight from farther away. An ember draught takes a moment to drink and a hit can interrupt it.

| Action | Keyboard and mouse | Controller | Touch |
| --- | --- | --- | --- |
| Light strike | Left click | RB | Tap STRIKE |
| Heavy strike | Right click or F | RT | Hold STRIKE, then release |
| Guard | Hold Q | Hold LB | Hold GUARD |
| Dodge | Space and a direction | B and left stick | DODGE and movement |
| Ember bolt | R | X | BOLT |
| Ember draught | H | D-pad Up | HEAL |

The hearth tender offers directions. Rest at Last Hearth to refill health, two draughts and three bolts. Watch Post saves your remaining supplies. If you fall, you return to Last Hearth with gear and discoveries and lose half your loose marks. See the [progression guide](PROGRESSION.md) for recovery and equipment.

## Impact

Contact is shown in the world, not in text. `game/combat/arena.gd` picks the contact point and `game/combat/impact.gd` draws it.

- A struck enemy flashes, holds for 0.065 seconds (0.11 for heavy), rocks away from the blow and is pushed back. Armor that turns the blow throws sparks and rings. An opening throws ash and embers with a duller cut. The Warden moves about a third as far.
- An enemy that is winding up flashes and rocks but is not pushed, because a light blow does not interrupt it. A heavy blow does, except on the Warden.
- The blade catches for a moment on contact and then makes up the time. Attack timing and recovery are unchanged.
- When you are struck, the view recoils, a red arc and edge stain point at the attacker, and you are pushed back slightly. A blow that stops a swing bats the sword aside from where it was.
- A block drives the shield back with a small amber mark. A perfect guard punches it forward and throws the attacker back.
- Turning off **Camera sway and hit shake** stops the view movement. The other cues remain.

Sword Ward, taught by Iven, turns a blow taken mid-swing into a sword block for half damage. The swing still stops.

## Chains and early presses

Light cuts alternate between a falling cut and a rising backhand. The third in a row deals 30% more and lands with the weight of a heavy blow, but does not stagger. A chain ends after 0.55 seconds without a strike, or when you are knocked out of a swing. Strike and dodge presses made in the last 0.3 seconds of a move are kept and used when it ends.

## Later foes

| Foe | Attack | Answer |
| --- | --- | --- |
| Cinder Acolyte | Throws a slow bolt from up to 9.5 m and backs away when crowded | Guard, step aside, or return it with a perfect guard for 42 damage |
| Ember Hound | Coils for 0.58 s, then leaps about 3.5 m along a line it fixes 0.2 s before springing | Sidestep late, or guard |
| Gallows Brute | Slams everything inside the red ring after 1.25 s. Shields do not stop it and heavy blows do not interrupt it | Leave the ring, then strike during its 1.5 s recovery |
| Cinder Warden | Lunges from 3.3 to 6 m once below half health | Guard or sidestep |
| The Unlit King | Volleys of three bolts, a leap, a slam and a wide cut. Below half health he is faster, throws five and calls a hound | All of the above |

`encounters.gd` holds the stats, authored rosters and the packs drawn after a rally. Each rally adds one to the surge and each turn of the Keep adds two. Surge raises the room budget and the chance of a Gilded, Furious or Ashen foe. Each depth adds 24% health, 12% damage and 35% marks.

`godot --headless --fixed-fps 60 tests/garrison.tscn -- --seed=314159` covers these foes, weapons, lessons, charms and coffers.

## Encounters

| Creature | Health | Base damage | Windup | Recovery | Read in play |
| --- | ---: | ---: | ---: | ---: | --- |
| Ash Guard | 78 | 24 | 0.82 s | 0.97 s | Iron shield and deliberate blade lift. Armor loses its advantage during recovery. |
| Rag Scuttler | 42 | 16 | 0.40 s | 0.69 s | Low body, exposed ribs and quick claws. Hears movement up to 9 m away. |
| Bell Watcher | 60 | 20 | 0.90 s | 1.23 s | Turquoise staff and a teal ring show the reach of its toll. |
| Cinder Warden | 168 | 38 | 1.05 s | 1.22 s | Horned helmet, segmented plates and an amber ring. Pursuit and windups quicken at half health. |
| Blind Chorister | 98 | 27 | 0.68 s | 1.04 s | In the nave it follows splashes up to 16 m away. Guard while wading and stay outside its 1.84 m detection radius. |
| The Censor | 126 | 32 | 0.83 s | 1.12 s | The masked keeper of the Stacks takes 41% damage while armored. Solving the Index removes that protection. |

The Warden guards the Oath Token. Retreat through the route you entered when you need to recover. The Counterweight Hall pressure grate flashes for 0.68 seconds before its spikes rise. It can catch you or a creature.

The encounter table derives a budget from the template's difficulty. Spawn checks use the actual capsule shape, player distance and separation from other creatures. An open adjoining room can load its first enemy before the player crosses the threshold. Most rooms field one creature. The Cistern can add a scavenger after the Oath Token is recovered. Creatures patrol locally, react to sprinting and attacks, investigate the last sound or sighting, and retreat to their room anchor when the player leaves. Line-of-sight rays check the physical scene at impact. The current local detours and room boundaries keep enemies from chasing into passages.

![The Cinder Warden winds up an attack at the Watch Post](captures/warden.png)

## Tuning

- Light strike costs 12 stamina and deals 35 base damage over 2.04 m. Heavy costs 28 and deals 65 over 2.23 m. Their windups are 0.32 and 0.54 seconds.
- Ember bolt costs 20 stamina and one charge. It deals 44 base damage at up to 11 m along the aimed line. Draughts restore up to 42 health, or 57 with the Bellheart.
- Perfect guard has a 0.19 second window and costs 7 stamina. Regular guard spends stamina based on incoming damage and passes 23% of that damage through.
- Dodge costs 22 stamina. Its invulnerability lasts about 0.19 seconds and occupies part of the 0.40 second recovery.
- The Warden resists heavy interrupts during its committed windup. Perfect guard still staggers it.
- Blade, shield, armor and creature shapes use the shared pigment generator. The in-game sound effects are original decaying noise and resonances. No recordings were imported.

## Verification

```sh
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
godot --path . --fixed-fps 60 --resolution 1024x576 tests/combat.tscn -- --seed=314159 --capture-combat
```

The combat scene runs the live player, fixture, AI, weapon and damage systems. It places the player at known positions for repeatable encounters and drives mouse, keys, controller and touch events. It checks activation, windups, parries, blocks, dodge, healing, touch charge, ranged attacks, a shot blocked by masonry, the trap, the boss, and death and reload. The render check uses Linux Compatibility OpenGL with software graphics and dummy audio. Timing and feel on physical controllers or phones, audible mixing, and longer expedition pacing need device playtests.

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

- Light strike costs 12 stamina and deals 35 base damage over 2.27 m. Heavy costs 28 and deals 65 over 2.62 m. Their windups are 0.13 and 0.39 seconds.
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

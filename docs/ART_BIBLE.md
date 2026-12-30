# The Endless Keep · Visual foundation

The player's first sight of the order is its broken sun. Find it in gold on the gate, on the candle shrine and on the Oath Token. Its missing rays echo the broken wheel in the cistern. Keep the tallest landmark visible from the approach. Near a doorway, let the warm fixtures outline the opening and carry the player's eye to a cooler space beyond.

## Native 180p comparison

These are world-buffer captures from Godot 4.7.2 running the Compatibility renderer on Linux with Mesa llvmpipe. The donor ran from a snapshot of [narmanb/the-unwritten-path at 71c3752](https://github.com/narmanb/the-unwritten-path/tree/71c3752ba4019ed105fc6db8639972906f2d3c63). Its live settings read Painted, Close Grain, Ground Original and 320 × 180. The receiver uses the same internal dimensions at 16∶9.

| Woodland approach in The Unwritten Path | Castle approach in The Unwritten Path |
| --- | --- |
| ![Donor path and foreground strokes](captures/reference-path.png) | ![Donor stone and castle gate](captures/reference-castle.png) |

Walking toward the donor castle produced a sparkling pattern on the sunlit walls. The woodland path held larger, slanted strokes in the foreground, with bands of ochre and blue-black shade. In the Keep, individual marks sit inside larger blocks of stone. Mortar, chamfers and the facing of the arch stones carry the structure at distance. Near-field flecks fade by 11 m to keep distant ironwork visible. Nearest sampling still produces some movement in fine detail, particularly on oblique paving.

## Playable samples

Each pair uses the same player pose and seed 180013. Open a frame for the original pixel dimensions. Fire, dust and sparks advance between shots.

| Space | 180p | 360p |
| --- | --- | --- |
| Last Hearth | ![Hearth at 180p](captures/hearth180.png) | ![Hearth at 360p](captures/hearth360.png) |
| Gatehouse | ![Arches at 180p](captures/gatehouse180.png) | ![Arches at 360p](captures/gatehouse360.png) |
| Dry Cistern | ![Cistern wheel at 180p](captures/cistern180.png) | ![Cistern wheel at 360p](captures/cistern360.png) |

- **Last Hearth.** A low brazier and candle shrine flank the gate approach. The banner pair, towers, moon and gate crest survive at 180p. The iron straps, rivets, weeds and candle wicks gain definition at 360p.
- **Gatehouse.** Three transverse stone ribs compress the 5 m passage. Staggered warm sconces light opposite sides. The dark gap under the far arch stays visible while walking. At 360p, the recessed joints and hanging links separate more clearly.
- **Dry Cistern.** The 10.5 m chamber raises the eye from the empty basins to the suspended wheel. The missing spoke, broken pier, cold window and two warm exit lights establish direction. The smaller links and dust read best at 360p.

The HUD remains on the root canvas. A thin dark rim separates the reticle from light paving. Outlined prompt text sits below the ray center. The 1152 × 648 capture shows the 180p world enlarged underneath the prompt.

![Gate interaction at window resolution](captures/gate180-hud.png)

## Surface and silhouette rules

| Property | Working specification |
| --- | --- |
| Projection | 76° vertical field of view, 1.58 m eye height, 0.06–85 m camera range. A 2.4 m wide socket has a 2.75 m lintel. Decorative jamb and arch stones project inward near the edges. |
| Paint | Eight 128² RGB tiles in one cached 512 × 256 atlas. Each uses six sRGB swatches. Three deterministic layers of slanted strokes have maximum lengths of 20, 9 and 4 texels. Timber and cloth grain run vertically. |
| Scale | Ashlar and paving repeat every 4 m, 32 texels/m. A wall course is 0.5 m. Other finishes repeat every 1.8 m, about 71 texels/m. Sample the detail layer at 4.3× base frequency. |
| Edges | Darken joints and chipped corners, accent two leading edges. Vary pier courses by a few percent. Build arches from 13 separate wedge faces with a projecting keystone. Break arches from the unsupported end. |
| Color | Stone runs from violet charcoal `#25243a` to bone `#d6c8aa`. Iron starts at `#101323`, worn brass peaks at `#ffe7a7`, crimson cloth uses `#92203a` for its lower midtone. Use `#ffbc58` for the order's symbol. |
| Response | Unshaded surface shader with authored face lighting. Atlas and world use nearest sampling. Secondary pigment fades from 2–11 m. Compress bright values above 0.68 to retain warm detail. |
| Batching | Commit one indexed opaque mesh per room. Keep the interactive gate, shrines and token separate. Collision uses boxes for playable masses. Foliage and small debris are visual detail. |

## Light and atmosphere

RGB values below are artistic multipliers in the Compatibility shader. Each room supplies up to four local light positions. The lighting falls off as the square of the remaining fraction of the radius. Warm light uses (2.06, 1.16, 0.41), cold light (0.56, 1.13, 1.53). The brazier reaches 6.5 m. Gatehouse sconces reach 3.8 and 4.8 m. The cistern uses 9.5 and 6.1 m cold pools and two 5.4 m sconces.

| Surface setting | Last Hearth | Gatehouse | Dry Cistern |
| --- | --- | --- | --- |
| Ambient RGB | 0.43, 0.49, 0.73 | 0.28, 0.29, 0.46 | 0.27, 0.38, 0.52 |
| Haze RGB | 0.36, 0.32, 0.49 | 0.145, 0.133, 0.23 | 0.1, 0.23, 0.31 |

- Distance haze rises from 2.5 to 26 m and caps at 87%. Keep the silhouette of the path traceable through the haze.
- Each room bakes a 96² single-channel contact mask from solid footprints with about 0.68 m of falloff. Wall feet darken within 0.48 m. The mask approximates contact shadows. Light can reach behind props within a room.
- Flames and additive sparks animate at 12 steps/s. Warm intensity varies by 3.4%. Fade fire sprites from 13 to 24 m. Dust moves in five translucent shafts at the cistern window. The cloud and moon shader runs on a distant dome. The scene uses zero dynamic shadow maps and zero full-screen post passes.
- World resolution defaults to 180p. Settings cycle through 360p, 540p and native. Preserve aspect ratio and cap height at the window height. Keep text and touch targets on the window canvas.

## Creature standard

Start with low-poly silhouettes and small, palette-limited brush textures. Match 71 texels/m on armor and cloth. Use broad shoulder and helmet profiles to separate armored guards from low, asymmetric scavengers. Test the outer contour against the darkest gate bay and the brightest cistern window at 180p. Reserve one high-value accent for the attacking limb or weapon. Block poses at 12 steps/s and keep root motion, collision, aiming and hit windows at the physics rate. Test anticipation, strike and recovery in the same lighting as the player. The combat slice includes four low-poly silhouettes. The Ash Guard uses broad iron shoulders, the Rag Scuttler stays low, the Bell Watcher carries a turquoise staff, and the Cinder Warden uses horns and layered armor. Limb animation steps at 12 poses per second. See the [combat guide](COMBAT.md) for timing.

## Reproduce

Run from the project root on a graphical display with the Compatibility renderer.

```sh
godot --path . --fixed-fps 60 --resolution 1152x648 --script res://tests/gallery.gd
```

The script uses an isolated save under `user://gallery/`, logs its absolute path, checks both internal heights and the HUD target, opens the gate and writes world and HUD PNGs. The gallery uses the actual player camera. Compare movement in play by walking from the shrine to the gate, then down the center aisle and through the cistern. Tilt up toward the hanging wheel on entry.

## Forgotten Barracks in play

Seed 180013, Compatibility renderer, player camera. The gallery disables enemies to isolate the room silhouettes. The [Warden windup](captures/warden.png) comes from the separate combat test with simulated touch controls.

| Space | 180p | 360p |
| --- | --- | --- |
| Shield Gallery | ![Split shields at 180p](captures/gallery180.png) | ![Split shields at 360p](captures/gallery360.png) |
| Four Arches | ![Hanging sun at 180p](captures/crossing180.png) | ![Hanging sun at 360p](captures/crossing360.png) |
| Belfry of the Last Roll | ![Tally beam at 180p](captures/belfry180.png) | ![Tally beam at 360p](captures/belfry360.png) |
| Watch Post | ![Watch Post arena at 180p](captures/watch180.png) | ![Watch Post arena at 360p](captures/watch360.png) |

The gatehouse flame rests on its middle pier. The gallery repeats the split shields above the path, then breaks that pattern with a single clawed shield in the Ward. The Four Arches surround a broken sun picked out twice, in the paving and overhead. Keep the aisle clear beneath it.

The belfry uses a cold upper pool and three warm points. Count the strokes on the beam from the threshold at 180p. The matching pulls sit at 1.46 m. A blue line lights under each answered tablet. The bronze mouths have different diameters and pitches. The grille inscription repeats the marks in HUD text for players who cannot read the relief or hear the bells.

At the Watch Post, a broad floor ring frames the fight. Hold the bright lancet window above the Warden's shoulders so the ember edge of his sword reads against a darker field. Haze uses (0.33, 0.14, 0.20) here and (0.13, 0.24, 0.36) in the belfry. Both rooms use four local light slots. The creature shader applies cool shade and warm highlights to the existing brush texture. Rigid pieces share one mesh per pivot. The windup raises the sword and turns the shoulders before the damage check.

## Optional regions in layout 4

These are playable three-room prototypes connected to Counterweight Hall. The gallery uses the same 180p camera and seed as the Barracks. The two creatures are captured in their windup with seed 314159 using the combat scene.

| Drowned Cathedral | Infinite Archive |
| --- | --- |
| ![Flooded font and dry side aisle](captures/font180.png) | ![Bindery and ledger](captures/bindery180.png) |
| ![Nave with submerged pews](captures/nave180.png) | ![Index with three inlaid spokes](captures/index180.png) |
| ![Tide rose at the apse](captures/apse180.png) | ![Stacks and loose pages](captures/stacks180.png) |
| ![Blind Chorister in the Flooded Nave](captures/chorister.png) | ![Censor in the Redacted Stacks](captures/censor.png) |

**Drowned Cathedral.** Floodwater covers the floor to 0.145 m. The shader quantizes surface ripples to 17 by 33 samples per meter at eight steps per second. A broken light column leads toward each high window. The water is opaque and the reflection is painted. The room uses a cold haze of (0.08, 0.29, 0.34). Keep the tops of pews and the Chorister’s blindfold above the bright waterline. [Nave at 360p](captures/nave360.png).

**Infinite Archive.** Wood and alternating rows of book spines climb to the upper galleries. Inlaid brass borders lead down the carpet to the reader’s plinths. The shelves are 0.67 m apart. Plum haze (0.34, 0.15, 0.28) softens the high stacks. The three colors of the Index also have text labels. The selected spoke rises to the top. [Index at 360p](captures/index360.png).

## Chorister’s Vault

The blue stripes stand out from the ordinary nave stone at 180p. The vault floor repeats the broken sun from the Barracks, and candles flank the path to the choir’s votive.

| 180p | 360p |
| --- | --- |
| ![Chorister’s Vault at 180p](captures/choir-vault180.png) | ![Chorister’s Vault at 360p](captures/choir-vault360.png) |

## Release candidate review

The reference castle and path use bright, tightly packed strokes on open ground. The Barracks use the same 320 × 180 frame at 16∶9, with broader blocks of cool mortar around warm highlights. The new title view puts the brazier, broken sun and gate beside the menu. The first-person blade returns when play starts. The atlas, fog, light budget and world resolution are unchanged.

| Title | First steps | Warden windup |
| --- | --- | --- |
| ![Gate and moon beside the menu](captures/expedition-title.png) | ![Opening touch hints above stamina](captures/expedition-hearth.png) | ![Warden attack cue and simultaneous hit feedback](captures/expedition-keeper.png) |

These 1152 × 648 frames show the independent HUD at 125% scale with touch enabled. A three-line notice used to run behind DODGE and off the screen. It now wraps upward and leaves space for stamina and touch controls. At close range the Warden's crown can leave the frame. His raised weapon, floor ring and a warning below the health bar remain visible when a heavy strike lands during his windup.

To recapture on a graphics display, run the following from the project root. The test advances the live physics simulation and draws selected frames to `user://expedition-*.png`. It does not measure frame rate.

```sh
godot --fixed-fps 60 --disable-render-loop tests/expedition.tscn -- --seed=180013 --capture-route
```

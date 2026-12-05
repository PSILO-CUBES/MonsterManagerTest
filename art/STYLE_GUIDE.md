# Monster sprite style guide

Derived from the sheets in `art/sprites/` and `data/sprite_data.gd`.
All the monsters count as the house style. **Keewee and Sealeon are the main references:**
always open both before drawing, plus any other sheet close to the new creature.

## Working with the user (read this first)

- The user usually gives a rough sketch or a picture. **Polish theirs, keep their exact outline**;
  do not invent a different creature. Inventing one from a description was disliked (Shellter).
- Order: one idle sprite, the user looks, then the full sheet, the user looks, and it goes in the
  game only when they greenlight it. Keep replies short and show enlarged pictures.
- Give Aseprite files so they can fix frames themselves: `art_preview/<name>_anim.aseprite`, 32x32,
  9 frames in the standard sheet order, one layer per body part, a tag per pose.
- **Never overwrite a file in `art_preview/` that the user may have edited.** Compare its date with
  when it was written, and write a new file instead. Their edited sheet is the one that counts.
- The user exports `<name>_sheet.png` at 192x192. Check it for stray half-pixels, and clean up only
  the copy in `art/sprites/`.
- Check sprites on a mid-green background, not white: white eyes have been missed that way.
- A closed eye must not read as a mouth (Steeli).

### Putting a greenlit monster in the game

1. The sheet to `art/sprites/<id>.png`. The id is its name in lower case.
2. `data/sprite_data.gd`: copy `puff` (floating baby), `glow` (walking baby) or `shellter` (rookie).
   Scale is 0.75 for babies, 1.5 for rookies.
3. `data/monster_data.gd` (stats, attack, special), `data/evolution_data.gd` (its place in a tree),
   `SPAWNS` in `scripts/ranch/debug_menu.gd`, and the colour table below.
4. A new baby also changes the counts in `tests/evo_checks.gd`.
5. Import the project once, so `<id>.png.import` exists, then run the tests.

The user decides main and second stats, evolution conditions and names. Ask for what is missing
or use placeholders and say so.

### Drawing without Python

There is no Python here; sprites are drawn with PowerShell and C# (System.Drawing). Earlier scripts
are in `art/sprite_tools/`, as `.txt` so nothing builds or runs them. They are examples: they have
old paths and write over finished sheets, so copy them to the scratchpad and change the paths first.

- `px`: turns a picture into a 32x32 sprite. `trio`: cuts a sprite into parts and builds the 9 frames.
- `anim`: the same for a soft-shaped creature (Glow), by bending it. `gif`: an animated preview.
- `ase`: writes layered Aseprite files and checks them against the sheet.

### State on 2026-12-02

In the game, with stats and attacks that are placeholders: Shellter (from Tidlet), Puff, and Glow, which grows into Loko, Steeli or Maaph. In `art_preview/` those three
are still called `yellow`, `star` and `violet`. Puff and Glow have no wild place yet.
Also in: Lizard, Croc, Redhorn, Pibble, Fluff, Egg, Helmer, Teddy, Luna, Meggstic, Sob and Skopt. Lizard, Croc, Redhorn, Fluff and Egg are working names.
In `art_preview/` Helmer to Meggstic are `guardian`, `striker`, `healer` and `mystic`. None has a wild place.
`redhorn.png`, `pibble.png`, `fluff.png`, `egg.png`, `helmer.png`, `teddy.png`, `luna.png`, `skopt.png`, `sob.png` and `steeli.png` in `art/sprites/` are their sheets mirrored cell by cell; never flip the user's art unasked.
A navy Shellter is kept in mind as a possible shiny.

## Format

- PNG, transparent background, hard edges: no anti-aliasing or partial alpha. Exceptions, at alpha 230 (0.9):
  the bodies of Slimie's line, and the Seraph's halo.
- Sheet cells are 64x64.
- **One art pixel is 2x2 sheet pixels** (32x32 art pixels per cell), aligned to even coordinates.
- Shown at scale 1.5 in game.
- Creatures are drawn facing **right** (or front). The game mirrors them to face left.
- Feet usually sit near y=62 (`feet = Vector2(32, 62)`). Smaller or shorter creatures stand higher.
- A grown creature usually covers about 40-56 px of the cell's width and 36-58 px of its height.

## Shapes and line

- No full black outline. The silhouette is made by the body colour itself.
- Black (`#000000`) is for eyes, mouths, beaks and thin legs.
- One big, simple, readable body shape plus one or two signature features
  (Keewee's sprig and beak, Shroomie's stalks, Brainy's dish, Chubby's cheeks).
- Eyes are large and carry the expression. They usually have a small white highlight.

## Colour and shading

- Few flat colours: about 3-9 for most creatures, up to about 15 when there is more volume.
- One dominant base colour, with shades in small clusters. No dithering or smooth gradients.
- `monster_shade.gdshader` already adds a light head, darker feet, a light top rim and
  extra saturation. **Do not paint those into the sheet.**

| Creature | Main colours |
|---|---|
| Keewee | `#6abe30` `#5cad35` `#81d140` `#4b692f` |
| Sealeon | `#5fcde4` `#8dd1df` `#7cc1d5` `#53b6d5` `#4192ab` `#306082` |
| Gablino | `#6abe30` `#663931` `#8f974a` `#222034` |
| Slimie, Chubby | `#696a6a` `#847e87` `#4b4c4e` |
| Brainy | `#d77bba` `#8f4a7e` `#87989e` `#696a6a` `#cbdbfc` |
| Shroomie | `#ffffff` `#dcc8a8` `#80593a` `#c19c61` |
| Lopper | `#f4f6fa` `#dde2ec` `#cdd3e1` `#b9c1d2` `#9badb7` `#222034` |
| Shellter | `#8a6f30` `#a98c45` `#41242c` `#aa173f` `#84133a` `#c93355` |
| Puff | `#4884b6` `#69a3cf` `#93c3e2` `#386d9c` `#2c5580` |
| Glow | `#fbe88c` `#f5c468` `#e09a5c` `#b87070` `#8a5890` `#66459c` `#fffbe0` |
| Maaph | `#a31cf0` `#7c10c4` `#d24cff` `#18121e`, tail `#2f9458` `#62cc8e` `#b04a44` |
| Steeli | `#545456` `#38383c` `#74747a` `#c4c8d2` |
| Loko | `#e2be00` `#c09c00` `#f2d544` `#8e6d08`, mouth `#850000` `#c01414` |
| Lizard | `#4b692f` `#688c40` `#3a5229` `#8fae58` `#1f2c1c` `#b9bd84` |
| Croc | `#e5ef86` `#cdd470` `#a9ae55` `#7c7f3a` `#f5fab8` `#252807` |
| Redhorn | `#a23131` `#c04a42` `#82262f` `#601c2a`, horn `#b83a36` `#c84c3e` `#dc7052` |
| Pibble | `#8a6f30` `#a98c45` `#c4a25a` `#6a5424` `#48381a`, eyes `#ffffff` `#e4dcc0` |
| Fluff | `#ffffff` `#f3f0f2` `#dcd7e0` `#bdb7c6`, cheeks `#f6c6ca` |
| Egg | shell `#f7f1e4` `#ddd2b8` `#a89a78`, green `#aeba8d` `#98a578` `#7e8a5e` `#59633f` |
| Helmer | `#8c2219` `#6c1411` `#520c0c` `#b03a2c` `#270304`, claws `#c8a88c` |
| Teddy | `#00a2c6` `#2cbcdc` `#6cd8ec` `#0086aa` `#006688`, ears `#f0b8c0` |
| Luna | `#a864b6` `#bc7cca` `#8c4a9a` `#683474` `#4c2258`, moon `#f4e6f8` `#e2c4ec` |
| Meggstic | `#48448e` `#6460b4` `#8a86d8` `#34306c`, face `#fbe88c` `#f5c468`, shell `#f7f1e4` `#e8dec8`, gem `#5fe0d0` |
| Sob | `#000000` `#0e0e0e` `#1e1e1e` `#2e2e2e` `#ffffff` |
| Skopt | `#a82468` `#8c1256` `#730044` `#560034` `#38001f`, mane `#7ad84e` `#4fb32f` `#3a9128` `#276b22`, belly `#d2aaff` `#b57bff` `#8a58d4`, lightning `#ffef1a` `#d8c000` |
| Embereen | `#d20303` `#bc0202` `#a60000` `#df7126` `#fbf236` |
| Ferret | `#4c5270` `#666d8c` `#848ba8` `#a2a9c2` `#bec4d8`, lightning `#ffd81a` `#ebb800` `#fff07a` |

## Poses and animation

The game uses `idle`, `walk`, `train`, `tired`, `hurt` and `happy`, each a list of
(column, row) cells declared in `data/sprite_data.gd`.

- Animation is small and economical: a squash, a stretch, a step, a bobble moving.
- Expressions change mostly through the eyes: closed arcs for happy, slanted or
  half-lidded for tired and hurt.
- Chubby and Brainy are the model for a 3x3 sheet (192x192):
  - idle `(0,0) (1,0)`
  - walk `(0,0) (1,0) (0,0) (2,0)`
  - happy `(0,1) (1,1)`
  - train `(2,1) (0,2)`
  - tired `(1,2)`
  - hurt `(2,2)`
- Keep the feet on the same line between frames unless the pose is meant to drop.

Note: `alien.png` was meant as a player character, not a monster, and may not be used.
Don't take it as a reference for new monsters.

## Standard sheet for new monsters (2026-12-02)

Nine frames in a 3x3 sheet (192x192). This replaces the Chubby layout above for new work.

| | column 0 | column 1 | column 2 |
|---|---|---|---|
| row 0 | walk 1 (also idle) | walk 2 | walk 3 |
| row 1 | walk 4 | happy | sleep (peaceful) |
| row 2 | attack | cast | faint (painful, clearly different from sleep) |

## Evolution design

Babies split into several evolutions, so a baby should not look too much like any one of
them. `art_preview/unused_baby_idle.png` was liked but is not being used for that reason.

### Tidlet (the seahorse baby)

Base sprite: `art_preview/tidlet_idle.png` (the user's own shape, palette 25).
Colours: `#44609a` body, `#374c82` and `#2b3866` shade, `#6680b4` light, `#d9cdb8` cream,
`#7482a0` blend beside the cream, `#1a1a36` eyes, `#f6f6f2` glint.
Contrasting colours used for every highlight looked too retro: keep the cream to the trunk
and belly, and blend its edge.

## Format differences

These are part of the style too, but their technical format differs. Use the standard
format above for new sprites unless asked otherwise.

- `alien.png`: 96x96, smooth rendered look, single frame.
- `zygot.png`: 1x art pixels, very pale, a deliberately small creature.
- `embereen.png`: 1x detail, six-frame flickering flame in columns, one pose per row.
- `lopper.png`: mostly on the 2x grid with some finer pixels; one row of six frames.

## Checklist for a new sprite

1. Open Keewee and Sealeon, and the existing creature closest to the new one.
2. Draw the idle frame first and get it approved before animating.
3. Preview it enlarged, next to the references, on a mid-green background.
4. Check the 2x2 grid, hard alpha and colour count.
5. Save new work under `art_preview/`. Move it to `art/sprites/` only once approved.
6. Add its entry to `data/sprite_data.gd`.

## Feedback log

Add corrections here as they come up, one line each, with the date.

- 2026-12-02: Give sprites depth (light, mid and dark tones, darker far-side limbs); flat looks cheap.
- 2026-12-02: Avoid outline-like lines around limbs, goofy faces and small, weak horns.
- 2026-12-02: Preferred base form is `art_preview/dragon_idle_fixed.png` (the user's own edit; not v3): simple shapes, layered
  shading, horns rooted in the head. Big swept horns and a heavy brow read as an evolution.
- 2026-12-03: Slimie's line (Slimie, Chubby, the fat slime) is "dyed": drawn in greys around `#696a6a`,
  body at alpha 230 (0.9), eyes solid. The game swaps the grey for a random colour, keeping lighter
  and darker greys lighter and darker, and the colour carries over when Slimie evolves.
- 2026-12-03: The Seraph's halo is at alpha 230 (0.9), in every frame, 8 pixels above the ball and
  following it; the wings and ball stay solid.

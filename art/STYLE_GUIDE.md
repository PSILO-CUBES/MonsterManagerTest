# Monster sprite style guide

Derived from the sheets in `art/sprites/` and `data/sprite_data.gd`.
All the monsters count as the house style. **Keewee and Sealeon are the main references:**
always open both before drawing, plus any other sheet close to the new creature.

## Format

- PNG, transparent background, hard edges: no anti-aliasing or partial alpha.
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
| Embereen | `#d20303` `#bc0202` `#a60000` `#df7126` `#fbf236` |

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

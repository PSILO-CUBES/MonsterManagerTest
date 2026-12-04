class_name SpriteData
extends RefCounted
## The character sheets in res://art/sprites and how each one is animated.
## Frames are (column, row) cells of the sheet.
##
##   cell    size of one frame, in sheet pixels
##   scale   world pixels per sheet pixel; the ground uses 3 world pixels per
##           art pixel, so 2-pixel art is shown at 1.5 and 1-pixel art at 3
##   feet    the point of a frame that stands on the ground
##   pixel   optional: sheet pixels in one art pixel, for monster_shade; 2 if left out
##   lower  optional: poses drawn lower in their frame, and by how much
##   flame   optional: the columns of the sheet are this many frames of a flame
##           that flickers at its own "fps", and each row is one drawing, so
##           poses only name rows (their column is 0)
##   embers  optional: the part of a frame that sparks come off while walking
##   float   optional: it bobs up and down in the air
##   dyed    optional: each one has a body colour of its own, put in place of the grey
##           of the sheet; black and white, such as eyes, stay as drawn
## Poses: "idle", "walk", "train", "tired", "hurt" and "happy" (being petted).
## Optional: "cast" while it uses its special in battle, "train" if left out.

## What the colour of a "dyed" monster is picked between, at random. Hue goes round
## the wheel, 1 back to 0: these leave out only the greens of grass.
const DYE_HUE := Vector2(0.43, 1.31)
## Grey to neon.
const DYE_SATURATION := Vector2(0.05, 1.0)
## Never dark, so that black eyes stand out, up to pastel.
const DYE_LIGHTNESS := Vector2(0.58, 0.86)

const SHEETS := {
	"embereen": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 52),
		"flame": {"frames": 6, "fps": 8.0},
		"embers": Rect2(18, 12, 22, 10),
		"idle": [Vector2i(0, 0), Vector2i(0, 1)],
		"walk": [Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 3), Vector2i(0, 1), Vector2i(0, 0)],
		"tired": [Vector2i(0, 4)],
		"hurt": [Vector2i(0, 5)],
		"happy": [Vector2i(0, 2)],
	},
	"keewee": {
		"cell": 64, "scale": 1.5, "feet": Vector2(34, 62),
		"idle": [Vector2i(1, 0)],
		"walk": [Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0)],
		"train": [Vector2i(1, 1), Vector2i(1, 0)],
		"tired": [Vector2i(0, 2)],
		"hurt": [Vector2i(1, 2)],
		"happy": [Vector2i(0, 1)],
	},
	"sealeon": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 52),
		"lower": {"tired": 8, "hurt": 12},
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)],
		"train": [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0)],
		"tired": [Vector2i(0, 2)],
		"hurt": [Vector2i(1, 2)],
		"happy": [Vector2i(0, 1)],
	},
	# The same scale as the grown monsters, as in Incremon: it is drawn smaller.
	"zygot": {
		"cell": 64, "scale": 1.5, "feet": Vector2(34, 48), "pixel": 1,
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
		"train": [Vector2i(2, 0), Vector2i(3, 0)],
		"tired": [Vector2i(3, 0)],
		"hurt": [Vector2i(3, 0)],
		"happy": [Vector2i(2, 0), Vector2i(3, 0)],
	},
	# Walking cycles the four frames; happy and tired are the face-only variants.
	"lopper": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 56),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(1, 0), Vector2i(0, 0), Vector2i(3, 0), Vector2i(2, 0)],
		"train": [Vector2i(0, 0)],
		"tired": [Vector2i(5, 0)],
		"hurt": [Vector2i(0, 0)],
		"happy": [Vector2i(4, 0)],
	},
	"gablino": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 60),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0)],
		"train": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 0)],
		"tired": [Vector2i(1, 2)],
		"hurt": [Vector2i(0, 3)],
		"happy": [Vector2i(0, 0), Vector2i(1, 0)],
	},
	# A baby: shown at half size, which makes its art pixels the size of Zygot's.
	"slimie": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62), "dyed": true,
		"idle": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"train": [Vector2i(0, 1), Vector2i(1, 1)],
		"tired": [Vector2i(2, 0)],
		"hurt": [Vector2i(1, 1)],
		"happy": [Vector2i(0, 0), Vector2i(1, 0)],
	},
	"shroomie": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 3), Vector2i(0, 0)],
		"train": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 0)],
		"tired": [Vector2i(0, 2)],
		"hurt": [Vector2i(1, 2)],
		"happy": [Vector2i(1, 1), Vector2i(0, 0)],
	},
	# Dyed like Slimie, whose colour it keeps when it grows into it.
	"chubby": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62), "dyed": true,
		"idle": [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(2, 0)],
		"train": [Vector2i(2, 1), Vector2i(0, 2)],
		"tired": [Vector2i(1, 2)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(0, 1), Vector2i(1, 1)],
	},
	# It floats: only the hurt frame reaches down to its feet.
	"brainy": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62), "float": true,
		"idle": [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(2, 0)],
		"train": [Vector2i(2, 1), Vector2i(0, 2)],
		"tired": [Vector2i(1, 2)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(0, 1), Vector2i(1, 1)],
	},
	# A baby: shown at half size, as Slimie is. It creeps like an inchworm.
	# Row 0: upright, lower, stretched out; row 1: happy, attack; row 2: asleep.
	"tidlet": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 60),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0)],
		"train": [Vector2i(1, 1), Vector2i(0, 0)],
		"tired": [Vector2i(0, 2), Vector2i(1, 2)],
		"hurt": [Vector2i(0, 2), Vector2i(1, 2)],
		"happy": [Vector2i(0, 1)],
	},
	# Row 0: stand and two steps; row 1: happy, happy, lunge; row 2: asleep.
	"jadkin": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(1, 0), Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 0)],
		"train": [Vector2i(2, 1), Vector2i(0, 0)],
		"tired": [Vector2i(0, 2), Vector2i(1, 2)],
		"hurt": [Vector2i(1, 2)],
		"happy": [Vector2i(0, 1), Vector2i(1, 1)],
	},
	# Row 0: stand, reach, pull; row 1: draw in, happy, asleep; row 2: attack, cast, faint.
	"shellter": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 64),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	# A baby: shown at half size, as Slimie is. It floats until it faints.
	# Row 0: three of drifting; row 1: the fourth, happy, asleep; row 2: attack, cast, faint.
	"puff": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62), "float": true,
		"idle": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	# Glow and its evolutions, laid out as Shellter is.
	"glow": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"maaph": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"steeli": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"loko": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"lizard": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"helmer": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"teddy": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"luna": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"meggstic": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62), "float": true,
		"idle": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"sob": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"skopt": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"croc": {
		"cell": 64, "scale": 1.5, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"redhorn": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"pibble": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"fluff": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"egg": {
		"cell": 64, "scale": 0.75, "feet": Vector2(32, 62),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	# The challengers that neglected rookies grow into. Snoobb is dyed, as Chubby is.
	"mourner": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"snoobb": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94), "dyed": true,
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"crasher": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"abomination": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"bird_knight": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"fire_dog": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"seraph": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94), "float": true,
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"drillop": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"ice_mage": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 92),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"mermaid": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94), "float": true,
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"fire_cannonier": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"holy_snake": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 92),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"mach": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 96),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"brainoscope": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"prophecy": {
		"cell": 96, "scale": 1.5, "feet": Vector2(48, 94),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
		"train": [Vector2i(0, 2)],
		"cast": [Vector2i(1, 2)],
		"tired": [Vector2i(2, 1)],
		"hurt": [Vector2i(2, 2)],
		"happy": [Vector2i(1, 1)],
	},
	"alien": {
		"cell": 96, "scale": 1.5, "feet": Vector2(46, 96),
		"idle": [Vector2i(0, 0)],
		"walk": [Vector2i(0, 0)],
		"train": [Vector2i(0, 0)],
		"tired": [Vector2i(0, 0)],
		"hurt": [Vector2i(0, 0)],
		"happy": [Vector2i(0, 0)],
	},
}


static func is_dyed(sprite: String) -> bool:
	return SHEETS[sprite].get("dyed", false)


## A colour for a new "dyed" monster; any other has the `usual` one.
static func roll_color(sprite: String, usual: Color) -> Color:
	if not is_dyed(sprite):
		return usual
	return Color.from_ok_hsl(fposmod(randf_range(DYE_HUE.x, DYE_HUE.y), 1.0),
			randf_range(DYE_SATURATION.x, DYE_SATURATION.y),
			randf_range(DYE_LIGHTNESS.x, DYE_LIGHTNESS.y))


## Every cell a pose can show, counting each flame frame of a sheet that has them.
static func cells_of(sprite: String, pose: String) -> Array[Vector2i]:
	var sheet: Dictionary = SHEETS[sprite]
	var result: Array[Vector2i] = []
	for frame: Vector2i in sheet[pose]:
		for column: int in sheet.get("flame", {}).get("frames", 1):
			result.append(frame + Vector2i(column, 0))
	return result

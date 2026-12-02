class_name ThemeLooks
extends RefCounted
## The colours the ground is painted with and the props that stand on it. A theme in
## ThemeData names one of these, and the hunting grounds, the battle arena and the
## hub island are all painted from it.

## One entry = one look. Colours go from light to dark unless it says otherwise.
##   marks   what is drawn all over the ground, a key of MARKS
##   ground  low, raised and higher ground: base, patch, mark and light colour
##   fringe  the line under the edge of raised ground
##   path    trodden ground: base, stones, light bits, and two that blend its edge
##   earth   the sides of raised ground, and
##   stone   the same for the higher ground
##   wall    a ridge of rock
##   island  the island from above: lit edge, overhang, soil (three) and rock (three)
##   rim     the wall round the arena, a key of RanchArt.RIMS
##   tree    trees on the small map
##   props   which picture takes the place of one of the usual ones
const LOOKS := {
	"grass": {
		"marks": "tufts",
		"ground": [
			["5c9a3c", "538f37", "437a30", "7cbb45"],
			["78b344", "6ea83f", "558f36", "99e550"],
			["95c64e", "8abb49", "6ea83f", "c0ec6e"],
		],
		"fringe": ["33562a"],
		"path": ["d09a62", "a8704a", "e2b077", "8f974a", "a8a050"],
		"earth": ["b57a50", "8f563b", "663931", "45283c"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["99e550", "4b692f", "d9a066", "8f563b", "663931", "5a3a52", "45283c", "33213a"],
		"rim": "platform",
		"tree": ["3f7a34"],
		"props": {},
	},
	"sand": {
		"marks": "ripples",
		"ground": [
			["dcb27a", "d5a96f", "c4945f", "e8c48e"],
			["e5c08a", "deb67e", "cda169", "f1d3a0"],
			["edcf9f", "e6c592", "d5b07b", "f8e2b8"],
		],
		"fringe": ["a3694a"],
		"path": ["bb8558", "a26c48", "c99668", "cfa06a", "c59260"],
		"earth": ["cc8659", "b26a48", "8d4f3b", "5c333a"],
		"stone": ["da9d6c", "c48057", "9d5d44", "63383a"],
		"wall": ["f0d0a0", "e0b384", "d2a071", "c38d61", "a97553", "8f5d46", "764a3d", "57353a"],
		"island": ["f8e2b8", "ab7650", "da9d6c", "b26a48", "8d4f3b", "6f4044", "57353a", "402733"],
		"rim": "track",
		"tree": ["6f8f45"],
		"props": {
			"tree": "cactus", "bush": "dry_bush", "flowers": "dry_grass", "rocks": "red_rocks",
			"boulder": "red_boulder", "cave": "red_cave", "stump": "bones",
		},
	},
}

## The little marks on the ground: the dots in the mark colour and in the light one.
## They fit in 6 x 4 art pixels.
const MARKS := {
	"tufts": {
		"dark": [Vector2i(0, 0), Vector2i(4, 0), Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 2)],
		"light": [Vector2i(2, 1)],
	},
	"ripples": {
		"dark": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 1),
				Vector2i(5, 1)],
		"light": [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	},
}


## The look of a theme, with its colours ready to paint with.
static func of(theme_id: String) -> Dictionary:
	var look: Dictionary = LOOKS[ThemeData.THEMES[theme_id]["look"]].duplicate()
	for key: String in look:
		if not look[key] is Array:
			continue
		if look[key][0] is Array:
			look[key] = look[key].map(_colors)
		else:
			look[key] = _colors(look[key])
	return look


## What stands in a theme's place of one of the usual props.
static func prop(theme_id: String, picture: String) -> String:
	return LOOKS[ThemeData.THEMES[theme_id]["look"]]["props"].get(picture, picture)


static func _colors(names: Array) -> Array:
	return names.map(func(shade: String) -> Color: return Color(shade))

class_name Wind
extends RefCounted
## The wind: every setting for it and for what it carries through the air, and
## the materials that make plants, flags and grass move in it.
##
## To let a place have wind, give its plants their material with stir(), its
## ground that of ground_material(), and add a Weather node, which also keeps the wind blowing.

# --- How it blows -----------------------------------------------------------

## The way it blows, across the ranch and slightly down it. The flags are painted
## flying to the right.
const DIRECTION := Vector2(0.97, 0.24)
## How hard gusts bend things: 0 is none, 0.5 is half, 1.5 is stormy. This and
## BREEZE are for everywhere; ThemeData has how windy each kind of place is.
const GUST := 1.0
## How much things sway between gusts.
const BREEZE := 0.3
## How fast a gust sweeps across, in world pixels a second. The screen is 1920
## world pixels wide when zoomed in.
const SWEEP_SPEED := 700.0
## Seconds between gusts, and how long one lasts where it passes.
const GUST_EVERY := 5.5
const GUST_LASTS := 2.2

# --- What moves -------------------------------------------------------------

## Pictures that sway. `reach`: how many art pixels the top leans in a full gust.
## `still`: how many rows at the bottom of the picture never move, such as a trunk.
## `whole`: 1 if it is so small that the rest moves in one piece.
const PLANTS := {
	"tree": {"reach": 2.8, "still": 13.0},
	"bush": {"reach": 1.5, "still": 4.0},
	"flowers": {"reach": 1.2, "still": 4.0, "whole": 1.0},
	"reeds": {"reach": 2.4, "still": 5.0},
	"palm": {"reach": 3.2, "still": 8.0},
	"dry_bush": {"reach": 1.5, "still": 4.0},
	"dry_grass": {"reach": 1.2, "still": 4.0, "whole": 1.0},
	"ash_tree": {"reach": 2.4, "still": 13.0},
	"ash_bush": {"reach": 1.5, "still": 4.0},
	"bog_tree": {"reach": 2.8, "still": 13.0},
	"bog_bush": {"reach": 1.5, "still": 4.0},
	"snow_tree": {"reach": 2.4, "still": 13.0},
	"snow_bush": {"reach": 1.5, "still": 4.0},
	"cave_tree": {"reach": 2.0, "still": 13.0},
	"cherry_tree": {"reach": 2.8, "still": 13.0},
}
## Pictures with cloth that ripples. `reach`: how many art pixels its free end
## moves up and down. `pole`: how many columns on the left never move.
const FLAGS := {
	"flag": {"reach": 1.4, "pole": 6.0},
}

# --- What is in the air -----------------------------------------------------

## What a Weather node can blow about. ThemeData says what goes where
## and how many.
##   drift   slowest and fastest along the wind, in world pixels a second
##   gust    how much faster a full gust makes them
##   fall    slowest and fastest downwards
##   flutter how far they bob up and down, in world pixels
##   turn    how many shapes they go through a second, 0 to keep the first
##   shapes  each a list of rectangles in art pixels; the second one and on are
##           drawn a little darker
##   colors  one is picked for each; they may be see-through
const WEATHER := {
	"dust": {
		"drift": [3.0, 14.0], "gust": 20.0, "fall": [6.0, 18.0],
		"flutter": 6.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 1, 1)]],
		"colors": [Color(0.7, 0.72, 0.85, 0.55), Color(0.55, 0.58, 0.72, 0.45)],
	},
	"petals": {
		"drift": [30.0, 70.0], "gust": 190.0, "fall": [25.0, 55.0],
		"flutter": 18.0, "turn": 2.5,
		"shapes": [[Rect2(0, 0, 2, 1), Rect2(0, 1, 3, 1)], [Rect2(1, 0, 2, 2)]],
		"colors": [Color("f4b8d0"), Color("e88cb4"), Color("fcdce8")],
	},
	"pages": {
		"drift": [14.0, 40.0], "gust": 120.0, "fall": [8.0, 26.0],
		"flutter": 20.0, "turn": 1.6,
		"shapes": [[Rect2(0, 0, 4, 3)], [Rect2(1, 0, 3, 4)], [Rect2(0, 1, 5, 2)]],
		"colors": [Color("e8dcc0"), Color("d4c8aa")],
	},
	"motes": {
		"drift": [4.0, 18.0], "gust": 60.0, "fall": [2.0, 10.0],
		"flutter": 22.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 1, 1)], [Rect2(0, 0, 2, 2)]],
		"colors": [Color("c8fff4"), Color("7cf0e0"), Color("fbf2a0")],
	},
	"leaves": {
		"drift": [45.0, 95.0], "gust": 210.0, "fall": [10.0, 30.0],
		"flutter": 14.0, "turn": 3.0,
		"shapes": [
			[Rect2(1, 0, 3, 1), Rect2(0, 1, 3, 1)],
			[Rect2(0, 1, 4, 1), Rect2(1, 2, 2, 1)],
			[Rect2(0, 0, 3, 1), Rect2(1, 1, 3, 1)],
			[Rect2(1, 0, 1, 3), Rect2(2, 1, 1, 2)],
		],
		"colors": [
			Color("a9d45c"), Color("8fc04c"), Color("c0de7c"),
			Color("e8a3c4"), Color("f0bcd3"),
		],
	},
	"green_leaves": {
		"drift": [35.0, 75.0], "gust": 180.0, "fall": [20.0, 45.0],
		"flutter": 16.0, "turn": 2.5,
		"shapes": [
			[Rect2(1, 0, 3, 1), Rect2(0, 1, 3, 1)],
			[Rect2(0, 1, 4, 1), Rect2(1, 2, 2, 1)],
			[Rect2(0, 0, 3, 1), Rect2(1, 1, 3, 1)],
			[Rect2(1, 0, 1, 3), Rect2(2, 1, 1, 2)],
		],
		"colors": [Color("a9d45c"), Color("8fc04c"), Color("c0de7c"), Color("d9cf6a")],
	},
	"sand": {
		"drift": [260.0, 520.0], "gust": 520.0, "fall": [0.0, 25.0],
		"flutter": 10.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 3, 1)]],
		"colors": [Color(0.96, 0.85, 0.64, 0.7), Color(0.88, 0.72, 0.48, 0.7)],
	},
	"rain": {
		"drift": [110.0, 130.0], "gust": 120.0, "fall": [950.0, 1200.0],
		"flutter": 0.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 1, 5)]],
		"colors": [Color(0.8, 0.9, 1.0, 0.4), Color(0.7, 0.82, 0.95, 0.4)],
	},
	"snow": {
		"drift": [15.0, 45.0], "gust": 320.0, "fall": [40.0, 85.0],
		"flutter": 10.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 2, 2)]],
		"colors": [Color(1.0, 1.0, 1.0, 0.9), Color(0.85, 0.92, 1.0, 0.9)],
	},
	"embers": {
		"drift": [10.0, 40.0], "gust": 90.0, "fall": [-60.0, -20.0],
		"flutter": 12.0, "turn": 0.0,
		"shapes": [[Rect2(0, 0, 1, 1)]],
		"colors": [Color("f2903c"), Color("d9602c"), Color("8a8088"), Color("6f6670")],
	},
}

const SWAY_SHADER := preload("res://scripts/visuals/wind_sway.gdshader")
const GRASS_SHADER := preload("res://scripts/visuals/wind_grass.gdshader")

## Seconds it has been blowing. Weather nodes move it on.
static var now := 0.0
## How windy it is here, from the theme of the place.
static var strength := 1.0
## What moves -> the material shared by everything of that kind.
static var _materials := {}


## Lets time pass for everything in the wind of a place this windy.
static func blow(delta: float, how_windy: float) -> void:
	now += delta
	strength = how_windy
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter("now", now)
		material.set_shader_parameter("gust_strength", GUST * strength)
		material.set_shader_parameter("breeze", BREEZE * strength)


## Makes a sprite move, if it shows something that does ("tree", for example).
## Its position has to be the spot it stands on.
static func stir(sprite: Sprite2D, picture: String) -> void:
	if PLANTS.has(picture) or FLAGS.has(picture):
		sprite.material = material_for(picture)


## The material for the painted ground of a theme.
static func ground_material(theme_id: String) -> ShaderMaterial:
	var material := material_for("ground " + ThemeData.THEMES[theme_id]["look"])
	var tones := PackedVector3Array()
	for level: Array in ThemeLooks.of(theme_id)["ground"].slice(0, 2):
		for tone: Color in level:
			tones.append(Vector3(tone.r, tone.g, tone.b))
	material.set_shader_parameter("tones", tones)
	return material


## The material for a plant or a flag, or ground_material().
static func material_for(what: String) -> ShaderMaterial:
	if _materials.has(what):
		return _materials[what]
	var material := ShaderMaterial.new()
	material.shader = GRASS_SHADER if what.begins_with("ground") else SWAY_SHADER
	var settings := {
		"now": now, "direction": DIRECTION, "gust_strength": GUST * strength,
		"breeze": BREEZE * strength,
		"sweep_speed": SWEEP_SPEED, "gust_every": GUST_EVERY, "gust_lasts": GUST_LASTS,
	}
	settings.merge(PLANTS.get(what, {}))
	settings.merge(FLAGS.get(what, {}))
	for setting: String in settings:
		material.set_shader_parameter(setting, settings[setting])
	_materials[what] = material
	return material


## How hard a gust is blowing at a point of the world, 0 for none. The same sum as
## in wind.gdshaderinc.
static func gust_at(point: Vector2) -> float:
	var since := now - point.dot(DIRECTION) / SWEEP_SPEED
	return GUST * strength * maxf(_pulse(since, GUST_EVERY), 0.6 * _pulse(since + 2.0, GUST_EVERY * 1.618))


static func _pulse(since: float, every: float) -> float:
	var at := fposmod(since, every) / GUST_LASTS
	return smoothstep(0.0, 0.3, at) * (1.0 - smoothstep(0.4, 1.0, at))

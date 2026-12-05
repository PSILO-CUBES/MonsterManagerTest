class_name TeamButton
extends Button
## A wild team in the battle menu: who is in it.

## How much room each monster of the team gets.
const SLOT := 138.0
## The most a monster takes up in its slot.
const ROOM := Vector2(SLOT, 132.0)
const FEET := 171.0
const NARROWEST := 240.0

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

## Ids from RanchData.FREE_BATTLE_ENEMIES.
var team: Array = []

var _portraits: Array[Sprite2D] = []


func _init(wild: Array = []) -> void:
	team = wild
	for id in wild:
		var portrait := Sprite2D.new()
		_portraits.append(portrait)
		add_child(portrait)
	custom_minimum_size = Vector2(maxf(NARROWEST, wild.size() * SLOT + 24.0), 240.0)
	focus_mode = Control.FOCUS_NONE
	theme_type_variation = "StationCard"


func _draw() -> void:
	var left := (size.x - team.size() * SLOT) / 2.0
	RanchArt.text(self, EvolutionData.stage_of(RanchData.FREE_BATTLE_ENEMIES[team[0]]).capitalize(),
			Vector2(size.x / 2.0, 30.0), RanchArt.SMALL, RanchArt.ACCENT)
	for i in team.size():
		var sprite: String = RanchData.FREE_BATTLE_ENEMIES[team[i]]
		var feet := Vector2(left + SLOT * (i + 0.5), FEET)
		var shrink := MonsterShade.fit_shrink(sprite, ROOM)
		var shadow := MonsterShade.shadow_for(sprite)
		var span := shadow.get_size() * RanchArt.PX * shrink
		draw_texture_rect(shadow, Rect2(feet - span / 2.0, span), false)
		MonsterShade.show_portrait(_portraits[i], sprite, feet, shrink)
		RanchArt.text(self, MonsterData.MONSTERS[team[i]]["name"], Vector2(feet.x, FEET + 39.0),
				RanchArt.SMALL, RanchArt.INK)

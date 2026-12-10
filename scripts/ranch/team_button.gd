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
## For each of them, whether you have come across it; the ones you have not are black
## shapes and "???".
var seen: Array = []
## What it costs to enter, and whether you have that much.
var fee := 0
var affordable := true

var _portraits: Array[Sprite2D] = []


func _init(wild: Array = [], known: Array = []) -> void:
	team = wild
	seen = known if known.size() == wild.size() else wild.map(func(_id) -> bool: return true)
	for id in wild:
		var portrait := Sprite2D.new()
		_portraits.append(portrait)
		add_child(portrait)
	custom_minimum_size = Vector2(maxf(NARROWEST, wild.size() * SLOT + 24.0), 270.0)
	focus_mode = Control.FOCUS_NONE
	theme_type_variation = "StationCard"


## The tiers in a team, lowest first, such as "Rookie + Challenger".
static func tier_label(ids: Array) -> String:
	var names: Array[String] = []
	for stage: String in RanchData.STAGES:
		for id: String in ids:
			if EvolutionData.stage_of(RanchData.FREE_BATTLE_ENEMIES[id]) == stage:
				var shown := "Veteran" if stage == "master" else stage.capitalize()
				if not names.has(shown):
					names.append(shown)
	return " + ".join(names)


## A coin and what it costs, on a dark tag at the bottom of the card.
func _draw_price() -> void:
	var number := str(fee)
	var width := 22.0 + 10.0 + RanchArt.text_width(number, RanchArt.SMALL)
	var tag := Rect2(Vector2((size.x - width) / 2.0 - 14.0, size.y - 44.0), Vector2(width + 28.0, 32.0))
	draw_rect(tag.grow(2.0), Color("2b2018"))
	draw_rect(tag, Color("4d3a2a"))
	var coin := Vector2(tag.position.x + 14.0 + 11.0, tag.get_center().y)
	var gold := Color("f0c030") if affordable else Color("8a7a60")
	draw_circle(coin, 11.0, Color("2b2018"))
	draw_circle(coin, 9.0, gold)
	draw_circle(coin, 5.0, gold.darkened(0.2))
	draw_circle(coin + Vector2(-1.0, -1.0), 4.0, gold.lightened(0.25))
	RanchArt.text(self, number, Vector2(coin.x + 11.0 + 10.0 + RanchArt.text_width(number, RanchArt.SMALL) / 2.0, tag.get_center().y + 6.0),
			RanchArt.SMALL, Color("fff1d6") if affordable else Color("ff7a7a"))


func _draw() -> void:
	if fee > 0:
		_draw_price()
	var left := (size.x - team.size() * SLOT) / 2.0
	RanchArt.text(self, tier_label(team), Vector2(size.x / 2.0, 30.0), RanchArt.SMALL, RanchArt.ACCENT)
	for i in team.size():
		var sprite: String = RanchData.FREE_BATTLE_ENEMIES[team[i]]
		var feet := Vector2(left + SLOT * (i + 0.5), FEET)
		var shrink := MonsterShade.card_shrink(sprite, ROOM)
		var shadow := MonsterShade.shadow_for(sprite)
		var span := shadow.get_size() * RanchArt.PX * shrink
		draw_texture_rect(shadow, Rect2(feet - span / 2.0, span), false)
		# One you have not come across is only a black shape.
		MonsterShade.show_portrait(_portraits[i], sprite, feet, shrink, Color.WHITE if seen[i] else Color.BLACK)
		RanchArt.text(self, MonsterData.MONSTERS[team[i]]["name"] if seen[i] else "???", Vector2(feet.x, FEET + 39.0),
				RanchArt.SMALL, RanchArt.INK)

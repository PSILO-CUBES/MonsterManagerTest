class_name FighterButton
extends Button
## One of your monsters in the battle menu: how it looks and what it fights
## with. It stays pressed while it is on your team. A hurt one cannot be picked;
## babies can.

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

var monster: RaisedMonster
## Its number on your team, 0 while it is not on it.
var place := 0

var _portrait := Sprite2D.new()


func _init(fighter: RaisedMonster = null) -> void:
	add_child(_portrait)
	monster = fighter
	custom_minimum_size = Vector2(264.0, 285.0)
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
	theme_type_variation = "StationCard"
	if monster != null:
		disabled = monster.battle_refusal() != ""


func _draw() -> void:
	if monster == null:
		return
	var middle := size.x / 2.0
	RanchArt.text(self, monster.display_name(), Vector2(middle, 33.0), RanchArt.BIG, RanchArt.INK)
	if place > 0:
		RanchArt.text(self, str(place), Vector2(24.0, 33.0), RanchArt.BIG, RanchArt.ACCENT)

	MonsterShade.show_portrait(_portrait, monster.sprite, Vector2(middle, 168.0),
			MonsterShade.card_shrink(monster.sprite, Vector2(size.x - 24.0, 132.0)), Color.WHITE,
			monster.color())

	var refusal := monster.battle_refusal()
	if refusal != "":
		RanchArt.text(self, refusal, Vector2(middle, 222.0), RanchArt.SMALL, RanchArt.ACCENT)
		return
	var stats := MonsterData.STAT_NAMES
	for i in stats.size():
		# Two columns; the odd one out sits in the middle of the last line.
		var across := -60.0 if i % 2 == 0 else 60.0
		if i == stats.size() - 1 and i % 2 == 0:
			across = 0.0
		var at := Vector2(middle + across, 192.0 + (i / 2) * 25.0)
		RanchArt.text(self, "%s %d" % [MonsterData.STAT_LABELS[stats[i]], monster.stats[stats[i]]], at,
				RanchArt.SMALL, RanchArt.ACCENT)

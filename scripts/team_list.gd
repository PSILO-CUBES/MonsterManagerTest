class_name TeamList
extends Control
## Your monsters in a battle, down the left side: portrait, number, HP and MP.
## The one you control is gold, the one Tab would switch to is marked, and a
## knocked out one is greyed. It only shows things, so clicks pass through it.

const CARD := Vector2(204.0, 84.0)
const GAP := 8.0
const TAG := Vector2(54.0, 36.0)
## Where a portrait's feet stand on its card.
const FEET := Vector2(46.0, 68.0)
## Portraits are the size monsters are on the field.
const PORTRAIT_SHRINK := Monster.ART_SCALE
## The middle of the numbers and bars, and the width of a bar.
const NUMBERS := 138.0
## The most a portrait takes up on its card.
const ROOM := Vector2(84.0, 76.0)
const BAR_WIDTH := 108.0
const HP_COLOR := Color("6abe30")
const MP_COLOR := Color("5fcde4")
const GREY := Color("847e87")
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

var _arena: Arena
## The picture on each card, by its place in the team.
var _portraits: Array[Sprite2D] = []


func refresh(arena: Arena) -> void:
	_arena = arena
	while _portraits.size() < arena.team.size():
		var portrait := Sprite2D.new()
		_portraits.append(portrait)
		add_child(portrait)
	for i in _portraits.size():
		# The combat demo has no sprites.
		_portraits[i].visible = i < mini(arena.team.size(), arena.challengers.size())
	size = Vector2(CARD.x + GAP + TAG.x,
			arena.team.size() * (CARD.y + GAP) - GAP)
	position.y = roundf((get_viewport_rect().size.y - size.y) / 2.0)
	queue_redraw()


func _draw() -> void:
	if _arena == null:
		return
	var next := _arena.next_in_line()
	for i in _arena.team.size():
		var corner := Vector2(0.0, i * (CARD.y + GAP))
		_draw_card(_arena.team[i], i + 1, corner)
		if _arena.team[i] == next and not _arena.battle_over:
			var at := corner + Vector2(CARD.x + GAP, roundf((CARD.y - TAG.y) / 2.0))
			draw_style_box(_box(RanchArt.PAPER, Color.WHITE), Rect2(at, TAG))
			RanchArt.text(self, "TAB", at + Vector2(TAG.x / 2.0, 21.0), RanchArt.SMALL, RanchArt.INK)


func _draw_card(monster: Monster, number: int, corner: Vector2) -> void:
	var down := monster.is_down()
	var fill := RanchArt.PAPER
	if down:
		fill = GREY
	elif monster == _arena.controlled:
		fill = RanchArt.GOLD
	draw_style_box(_box(fill, fill.lightened(0.4)), Rect2(corner, CARD))

	var tint := Color(0.45, 0.45, 0.5, 0.7) if down else Color.WHITE
	var challenger_at := number - 1
	if challenger_at < _arena.challengers.size():
		MonsterShade.show_portrait(_portraits[challenger_at],
				_arena.challengers[challenger_at].sprite, corner + FEET, MonsterShade.fit_shrink(
						_arena.challengers[challenger_at].sprite, ROOM, PORTRAIT_SHRINK), tint,
				_arena.challengers[challenger_at].color())
	else:
		# The combat demo has no sprites, only coloured shapes.
		draw_circle(corner + FEET + Vector2(0.0, -24.0), Monster.RADIUS,
				monster.data["color"] * tint)
	RanchArt.text(self, str(number), corner + Vector2(16.0, 20.0), RanchArt.SMALL, RanchArt.INK)

	if down:
		RanchArt.text(self, "DOWN", corner + Vector2(NUMBERS, CARD.y / 2.0 + 3.0),
				RanchArt.SMALL, RanchArt.INK)
		return
	_draw_meter(corner + Vector2(NUMBERS, 20.0), "HP", monster.hp, monster.max_hp, HP_COLOR)
	_draw_meter(corner + Vector2(NUMBERS, 50.0), "MP", monster.mp, monster.max_mp, MP_COLOR)


## "HP 30/40" with a bar under it.
func _draw_meter(middle: Vector2, label: String, value: float, most: float, color: Color) -> void:
	RanchArt.text(self, "%s %.0f/%.0f" % [label, ceilf(value) if label == "HP" else value, most], middle, RanchArt.SMALL, RanchArt.INK)
	var bar := Rect2(middle + Vector2(-BAR_WIDTH / 2.0, 4.0), Vector2(BAR_WIDTH, 9.0))
	draw_rect(bar, RanchArt.INK)
	var inside := bar.grow(-2.0)
	inside.size.x *= value / most if most > 0.0 else 0.0
	draw_rect(inside, color)


func _box(fill: Color, light: Color) -> StyleBox:
	return RanchTheme.box(fill, RanchArt.WOOD_DARK, light, 2)

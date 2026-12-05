extends Node2D
## What lies on the ground under a monster shown as a sprite: its shadow and,
## lying flat, the "you" and special-ready rings.

## Screen pixels per art pixel, as on the ranch.
const ART_PIXEL := 2.0
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
## How much the rings are squashed top to bottom to lie on the ground.
const FLAT := 0.45

@onready var monster: Monster = get_parent()


func _ready() -> void:
	# Under every monster, however they are sorted.
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var feet := Vector2(0.0, Monster.ART_FEET)
	var shadow := MonsterShade.shadow_for(monster.art_sprite)
	var span := shadow.get_size() * ART_PIXEL
	draw_texture_rect(shadow, Rect2(feet - span / 2.0, span), false)
	if monster.is_leaping():
		# Where it will come down.
		var spot := feet + monster.landing - monster.position
		draw_texture_rect(shadow, Rect2(spot - span / 2.0, span), false)
	if monster.is_down():
		return
	draw_set_transform(feet, 0.0, Vector2(1.0, FLAT))
	if monster.is_player_controlled:
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 40, Color.WHITE, 3.0)
	if monster.team == Monster.PLAYER_TEAM and monster.special_ready():
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.2), 3.0)

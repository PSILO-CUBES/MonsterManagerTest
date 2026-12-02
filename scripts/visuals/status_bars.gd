extends Node2D
## Health, stamina and MP bars, the "you" ring and AI status text.

const WIDTH := 48.0

@onready var monster: Monster = get_parent()


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if monster.is_down():
		return
	var left := -WIDTH * 0.5
	var ally := monster.team == Monster.PLAYER_TEAM

	# A sprite has its rings on the ground instead (ground_marks.gd).
	var rings := monster.art == null
	if rings and monster.is_player_controlled:
		draw_arc(Vector2.ZERO, 29.0, 0.0, TAU, 40, Color.WHITE, 2.5)
	if rings and ally and monster.max_mp > 0.0 and monster.special_ready():
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.2), 2.0)

	draw_set_transform(Vector2(0.0, monster.overhead))

	# Health.
	draw_rect(Rect2(left, -44, WIDTH, 6), Color(0, 0, 0, 0.7))
	var health_color := Color(0.3, 0.9, 0.35) if ally else Color(0.95, 0.3, 0.3)
	draw_rect(Rect2(left, -44, WIDTH * monster.hp / monster.max_hp, 6), health_color)

	# Stamina: one block per attack left.
	var block := WIDTH / monster.max_stamina
	var stamina_color := Color(0.55, 0.55, 0.6) if monster.tired else Color(0.35, 0.8, 1.0)
	for i in monster.max_stamina:
		var fill := clampf(monster.stamina - i, 0.0, 1.0)
		draw_rect(Rect2(left + i * block, -36, block - 1.0, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(left + i * block, -36, (block - 1.0) * fill, 4), stamina_color)

	# MP.
	if ally and monster.max_mp > 0.0:
		draw_rect(Rect2(left, -30, WIDTH, 3), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(left, -30, WIDTH * monster.mp / monster.max_mp, 3), Color(1.0, 0.85, 0.2))

	draw_set_transform(Vector2.ZERO)
	var text := "tired" if monster.tired else ""
	if text == "" and monster.brain != null:
		text = monster.brain.status_text()
	if text != "":
		draw_string(ThemeDB.fallback_font, Vector2(-60, 46), text,
				HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(0.9, 0.9, 0.9))

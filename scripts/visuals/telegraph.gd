extends Node2D
## Draws where an attack is about to land. The inner fill reaching the edge
## means it hits now. Red = enemy. It lies over the monsters, see-through, so that a
## small one cannot hide it.

const ENEMY_COLOR := Color(1.0, 0.2, 0.15)
const ALLY_COLOR := Color(0.9, 0.95, 1.0)

@onready var monster: Monster = get_parent()


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var winding := monster.state == Monster.State.WINDUP
	var striking: bool = monster.state == Monster.State.STRIKE and not monster.attack.get("lunge", false) \
			and not monster.attack.has("shot")
	if (not winding and not striking) or monster.attack.has("haste") or monster.attack.has("buff") or monster.attack.has("back") 			or monster.attack.has("mine"):
		return
	var enemy := monster.team == Monster.ENEMY_TEAM
	var color := ENEMY_COLOR if enemy else ALLY_COLOR
	var strength := 1.0 if enemy else 0.65

	draw_set_transform(monster.strike_point() - monster.position)
	var full := AttackShape.outline(monster.attack, monster.aim, 1.0)
	draw_colored_polygon(full, Color(color, (0.42 if striking else 0.2) * strength))
	if winding and monster.state_progress() > 0.08:
		var fill := AttackShape.outline(monster.attack, monster.aim, monster.state_progress())
		draw_colored_polygon(fill, Color(color, 0.28 * strength))
	full.append(full[0])
	draw_polyline(full, Color(color, 0.85 * strength), 2.0)

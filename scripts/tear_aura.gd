extends Node2D
## Tears falling round the caster, wherever it goes. Opponents among them are damaged
## every so often.

const DROPS := 22

var arena: Arena
var caster: Monster
var attack := {}

var _left := 0.0
var _wait := 0.0
var _time := 0.0


func _ready() -> void:
	_left = attack["aura"]
	_wait = attack["tick"]
	position = caster.position


func _physics_process(delta: float) -> void:
	if caster.is_down() or arena.battle_over:
		queue_free()
		return
	position = caster.position
	_time += delta
	_left -= delta
	_wait -= delta
	queue_redraw()
	# A hair of slack, so that rounding does not lose the last one.
	if _wait <= 0.001:
		_wait += attack["tick"]
		_weep()
	if _left <= 0.001:
		queue_free()


func _weep() -> void:
	for target in arena.opponents_of(caster):
		if target.is_down() or position.distance_to(target.position) > attack["range"] + arena.hit_pad(target):
			continue
		var by_int: bool = attack.get("uses_int", false)
		var by_wis: bool = attack.get("uses_wis", false)
		var damage := MonsterData.damage_for(caster.stats["wis" if by_wis else ("int" if by_int else "atk")], attack["dot"],
				target.stats["wis" if by_int or by_wis else "def"])
		arena.popup(target.position, MonsterData.shown(damage), Color.LIGHT_SKY_BLUE)
		target.drain(damage, caster)


func _draw() -> void:
	var radius: float = attack["range"]
	draw_circle(Vector2.ZERO, radius, Color(0.55, 0.65, 0.8, 0.14))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0.75, 0.82, 0.95, 0.5), 2.0)
	for i in DROPS:
		var at := Vector2.from_angle(i * 2.4) * radius * sqrt((i + 0.5) / DROPS)
		var fall := fposmod(_time * 1.6 + i * 0.37, 1.0)
		draw_rect(Rect2(at + Vector2(-2.0, -22.0 + fall * 22.0), Vector2(4.0, 8.0)), Color(0.85, 0.9, 1.0, 0.8))

extends "res://scripts/tear_aura.gd"
## A small cloud that stays where it was puffed. Its first touch is a hit like any
## other; after that it only drains.

const SPORES := 26
## Seconds the edge of what it hits shows as it appears.
const EDGE_TIME := 0.18

var _hit: Array[Monster] = []


func _ready() -> void:
	_left = attack["cloud"]
	_wait = 0.0


func _physics_process(delta: float) -> void:
	if arena.battle_over:
		queue_free()
		return
	_time += delta
	_left -= delta
	_wait -= delta
	queue_redraw()
	if _wait <= 0.001:
		_wait += attack["tick"]
		_drift()
	if _left <= 0.001:
		queue_free()


func _drift() -> void:
	for target in arena.opponents_of(caster):
		if target.is_down() or not AttackShape.contains(attack, position, Vector2.RIGHT, target.position, arena.hit_pad(target)):
			continue
		if not target in _hit:
			if arena.land_hit(caster, attack, target):
				# MP for the cloud, not for each one in it.
				if _hit.is_empty() and not caster.is_down():
					arena.reward_hit(caster, attack, target)
				_hit.append(target)
			continue
		var damage := MonsterData.damage_for(caster.stats["int"], attack["dot"], target.stats["wis"])
		arena.popup(target.position, MonsterData.shown(damage), Color.LIGHT_GREEN.lerp(Color.YELLOW, 0.5))
		target.drain(damage, caster)


## Small dark specks drifting about, with the edge of the hit at first.
func _draw() -> void:
	var radius: float = attack["range"]
	var tint := Color(attack["tint"] as String)
	var fade := clampf(_left / 0.3, 0.0, 1.0)
	if _time < EDGE_TIME:
		draw_circle(Vector2.ZERO, radius, Color(tint, 0.25))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(0.95, 0.97, 1.0, 0.8), 2.0)
	var spread := 0.5 + 0.5 * minf(_time / 0.12, 1.0)
	for i in SPORES:
		var at := Vector2.from_angle(i * 2.4 + sin(_time * 3.0 + i) * 0.25) * radius * spread * sqrt((i + 0.5) / SPORES)
		at.y += sin(_time * 5.0 + i * 1.3) * 3.0
		var size := 6.0 if i % 3 == 0 else 4.0
		var shade := tint.lightened(0.2) if i % 4 == 0 else tint
		draw_rect(Rect2((at / 2.0).round() * 2.0 - Vector2.ONE * size / 2.0, Vector2.ONE * size), Color(shade, fade))

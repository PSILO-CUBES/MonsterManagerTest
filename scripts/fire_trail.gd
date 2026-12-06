extends Node2D
## The fire a hasted monster leaves wherever it goes. Each bit of it burns out after a
## while; touching it sets an opponent on fire.

## Pixels the caster moves before the next flame.
const FLAME_STEP := 16.0

var arena: Arena
var caster: Monster
var attack := {}

## Where the flames are, and the seconds each has left, oldest first.
var _spots: Array[Vector2] = []
var _lefts: Array[float] = []
var _time := 0.0


func _ready() -> void:
	_drop()


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	for i in _lefts.size():
		_lefts[i] -= delta
	while not _lefts.is_empty() and _lefts[0] <= 0.0:
		_lefts.pop_front()
		_spots.pop_front()
	var laying := caster.is_hasted() and not caster.is_down()
	if laying and (_spots.is_empty() or caster.position.distance_to(_spots[-1]) >= FLAME_STEP):
		_drop()
	if arena.battle_over or (_spots.is_empty() and not laying):
		queue_free()
		return
	if attack.has("slow"):
		for one in arena.team + arena.enemies:
			if not one.is_down() and _touches(one):
				one.set_pace(attack["quicken"] if one.team == caster.team else attack["slow"])
		return
	for target in arena.opponents_of(caster):
		if not _touches(target):
			continue
		var damage := MonsterData.damage_for(caster.stats["int"], attack["dot"], target.stats["wis"])
		target.ignite(damage, attack["burn"], attack["tick"], caster)


func _drop() -> void:
	_spots.append(caster.position)
	_lefts.append(float(attack["trail"]))


func _touches(target: Monster) -> bool:
	var near: float = attack["width"] * 0.5 + arena.hit_pad(target)
	return _spots.any(func(at: Vector2) -> bool: return at.distance_to(target.position) <= near)


## Flickering squares, until there is a picture for it.
func _draw() -> void:
	if attack.has("slow"):
		for i in _spots.size():
			var glint := 0.5 + 0.5 * sin(_time * 6.0 + i * 1.7)
			draw_circle(_spots[i], attack["width"] * 0.35, Color(0.64, 0.12, 0.94, 0.25))
			draw_rect(Rect2(_spots[i] - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.82, 0.3, 1.0, glint))
		return
	for i in _spots.size():
		var at := _spots[i]
		var tall := 10.0 + roundf(absf(sin(_time * 11.0 + i * 1.7)) * 5.0) * 2.0
		draw_rect(Rect2(at + Vector2(-8.0, 8.0 - tall), Vector2(16.0, tall)), Color("df5a26"))
		draw_rect(Rect2(at + Vector2(-4.0, 8.0 - tall / 2.0), Vector2(8.0, tall / 2.0)), Color("fbd236"))

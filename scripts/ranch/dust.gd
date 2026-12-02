extends Node2D
## Little puffs of dust where a monster lands from a hop.

## Seconds each puff lasts.
const LIFE := 0.45
const COLOR := Color("efe3c8")

var _puffs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## Kicks up a few puffs at a spot on the ground (in world coordinates).
func puff(world_spot: Vector2) -> void:
	for side in [-1.0, 1.0]:
		_puffs.append({
			"at": world_spot + Vector2(side * 6.0, 0.0),
			"push": Vector2(side * _rng.randf_range(18.0, 36.0), _rng.randf_range(-24.0, -9.0)),
			"age": 0.0,
			"size": _rng.randi_range(2, 3),
		})


func _process(delta: float) -> void:
	if _puffs.is_empty():
		return
	for p in _puffs:
		p["age"] += delta
		p["at"] += p["push"] * delta
		p["push"] *= 1.0 - minf(delta * 4.0, 1.0)
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return p["age"] < LIFE)
	queue_redraw()


func _draw() -> void:
	for p in _puffs:
		var size: float = p["size"] * RanchArt.PX * (1.0 + p["age"] / LIFE * 0.5)
		var spot: Vector2 = RanchArt.snap(to_local(p["at"]) - Vector2.ONE * size / 2.0)
		draw_rect(Rect2(spot, Vector2.ONE * size), Color(COLOR, 1.0 - p["age"] / LIFE))

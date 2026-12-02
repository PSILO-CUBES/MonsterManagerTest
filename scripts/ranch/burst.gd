extends Node2D
## What flies off a monster when it hatches: shell pieces and a ring on the ground.

const SHELL: Array[Color] = [Color("fbe4c4"), Color("eec39a")]
const RING_DOTS := 24
const RING_RADIUS := Vector2(96.0, 38.0)
## Where the ring lies: on the ground under the monster.
const RING_AT := Vector2(0.0, 24.0)
const RING_SECONDS := 0.35

var _bits: Array[Dictionary] = []
var _ring_age := -1.0
var _rng := RandomNumberGenerator.new()


## Pieces of shell, some with the egg's spots.
func hatch(spots: Color) -> void:
	for i in 12:
		_bits.append({
			"at": Vector2(_rng.randf_range(-12.0, 12.0), 6.0),
			"push": Vector2.from_angle(_rng.randf_range(-PI * 0.9, -PI * 0.1)) * _rng.randf_range(90.0, 210.0),
			"age": 0.0, "life": 0.9, "size": _rng.randi_range(2, 4),
			"color": spots if i % 4 == 0 else SHELL[i % 2],
		})
	_ring_age = 0.0


func _process(delta: float) -> void:
	if _bits.is_empty() and _ring_age < 0.0:
		return
	for bit in _bits:
		bit["age"] += delta
		bit["push"].y += 520.0 * delta
		bit["at"] += bit["push"] * delta
	_bits = _bits.filter(func(bit: Dictionary) -> bool: return bit["age"] < bit["life"])
	if _ring_age >= 0.0:
		_ring_age += delta
		if _ring_age >= RING_SECONDS:
			_ring_age = -1.0
	queue_redraw()


func _draw() -> void:
	var px := float(RanchArt.PX)
	for bit in _bits:
		var fade := clampf((1.0 - bit["age"] / bit["life"]) * 2.5, 0.0, 1.0)
		var size: float = bit["size"] * px
		draw_rect(Rect2(RanchArt.snap(bit["at"]) - Vector2.ONE * size / 2.0, Vector2.ONE * size), Color(bit["color"], fade))
	if _ring_age >= 0.0:
		var t := _ring_age / RING_SECONDS
		for i in RING_DOTS:
			var angle := TAU * i / RING_DOTS
			var spot := RING_AT + Vector2(cos(angle), sin(angle)) * RING_RADIUS * (0.15 + 0.85 * t)
			draw_rect(Rect2(RanchArt.snap(spot) - Vector2.ONE * px, Vector2.ONE * px * 2.0), Color(1.0, 1.0, 1.0, 1.0 - t))

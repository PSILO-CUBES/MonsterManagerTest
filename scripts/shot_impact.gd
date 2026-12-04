extends Node2D
## A projectile breaking up: specks of its colour sprayed back the way it came, in a
## half circle.

const SPECKS := 14
const SECONDS := 0.25
const DRAG := 7.0

## The way they spray: against the way it flew.
var back := Vector2.LEFT
var colors: Array = ["ffffff"]

var _age := 0.0
var _at: Array[Vector2] = []
var _speed: Array[Vector2] = []


func _ready() -> void:
	for i in SPECKS:
		_at.append(Vector2.ZERO)
		_speed.append(back.rotated(randf_range(-PI / 2.0, PI / 2.0)) * randf_range(90.0, 260.0))


func _process(delta: float) -> void:
	_age += delta
	for i in SPECKS:
		_at[i] += _speed[i] * delta
		_speed[i] *= exp(-DRAG * delta)
	queue_redraw()
	if _age >= SECONDS:
		queue_free()


func _draw() -> void:
	var left := 1.0 - _age / SECONDS
	for i in SPECKS:
		var size := 6.0 if i % 3 == 0 and left > 0.5 else 4.0
		draw_rect(Rect2((_at[i] / 2.0).round() * 2.0 - Vector2.ONE * size / 2.0, Vector2.ONE * size),
				Color(Color(colors[i % colors.size()] as String), minf(1.0, left * 2.0)))

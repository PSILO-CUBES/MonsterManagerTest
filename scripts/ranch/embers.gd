extends Node2D
## Sparks that come off a monster while it walks. Each one stays where it was in
## the world, so they trail behind.

const PER_SECOND := 7.0
## A spark cools through these, changing at these shares of its life.
const COLORS: Array[Color] = [
	Color("fbf236"), Color("fbae22"), Color("f2701c"), Color("d20303"),
]
const COOLS_AT: Array[float] = [0.2, 0.5, 0.75]

var emitting := false
## Where new sparks appear, in this node's coordinates.
var source := Rect2()

var _sparks: Array[Dictionary] = []
var _due := 0.0
## Its own dice, so sparks never change how anything else turns out.
var _random := RandomNumberGenerator.new()


func clear() -> void:
	_sparks.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _sparks.is_empty() and not emitting:
		return
	for spark in _sparks:
		spark["age"] += delta
		spark["at"] += spark["speed"] * delta
	_sparks = _sparks.filter(func(spark): return spark["age"] < spark["life"])
	if emitting:
		_due += delta * PER_SECOND
		while _due >= 1.0:
			_due -= 1.0
			_spawn()
	queue_redraw()


func _spawn() -> void:
	var from := source.position + Vector2(_random.randf(), _random.randf()) * source.size
	_sparks.append({
		"at": to_global(from),
		"speed": Vector2(_random.randf_range(-12.0, 12.0), _random.randf_range(-42.0, -21.0)),
		"age": 0.0,
		"life": _random.randf_range(0.3, 0.6),
	})


## One art pixel each, on the pixel grid.
func _draw() -> void:
	for spark in _sparks:
		var part: float = spark["age"] / spark["life"]
		var step := 0
		while step < COOLS_AT.size() and part > COOLS_AT[step]:
			step += 1
		var corner := to_local(RanchArt.snap(spark["at"]))
		draw_rect(Rect2(corner, Vector2.ONE * RanchArt.PX), COLORS[step])

extends Node2D
## Marks where you right-clicked: a ring of pixel sparks that draws in to the
## spot, hopping a little, and a plus left on it. It removes itself.

## Screen pixels per art pixel in a battle.
const ART_PIXEL := 2.0
const LIFE := 0.5
const SPARKS := 10
## How far out the sparks start, flattened to lie on the ground.
const REACH := Vector2(48.0, 26.0)
const HOP := 16.0
## Nothing on the grass is this colour, so it does not pass for a flower.
const COLORS: Array[Color] = [Color("ffffff"), Color("5fcde4")]

var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / LIFE
	# Fast at first, then settling.
	var left := pow(1.0 - part, 2.0)
	var fade := 1.0 - part * part * part
	var size := 3 if part < 0.5 else 2
	var hop := Vector2(0.0, -HOP * sin(PI * part))
	for i in SPARKS:
		var way := Vector2.from_angle(TAU * i / SPARKS)
		var color := Color(COLORS[i % COLORS.size()], fade)
		# A fainter bit trailing behind, then the spark itself.
		_square(way * REACH * minf(1.0, left + 0.2) + hop, size - 1, Color(color, fade * 0.6))
		_square(way * REACH * left + hop, size, color)
	# The spot itself: a plus of five.
	for step: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_square(step * ART_PIXEL * 2.0, 2,
				Color(COLORS[0] if step == Vector2.ZERO else COLORS[1], fade))


## A square this many art pixels wide, centred on a point, on the pixel grid.
func _square(at: Vector2, wide: int, color: Color) -> void:
	var side := wide * ART_PIXEL
	var corner := (to_global(at - Vector2.ONE * side / 2.0) / ART_PIXEL).round() * ART_PIXEL
	draw_rect(Rect2(to_local(corner), Vector2.ONE * side), color)

extends Node2D
## A ring that spreads out and fades: spores going off, or a pulse of moonlight.

var seconds := 0.35

var radius := 100.0
var color := Color("8fbf4a")
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= seconds:
		queue_free()


func _draw() -> void:
	var share := minf(_age / seconds, 1.0)
	var faded := Color(color, 1.0 - share)
	draw_circle(Vector2.ZERO, radius * share, Color(faded, faded.a * 0.35))
	draw_arc(Vector2.ZERO, radius * share, 0.0, TAU, 40, faded, 3.0)

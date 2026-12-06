class_name Sparkle
extends Node2D
## A shining star on the ground: something is buried there for the companion to dig out.

const GOLD := Color("fff1a8")
const EDGE := Color("fbf236")

var _time := randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var p := float(RanchArt.PX)
	# A four-pointed star that swells and shrinks, with a faint ring of light under it.
	var swell := 0.65 + 0.35 * sin(_time * 3.5)
	var arm := roundf(6.0 * swell) * p
	var middle := Vector2(0.0, -9.0 * p)
	draw_rect(Rect2(middle + Vector2(-4.0, 3.0) * p, Vector2(8.0, 1.0) * p), Color(EDGE, 0.35))
	draw_rect(Rect2(middle + Vector2(-arm, -p / 2.0), Vector2(arm * 2.0, p)), EDGE)
	draw_rect(Rect2(middle + Vector2(-p / 2.0, -arm), Vector2(p, arm * 2.0)), EDGE)
	draw_rect(Rect2(middle + Vector2(-arm / 2.0, -p / 2.0), Vector2(arm, p)), GOLD)
	draw_rect(Rect2(middle + Vector2(-p / 2.0, -arm / 2.0), Vector2(p, arm)), GOLD)
	draw_rect(Rect2(middle + Vector2(-p, -p), Vector2(2.0, 2.0) * p), Color.WHITE)

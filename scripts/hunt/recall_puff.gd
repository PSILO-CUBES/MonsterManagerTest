extends Node2D
## The ring of light where a companion that fell too far behind is called back to you,
## drawn where it leaves and where it arrives. Pale blue and white, flat on the ground
## and rising: nothing like the catch.

const SECONDS := 0.55
const SPARKS := 6
const RING := 10

var _age := 0.0
var _seed := randf() * TAU


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= SECONDS:
		queue_free()


func _draw() -> void:
	var t := _age / SECONDS
	var p := float(RanchArt.PX)
	var fade := 1.0 - t
	var radius := lerpf(8.0, 22.0, t) * p
	# A ring lying on the ground, wider as it goes.
	for i in RING:
		var angle := TAU * i / RING + _seed + t * 2.5
		var at := Vector2(cos(angle) * radius, sin(angle) * radius * 0.45 - 2.0 * p)
		var side := p * (3.0 if t < 0.5 else 2.0)
		draw_rect(Rect2(RanchArt.snap(at) - Vector2(side, side) / 2.0, Vector2(side, side)),
				Color("cbdbfc", fade))
	# Bright specks that rise from the middle.
	for i in SPARKS:
		var x := (float(i) / (SPARKS - 1) - 0.5) * 12.0 * p
		var rise := (t * 26.0 + float(i % 3) * 4.0) * p
		var side := p * 2.0
		draw_rect(Rect2(RanchArt.snap(Vector2(x, -rise)), Vector2(side, side)), Color("fff1d6", fade))

class_name CampScene
extends RefCounted
## Logging Camp: a clearing in a thick wood, with a pile of logs, a boulder and a great
## trunk to break through. See TripArt for `s`.

const TOP := 250.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	TripArt.gradient(canvas, f, Color("2a5632"), Color("3d7a42"), 12)
	# The wood behind, two rows of trees, the back one darker.
	for i in 20:
		TripArt.prop(canvas, "props/tree", Vector2(f.position.x + 10.0 + i * 61.0, 232.0 + (i % 2) * 6.0), Color(0.55, 0.7, 0.6), Color(0.0, 0.1, 0.0, 0.2))
	for i in 18:
		TripArt.prop(canvas, "props/tree", Vector2(f.position.x + 40.0 + i * 66.0, 270.0 + (i % 3) * 5.0), Color(0.85, 0.95, 0.85))
	TripArt.gradient(canvas, Rect2(f.position.x, 274.0, f.size.x, f.end.y - 274.0), Color("7d9c54"), Color("688a46"), 12)
	TripArt.specks(canvas, Rect2(f.position.x, 280.0, f.size.x, f.end.y - 280.0), [Color("587a3a"), Color("9ab868"), Color("8a6a40")], 320, 13)
	TripArt.trail(canvas, Color("b58a56"), Color("8f6a3e"))
	for item: Array in [["props/stump", 130.0, 320.0], ["props/bush", 250.0, 304.0], ["props/stump", 320.0, 478.0], ["props/bush", 150.0, 476.0],
			["props/stump", 1020.0, 322.0], ["props/bush", 1130.0, 308.0], ["props/stump", 1090.0, 476.0], ["props/bush", 960.0, 480.0]]:
		TripArt.prop(canvas, item[0], Vector2(item[1], item[2]))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"logs":
				_logs(canvas, x, s["passed"][i])
			"boulders":
				_boulder(canvas, x, s["passed"][i])
	TripArt.flag(canvas, s["goal"], t, Color("e8a43a"))
	TripArt.monster_shadow(canvas, s)
	TripArt.vignette(canvas, Color(0.02, 0.08, 0.02))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	# Leaves and sawdust turning in the air.
	TripArt.drift(canvas, t, Color(0.7, 0.8, 0.3, 0.9), 22, 26.0, 40.0)
	TripArt.drift(canvas, t + 3.0, Color(0.95, 0.85, 0.6, 0.8), 14, 18.0, 30.0, 3.0)
	# Light through the leaves.
	for i in 4:
		var x := 200.0 + i * 270.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 120.0), Vector2(x + 50.0, 120.0), Vector2(x + 150.0, 470.0), Vector2(x + 60.0, 470.0)]),
				Color(1.0, 0.95, 0.7, 0.05 + 0.025 * sin(t * 0.7 + i)))


## A stack of logs across the path, or what is left when it has been broken.
static func _logs(canvas: CanvasItem, x: float, passed: bool) -> void:
	if passed:
		for k in 7:
			var at := Vector2(x - 78.0 + k * 26.0, TripArt.PATH_Y - 2.0 + (k % 3) * 7.0)
			_log(canvas, at, 38.0, 0.0)
		return
	for row in 3:
		for i in 3 - row:
			_log(canvas, Vector2(x - 44.0 + i * 44.0 + row * 22.0, TripArt.PATH_Y + 8.0 - row * 26.0), 44.0, 0.0)
	canvas.draw_line(Vector2(x - 60.0, TripArt.PATH_Y - 10.0), Vector2(x + 60.0, TripArt.PATH_Y - 10.0), Color("d8c08a"), 3.0)


static func _log(canvas: CanvasItem, at: Vector2, length: float, _tilt: float) -> void:
	TripArt.ellipse(canvas, at + Vector2(0.0, 14.0), length * 0.55, 6.0, Color(0.0, 0.1, 0.0, 0.25))
	canvas.draw_rect(Rect2(at.x - length / 2.0, at.y - 13.0, length, 26.0), Color("7a4a22"))
	canvas.draw_rect(Rect2(at.x - length / 2.0, at.y - 13.0, length, 6.0), Color("9a6a38"))
	canvas.draw_rect(Rect2(at.x - length / 2.0, at.y + 7.0, length, 6.0), Color("5a3418"))
	TripArt.ellipse(canvas, Vector2(at.x + length / 2.0, at.y), 8.0, 13.0, Color("c89860"))
	TripArt.ellipse(canvas, Vector2(at.x + length / 2.0, at.y), 4.0, 7.0, Color("a87840"))


static func _boulder(canvas: CanvasItem, x: float, passed: bool) -> void:
	var foot := Vector2(x, TripArt.PATH_Y + 6.0)
	if passed:
		for k in 6:
			TripArt.ellipse(canvas, foot + Vector2(-60.0 + k * 24.0, (k % 3) * 8.0 - 6.0), 9.0 + (k % 3) * 4.0, 6.0 + (k % 2) * 3.0, Color("7a7a88"))
			TripArt.ellipse(canvas, foot + Vector2(-62.0 + k * 24.0, (k % 3) * 8.0 - 9.0), 4.0, 2.0, Color("a4a4b2"))
		return
	TripArt.ellipse(canvas, foot + Vector2(0.0, 4.0), 66.0, 14.0, Color(0.0, 0.1, 0.0, 0.3))
	TripArt.ellipse(canvas, foot + Vector2(0.0, -14.0), 62.0, 52.0, Color("55555f"))
	TripArt.ellipse(canvas, foot + Vector2(0.0, -22.0), 58.0, 48.0, Color("7a7a88"))
	TripArt.ellipse(canvas, foot + Vector2(-18.0, -38.0), 28.0, 16.0, Color("a0a0ae"))
	canvas.draw_polyline(PackedVector2Array([foot + Vector2(10.0, -66.0), foot + Vector2(2.0, -48.0), foot + Vector2(14.0, -34.0), foot + Vector2(6.0, -14.0)]), Color("3e3e48"), 3.0)
	canvas.draw_polyline(PackedVector2Array([foot + Vector2(-34.0, -30.0), foot + Vector2(-24.0, -18.0), foot + Vector2(-30.0, -4.0)]), Color("3e3e48"), 3.0)

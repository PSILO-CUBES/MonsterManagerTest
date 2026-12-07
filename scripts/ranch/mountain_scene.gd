class_name MountainScene
extends RefCounted
## Mountain Trek: a meadow under high peaks, with a steep rocky ridge and an icy stream
## across the trail. See TripArt for what `s` holds.

const TOP := 252.0
const ICE: Array = [Color("5fb4e0"), Color("3f8cc4"), Color("c8ecfa"), Color("8a9aa8"), Color("e8f6fc")]


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.gradient(canvas, TripArt.FRAME, Color("8cc4ee"), Color("e2f2fa"), 20)
	_peaks(canvas)
	TripArt.gradient(canvas, Rect2(TripArt.FRAME.position.x, TOP, TripArt.FRAME.size.x, TripArt.FRAME.end.y - TOP), Color("98a47c"), Color("728760"), 14)
	TripArt.specks(canvas, Rect2(TripArt.FRAME.position.x, TOP + 6.0, TripArt.FRAME.size.x, TripArt.FRAME.end.y - TOP - 6.0),
			[Color("5e7050"), Color("b4c096"), Color("8a8c92"), Color("f0f6fa")], 320, 5)
	TripArt.trail(canvas, Color("cdb88e"), Color("a8946a"))
	for tree: Array in [[105.0, 292.0], [180.0, 280.0], [330.0, 288.0], [590.0, 284.0], [760.0, 292.0], [940.0, 282.0], [1040.0, 290.0], [1150.0, 284.0]]:
		TripArt.prop(canvas, "props/snow_tree", Vector2(tree[0], tree[1]))
	for rock: Array in [["props/snow_boulder", 150.0, 330.0], ["props/snow_rocks", 270.0, 322.0], ["props/snow_rocks", 210.0, 474.0],
			["props/snow_boulder", 340.0, 482.0], ["props/snow_rocks", 1010.0, 330.0], ["props/snow_boulder", 1130.0, 334.0], ["props/snow_rocks", 1060.0, 476.0]]:
		TripArt.prop(canvas, rock[0], Vector2(rock[1], rock[2]))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"slope":
				_ridge(canvas, x, s["passed"][i])
			"river":
				TripArt.stream(canvas, x, 70.0, t, true, TOP, ICE)
				for k in 4:
					var y := TOP + 20.0 + fposmod(t * 40.0 + k * 70.0, 200.0)
					var cx := x + sin(k * 2.0) * 40.0 + TripArt.lean(y, TOP)
					TripArt.ellipse(canvas, Vector2(cx, y + 5.0), 26.0, 8.0, Color(0.3, 0.5, 0.7, 0.4))
					TripArt.ellipse(canvas, Vector2(cx, y), 26.0, 9.0, Color("e8f6fc"))
				if x > 0.0:
					for k in 3:
						TripArt.ellipse(canvas, Vector2(x - 40.0 + k * 40.0 + TripArt.lean(TripArt.PATH_Y, TOP), TripArt.PATH_Y - 2.0 + (k % 2) * 6.0), 22.0, 9.0, Color("8a8a9a"))
	TripArt.flag(canvas, s["goal"], t, Color("3a7ad8"))
	TripArt.monster_shadow(canvas, s)
	TripArt.vignette(canvas, Color(0.05, 0.1, 0.2))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.drift(canvas, t, Color(1.0, 1.0, 1.0, 0.9), 40, 34.0, 18.0)
	TripArt.wind(canvas, t, Color(1.0, 1.0, 1.0, 0.3), Color(1.0, 1.0, 1.0, 0.5), 0.8)


static func _peaks(canvas: CanvasItem) -> void:
	var f := TripArt.FRAME
	for layer: Array in [[Color("a6b8d8"), 232.0, [150.0, 430.0, 700.0, 980.0, 1190.0], [96.0, 120.0, 100.0, 128.0, 90.0]],
			[Color("7f96bc"), 258.0, [60.0, 290.0, 560.0, 830.0, 1100.0], [60.0, 84.0, 72.0, 90.0, 66.0]]]:
		var base: float = layer[1]
		for k in 5:
			var cx: float = layer[2][k]
			var h: float = layer[3][k]
			var half := h * 1.5
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - half, base), Vector2(cx - 8.0, base - h), Vector2(cx + 14.0, base - h + 6.0), Vector2(cx + half, base)]), layer[0])
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 24.0, base - h * 0.72), Vector2(cx - 8.0, base - h), Vector2(cx + 14.0, base - h + 6.0), Vector2(cx + 28.0, base - h * 0.7), Vector2(cx + 8.0, base - h * 0.78), Vector2(cx - 6.0, base - h * 0.66)]), Color("f6fafe"))
	canvas.draw_rect(Rect2(f.position.x, 252.0, f.size.x, 3.0), Color("7a8a6a"))


## A steep, rocky rise across the trail.
static func _ridge(canvas: CanvasItem, x: float, passed: bool) -> void:
	canvas.draw_colored_polygon(TripArt._band(x, 66.0, TOP), Color("b8b9c8"))
	canvas.draw_colored_polygon(TripArt._band(x - 48.0, 18.0, TOP), Color("6e6e84"))
	canvas.draw_colored_polygon(TripArt._band(x - 30.0, 6.0, TOP), Color("8a8aa0"))
	canvas.draw_colored_polygon(TripArt._band(x + 56.0, 10.0, TOP), Color("9a9ab0"))
	for k in 12:
		var y := TOP + 14.0 + (k * 37) % 220
		var cx := x - 10.0 + ((k * 53) % 70) - 30.0 + TripArt.lean(y, TOP)
		TripArt.ellipse(canvas, Vector2(cx, y), 12.0 + (k % 3) * 4.0, 4.0, Color("f4f8fc"))
	for k in 6:
		var y := TOP + 20.0 + k * 38.0
		canvas.draw_rect(Rect2(x - 64.0 + TripArt.lean(y, TOP), y, 30.0, 3.0), Color("565668"))
	# The trail climbs it as a ramp, with steps cut in.
	var lean := TripArt.lean(TripArt.PATH_Y, TOP)
	var ramp := PackedVector2Array([Vector2(x - 74.0 + lean, TripArt.PATH_Y + 16.0), Vector2(x - 74.0 + lean, TripArt.PATH_Y - 4.0),
			Vector2(x + 74.0 + lean, TripArt.PATH_Y - 46.0), Vector2(x + 74.0 + lean, TripArt.PATH_Y + 10.0)])
	canvas.draw_colored_polygon(ramp, Color("cdb88e") if passed else Color("c4ae84"))
	canvas.draw_polyline(PackedVector2Array([ramp[1], ramp[2]]), Color("8a7650"), 3.0)
	for k in 5:
		var u := (k + 1) / 6.0
		var at := ramp[1].lerp(ramp[2], u)
		canvas.draw_line(at, at + Vector2(0.0, 20.0 + 8.0 * u), Color("a8946a"), 3.0)

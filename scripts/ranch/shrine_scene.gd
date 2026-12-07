class_name ShrineScene
extends RefCounted
## Old Shrine: a quiet hillside with a small shrine, stone lanterns and a worn stone path, a
## red gate across it, and spirit lights. See TripArt for `s`.

const TOP := 262.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	TripArt.gradient(canvas, f, Color("f4cfd8"), Color("d4e4f6"), 20)
	for layer: Array in [[Color("c8cce4"), 244.0, [120.0, 400.0, 720.0, 1040.0], [70.0, 90.0, 64.0, 86.0]], [Color("aeb4d2"), 262.0, [250.0, 560.0, 880.0, 1170.0], [44.0, 56.0, 50.0, 40.0]]]:
		for k in 4:
			var cx: float = layer[2][k]
			var h: float = layer[3][k]
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - h * 1.7, layer[1]), Vector2(cx - 6.0, layer[1] - h), Vector2(cx + 10.0, layer[1] - h + 4.0), Vector2(cx + h * 1.7, layer[1])]), layer[0])
	TripArt.gradient(canvas, Rect2(f.position.x, TOP, f.size.x, f.end.y - TOP), Color("9ab87c"), Color("739664"), 14)
	TripArt.specks(canvas, Rect2(f.position.x, TOP + 6.0, f.size.x, f.end.y - TOP - 6.0), [Color("5e8052"), Color("b4d29a"), Color("e8a0b8"), Color("8a9a7a")], 300, 41)
	# Blossom trees about, and the shrine on the hill.
	for tree: Array in [[100.0, 300.0], [190.0, 290.0], [330.0, 296.0], [1130.0, 300.0], [1040.0, 292.0]]:
		TripArt.prop(canvas, "props/tree", Vector2(tree[0], tree[1]), Color(1.5, 1.0, 1.15))
	TripArt.prop(canvas, "props/shrine", Vector2(600.0, 290.0))
	TripArt.prop(canvas, "props/bell", Vector2(850.0, 292.0))
	# A path of worn slabs.
	TripArt.trail(canvas, Color("d4ccc0"), Color("aaa296"))
	for i in 28:
		var x := 60.0 + i * 42.0
		canvas.draw_rect(Rect2(x, TripArt.PATH_Y - 30.0 + sin(x * 0.021) * 5.0, 3.0, 44.0), Color("b4ac9e"))
	for item: Array in [["props/lantern", 150.0, 392.0], ["props/lantern", 150.0, 458.0], ["props/lantern", 1190.0, 392.0], ["props/lantern", 1190.0, 458.0], ["props/flowers", 300.0, 472.0], ["props/flowers", 980.0, 474.0]]:
		TripArt.prop(canvas, item[0], Vector2(item[1], item[2]))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"gate":
				_torii(canvas, x, s["passed"][i], t)
			"orbs":
				TripArt.orbs(canvas, x, t, Color("ffe08a"), s["passed"][i])
	TripArt.flag(canvas, s["goal"], t, Color("d8423a"))
	TripArt.monster_shadow(canvas, s, Color(0.2, 0.2, 0.3, 0.3))
	TripArt.vignette(canvas, Color(0.2, 0.1, 0.2))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.drift(canvas, t, Color(1.0, 0.8, 0.88, 0.95), 34, 30.0, 40.0)
	TripArt.drift(canvas, t + 5.0, Color(1.0, 0.9, 0.95, 0.9), 16, 22.0, 30.0)


## A red gate across the path, seen from the front. Passed, it glows.
static func _torii(canvas: CanvasItem, x: float, passed: bool, t: float) -> void:
	var foot := 392.0
	TripArt.ellipse(canvas, Vector2(x, foot + 2.0), 96.0, 11.0, Color(0.2, 0.1, 0.1, 0.3))
	if passed:
		TripArt.glow(canvas, Vector2(x, foot - 70.0), 100.0, Color(1.0, 0.85, 0.5, 0.35 + 0.1 * sin(t * 3.0)))
	for side in [-1.0, 1.0]:
		canvas.draw_rect(Rect2(x + side * 62.0 - 12.0, foot - 132.0, 24.0, 132.0), Color("d8423a"))
		canvas.draw_rect(Rect2(x + side * 62.0 - 12.0, foot - 132.0, 7.0, 132.0), Color("ee6a58"))
		canvas.draw_rect(Rect2(x + side * 62.0 - 16.0, foot - 12.0, 32.0, 12.0), Color("2a2a34"))
	canvas.draw_rect(Rect2(x - 70.0, foot - 100.0, 140.0, 12.0), Color("c03a32"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 100.0, foot - 142.0), Vector2(x + 100.0, foot - 142.0), Vector2(x + 84.0, foot - 126.0), Vector2(x - 84.0, foot - 126.0)]), Color("2a2a34"))
	canvas.draw_rect(Rect2(x - 94.0, foot - 150.0, 188.0, 10.0), Color("d8423a"))
	canvas.draw_rect(Rect2(x - 12.0, foot - 126.0, 24.0, 26.0), Color("f4e8d0"))

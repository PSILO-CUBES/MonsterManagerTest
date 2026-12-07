class_name LibraryScene
extends RefCounted
## Ruined Library: a hall of ruined shelves and pillars, a tiled floor, and light falling
## through the roof. Glowing tablets and a sealed door are in the way. See TripArt for `s`.

const TOP := 262.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	canvas.draw_rect(f, Color("2a2438"))
	TripArt.gradient(canvas, Rect2(f.position.x, f.position.y, f.size.x, TOP - f.position.y), Color("2c2640"), Color("4a4260"), 12)
	# Shelves along the back wall, between pillars.
	for i in 6:
		var x := f.position.x + 40.0 + i * 190.0
		_shelf(canvas, x, i)
		canvas.draw_rect(Rect2(x + 150.0, 128.0, 34.0, TOP - 128.0), Color("857a98"))
		canvas.draw_rect(Rect2(x + 150.0, 128.0, 8.0, TOP - 128.0), Color("a094b4"))
		canvas.draw_rect(Rect2(x + 144.0, 120.0, 46.0, 12.0), Color("9a8eb0"))
	canvas.draw_rect(Rect2(f.position.x, TOP - 3.0, f.size.x, 8.0), Color("3a3048"))
	# The floor: stone tiles that get bigger towards the front.
	canvas.draw_rect(Rect2(f.position.x, TOP + 3.0, f.size.x, f.end.y - TOP - 3.0), Color("6e647c"))
	var rows: Array[float] = [TOP + 3.0, 292.0, 326.0, 366.0, 412.0, 466.0, 520.0]
	for r in rows.size() - 1:
		var y0 := rows[r]
		var y1 := rows[r + 1]
		var w := 56.0 + r * 14.0
		var x := f.position.x - fposmod(r * 23.0, w)
		var k := 0
		while x < f.end.x:
			var left := maxf(x, f.position.x)
			var right := minf(x + w, f.end.x)
			if right > left:
				canvas.draw_rect(Rect2(left, y0, right - left, minf(y1, f.end.y) - y0), Color("7a7088") if (k + r) % 2 == 0 else Color("6a6078"))
			x += w
			k += 1
		canvas.draw_rect(Rect2(f.position.x, y0, f.size.x, 3.0), Color("4a4258"))
	TripArt.specks(canvas, Rect2(f.position.x, TOP + 6.0, f.size.x, f.end.y - TOP - 6.0), [Color("4a4258"), Color("8a8098"), Color("5a6a4a")], 120, 33)
	TripArt.trail(canvas, Color(0.55, 0.3, 0.3, 0.45), Color(0.4, 0.2, 0.25, 0.5))
	for item: Array in [["props/lantern", 130.0, 330.0], ["props/bones", 290.0, 472.0], ["props/lantern", 1150.0, 330.0], ["props/rocks", 1010.0, 478.0], ["props/rocks", 200.0, 478.0]]:
		TripArt.prop(canvas, item[0], Vector2(item[1], item[2]))
	for lamp: Vector2 in [Vector2(130.0, 290.0), Vector2(1150.0, 290.0)]:
		TripArt.glow(canvas, lamp, 70.0, Color(1.0, 0.7, 0.3, 0.55 + 0.1 * sin(t * 6.0 + lamp.x)))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"runes":
				for k in 3:
					TripArt.rune_stone(canvas, Vector2(x - 66.0 + k * 66.0, 388.0), t, Color("d08cff"), k + i)
			"gate":
				_gate(canvas, x, s["passed"][i], t)
	TripArt.flag(canvas, s["goal"], t, Color("c8a43a"))
	TripArt.monster_shadow(canvas, s)
	TripArt.vignette(canvas, Color(0.05, 0.02, 0.1))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	# Light from the roof, and the dust in it.
	for i in 3:
		var x := 260.0 + i * 360.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 112.0), Vector2(x + 70.0, 112.0), Vector2(x + 190.0, 470.0), Vector2(x + 60.0, 470.0)]), Color(1.0, 0.95, 0.75, 0.07))
		for k in 7:
			var y := 120.0 + fposmod(t * 14.0 + k * 53.0, 340.0)
			var px := x + 30.0 + (y - 112.0) * 0.33 + sin(t + k * 2.0) * 10.0
			canvas.draw_rect(Rect2(snappedf(px, 3.0), snappedf(y, 3.0), 3.0, 3.0), Color(1.0, 0.95, 0.8, 0.7))


static func _shelf(canvas: CanvasItem, x: float, seed_of: int) -> void:
	canvas.draw_rect(Rect2(x, 132.0, 144.0, 128.0), Color("4a2e1c"))
	for row in 4:
		var y := 138.0 + row * 30.0
		canvas.draw_rect(Rect2(x + 4.0, y, 136.0, 26.0), Color("2a1a10"))
		var at := x + 6.0
		var k := 0
		while at < x + 134.0:
			var w := 6.0 + ((k + seed_of + row) * 7) % 5
			var h := 18.0 + ((k * 5 + row) % 3) * 3.0
			if (k + row + seed_of) % 7 != 3:
				canvas.draw_rect(Rect2(at, y + 26.0 - h, w, h), [Color("a83a3a"), Color("3a6aa8"), Color("c8a43a"), Color("3a8a5a"), Color("7a3a8a")][(k * 3 + row + seed_of) % 5])
			at += w + 1.0
			k += 1
		canvas.draw_rect(Rect2(x + 2.0, y + 26.0, 140.0, 4.0), Color("6a4228"))


## A sealed stone door under an arch, with levers at its foot. Open, it shows light.
static func _gate(canvas: CanvasItem, x: float, passed: bool, t: float) -> void:
	var foot := 388.0
	TripArt.ellipse(canvas, Vector2(x, foot + 2.0), 100.0, 12.0, Color(0.0, 0.0, 0.1, 0.35))
	canvas.draw_rect(Rect2(x - 78.0, foot - 150.0, 30.0, 150.0), Color("857a98"))
	canvas.draw_rect(Rect2(x + 48.0, foot - 150.0, 30.0, 150.0), Color("857a98"))
	canvas.draw_rect(Rect2(x - 78.0, foot - 150.0, 8.0, 150.0), Color("a094b4"))
	canvas.draw_rect(Rect2(x + 48.0, foot - 150.0, 8.0, 150.0), Color("a094b4"))
	canvas.draw_rect(Rect2(x - 90.0, foot - 168.0, 180.0, 24.0), Color("9a8eb0"))
	canvas.draw_rect(Rect2(x - 90.0, foot - 168.0, 180.0, 6.0), Color("b8acce"))
	if passed:
		canvas.draw_rect(Rect2(x - 48.0, foot - 144.0, 96.0, 144.0), Color("ffeaa0"))
		TripArt.glow(canvas, Vector2(x, foot - 70.0), 90.0, Color(1.0, 0.9, 0.5, 0.5))
	else:
		canvas.draw_rect(Rect2(x - 48.0, foot - 144.0, 96.0, 144.0), Color("4a3220"))
		canvas.draw_rect(Rect2(x - 2.0, foot - 144.0, 4.0, 144.0), Color("2a1c10"))
		for k in 4:
			canvas.draw_circle(Vector2(x - 30.0, foot - 110.0 + k * 30.0), 4.0, Color("e8b64a"))
			canvas.draw_circle(Vector2(x + 30.0, foot - 110.0 + k * 30.0), 4.0, Color("e8b64a"))
		canvas.draw_rect(Rect2(x - 12.0, foot - 80.0, 24.0, 24.0), Color("6a5a40"))
		canvas.draw_circle(Vector2(x, foot - 68.0), 6.0, Color("e8b64a"))
	for k in 3:
		canvas.draw_rect(Rect2(x - 40.0 + k * 34.0, foot - 12.0, 10.0, 12.0), Color("5a5a6e"))
		canvas.draw_rect(Rect2(x - 38.0 + k * 34.0, foot - 24.0 + sin(t * 2.0 + k) * 0.0, 6.0, 14.0), Color("c8c8d8") if passed else Color("a8a8bc"))

class_name SpringScene
extends RefCounted
## Moonlit Spring: a glade at night, a moon over the trees, ponds that hold its light, and
## drifting lights and glowing standing stones over the path. See TripArt for `s`.

const TOP := 262.0
const GLOW := Color("7ad8ff")


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	var cursed: bool = s["mood"] == "cursed_well"
	var glow_color := Color("9aff6a") if cursed else GLOW
	if cursed:
		TripArt.iso_floor(canvas, Color("2c3a30"), [Color("34443a"), Color("2c3a30")], Color("1c2a22"), [Color("232e22"), Color("3a4a38"), Color("141e1c")], Color("5a6a4a"))
	else:
		TripArt.iso_floor(canvas, Color("1f4256"), [Color("24495f"), Color("1f4256")], Color("15354a"), [Color("1e4656"), Color("2f6272"), Color("15354a")], Color("5a9ac0"))
	if cursed:
		var well_c := Vector2(215.0, TripArt.ground(215.0) - 82.0)
		TripArt.put(canvas, s, well_c.y, func(c: CanvasItem) -> void: _well(c, well_c, t))
	else:
		_pond(canvas, Vector2(215.0, TripArt.ground(215.0) - 82.0), 84.0, 36.0, t, false, s)
	_pond(canvas, Vector2(1055.0, TripArt.ground(1055.0) + 92.0), 78.0, 32.0, t, cursed, s)
	TripArt.iso_wall(canvas, "hedge", [Color("1a1830"), Color("2a2c48"), Color("0c0818")] if cursed else [Color("101a2c"), Color("1c2c44"), Color("080c18")],
			Color("0c0818") if cursed else Color("080c2a"), Color("3a2a58") if cursed else Color("2c3070"))
	for i in 70:
		var star := Vector2(f.position.x + (i * 173) % int(f.size.x), f.position.y + 8.0 + (i * 71) % 130)
		if star.y < TripArt.wall_bottom(star.x) - 80.0:
			var twinkle := 0.5 + 0.5 * sin(t * 2.0 + i * 1.7)
			canvas.draw_rect(Rect2(snappedf(star.x, 3.0), snappedf(star.y, 3.0), 3.0 if i % 4 else 6.0, 3.0), Color(1.0, 1.0, 0.9, 0.35 + 0.55 * twinkle))
	TripArt.glow(canvas, Vector2(200.0, 150.0), 80.0, Color(0.7, 1.0, 0.5, 0.7) if cursed else Color(0.9, 0.9, 0.7, 0.7))
	canvas.draw_circle(Vector2(200.0, 150.0), 30.0, Color("d8f0a0") if cursed else Color("f6f2d2"))
	canvas.draw_circle(Vector2(190.0, 144.0), 7.0, Color("dcd8b4"))
	for i in 20:
		var x := f.position.x + 20.0 + i * 62.0
		var foot := Vector2(x, TripArt.wall_bottom(x) + 6.0 + (i % 3) * 7.0)
		var tree_tint := Color(0.38, 0.3, 0.42) if cursed else Color(0.26, 0.32, 0.52)
		TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
			TripArt.prop(c, "props/tree", foot, tree_tint, Color(0.0, 0.0, 0.1, 0.3)))
	TripArt.scatter(canvas, [["props/flowers", 140.0, 80.0, Color(1.0, 0.6, 1.1) if cursed else Color(0.6, 0.8, 1.2)], ["props/flowers", 380.0, 96.0, Color(1.0, 0.6, 1.1) if cursed else Color(0.6, 0.8, 1.2)],
			["props/flowers", 700.0, 92.0, Color(1.0, 0.6, 1.1) if cursed else Color(0.6, 0.8, 1.2)], ["props/flowers", 560.0, -76.0, Color(1.0, 0.6, 1.1) if cursed else Color(0.6, 0.8, 1.2)]], s)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		var orb_color := Color("b4ff6a") if cursed else Color("8af0ff")
		match kinds[i]:
			"runes":
				TripArt.rune_stones(canvas, x, t, glow_color, i, s)
			"orbs":
				if i == 2:
					TripArt.great_light(canvas, x, t, orb_color, s["passed"][i], s, i)
				else:
					TripArt.orbs(canvas, x, t, orb_color, s["passed"][i], s, i)
	TripArt.flag(canvas, s["goal"], t, Color("5a2a6a") if cursed else Color("8a6af0"), s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s, Color(0.0, 0.0, 0.1, 0.4))

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	if s["mood"] == "cursed_well":
		# Sickly lights, rising bubbles of green and a heavy green mist.
		for i in 18:
			var x := 90.0 + fposmod(i * 97.0 + sin(t * 0.5 + i) * 30.0, 1100.0)
			var y := 470.0 - fposmod(t * (20.0 + i % 4 * 8.0) + i * 41.0, 230.0)
			TripArt.glow(canvas, Vector2(x, y), 11.0, Color(0.6, 1.0, 0.3, 0.6))
		for i in 4:
			var drift := fposmod(t * 16.0 + i * 360.0, 1500.0) - 200.0
			var gy := TripArt.ground(clampf(drift, TripArt.FRAME.position.x, TripArt.FRAME.end.x))
			TripArt.iso_ellipse(canvas, Vector2(drift, gy + 10.0 + i * 10.0), 220.0, 22.0, Color(0.5, 0.9, 0.3, 0.1))
		canvas.draw_rect(TripArt.FRAME, Color(0.3, 0.1, 0.4, 0.1))
		TripArt.vignette(canvas, Color(0.0, 0.0, 0.1))
		return
	# Fireflies.
	for i in 22:
		var x := 90.0 + fposmod(i * 97.0 + sin(t * 0.6 + i) * 40.0, 1100.0)
		var y := 260.0 + fposmod(i * 53.0 + cos(t * 0.5 + i * 2.0) * 30.0, 220.0)
		var blink := 0.4 + 0.6 * sin(t * 2.5 + i * 1.3)
		TripArt.glow(canvas, Vector2(x, y), 9.0, Color(0.9, 1.0, 0.5, blink))
		canvas.draw_rect(Rect2(snappedf(x, 3.0), snappedf(y, 3.0), 3.0, 3.0), Color(1.0, 1.0, 0.8, blink))
	# Mist along the ground.
	for i in 3:
		var drift := fposmod(t * 12.0 + i * 400.0, 1500.0) - 200.0
		var gy := TripArt.ground(clampf(drift, TripArt.FRAME.position.x, TripArt.FRAME.end.x))
		TripArt.iso_ellipse(canvas, Vector2(drift, gy + 12.0 + i * 8.0), 210.0, 16.0, Color(0.6, 0.8, 1.0, 0.07))
	TripArt.vignette(canvas, Color(0.0, 0.0, 0.1))


## A stone well with a sick green light pouring out of it.
static func _well(canvas: CanvasItem, c: Vector2, t: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([c - TripArt.A_DIR * 32.0, c + TripArt.A_DIR * 32.0, c + Vector2(86.0, -146.0), c + Vector2(-86.0, -146.0)]),
			Color(0.6, 1.0, 0.3, 0.1 + 0.04 * sin(t * 2.0)))
	TripArt.iso_ellipse(canvas, c + Vector2(0.0, 14.0), 62.0, 28.0, Color(0.0, 0.0, 0.05, 0.4))
	TripArt.iso_ellipse(canvas, c + Vector2(0.0, 12.0), 54.0, 24.0, Color("565668"))
	canvas.draw_rect(Rect2(c.x - 53.0, c.y - 2.0, 106.0, 14.0), Color("626274"))
	TripArt.iso_ellipse(canvas, c, 54.0, 24.0, Color("8a8a9c"))
	TripArt.iso_ellipse(canvas, c + Vector2(0.0, 1.0), 38.0, 16.0, Color("1a2a14"))
	TripArt.glow(canvas, c, 44.0, Color(0.6, 1.0, 0.3, 0.7 + 0.2 * sin(t * 3.0)))
	for k in 6:
		var ang := k * TAU / 6.0 + 0.3
		var rock := c + TripArt.A_DIR * (cos(ang) * 48.0) + TripArt.B_DIR * (sin(ang) * 21.0)
		canvas.draw_rect(Rect2(rock.x - 4.0, rock.y - 10.0, 8.0, 10.0), Color("6a6a7a"))


static func _pond(canvas: CanvasItem, c: Vector2, ra: float, rb: float, t: float, sludge := false, s := {}) -> void:
	TripArt.iso_ellipse(canvas, c, ra + 8.0, rb + 5.0, Color("5a6a2a") if sludge else Color("2a6a8a"))
	TripArt.iso_ellipse(canvas, c, ra, rb, Color("2a4a1a") if sludge else Color("183c78"))
	TripArt.iso_ellipse(canvas, c + TripArt.B_DIR * 2.0, ra * 0.8, rb * 0.7, Color("3a6a22") if sludge else Color("21488e"))
	for k in 6:
		var w := 12.0 + (k % 3) * 7.0 + sin(t * 2.0 + k) * 3.0
		var mid := c + TripArt.A_DIR * (ra * 0.32 + sin(k) * 10.0) + TripArt.B_DIR * (-rb * 0.45 + k * rb * 0.16)
		canvas.draw_line(mid - TripArt.A_DIR * (w * 0.5), mid + TripArt.A_DIR * (w * 0.5), Color(0.95, 0.95, 0.75, 0.5), 3.0)
	TripArt.prop(canvas, "props/lilypad", c + TripArt.A_DIR * (-ra * 0.42) + TripArt.B_DIR * (rb * 0.2), Color(0.7, 1.0, 0.9), Color(0.0, 0.0, 0.0, 0.0))
	TripArt.prop(canvas, "props/lilypad", c + TripArt.A_DIR * (ra * 0.12) + TripArt.B_DIR * (rb * 0.38), Color(0.7, 1.0, 0.9), Color(0.0, 0.0, 0.0, 0.0))
	var reeds := c + TripArt.A_DIR * (ra * 0.85) + TripArt.B_DIR * (rb * 0.15)
	TripArt.put(canvas, s, reeds.y, func(cv: CanvasItem) -> void:
		TripArt.prop(cv, "props/reeds", reeds, Color(0.6, 0.9, 1.0), Color(0.0, 0.0, 0.0, 0.0)))

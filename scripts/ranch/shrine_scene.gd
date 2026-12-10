class_name ShrineScene
extends RefCounted
## Old Shrine: a quiet hillside with a small shrine, stone lanterns and a worn stone path, a
## red gate across it, and spirit lights. See TripArt for `s`.

const TOP := 262.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.iso_floor(canvas, Color("9ab87c"), [Color("a4c286"), Color("9ab87c")], Color("739664"), [Color("aaa296"), Color("d4ccc0"), Color("8a8276")], Color("b4ac9e"))
	TripArt.iso_wall(canvas, "rock", [Color("c8cce4"), Color("b8bcd8"), Color("aeb4d2"), Color("c0c4dc"), Color("eef0fa"), Color("7a8a6a")], Color("f4cfd8"), Color("d4e4f6"))
	TripArt.scatter(canvas, [["props/tree", 100.0, -75.0, Color(1.5, 1.0, 1.15)], ["props/tree", 330.0, -85.0, Color(1.5, 1.0, 1.15)], ["props/tree", 1130.0, -62.0, Color(1.5, 1.0, 1.15)],
			["props/shrine", 600.0, -95.0], ["props/bell", 850.0, -90.0], ["props/lantern", 150.0, -50.0], ["props/lantern", 150.0, 60.0], ["props/lantern", 1190.0, -50.0],
			["props/lantern", 1190.0, 60.0], ["props/flowers", 300.0, 90.0], ["props/flowers", 980.0, 90.0]], s)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"gate":
				_torii(canvas, Vector2(x, TripArt.ground(x)), s["passed"][i], t, s, i)
				if i == 0:
					_sage(canvas, Vector2(x, TripArt.ground(x)) + TripArt.B_DIR * 56.0 + TripArt.A_DIR * 8.0, t, s, i)
			"orbs":
				TripArt.orbs(canvas, x, t, Color("ffe08a"), s["passed"][i], s, i)
	TripArt.flag(canvas, s["goal"], t, Color("d8423a"), s)
	TripArt.harsh_props(canvas, s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s, Color(0.2, 0.2, 0.3, 0.3))
	TripArt.mood(canvas, s, false)

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	TripArt.mood(canvas, s, true)
	var t: float = s["t"]
	TripArt.drift(canvas, t, Color(1.0, 0.8, 0.88, 0.95), 34, 30.0, 40.0)
	TripArt.drift(canvas, t + 5.0, Color(1.0, 0.9, 0.95, 0.9), 16, 22.0, 30.0)
	TripArt.vignette(canvas, Color(0.2, 0.1, 0.2))


## A red Torii gate spanning across the isometric path along B. Passed, it glows.
static func _torii(canvas: CanvasItem, center: Vector2, passed: bool, t: float, s := {}, index := -1) -> void:
	TripArt.iso_ellipse(canvas, center + Vector2(0.0, 3.0), 20.0, 68.0, Color(0.2, 0.1, 0.1, 0.3))
	var span := TripArt.B_DIR * 46.0
	var pw := TripArt.B_DIR * 9.0
	var depth := TripArt.A_DIR * 8.0
	var up := Vector2(0.0, -132.0)
	var back_y := (center - span).y
	var warming: bool = not passed and s.get("beat", -1) == index and float(s.get("act_t", 0.0)) >= 0.20
	if passed or warming:
		var strength := (0.35 + 0.1 * sin(t * 3.0)) if passed else 0.25 * clampf((float(s.get("act_t", 0.0)) - 0.20) / 0.28, 0.0, 1.0)
		TripArt.put(canvas, s, back_y - 0.1, func(c: CanvasItem) -> void:
			TripArt.glow(c, center + Vector2(0.0, -70.0), 90.0, Color(1.0, 0.85, 0.5, strength)))
	TripArt.put(canvas, s, back_y, func(c: CanvasItem) -> void:
		_torii_pillar(c, center - span, pw, depth, up))
	TripArt.put(canvas, s, (center + span).y, func(c: CanvasItem) -> void:
		_torii_pillar(c, center + span, pw, depth, up)
		var n0 := center - span * 1.15 + Vector2(0.0, -96.0)
		var n1 := center + span * 1.15 + Vector2(0.0, -96.0)
		c.draw_colored_polygon(PackedVector2Array([n0, n1, n1 + Vector2(0.0, 12.0), n0 + Vector2(0.0, 12.0)]), Color("c03a32"))
		var k0 := center - span * 1.35 + Vector2(0.0, -142.0)
		var k1 := center + span * 1.35 + Vector2(0.0, -142.0)
		c.draw_colored_polygon(PackedVector2Array([k0, k1, k1 + Vector2(0.0, 16.0), k0 + Vector2(0.0, 16.0)]), Color("2a2a34"))
		c.draw_colored_polygon(PackedVector2Array([k0 + Vector2(0.0, -8.0), k1 + Vector2(0.0, -8.0), k1 + Vector2(0.0, 2.0), k0 + Vector2(0.0, 2.0)]), Color("d8423a"))
		c.draw_colored_polygon(PackedVector2Array([k1 + Vector2(0.0, -8.0), k1 + depth + Vector2(0.0, -8.0), k1 + depth + Vector2(0.0, 2.0), k1 + Vector2(0.0, 2.0)]), Color("a82c26"))
		c.draw_colored_polygon(PackedVector2Array([k0 + Vector2(0.0, -8.0), k1 + Vector2(0.0, -8.0), k1 + depth + Vector2(0.0, -8.0), k0 + depth + Vector2(0.0, -8.0)]), Color("ee6a58"))
		c.draw_colored_polygon(PackedVector2Array([center - pw + Vector2(0.0, -126.0), center + pw + Vector2(0.0, -126.0), center + pw + Vector2(0.0, -98.0), center - pw + Vector2(0.0, -98.0)]), Color("f4e8d0")))


static func _torii_pillar(canvas: CanvasItem, p: Vector2, pw: Vector2, depth: Vector2, up: Vector2) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([p - pw, p + pw, p + pw + up, p - pw + up]), Color("d8423a"))
	canvas.draw_colored_polygon(PackedVector2Array([p + pw, p + pw + depth, p + pw + depth + up, p + pw + up]), Color("a82c26"))
	TripArt.iso_ellipse(canvas, p + Vector2(0.0, 2.0), 12.0, 14.0, Color("2a2a34"))


## A small spirit sage standing by the first Torii gate for the riddle/question.
static func _sage(canvas: CanvasItem, foot: Vector2, t: float, s: Dictionary, index: int) -> void:
	TripArt.iso_ellipse(canvas, foot + Vector2(0.0, 2.0), 18.0, 7.0, Color(0.1, 0.1, 0.2, 0.3))
	var active: bool = s.get("beat", -1) == index
	var act_t := float(s.get("act_t", 0.0))
	var act_opt := int(s.get("act_opt", 0))
	var act_ok := bool(s.get("act_ok", true))
	var mx := float(s.get("x", foot.x - 80.0))
	TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
		var bob := sin(t * 2.2) * 2.5
		var base := foot + Vector2(0.0, bob)
		c.draw_colored_polygon(PackedVector2Array([base + Vector2(-14.0, 0.0), base + Vector2(14.0, 0.0), base + Vector2(9.0, -34.0), base + Vector2(-9.0, -34.0)]), Color("d6d8e8"))
		c.draw_circle(base + Vector2(0.0, -40.0), 10.0, Color("f0e6d2"))
		c.draw_circle(base + Vector2(-3.0, -40.0), 2.0, Color("2c2a3a"))
		TripArt.glow(c, base + Vector2(0.0, -30.0), 22.0, Color(1.0, 0.9, 0.65, 0.4))
		if active and act_t >= 0.16:
			if act_opt == 0 and act_t < 0.39:
				for d in 3:
					var pulse := 0.4 + 0.6 * maxf(0.0, sin(act_t * 16.0 - d * 1.1))
					c.draw_circle(Vector2(mx + (d - 1) * 10.0, TripArt.ground(mx) - 72.0), 3.0, Color(1.0, 0.95, 0.75, pulse))
			elif act_t < 0.56:
				var ring_col := Color("ffe89a") if act_ok else Color("ff7878")
				TripArt.glow(c, base + Vector2(-18.0, -42.0), 18.0, Color(ring_col, 0.8)))

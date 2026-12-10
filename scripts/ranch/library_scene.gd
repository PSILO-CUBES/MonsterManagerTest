class_name LibraryScene
extends RefCounted
## Ruined Library: a hall of ruined shelves and pillars, a tiled floor, and light falling
## through the roof. Glowing tablets and a sealed door are in the way. See TripArt for `s`.

const TOP := 262.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.iso_floor(canvas, Color("6e647c"), [Color("7a7088"), Color("6a6078")], Color("4a4258"), [Color("3a2038"), Color("5a3a4e"), Color("2a1830")], Color("8a8098"))
	TripArt.iso_wall(canvas, "shelves", [Color("3a3048"), Color("6a5a48"), Color("9a8eb0"), Color("2a2038")], Color("2c2640"), Color("4a4260"))
	TripArt.scatter(canvas, [["props/bones", 290.0, 90.0], ["props/rocks", 1010.0, 92.0], ["props/rocks", 200.0, 92.0]], s)
	for lamp_x in [130.0, 1150.0]:
		var foot := Vector2(lamp_x, TripArt.ground(lamp_x) - 66.0)
		TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
			TripArt.prop(c, "props/lantern", foot)
			TripArt.glow(c, foot + Vector2(0.0, -40.0), 70.0, Color(1.0, 0.7, 0.3, 0.55 + 0.1 * sin(t * 6.0 + lamp_x))))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"runes":
				TripArt.rune_stones(canvas, x, t, Color("d08cff"), i, s)
			"gate":
				_gate(canvas, Vector2(x, TripArt.ground(x)), s["passed"][i], t, s, i)
	TripArt.flag(canvas, s["goal"], t, Color("c8a43a"), s)
	TripArt.harsh_props(canvas, s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s)
	TripArt.mood(canvas, s, false)

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	TripArt.mood(canvas, s, true)
	var t: float = s["t"]
	# Light from the roof, and the dust in it.
	for i in 3:
		var x := 260.0 + i * 360.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 112.0), Vector2(x + 70.0, 112.0), Vector2(x + 190.0, 470.0), Vector2(x + 60.0, 470.0)]), Color(1.0, 0.95, 0.75, 0.07))
		for k in 7:
			var y := 120.0 + fposmod(t * 14.0 + k * 53.0, 340.0)
			var px := x + 30.0 + (y - 112.0) * 0.33 + sin(t + k * 2.0) * 10.0
			canvas.draw_rect(Rect2(snappedf(px, 3.0), snappedf(y, 3.0), 3.0, 3.0), Color(1.0, 0.95, 0.8, 0.7))
	TripArt.vignette(canvas, Color(0.05, 0.02, 0.1))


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


## A sealed stone door under an arch spanning across the path along B.
static func _gate(canvas: CanvasItem, center: Vector2, passed: bool, _t: float, s := {}, index := -1) -> void:
	TripArt.iso_ellipse(canvas, center + Vector2(0.0, 4.0), 26.0, 66.0, Color(0.0, 0.0, 0.1, 0.35))
	var span := TripArt.B_DIR * 46.0
	var depth := TripArt.A_DIR * 12.0
	var p_w := TripArt.B_DIR * 14.0
	var up := Vector2(0.0, -138.0)
	var lintel_h := Vector2(0.0, -22.0)
	var inner_l := center - span + p_w
	var inner_r := center + span - p_w
	var back_y := (center - span).y
	TripArt.put(canvas, s, back_y, func(c: CanvasItem) -> void:
		_gate_pillar(c, center - span, p_w, depth, up))
	var active: bool = s.get("beat", -1) == index
	var act_t: float = float(s.get("act_t", 0.0))
	var act_opt: int = int(s.get("act_opt", 0))
	var open_p := 1.0 if passed and not active else (clampf((act_t - 0.48) / 0.24, 0.0, 1.0) if passed else 0.0)
	TripArt.put(canvas, s, center.y - 0.1, func(c: CanvasItem) -> void:
		if open_p > 0.0:
			c.draw_colored_polygon(PackedVector2Array([inner_l, inner_r, inner_r + up, inner_l + up]), Color("ffeaa0"))
			TripArt.glow(c, center + up * 0.5, 76.0 * open_p, Color(1.0, 0.9, 0.5, 0.5 * open_p))
		if open_p < 1.0:
			var leaf_w := 0.5 * (1.0 - open_p)
			var l_in := inner_l.lerp(inner_r, leaf_w)
			var r_in := inner_r.lerp(inner_l, leaf_w)
			c.draw_colored_polygon(PackedVector2Array([inner_l, l_in, l_in + up, inner_l + up]), Color("4a3220"))
			c.draw_colored_polygon(PackedVector2Array([r_in, inner_r, inner_r + up, r_in + up]), Color("4a3220"))
			if open_p <= 0.01:
				c.draw_line(center, center + up, Color("2a1c10"), 4.0)
				for k in 4:
					var h := Vector2(0.0, -28.0 - k * 26.0)
					c.draw_circle(inner_l.lerp(inner_r, 0.22) + h, 4.0, Color("e8b64a"))
					c.draw_circle(inner_l.lerp(inner_r, 0.78) + h, 4.0, Color("e8b64a"))
				c.draw_circle(center + up * 0.45, 7.0, Color("e8b64a")))
	for k in 3:
		var lever := center - TripArt.A_DIR * 24.0 + TripArt.B_DIR * ((k - 1) * 26.0)
		var pulled := passed or (active and act_t >= (0.18 + k * 0.10 if act_opt == 0 else 0.32))
		TripArt.put(canvas, s, lever.y, func(c: CanvasItem) -> void:
			c.draw_rect(Rect2(lever.x - 5.0, lever.y - 10.0, 10.0, 10.0), Color("5a5a6e"))
			c.draw_rect(Rect2(lever.x - 3.0, lever.y - (16.0 if pulled else 22.0), 6.0, 8.0 if pulled else 14.0), Color("ffeaa0") if pulled else Color("a8a8bc")))
	TripArt.put(canvas, s, (center + span).y, func(c: CanvasItem) -> void:
		_gate_pillar(c, center + span, p_w, depth, up)
		var l0 := center - span - p_w * 1.4 - depth + up
		var l1 := center + span + p_w * 1.4 - depth + up
		c.draw_colored_polygon(PackedVector2Array([l0, l1, l1 + lintel_h, l0 + lintel_h]), Color("9a8eb0"))
		c.draw_colored_polygon(PackedVector2Array([l1, l1 + depth * 2.0, l1 + depth * 2.0 + lintel_h, l1 + lintel_h]), Color("665c78"))
		c.draw_colored_polygon(PackedVector2Array([l0 + lintel_h, l1 + lintel_h, l1 + depth * 2.0 + lintel_h, l0 + depth * 2.0 + lintel_h]), Color("b8acce")))


static func _gate_pillar(canvas: CanvasItem, at: Vector2, p_w: Vector2, depth: Vector2, up: Vector2) -> void:
	var p0 := at - p_w
	var p1 := at + p_w
	canvas.draw_colored_polygon(PackedVector2Array([p0 - depth, p1 - depth, p1 - depth + up, p0 - depth + up]), Color("857a98"))
	canvas.draw_colored_polygon(PackedVector2Array([p1 - depth, p1 + depth, p1 + depth + up, p1 - depth + up]), Color("665c78"))

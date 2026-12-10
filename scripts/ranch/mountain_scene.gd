class_name MountainScene
extends RefCounted
## Mountain Trek: a meadow under high peaks, with a steep rocky ridge and an icy stream
## across the trail. See TripArt for what `s` holds.

const TOP := 252.0
const FROZEN: Array = [Color("cfe6f4"), Color("a8cce4"), Color("ffffff"), Color("98a8b8"), Color("f4faff")]
const ICE: Array = [Color("5fb4e0"), Color("3f8cc4"), Color("c8ecfa"), Color("8a9aa8"), Color("e8f6fc")]


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var frozen: bool = s["mood"] == "frozen_peak"
	if frozen:
		TripArt.iso_floor(canvas, Color("e4ecf2"), [Color("e4ecf2"), Color("d4dee8")], Color("b4c0cc"), [Color("8a98a8"), Color("b4c0cc"), Color("6a7888")], Color("ffffff"))
	else:
		TripArt.iso_floor(canvas, Color("98a47c"), [Color("a4b088"), Color("98a47c")], Color("728760"), [Color("a8946a"), Color("cdb88e"), Color("8a7650")], Color("b4a07a"))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	var water: Array = [Color("98a8b8"), Color("ffffff"), Color("cfe6f4"), Color("a8cce4"), Color("ffffff")] if frozen else [Color("8a9aa8"), Color("e8f6fc"), Color("5fb4e0"), Color("3f8cc4"), Color("c8ecfa")]
	for i in xs.size():
		if kinds[i] == "river":
			TripArt.iso_band(canvas, xs[i], 70.0, 0.0 if frozen else t, true, water)
		elif kinds[i] == "slope":
			TripArt.iso_band(canvas, xs[i], 66.0, 0.0, false, [Color("6e6e84"), Color("cfd0dc"), Color("b8b9c8"), Color("9a9ab0"), Color("f4f8fc")])
	if frozen:
		TripArt.iso_wall(canvas, "rock", [Color("707c8c"), Color("66727f"), Color("5a6674"), Color("7a8696"), Color("ffffff"), Color("3a4452")], Color("7a8898"), Color("c8d4de"))
	else:
		TripArt.iso_wall(canvas, "rock", [Color("8a8c9c"), Color("7a7c8e"), Color("6a6c80"), Color("9a9cae"), Color("f4f8fc"), Color("4a4c60")], Color("8cc4ee"), Color("e2f2fa"))
	TripArt.scatter(canvas, [["props/snow_tree", 105.0, -75.0], ["props/snow_tree", 330.0, -85.0], ["props/snow_tree", 590.0, -80.0], ["props/snow_tree", 940.0, -62.0], ["props/snow_tree", 1150.0, -62.0],
			["props/snow_boulder", 150.0, 70.0], ["props/snow_rocks", 270.0, 92.0], ["props/snow_boulder", 440.0, 96.0], ["props/snow_rocks", 700.0, 90.0], ["props/snow_rocks", 1010.0, 84.0], ["props/snow_boulder", 1130.0, 84.0]], s, {"river": 70.0, "slope": 66.0})
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"river":
				for k in 3:
					var c := Vector2(x, TripArt.ground(x)) + TripArt.A * ((k - 1) * 34.0)
					TripArt.iso_ellipse(canvas, c + Vector2(0.0, 5.0), 25.0, 11.0, Color(0.9, 0.96, 1.0, 0.35))
					TripArt.iso_ellipse(canvas, c + Vector2(0.0, 3.0), 21.0, 9.5, Color("5c6274"))
					TripArt.iso_ellipse(canvas, c, 21.0, 9.5, Color("8a90a2"))
					TripArt.iso_ellipse(canvas, c + TripArt.A_DIR * -4.0 + TripArt.B_DIR * -2.0, 9.0, 4.0, Color("dce8f4"))
				if s.get("beat", -1) == i:
					var act_t := float(s.get("act_t", 0.0))
					var spot := Vector2(float(s["x"]), TripArt.ground(float(s["x"])))
					if not bool(s.get("act_ok", true)) and act_t >= 0.45:
						TripArt.splash_rings(canvas, spot, clampf((act_t - 0.45) / 0.45, 0.0, 1.0))
					elif not frozen and act_t > 0.15 and act_t < 0.88:
						TripArt.splash_rings(canvas, spot, fmod(act_t * 3.0, 1.0))
					elif frozen and int(s.get("act_opt", 0)) == 1 and act_t > 0.1 and act_t < 0.85:
						canvas.draw_line(spot - TripArt.A_DIR * 34.0, spot - TripArt.A_DIR * 8.0, Color(0.95, 1.0, 1.0, 0.8), 3.0)
			"slope":
				for k in 3:
					var step := Vector2(x, TripArt.ground(x)) + TripArt.A * ((k - 1) * 26.0)
					var edge := TripArt.B * 36.0
					canvas.draw_line(step - edge, step + edge, Color("5a5c70"), 4.0)
					canvas.draw_line(step - edge + Vector2(0.0, -3.0), step + edge + Vector2(0.0, -3.0), Color("d6dde8"), 3.0)
				if s.get("beat", -1) == i:
					var act_t := float(s.get("act_t", 0.0))
					var spot := Vector2(float(s["x"]), TripArt.ground(float(s["x"])))
					if str(s.get("act_kind", "")) == "haul" and int(s.get("act_opt", 0)) == 0 and act_t >= 0.40 and act_t < 0.68:
						var puff_p := fmod((act_t - 0.40) * 4.0, 1.0)
						canvas.draw_circle(spot + Vector2(18.0, -48.0 - puff_p * 12.0), 4.0, Color(0.9, 0.95, 1.0, 1.0 - puff_p))
					elif int(s.get("act_opt", 0)) == 1 and act_t > 0.12 and act_t < 0.82:
						TripArt.dust_puffs(canvas, spot - TripArt.A_DIR * 14.0, fmod(act_t * 3.5, 1.0), Color("c4bca8"), 12.0)
	TripArt.flag(canvas, s["goal"], t, Color("3a7ad8"), s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s)

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	if s["mood"] == "frozen_peak":
		# A blizzard: thick snow driven sideways, and the picture going white.
		TripArt.drift(canvas, t, Color(1.0, 1.0, 1.0, 0.95), 150, 120.0, 70.0, 3.0)
		TripArt.drift(canvas, t + 2.0, Color(1.0, 1.0, 1.0, 0.7), 90, 190.0, 110.0, 6.0)
		TripArt.wind(canvas, t, Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.8), 2.4)
		canvas.draw_rect(TripArt.FRAME, Color(0.9, 0.95, 1.0, 0.16 + 0.05 * sin(t * 1.3)))
		TripArt.vignette(canvas, Color(0.05, 0.1, 0.2))
		return
	TripArt.drift(canvas, t, Color(1.0, 1.0, 1.0, 0.9), 40, 34.0, 18.0)
	TripArt.wind(canvas, t, Color(1.0, 1.0, 1.0, 0.3), Color(1.0, 1.0, 1.0, 0.5), 0.8)
	TripArt.vignette(canvas, Color(0.05, 0.1, 0.2))


static func _peaks(canvas: CanvasItem, frozen := false) -> void:
	var f := TripArt.FRAME
	for layer: Array in [[Color("a6b8d8"), 232.0, [150.0, 430.0, 700.0, 980.0, 1190.0], [96.0, 120.0, 100.0, 128.0, 90.0]],
			[Color("7f96bc"), 258.0, [60.0, 290.0, 560.0, 830.0, 1100.0], [60.0, 84.0, 72.0, 90.0, 66.0]]]:
		var base: float = layer[1]
		for k in 5:
			var cx: float = layer[2][k]
			var h: float = layer[3][k]
			var half := h * 1.5
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - half, base), Vector2(cx - 8.0, base - h), Vector2(cx + 14.0, base - h + 6.0), Vector2(cx + half, base)]),
					layer[0].lerp(Color("707c8c"), 0.55) if frozen else layer[0])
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

class_name IsoCanyonScene
extends RefCounted
## Windy Canyon from an isometric angle: the path runs up and to the right along one axis
## of a slanted tile floor, water crosses along the other, and shadows, stones, logs, cliff
## and wind all follow the same isometric plane. See TripArt for `s`.

const FRAME := Rect2(60.0, 110.0, 1160.0, 380.0)
const PX := 3
## The two floor axes, as a step on screen: along the path, and across it.
const A := Vector2(1.0, -0.2)
const B := Vector2(0.857, 0.514)
const A_DIR := Vector2(0.98058068, -0.19611614)
const B_DIR := Vector2(0.8575177, 0.5144545)
const SAND := Color("dcae72")
const SAND_LIGHT := Color("ebc98f")
const SAND_DARK := Color("c8965a")
const WALL: Array[Color] = [Color("a8663f"), Color("9a5a3a"), Color("8a4e34"), Color("b0724a")]
const FRAME_POLY := [
	Vector2(60.0, 110.0),
	Vector2(1220.0, 110.0),
	Vector2(1220.0, 490.0),
	Vector2(60.0, 490.0),
]


## Where the path is on screen at this x.
static func ground(x: float) -> float:
	return 452.0 - (x - 140.0) * 0.2


## Where the cliff meets the floor at x: parallel to the path/grid axis A.
static func wall_bottom(x: float) -> float:
	return 346.0 - (x - 60.0) * 0.2


static func _iso_ellipse(canvas: CanvasItem, centre: Vector2, ra: float, rb: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var ang := i * TAU / 28.0
		points.append(centre + A_DIR * (cos(ang) * ra) + B_DIR * (sin(ang) * rb))
	canvas.draw_colored_polygon(points, color)


static func _draw_clipped(canvas: CanvasItem, poly: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(poly, PackedVector2Array(FRAME_POLY)):
		if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
			canvas.draw_colored_polygon(piece, color)


static func _prop(canvas: CanvasItem, picture: String, foot: Vector2, tint := Color.WHITE, shade := Color(0.3, 0.14, 0.1, 0.28)) -> void:
	var size := RanchArt.texture(picture).get_size() * PX
	_iso_ellipse(canvas, foot + Vector2(0.0, -2.0), size.x * 0.42, size.y * 0.16, shade)
	TripArt.prop(canvas, picture, foot, tint, Color(0.0, 0.0, 0.0, 0.0))


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	canvas.draw_rect(FRAME, Color("9fd8f0"))
	_floor(canvas)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		if kinds[i] != "branches":
			_water(canvas, xs[i], 80.0 if kinds[i] == "river" else 60.0, t, kinds[i] == "river")
	# The streams start at the foot of the cliff, so the cliff is drawn over their far ends.
	_wall(canvas)
	for item: Array in [["props/red_rocks", 150.0, -70.0], ["props/dry_bush", 330.0, -80.0], ["props/red_boulder", 560.0, -90.0], ["props/red_rocks", 800.0, -75.0],
			["props/dry_bush", 960.0, -85.0], ["props/red_boulder", 1090.0, -70.0], ["props/red_boulder", 230.0, 96.0], ["props/dry_bush", 430.0, 104.0],
			["props/red_rocks", 700.0, 100.0], ["props/dry_bush", 900.0, 92.0], ["props/red_rocks", 1060.0, 96.0]]:
		var foot := Vector2(item[1], ground(item[1]) + item[2])
		if not _wet(foot, xs, kinds):
			TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void: _prop(c, item[0], foot))
	for i in xs.size():
		match kinds[i]:
			"stones":
				for k in 3:
					var c := Vector2(xs[i], ground(xs[i])) + A * ((k - 1) * 36.0)
					_iso_ellipse(canvas, c + Vector2(0.0, 6.0), 27.0, 12.0, Color(1.0, 1.0, 1.0, 0.35))
					_iso_ellipse(canvas, c + Vector2(0.0, 4.0), 22.0, 10.0, Color("55556a"))
					_iso_ellipse(canvas, c, 22.0, 10.0, Color("8a8a9c"))
					_iso_ellipse(canvas, c + A_DIR * -4.0 + B_DIR * -2.0, 10.0, 4.5, Color("a8a8ba"))
				if s.get("beat", -1) == i:
					var act_t := float(s.get("act_t", 0.0))
					var ok := bool(s.get("act_ok", true))
					if not ok and act_t >= 0.45:
						TripArt.splash_rings(canvas, Vector2(float(s["x"]), ground(float(s["x"]))), clampf((act_t - 0.45) / 0.45, 0.0, 1.0))
					elif ok and int(s.get("act_opt", 0)) == 0:
						for hop_k in 3:
							var land_t := (hop_k + 1) / 3.0
							if act_t >= land_t - 0.08 and act_t < land_t + 0.16:
								var stone_p := Vector2(xs[i], ground(xs[i])) + A * ((hop_k - 1) * 36.0)
								TripArt.splash_rings(canvas, stone_p, (act_t - (land_t - 0.08)) / 0.24)
			"branches":
				_grove(canvas, xs[i], t, s["passed"][i], xs, kinds, s, i)
			"river":
				if s.get("beat", -1) == i:
					var act_t := float(s.get("act_t", 0.0))
					var ok := bool(s.get("act_ok", true))
					var spot := Vector2(float(s["x"]), ground(float(s["x"])) + float(s.get("y_off", 0.0)))
					if not ok and act_t >= 0.45:
						TripArt.splash_rings(canvas, spot, clampf((act_t - 0.45) / 0.45, 0.0, 1.0))
					elif ok and int(s.get("act_opt", 0)) == 1 and act_t > 0.2 and act_t < 0.85:
						TripArt.splash_rings(canvas, spot, fmod(act_t * 3.5, 1.0))
	TripArt.put(canvas, s, ground(s["goal"]) - 4.0, func(c: CanvasItem) -> void: _flag(c, s["goal"], t))
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s, Color(0.25, 0.12, 0.08, 0.32))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var perp := Vector2(-A_DIR.y, A_DIR.x)
	for i in 9:
		var u := fposmod(t * (160.0 + (i % 4) * 60.0) + i * 211.0, FRAME.size.x + 160.0) - 80.0
		var base := Vector2(FRAME.position.x + u, ground(FRAME.position.x + u) - 110.0 + (i * 83) % 210)
		var length := 54.0 + (i * 37) % 60
		var pts := PackedVector2Array()
		for k in 3:
			var frac := k * 0.5
			var wave := sin(t * 2.4 + i + frac * 3.0) * 4.5 if k == 1 else 0.0
			var p := base + A_DIR * (length * frac) + perp * wave
			if FRAME.has_point(p):
				pts.append(p)
		if pts.size() >= 2:
			canvas.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.32), 3.0)
	for i in 14:
		var u := fposmod(t * (120.0 + (i % 5) * 35.0) + i * 97.0, FRAME.size.x)
		var x := FRAME.position.x + u
		var y := clampf(wall_bottom(x) + 18.0 + (i * 53) % 190, FRAME.position.y + 6.0, FRAME.end.y - PX * 2)
		canvas.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), PX * 2, PX), Color(0.95, 0.85, 0.65, 0.6))
	if s["storm"]:
		canvas.draw_rect(FRAME, Color(0.1, 0.12, 0.25, 0.32))
		var flash := maxf(0.0, sin(t * 0.9) * 6.0 - 5.0)
		if flash > 0.0:
			canvas.draw_rect(FRAME, Color(1.0, 1.0, 1.0, flash * 0.5))
	TripArt.vignette(canvas, Color(0.1, 0.05, 0.1))


## Whether a point is in the water of any stream.
static func _wet(p: Vector2, xs: Array, kinds: Array) -> bool:
	var det := A.x * B.y - A.y * B.x
	for i in xs.size():
		if kinds[i] == "branches":
			continue
		var d := p - Vector2(xs[i], ground(xs[i]))
		var along := (d.x * B.y - d.y * B.x) / det
		if absf(along) < (88.0 if kinds[i] == "river" else 68.0) + 18.0:
			return true
	return false


## Sky and the cliff on top of everything that reaches back: the cliff runs parallel to A.
static func _wall(canvas: CanvasItem) -> void:
	for i in int(FRAME.size.x / 12.0) + 1:
		var x := FRAME.position.x + i * 12.0
		var w := minf(12.0, FRAME.end.x - x)
		if w <= 0.0:
			continue
		var bottom := clampf(snappedf(wall_bottom(x), PX), FRAME.position.y, FRAME.end.y)
		var raw_top := snappedf(bottom - 74.0 + sin(i * 0.8) * 5.0 + sin(i * 0.27 + 1.0) * 6.0, PX)
		var top := maxf(raw_top, FRAME.position.y)
		if top > FRAME.position.y:
			canvas.draw_rect(Rect2(x, FRAME.position.y, w, top - FRAME.position.y), Color("9fd8f0"))
		var y := top
		var row := 0
		while y < bottom:
			var height := minf(6.0 + ((i + row) % 3) * 3.0, bottom - y)
			canvas.draw_rect(Rect2(x, y, w, height), WALL[(row + (i / 4) * 2) % WALL.size()])
			y += height
			row += 1
		if raw_top >= FRAME.position.y:
			canvas.draw_rect(Rect2(x, raw_top, w, PX), Color("d89a68"))
		if bottom - 4.0 >= FRAME.position.y:
			canvas.draw_rect(Rect2(x, bottom - 4.0, w, 7.0), Color("5a2e22"))


## The floor as a grid of slanted tiles, the path a lighter strip along A.
static func _floor(canvas: CanvasItem) -> void:
	canvas.draw_rect(FRAME, SAND)
	var step_a := A * 88.0
	var step_b := B * 56.0
	for i in range(-14, 20):
		for j in range(-14, 14):
			var p := Vector2(60.0, 468.0) + step_a * i + step_b * j
			if p.x < FRAME.position.x - 120.0 or p.x > FRAME.end.x + 40.0 or p.y < FRAME.position.y - 60.0 or p.y > FRAME.end.y + 40.0:
				continue
			var tile := PackedVector2Array([p, p + step_a, p + step_a + step_b, p + step_b])
			var tone := SAND_LIGHT if posmod(i + j, 2) == 0 else Color("e2bb80")
			_draw_clipped(canvas, tile, tone)
			for edge: Array in [[p + step_b, p], [p, p + step_a]]:
				if FRAME.has_point(edge[0]) and FRAME.has_point(edge[1]):
					canvas.draw_line(edge[0], edge[1], SAND_DARK, 2.0)
	var outer_top := PackedVector2Array()
	var outer_bottom := PackedVector2Array()
	var inner_top := PackedVector2Array()
	var inner_bottom := PackedVector2Array()
	for k in 30:
		var x := minf(FRAME.position.x + k * 42.0, FRAME.end.x)
		outer_top.append(Vector2(x, ground(x) - 34.0))
		outer_bottom.append(Vector2(x, ground(x) + 22.0))
		inner_top.append(Vector2(x, ground(x) - 28.0))
		inner_bottom.append(Vector2(x, ground(x) + 16.0))
		if x >= FRAME.end.x:
			break
	var back := outer_bottom.duplicate()
	back.reverse()
	_draw_clipped(canvas, outer_top + back, Color("a87040"))
	back = inner_bottom.duplicate()
	back.reverse()
	_draw_clipped(canvas, inner_top + back, Color("cf9558"))
	canvas.draw_polyline(outer_top, Color("8a5a34"), 4.0)
	canvas.draw_polyline(outer_bottom, Color("8a5a34"), 4.0)
	for k in 40:
		var px := FRAME.position.x + 14.0 + k * 29.0
		if px + PX * 2 > FRAME.end.x:
			break
		var py := ground(px) - 18.0 + (k * 29) % 30
		if py >= FRAME.position.y and py + PX <= FRAME.end.y:
			canvas.draw_rect(Rect2(snappedf(px, PX), snappedf(py, PX), PX * 2, PX), Color("b88a54"))


## Water running across the path along the B axis.
static func _water(canvas: CanvasItem, x: float, half: float, t: float, wide: bool) -> void:
	var c := Vector2(x, ground(x))
	var swell := 5.0 * sin(t * 2.2) if wide else 0.0
	var layers := [[half + 14.0 + swell, Color("a98558")], [half + 7.0 + swell * 0.5, Color("e8f4f8")], [half, Color("3b88cc")], [half * 0.45, Color("2f6db0")]]
	for layer: Array in layers:
		var h: float = layer[0]
		_draw_clipped(canvas, PackedVector2Array([c - B * 440.0 - A * h, c + B * 440.0 - A * h, c + B * 440.0 + A * h, c - B * 440.0 + A * h]), layer[1])
	for k in 14:
		var s := fposmod(t * (70.0 if wide else 40.0) + k * 43.0, 560.0) - 280.0
		var side := sin(k * 2.3) * half * 0.7
		var at := c + B * s + A * side
		var tip := at + B * 22.0
		if FRAME.has_point(at) and FRAME.has_point(tip):
			canvas.draw_line(at, tip, Color(0.9, 1.0, 1.0, 0.8), 3.0)
	if wide:
		for k in 2:
			var at := c + B * (fposmod(t * 55.0 + k * 220.0, 520.0) - 260.0) + A * (k * 2 - 1) * half * 0.35
			if not FRAME.has_point(at):
				continue
			_iso_ellipse(canvas, at + Vector2(0.0, 2.0), 10.0, 32.0, Color(0.9, 1.0, 1.0, 0.35))
			var along := B_DIR * 26.0
			var across := A_DIR * 7.0
			var drop := Vector2(0.0, 6.0)
			canvas.draw_colored_polygon(PackedVector2Array([at - along + across, at + along + across, at + along + across + drop, at - along + across + drop]), Color("4e2e16"))
			canvas.draw_colored_polygon(PackedVector2Array([at - along - across, at + along - across, at + along + across, at - along + across]), Color("6a4325"))
			canvas.draw_colored_polygon(PackedVector2Array([at - along - across * 0.5, at + along - across * 0.5, at + along + across * 0.2, at - along + across * 0.2]), Color("8f6038"))


static func _grove(canvas: CanvasItem, x: float, t: float, passed: bool, xs: Array, kinds: Array, s := {}, index := -1) -> void:
	var center := Vector2(x, ground(x))
	for idx in 3:
		var foot := center + A * ((idx - 1) * 68.0) - B * 92.0
		if not _wet(foot, xs, kinds):
			TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void: _prop(c, "props/tree", foot))
	TripArt.falling(canvas, x, t, passed, "branch", wall_bottom(x) + 14.0, s, index)


static func _flag(canvas: CanvasItem, x: float, t: float) -> void:
	var foot := Vector2(x, ground(x) - 4.0)
	_iso_ellipse(canvas, foot + Vector2(10.0, 2.0), 36.0, 10.0, Color(0.1, 0.1, 0.15, 0.3))
	_prop(canvas, "props/rocks", foot + Vector2(-18.0, 4.0))
	canvas.draw_rect(Rect2(foot.x, foot.y - 100.0, 6.0, 104.0), Color("5a3a20"))
	var top := foot.y - 100.0
	var wave := sin(t * 5.0) * 4.0
	var cloth := Color("e8423a")
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top), Vector2(foot.x + 40.0, top + 6.0 + wave),
			Vector2(foot.x + 66.0, top + 14.0 - wave), Vector2(foot.x + 44.0, top + 26.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), cloth)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top + 22.0), Vector2(foot.x + 44.0, top + 22.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), cloth.darkened(0.25))

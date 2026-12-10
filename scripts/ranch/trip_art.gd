class_name TripArt
extends RefCounted
## Drawing pieces the expedition scenes share: shapes on the art pixel grid, props with a
## shadow, water, wind, glow, and the things that fall. A scene gets `s` from the trip screen:
##   t          seconds, for what moves
##   x, lift, sunk   where the monster is on the path, how high it leaps, how far it has fallen
##   xs, kinds  where each obstacle is and what it is
##   passed     for each obstacle, whether the monster is over it or past it
##   goal       the x of the flag
##   storm      true on the Thunder Plains
##   mood       the id of the trip, so a harsh twin can look its part

const FRAME := Rect2(60.0, 110.0, 1160.0, 380.0)
const PX := 3
## Where the monster's feet are.
const PATH_Y := 414.0
const A := Vector2(1.0, -0.2)
const B := Vector2(0.857, 0.514)
const A_DIR := Vector2(0.98058068, -0.19611614)
const B_DIR := Vector2(0.8575177, 0.5144545)
const FRAME_POLY := [
	Vector2(60.0, 110.0),
	Vector2(1220.0, 110.0),
	Vector2(1220.0, 490.0),
	Vector2(60.0, 490.0),
]


static func ellipse(canvas: CanvasItem, centre: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		points.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(points, color)


## An ellipse lying flat on the isometric ground plane (along A and B).
static func iso_ellipse(canvas: CanvasItem, centre: Vector2, ra: float, rb: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var ang := i * TAU / 28.0
		points.append(centre + A_DIR * (cos(ang) * ra) + B_DIR * (sin(ang) * rb))
	canvas.draw_colored_polygon(points, color)


static func _draw_clipped(canvas: CanvasItem, poly: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(poly, PackedVector2Array(FRAME_POLY)):
		if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
			canvas.draw_colored_polygon(piece, color)


## A prop standing on `foot`, with an isometric ground shadow.
static func prop(canvas: CanvasItem, picture: String, foot: Vector2, tint := Color.WHITE, shade := Color(0.1, 0.1, 0.15, 0.28)) -> void:
	if shade.a > 0.0:
		var size := RanchArt.texture(picture).get_size() * PX
		iso_ellipse(canvas, foot + Vector2(0.0, -2.0), size.x * 0.42, size.y * 0.16, shade)
	RanchArt.stamp(canvas, picture, foot, PX, tint)


## Queues a standing item at `y` to be depth-sorted against the monster and other items.
## Draws directly to `canvas` when `s` has no `"depth"` array.
static func put(canvas: CanvasItem, s: Dictionary, y: float, draw_fn: Callable) -> void:
	var depth: Variant = s.get("depth")
	if depth is Array:
		depth.append([y, depth.size(), draw_fn])
	else:
		draw_fn.call(canvas)


## Draws queued standing items behind (<= monster_y) or in front (> monster_y) of the monster.
static func flush(canvas: CanvasItem, s: Dictionary, front: bool) -> void:
	var depth: Variant = s.get("depth")
	if not (depth is Array) or depth.is_empty():
		return
	if not front:
		depth.sort_custom(func(a: Array, b: Array) -> bool:
			return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var monster_y := ground(float(s["x"])) + float(s.get("y_off", 0.0))
	for item: Array in depth:
		if (item[0] > monster_y) == front:
			item[2].call(canvas)


## Bands of colour from `top` to `bottom`, steps of them, for a sky or the haze of a floor.
static func gradient(canvas: CanvasItem, rect: Rect2, top: Color, bottom: Color, steps := 16) -> void:
	for i in steps:
		var h := rect.size.y / steps
		canvas.draw_rect(Rect2(rect.position.x, rect.position.y + i * h, rect.size.x, h + 1.0), top.lerp(bottom, float(i) / (steps - 1)))


## Pixels of grit and grass over a rectangle, the same ones every frame.
static func specks(canvas: CanvasItem, rect: Rect2, colors: Array, count: int, seed_of: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	for i in count:
		var at := Vector2(snappedf(rng.randf_range(rect.position.x, rect.end.x - PX), PX), snappedf(rng.randf_range(rect.position.y, rect.end.y - PX), PX))
		canvas.draw_rect(Rect2(at, Vector2(PX, PX)), colors[rng.randi() % colors.size()])


## A band of trodden ground along the path.
static func trail(canvas: CanvasItem, color: Color, edge: Color) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 59:
		var x := minf(FRAME.position.x + i * 20.0, FRAME.end.x)
		top.append(Vector2(x, PATH_Y - 36.0 + sin(x * 0.021) * 5.0))
		bottom.append(Vector2(x, PATH_Y + 16.0 + sin(x * 0.017 + 1.0) * 5.0))
	var around := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	canvas.draw_colored_polygon(around + back, color)
	canvas.draw_polyline(top, edge, 3.0)
	canvas.draw_polyline(bottom, edge, 3.0)


static func vignette(canvas: CanvasItem, tone := Color(0.1, 0.05, 0.1)) -> void:
	for i in 12:
		var a := 0.34 * (1.0 - i / 12.0)
		canvas.draw_rect(Rect2(FRAME.position.x + i * PX, FRAME.position.y, PX, FRAME.size.y), Color(tone, a))
		canvas.draw_rect(Rect2(FRAME.end.x - (i + 1) * PX, FRAME.position.y, PX, FRAME.size.y), Color(tone, a))
		canvas.draw_rect(Rect2(FRAME.position.x, FRAME.end.y - (i + 1) * PX, FRAME.size.x, PX), Color(tone, a * 0.8))
	canvas.draw_rect(FRAME, Color("222034"), false, 3.0)


## A soft light: rings that fade outwards.
static func glow(canvas: CanvasItem, centre: Vector2, radius: float, color: Color) -> void:
	for i in 5:
		canvas.draw_circle(centre, radius * (1.0 - i * 0.18), Color(color, color.a * (0.12 + i * 0.1)))


## Under the monster, smaller as it leaps and gone as it falls.
static func monster_shadow(canvas: CanvasItem, s: Dictionary, color := Color(0.1, 0.1, 0.15, 0.32)) -> void:
	var shrink := 1.0 - minf(float(s["lift"]), 90.0) / 170.0
	var fade := clampf(1.0 - float(s["sunk"]) / 70.0, 0.0, 1.0)
	var foot_y := ground(float(s["x"])) + float(s.get("y_off", 0.0)) - 2.0
	iso_ellipse(canvas, Vector2(s["x"], foot_y), 44.0 * shrink, 14.0 * shrink, Color(color, color.a * fade))


## Expanding isometric water ripple rings for stepping/wading/splashes (phase 0..1).
static func splash_rings(canvas: CanvasItem, spot: Vector2, phase: float, color := Color(0.9, 0.98, 1.0)) -> void:
	if phase <= 0.0 or phase >= 1.0:
		return
	var a := (1.0 - phase) * 0.75
	var r := 10.0 + phase * 32.0
	iso_ellipse(canvas, spot, r, r * 0.42, Color(color, a * 0.35))
	for k in 4:
		var ang := k * TAU * 0.25 + phase * 1.4
		var drop := spot + Vector2(cos(ang) * r * 0.7, -sin(phase * PI) * 18.0 + sin(ang) * 4.0)
		canvas.draw_circle(drop, 3.0 * (1.0 - phase * 0.5), Color(color, a))


## Rising dust or chip puffs at an impact/step spot (phase 0..1).
static func dust_puffs(canvas: CanvasItem, spot: Vector2, phase: float, color := Color(0.86, 0.80, 0.68), spread := 18.0) -> void:
	if phase <= 0.0 or phase >= 1.0:
		return
	var a := (1.0 - phase) * 0.75
	for k in 4:
		var side := (k - 1.5) * spread * 0.65
		var pos := spot + A_DIR * side - Vector2(0.0, phase * (18.0 + (k % 2) * 8.0))
		canvas.draw_circle(pos, (6.0 - phase * 2.5), Color(color, a))


static func flag(canvas: CanvasItem, x: float, t: float, cloth := Color("e8423a"), s := {}) -> void:
	var foot := Vector2(x, ground(x) - 4.0)
	iso_ellipse(canvas, foot + Vector2(10.0, 2.0), 36.0, 10.0, Color(0.1, 0.1, 0.15, 0.3))
	put(canvas, s, foot.y, func(c: CanvasItem) -> void:
		prop(c, "props/rocks", foot + Vector2(-18.0, 4.0))
		c.draw_rect(Rect2(foot.x, foot.y - 100.0, 6.0, 104.0), Color("5a3a20"))
		var top := foot.y - 100.0
		var wave := sin(t * 5.0) * 4.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top), Vector2(foot.x + 40.0, top + 6.0 + wave),
				Vector2(foot.x + 66.0, top + 14.0 - wave), Vector2(foot.x + 44.0, top + 26.0 + wave),
				Vector2(foot.x + 6.0, top + 34.0)]), cloth)
		c.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top + 22.0), Vector2(foot.x + 44.0, top + 22.0 + wave),
				Vector2(foot.x + 6.0, top + 34.0)]), cloth.darkened(0.25)))


## Streaks of wind and bits blown along the canyon axis A, in front of the monster.
static func wind(canvas: CanvasItem, t: float, streak := Color(1.0, 1.0, 1.0, 0.32), mote := Color(0.95, 0.85, 0.65, 0.6), strength := 1.0) -> void:
	var perp := Vector2(-A_DIR.y, A_DIR.x)
	for i in 9:
		var speed := (150.0 + (i % 4) * 60.0) * strength
		var length := 50.0 + (i * 37) % 60
		var u := fposmod(t * speed + i * 211.0, FRAME.size.x + 160.0) - 80.0
		var base := Vector2(FRAME.position.x + u, ground(FRAME.position.x + u) - 110.0 + (i * 83) % 210)
		var bend := sin(t * 2.0 + i) * 4.5
		var inside := PackedVector2Array()
		for k in 3:
			var frac := k * 0.5
			var point := base + A_DIR * (length * frac) + perp * (bend if k == 1 else 0.0)
			if FRAME.has_point(point):
				inside.append(point)
		if inside.size() >= 2:
			canvas.draw_polyline(inside, streak, 3.0)
	for i in 14:
		var x := FRAME.position.x + fposmod(t * (110.0 + (i % 5) * 35.0) * strength + i * 97.0, FRAME.size.x)
		var y := clampf(wall_bottom(x) + 18.0 + (i * 53) % 190 + sin(t * 3.0 + i) * 4.0, FRAME.position.y + 6.0, FRAME.end.y - PX * 2)
		canvas.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), PX * 2, PX), mote)


## Water across the floor from `top` to the bottom of the picture, with a bank and ripples.
## `pal`: water, deep, light, bank, foam.
static func stream(canvas: CanvasItem, x: float, half: float, t: float, wide: bool, top: float, pal: Array) -> void:
	var bottom := FRAME.end.y
	var swell := 7.0 + 6.0 * sin(t * 2.2) if wide else 0.0
	canvas.draw_colored_polygon(_band(x, half + 14.0 + swell, top), pal[3])
	canvas.draw_colored_polygon(_band(x, half + 7.0 + swell * 0.5, top), pal[4])
	canvas.draw_colored_polygon(_band(x, half, top), pal[0])
	canvas.draw_colored_polygon(_band(x, half * 0.45, top), pal[1])
	var height := bottom - top
	for k in 18:
		var y := top + fposmod(t * (46.0 if wide else 30.0) + k * 21.0, height - 4.0)
		var xx := x + sin(k * 2.3) * half * 0.8 + lean(y, top)
		canvas.draw_rect(Rect2(snappedf(xx - 12.0, PX), snappedf(y, PX), 24.0 + (k % 3) * 6.0, PX), pal[2] if k % 2 == 0 else Color(0.95, 1.0, 1.0, 0.8))
	if wide:
		for k in 9:
			var y := top + fposmod(t * 80.0 + k * 41.0, height - 8.0)
			canvas.draw_rect(Rect2(snappedf(x + sin(k * 1.9 + t) * half * 0.7 + lean(y, top), PX), snappedf(y, PX), 15.0, PX * 2), Color(1.0, 1.0, 1.0, 0.85))


## How far the water has gone sideways by this height: a slant and a bend.
static func lean(y: float, top: float) -> float:
	return (y - top) * 0.1 + sin(y * 0.03) * 9.0


static func _band(x: float, reach: float, top: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 11:
		var y := top + (FRAME.end.y - top) * i / 10.0
		left.append(Vector2(x - reach + lean(y, top), y))
		right.append(Vector2(x + reach + lean(y, top), y))
	right.reverse()
	return left + right


## Things that drop onto the path, three along A, their landing spots darkening as they come.
## `look`: "boulder", "timber" or "branch". Once `passed` they lie where they fell.
static func falling(canvas: CanvasItem, x: float, t: float, passed: bool, look: String, from_y: float, s := {}, index := -1) -> void:
	var center := Vector2(x, ground(x))
	var active: bool = index >= 0 and s.get("beat", -1) == index
	var act_t: float = float(s.get("act_t", 0.0))
	var act_opt: int = int(s.get("act_opt", 0))
	var act_kind: String = str(s.get("act_kind", ""))
	if active and act_kind == "brace_slide" and act_opt == 1:
		# Large boulder held back / pushed by the monster until it breaks at RESOLVE_SPLIT.
		if act_t < 0.48:
			var push_x := lerpf(x - 10.0, x + 6.0, clampf((act_t - 0.16) / 0.32, 0.0, 1.0))
			var at := Vector2(push_x, ground(push_x))
			iso_ellipse(canvas, at + Vector2(0.0, 4.0), 38.0, 14.0, Color(0.2, 0.12, 0.08, 0.32))
			put(canvas, s, at.y, func(c: CanvasItem) -> void:
				_piece(c, at + Vector2(0.0, -24.0), "boulder", 0.0, 1.8)
				if act_t > 0.25:
					dust_puffs(c, at + Vector2(-22.0, -6.0), fmod((act_t - 0.25) * 4.0, 1.0), Color("b8b2a6"), 14.0))
			return
	for i in 3:
		var spot := center + A * ((i - 1) * 58.0) + B * ((i % 2) * 14.0 - 7.0)
		if passed:
			put(canvas, s, spot.y, func(c: CanvasItem) -> void: _fallen(c, spot, look, i))
			continue
		if active:
			if act_kind == "dodge" and act_opt == 0:
				var drop_end := 0.22 + i * 0.22
				if act_t >= drop_end:
					put(canvas, s, spot.y, func(c: CanvasItem) -> void:
						_fallen(c, spot, look, i)
						if act_t < drop_end + 0.16:
							dust_puffs(c, spot, (act_t - drop_end) / 0.16, Color(0.85, 0.78, 0.65), 14.0))
					continue
				var dp := clampf((act_t - (drop_end - 0.22)) / 0.22, 0.0, 1.0)
				var sy := from_y + (spot.x - x) * -0.2
				var py := lerpf(sy, spot.y, dp * dp)
				iso_ellipse(canvas, spot + Vector2(0.0, 4.0), 6.0 + 16.0 * dp, 3.0 + 7.0 * dp, Color(0.25, 0.12, 0.08, 0.1 + 0.3 * dp))
				put(canvas, s, spot.y, func(c: CanvasItem) -> void: _piece(c, Vector2(spot.x, py), look, dp * 6.0 + i, 1.0))
				continue
			if act_kind in ["brace", "brace_ledge"] and act_opt == 1 and i == 0:
				# Tank a direct hit at ~0.35.
				var hit_spot := Vector2(x - 42.0, ground(x - 42.0))
				if act_t < 0.38:
					var hp := clampf(act_t / 0.38, 0.0, 1.0)
					var hy := lerpf(from_y - 30.0, hit_spot.y - 26.0, hp * hp)
					put(canvas, s, hit_spot.y, func(c: CanvasItem) -> void: _piece(c, Vector2(hit_spot.x, hy), look, hp * 5.0, 1.0))
				else:
					put(canvas, s, hit_spot.y, func(c: CanvasItem) -> void:
						_fallen(c, hit_spot, look, i)
						if act_t < 0.56:
							glow(c, hit_spot + Vector2(0.0, -28.0), 22.0, Color(1.0, 0.9, 0.55, 0.8 * (1.0 - (act_t - 0.38) / 0.18))))
				continue
		var p := fposmod(t * 0.7 + i * 0.31, 1.0)
		var start_y := from_y + (spot.x - x) * -0.2
		var y := lerpf(start_y, spot.y, p * p)
		iso_ellipse(canvas, spot + Vector2(0.0, 4.0), 6.0 + 16.0 * p, 3.0 + 7.0 * p, Color(0.25, 0.12, 0.08, 0.1 + 0.3 * p))
		put(canvas, s, spot.y, func(c: CanvasItem) -> void:
			_piece(c, Vector2(spot.x, y), look, p * 6.0 + i, 1.0)
			if p > 0.93:
				dust_puffs(c, spot, (p - 0.93) / 0.07, Color(0.85, 0.78, 0.65), 14.0))


static func _piece(canvas: CanvasItem, at: Vector2, look: String, turn: float, size: float) -> void:
	match look:
		"boulder":
			var tex: Texture2D = RanchArt.standing("boulder", at)["texture"]
			var sz := tex.get_size() * (2.0 * size)
			canvas.draw_texture_rect(tex, Rect2(at - sz * 0.5, sz), false)
		"timber":
			var a := Vector2(cos(turn), sin(turn)) * 24.0 * size
			canvas.draw_line(at - a, at + a, Color("5a3a1e"), 9.0 * size)
			canvas.draw_line(at - a, at + a, Color("8f6038"), 4.0 * size)
		_:
			var a := Vector2(cos(turn), sin(turn)) * 17.0 * size
			canvas.draw_line(at - a, at + a, Color("6a4a2a"), 5.0 * size)
			canvas.draw_circle(at + a, 7.0 * size, Color("4a8a32"))


static func _fallen(canvas: CanvasItem, at: Vector2, look: String, i: int) -> void:
	match look:
		"boulder":
			prop(canvas, "props/rocks", at)
		"timber":
			var span := B_DIR * 24.0 + A_DIR * ((i - 1) * 6.0)
			iso_ellipse(canvas, at + Vector2(0.0, 3.0), 10.0, 26.0, Color(0.15, 0.08, 0.04, 0.28))
			canvas.draw_line(at - span, at + span, Color("5a3a1e"), 9.0)
			canvas.draw_line(at - span, at + span, Color("8f6038"), 4.0)
		_:
			var span := A_DIR * 14.0 + B_DIR * ((i - 1) * 3.0)
			iso_ellipse(canvas, at + Vector2(0.0, 2.0), 16.0, 5.0, Color(0.15, 0.08, 0.04, 0.24))
			canvas.draw_line(at - span, at + span, Color("6a4a2a"), 5.0)
			canvas.draw_circle(at + span, 7.0, Color("4a8a32"))


## An isometric standing stone with a glowing mark.
static func rune_stone(canvas: CanvasItem, foot: Vector2, t: float, glow_color: Color, seed_of: int) -> void:
	iso_ellipse(canvas, foot + A_DIR * 3.0, 22.0, 10.0, Color(0.05, 0.05, 0.1, 0.35))
	var wa := A_DIR * 8.0
	var wb := B_DIR * 11.0
	var up := Vector2(0.0, -82.0)
	var c_bl := foot - wa - wb
	var c_br := foot + wa - wb
	var c_fr := foot + wa + wb
	var c_fl := foot - wa + wb
	canvas.draw_colored_polygon(PackedVector2Array([c_bl, c_fl, c_fl + up, c_bl + up]), Color("78788e"))
	canvas.draw_colored_polygon(PackedVector2Array([c_fl, c_fr, c_fr + up, c_fl + up]), Color("58586c"))
	canvas.draw_colored_polygon(PackedVector2Array([c_bl + up, c_br + up, c_fr + up, c_fl + up]), Color("9c9cb2"))
	var face_mid := (c_bl + c_fl) * 0.5 + up * 0.55
	var pulse := 0.55 + 0.45 * sin(t * 2.4 + seed_of)
	glow(canvas, face_mid, 22.0, Color(glow_color, pulse))
	var mark := Color(glow_color.lightened(0.4), 0.55 + 0.45 * pulse)
	var along := (c_fl - c_bl) * 0.34
	canvas.draw_line(face_mid - Vector2(0.0, -13.0), face_mid - Vector2(0.0, 13.0), mark, 4.0)
	canvas.draw_line(face_mid - along - Vector2(0.0, 3.0), face_mid + along - Vector2(0.0, 3.0), mark, 4.0)


## Three rune stones staggered across the isometric trail.
static func rune_stones(canvas: CanvasItem, x: float, t: float, glow_color: Color, seed_of: int, s := {}) -> void:
	var center := Vector2(x, ground(x))
	var active: bool = s.get("beat", -1) == seed_of
	var act_t: float = float(s.get("act_t", 0.0))
	var act_opt: int = int(s.get("act_opt", 0))
	var act_kind: String = str(s.get("act_kind", ""))
	var act_ok: bool = bool(s.get("act_ok", true))
	var passed_arr: Array = s.get("passed", [])
	var is_passed: bool = seed_of >= 0 and seed_of < passed_arr.size() and bool(passed_arr[seed_of])
	if active and act_kind == "resonate" and act_t >= 0.16 and act_t < 0.60:
		var rp := clampf((act_t - 0.16) / 0.34, 0.0, 1.0)
		var origin := Vector2(float(s.get("x", x - 64.0)), ground(float(s.get("x", x - 64.0))) - 24.0)
		var ring_r := lerpf(16.0, 110.0 if act_opt == 0 else 150.0, rp)
		canvas.draw_arc(origin, ring_r, 0.0, TAU, 28, Color(glow_color, (1.0 - rp) * (0.55 if act_opt == 0 else 0.9)), 2.5 if act_opt == 0 else 4.5)
	for k in 3:
		var foot := center + B * ((k - 1) * 34.0) + A * ((k - 1) * 14.0)
		var lit := is_passed
		var fizzle := false
		if active and act_t >= 0.18:
			if act_opt == 0:
				lit = act_t >= 0.22 + k * 0.09 and (act_ok or act_t < 0.48)
			else:
				lit = act_t >= 0.26 and (act_ok or act_t < 0.48)
				fizzle = not act_ok and act_t >= 0.45 and act_t < 0.72
		put(canvas, s, foot.y, func(c: CanvasItem) -> void:
			var col := Color("ff5858") if fizzle else glow_color
			rune_stone(c, foot, t, col, seed_of + k)
			if lit or fizzle:
				var mid := foot + Vector2(0.0, -45.0)
				var boost := 0.75 if active else 0.4
				glow(c, mid, 32.0, Color(col, boost)))


## Non-zero shake vector during the impact frames of a "strike" obstacle at `index`.
static func hit_shake(s: Dictionary, index: int) -> Vector2:
	if s.get("beat", -1) != index:
		return Vector2.ZERO
	var at: float = s.get("act_t", 0.0)
	var hitting: bool = (at >= 0.20 and at < 0.30) or (at >= 0.36 and at < 0.48) if int(s.get("act_opt", 0)) == 0 else (at >= 0.30 and at < 0.48)
	return Vector2(sin(at * 130.0) * 4.5, 0.0) if hitting else Vector2.ZERO


## Lights drifting over the isometric path, each with its own glow on the ground.
static func orbs(canvas: CanvasItem, x: float, t: float, color: Color, passed: bool, s := {}, index := -1) -> void:
	var center := Vector2(x, ground(x))
	var active: bool = index >= 0 and s.get("beat", -1) == index
	var act_t: float = float(s.get("act_t", 0.0))
	var act_opt: int = int(s.get("act_opt", 0))
	var act_kind: String = str(s.get("act_kind", ""))
	var act_ok: bool = bool(s.get("act_ok", true))
	var mx := float(s.get("x", x - 64.0))
	var m_spot := Vector2(mx + 12.0, ground(mx) - 34.0)
	for i in 5:
		var phase := t * 1.6 + i * 1.3
		var spot := center + A * ((i - 2) * 34.0) + B * (sin(i * 1.7) * 14.0)
		var lift := 44.0 + sin(phase) * 12.0 + (18.0 if passed else 0.0)
		var c_pos := spot - Vector2(0.0, lift)
		var alpha := 0.35 if passed else 0.85
		var rad := 7.0
		if active and act_t >= 0.16:
			var p := clampf((act_t - 0.16) / 0.36, 0.0, 1.0)
			if act_kind == "gather":
				if act_ok:
					c_pos = c_pos.lerp(m_spot + Vector2(sin(i * 2.1) * 10.0, cos(i * 1.7) * 8.0), p)
					alpha = lerpf(0.9, 0.2, p)
				else:
					c_pos = c_pos + A_DIR * ((i - 2) * 38.0 * p) - Vector2(0.0, 22.0 * p)
					alpha = lerpf(0.85, 0.25, p)
			elif act_kind == "watch_orbs":
				if act_opt == 0:
					var ang := phase * 1.4 + i * TAU / 5.0
					c_pos = center + Vector2(cos(ang) * 44.0, sin(ang) * 18.0 - 44.0)
				elif i == 2:
					rad = 10.0
					c_pos = Vector2(lerpf(x - 36.0, x + 28.0, p), ground(x) - 46.0 + sin(p * TAU) * 10.0)
		iso_ellipse(canvas, spot, 15.0, 6.0, Color(color, 0.22 * (0.5 if passed else 1.0)))
		put(canvas, s, spot.y, func(c: CanvasItem) -> void:
			glow(c, c_pos, rad * 3.0, Color(color, alpha))
			c.draw_circle(c_pos, rad, color.lightened(0.5)))


## A single great radiant orb for Moonlit Spring's final stop.
static func great_light(canvas: CanvasItem, x: float, t: float, color: Color, passed: bool, s := {}, index := -1) -> void:
	var center := Vector2(x, ground(x))
	var active: bool = index >= 0 and s.get("beat", -1) == index
	var act_t: float = float(s.get("act_t", 0.0))
	var act_opt: int = int(s.get("act_opt", 0))
	var act_ok: bool = bool(s.get("act_ok", true))
	var mx := float(s.get("x", x - 64.0))
	var m_spot := Vector2(mx + 14.0, ground(mx) - 36.0)
	var c_pos := center - Vector2(0.0, 56.0 + sin(t * 2.0) * 8.0)
	var rad := 18.0
	var alpha := 0.35 if passed else 0.9
	if active and act_t >= 0.16:
		var p := clampf((act_t - 0.16) / 0.38, 0.0, 1.0)
		if act_ok:
			c_pos = c_pos.lerp(m_spot, p if act_opt == 0 else minf(p * 1.4, 1.0))
			rad = lerpf(18.0, 12.0 if act_opt == 0 else 22.0, sin(p * PI))
		else:
			c_pos = c_pos + Vector2(36.0 * p, -26.0 * p)
			alpha = 0.9 * (1.0 - p * 0.6)
	elif passed:
		c_pos = center - Vector2(0.0, 74.0 + sin(t * 2.0) * 6.0)
		rad = 11.0
	iso_ellipse(canvas, center, 28.0, 11.0, Color(color, 0.25 if not passed else 0.12))
	put(canvas, s, center.y, func(c: CanvasItem) -> void:
		glow(c, c_pos, rad * 2.6, Color(color, alpha))
		c.draw_circle(c_pos, rad, color.lightened(0.55)))


## Something that drifts slowly down the picture: snow, petals, leaves.
static func drift(canvas: CanvasItem, t: float, color: Color, count: int, speed: float, sway: float, size := 3.0) -> void:
	for i in count:
		var x := FRAME.position.x + fposmod(i * 137.0 + sin(t * 0.8 + i) * sway, FRAME.size.x)
		var y := FRAME.position.y + fposmod(t * speed + i * 61.0, FRAME.size.y)
		canvas.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), size, size), color)


## The dressing that turns a basic trip's scene into its harsh twin: a colour wash over the
## ground (front false) and weather in front of the monster (front true).
static func mood(canvas: CanvasItem, s: Dictionary, front: bool) -> void:
	var t: float = s["t"]
	match s["mood"]:
		"warlords_pit":
			if not front:
				canvas.draw_rect(FRAME, Color(0.55, 0.1, 0.05, 0.28))
			else:
				drift(canvas, t, Color(1.0, 0.55, 0.15, 0.95), 40, 90.0, 50.0, 3.0)
				drift(canvas, t + 2.0, Color(0.3, 0.25, 0.25, 0.5), 18, 24.0, 30.0, 6.0)
				canvas.draw_rect(FRAME, Color(0.8, 0.2, 0.05, 0.08 + 0.04 * sin(t * 3.0)))
		"iron_forge":
			if not front:
				canvas.draw_rect(FRAME, Color(0.6, 0.25, 0.05, 0.3))
			else:
				drift(canvas, t, Color(1.0, 0.7, 0.2, 0.95), 50, 110.0, -60.0, 3.0)
				canvas.draw_rect(FRAME, Color(1.0, 0.4, 0.05, 0.07 + 0.05 * sin(t * 5.0)))
		"mad_scholars_tower":
			if not front:
				canvas.draw_rect(FRAME, Color(0.45, 0.1, 0.6, 0.26))
			else:
				for i in 14:
					var x := 90.0 + fposmod(i * 83.0 + t * 12.0, 1100.0)
					var y := 140.0 + fposmod(i * 57.0 - t * (30.0 + i % 3 * 10.0), 340.0)
					glow(canvas, Vector2(x, y), 10.0, Color(0.9, 0.4, 1.0, 0.6))
				canvas.draw_rect(FRAME, Color(0.6, 0.1, 0.8, 0.07 + 0.04 * sin(t * 2.3)))
		"silent_monastery":
			if not front:
				canvas.draw_rect(FRAME, Color(0.75, 0.8, 0.9, 0.22))
			else:
				for i in 5:
					var drift_x := fposmod(t * 10.0 + i * 300.0, 1600.0) - 250.0
					iso_ellipse(canvas, Vector2(drift_x, ground(clampf(drift_x, FRAME.position.x, FRAME.end.x)) - 20.0 + i * 14.0), 220.0, 22.0, Color(0.9, 0.93, 1.0, 0.13))
				canvas.draw_rect(FRAME, Color(0.85, 0.9, 1.0, 0.1))


## Props that only a harsh trip has, stood at the sides of the path.
static func harsh_props(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	match s["mood"]:
		"warlords_pit":
			for item: Array in [["props/bones", 190.0, -78.0], ["props/cage_shut", 950.0, -76.0], ["props/bones", 300.0, 62.0], ["props/post", 1000.0, 80.0], ["props/post", 130.0, 26.0]]:
				var foot := Vector2(item[1], ground(item[1]) + item[2])
				put(canvas, s, foot.y, func(c: CanvasItem) -> void: prop(c, item[0], foot))
			for bx in [140.0, 1050.0]:
				var foot := Vector2(bx, ground(bx) - 82.0)
				put(canvas, s, foot.y, func(c: CanvasItem) -> void:
					iso_ellipse(c, foot + Vector2(4.0, 2.0), 16.0, 6.0, Color(0.1, 0.05, 0.05, 0.3))
					c.draw_rect(Rect2(foot.x - 3.0, foot.y - 120.0, 6.0, 120.0), Color("3a2a22"))
					c.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 3.0, foot.y - 118.0), Vector2(foot.x + 52.0 + 4.0 * sin(t * 2.0), foot.y - 106.0), Vector2(foot.x + 3.0, foot.y - 78.0)]), Color("a01818")))
		"iron_forge":
			for item: Array in [["f", 175.0, -76.0], ["a", 940.0, -78.0], ["a", 360.0, 48.0], ["f", 1010.0, 96.0]]:
				var foot := Vector2(item[1], ground(item[1]) + item[2])
				put(canvas, s, foot.y, func(c: CanvasItem) -> void:
					if item[0] == "f":
						_furnace(c, foot, t)
					else:
						_anvil(c, foot))
		"mad_scholars_tower":
			for tx: Array in [[170.0, -72.0], [1010.0, 92.0]]:
				var t_foot := Vector2(tx[0], ground(tx[0]) + tx[1])
				put(canvas, s, t_foot.y, func(c: CanvasItem) -> void: _tower(c, t_foot, t))
			for item: Array in [["props/lantern", 320.0, 64.0], ["props/lantern", 860.0, 84.0]]:
				var foot := Vector2(item[1], ground(item[1]) + item[2])
				put(canvas, s, foot.y, func(c: CanvasItem) -> void: prop(c, item[0], foot, Color(0.8, 0.5, 1.0)))
		"silent_monastery":
			for item: Array in [["props/shrine", 150.0, -76.0], ["props/bell", 1020.0, -76.0], ["props/lantern", 310.0, 64.0], ["props/lantern", 990.0, 84.0], ["props/shrine", 740.0, -84.0]]:
				var foot := Vector2(item[1], ground(item[1]) + item[2])
				put(canvas, s, foot.y, func(c: CanvasItem) -> void: prop(c, item[0], foot, Color(0.85, 0.9, 1.0)))


static func _anvil(canvas: CanvasItem, foot: Vector2) -> void:
	iso_ellipse(canvas, foot + Vector2(0.0, 2.0), 40.0, 10.0, Color(0.0, 0.0, 0.0, 0.3))
	var wa := A_DIR * 24.0
	var wb := B_DIR * 10.0
	canvas.draw_colored_polygon(PackedVector2Array([foot - wa * 0.6, foot + wa * 0.6, foot + wa * 0.6 + Vector2(0.0, -18.0), foot - wa * 0.6 + Vector2(0.0, -18.0)]), Color("3a3a44"))
	var top := foot + Vector2(0.0, -40.0)
	var mid := foot + Vector2(0.0, -28.0)
	canvas.draw_colored_polygon(PackedVector2Array([foot - wa - wb + Vector2(0.0, -40.0), foot + wa - wb + Vector2(0.0, -40.0), foot + wa + wb + Vector2(0.0, -40.0), foot - wa + wb + Vector2(0.0, -40.0)]), Color("8a8a9a"))
	canvas.draw_colored_polygon(PackedVector2Array([foot - wa + wb + Vector2(0.0, -40.0), foot + wa + wb + Vector2(0.0, -40.0), foot + wa + wb + Vector2(0.0, -28.0), foot - wa + wb + Vector2(0.0, -28.0)]), Color("5a5a68"))
	canvas.draw_colored_polygon(PackedVector2Array([top + wa, top + wa * 1.8, mid + wa]), Color("5a5a68"))
	canvas.draw_colored_polygon(PackedVector2Array([mid - wa * 0.7 + wb, mid + wa * 0.7 + wb, mid + wa * 0.7 + wb + Vector2(0.0, 10.0), mid - wa * 0.7 + wb + Vector2(0.0, 10.0)]), Color("44444f"))


static func _furnace(canvas: CanvasItem, foot: Vector2, t: float) -> void:
	iso_ellipse(canvas, foot + Vector2(0.0, 4.0), 54.0, 18.0, Color(0.0, 0.0, 0.0, 0.3))
	var wa := A_DIR * 32.0
	var wb := B_DIR * 24.0
	var up := Vector2(0.0, -68.0)
	var c_bl := foot - wa - wb
	var c_br := foot + wa - wb
	var c_fr := foot + wa + wb
	var c_fl := foot - wa + wb
	canvas.draw_colored_polygon(PackedVector2Array([c_bl, c_fl, c_fl + up, c_bl + up]), Color("4a4650"))
	canvas.draw_colored_polygon(PackedVector2Array([c_fl, c_fr, c_fr + up, c_fl + up]), Color("38343e"))
	canvas.draw_colored_polygon(PackedVector2Array([c_bl + up, c_br + up, c_fr + up, c_fl + up]), Color("6a6674"))
	var chimney := foot + up
	canvas.draw_rect(Rect2(chimney.x - 14.0, chimney.y - 44.0, 28.0, 44.0), Color("3a363e"))
	var mouth := (c_fl + c_fr) * 0.5 + Vector2(0.0, -26.0)
	var mw := (c_fr - c_fl) * 0.32
	canvas.draw_colored_polygon(PackedVector2Array([mouth - mw + Vector2(0.0, 14.0), mouth + mw + Vector2(0.0, 14.0), mouth + mw + Vector2(0.0, -14.0), mouth - mw + Vector2(0.0, -14.0)]), Color("1a0a06"))
	glow(canvas, mouth, 34.0, Color(1.0, 0.5, 0.1, 0.8 + 0.15 * sin(t * 6.0)))
	canvas.draw_colored_polygon(PackedVector2Array([mouth - mw * 0.65 + Vector2(0.0, 8.0), mouth + mw * 0.65 + Vector2(0.0, 8.0), mouth + mw * 0.65 + Vector2(0.0, -6.0), mouth - mw * 0.65 + Vector2(0.0, -6.0)]), Color("ffb030"))


static func _tower(canvas: CanvasItem, foot: Vector2, t: float) -> void:
	iso_ellipse(canvas, foot + Vector2(0.0, 4.0), 44.0, 16.0, Color(0.0, 0.0, 0.0, 0.3))
	var wa := A_DIR * 24.0
	var wb := B_DIR * 22.0
	var up := Vector2(0.0, -110.0)
	var c_bl := foot - wa - wb
	var c_br := foot + wa - wb
	var c_fr := foot + wa + wb
	var c_fl := foot - wa + wb
	canvas.draw_colored_polygon(PackedVector2Array([c_bl, c_fl, c_fl + up, c_bl + up]), Color("6c5a7c"))
	canvas.draw_colored_polygon(PackedVector2Array([c_fl, c_fr, c_fr + up, c_fl + up]), Color("4d3e5e"))
	for k in 4:
		var band := up * (0.22 * (k + 1))
		canvas.draw_line(c_bl + band, c_fl + band, Color("3e3250"), 3.0)
		canvas.draw_line(c_fl + band, c_fr + band, Color("2e243e"), 3.0)
	var apex := foot + up + Vector2(0.0, -52.0)
	canvas.draw_colored_polygon(PackedVector2Array([c_bl + up - wa * 0.2, c_fl + up + wb * 0.2, apex]), Color("48366a"))
	canvas.draw_colored_polygon(PackedVector2Array([c_fl + up + wb * 0.2, c_fr + up + wa * 0.2, apex]), Color("322250"))
	var win := (c_fl + c_fr) * 0.5 + up * 0.72
	canvas.draw_rect(Rect2(win.x - 6.0, win.y - 10.0, 12.0, 20.0), Color("e6a0ff"))
	glow(canvas, win, 24.0, Color(0.8, 0.4, 1.0, 0.7 + 0.2 * sin(t * 3.0)))
	var door := (c_fl + c_fr) * 0.5
	canvas.draw_rect(Rect2(door.x - 7.0, door.y - 22.0, 14.0, 22.0), Color("1a1024"))


## --- The isometric floor every trip stands on. The path climbs to the right along A, water
## and ridges cross it along B, the cliff runs along the back at the same slant.


## Where the path is on screen at this x: the monster's feet, the flag.
static func ground(x: float) -> float:
	return 452.0 - (x - 140.0) * 0.2


## Where the cliff meets the floor at x, parallel to A.
static func wall_bottom(x: float) -> float:
	return 346.0 - (x - 60.0) * 0.2


## Moves what is drawn next, made for a flat floor at PATH_Y, onto the slope at x.
static func at(canvas: CanvasItem, x: float) -> void:
	canvas.draw_set_transform(-FRAME.position + Vector2(0.0, ground(x) - PATH_Y))


static func level(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(-FRAME.position)


## Whether a point is in the water of a stream. `bands` is {kind: half width}.
static func wet(p: Vector2, s: Dictionary, bands: Dictionary) -> bool:
	var det := A.x * B.y - A.y * B.x
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		if not bands.has(kinds[i]):
			continue
		var d := p - Vector2(xs[i], ground(xs[i]))
		if absf((d.x * B.y - d.y * B.x) / det) < bands[kinds[i]] + 18.0:
			return true
	return false


## Props about the floor: [picture, x, how far below the path, optional tint], none in water.
static func scatter(canvas: CanvasItem, items: Array, s: Dictionary, bands := {}) -> void:
	for item: Array in items:
		var foot := Vector2(item[1], ground(item[1]) + item[2])
		if not wet(foot, s, bands):
			var tint: Color = item[3] if item.size() > 3 else Color.WHITE
			put(canvas, s, foot.y, func(c: CanvasItem) -> void: prop(c, item[0], foot, tint))


## The floor: slanted tiles `tiles` (two colours), `line` between them, and the path as
## [outer, inner, edge] with `dots` of grit.
static func iso_floor(canvas: CanvasItem, base: Color, tiles: Array, line: Color, path: Array, dots: Color) -> void:
	canvas.draw_rect(FRAME, base)
	var step_a := A * 88.0
	var step_b := B * 56.0
	for i in range(-14, 20):
		for j in range(-14, 14):
			var p := Vector2(60.0, 468.0) + step_a * i + step_b * j
			if p.x < FRAME.position.x - 120.0 or p.x > FRAME.end.x + 40.0 or p.y < FRAME.position.y - 60.0 or p.y > FRAME.end.y + 40.0:
				continue
			var tile := PackedVector2Array([p, p + step_a, p + step_a + step_b, p + step_b])
			_draw_clipped(canvas, tile, tiles[posmod(i + j, 2)])
			for edge: Array in [[p + step_b, p], [p, p + step_a]]:
				if FRAME.has_point(edge[0]) and FRAME.has_point(edge[1]):
					canvas.draw_line(edge[0], edge[1], line, 2.0)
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
	_draw_clipped(canvas, outer_top + back, path[0])
	back = inner_bottom.duplicate()
	back.reverse()
	_draw_clipped(canvas, inner_top + back, path[1])
	canvas.draw_polyline(outer_top, path[2], 4.0)
	canvas.draw_polyline(outer_bottom, path[2], 4.0)
	for k in 40:
		var px := FRAME.position.x + 14.0 + k * 29.0
		if px + PX * 2 > FRAME.end.x:
			break
		var py := ground(px) - 18.0 + (k * 29) % 30
		if py >= FRAME.position.y and py + PX <= FRAME.end.y:
			canvas.draw_rect(Rect2(snappedf(px, PX), snappedf(py, PX), PX * 2, PX), dots)


## The sky and the cliff along the back, cut along the floor's slant. `style`:
##   "rock"     pal = four rock tones, the cap, the foot
##   "shelves"  pal = body, shelf board, cap, foot
##   "hedge"    pal = top tone, bottom tone, foot
static func iso_wall(canvas: CanvasItem, style: String, pal: Array, sky_top: Color, sky_bottom: Color) -> void:
	for i in int(FRAME.size.x / 12.0) + 1:
		var x := FRAME.position.x + i * 12.0
		var w := minf(12.0, FRAME.end.x - x)
		if w <= 0.0:
			continue
		var raw_bottom := snappedf(wall_bottom(x), PX)
		var bottom := clampf(raw_bottom, FRAME.position.y, FRAME.end.y)
		var raw_top := snappedf(raw_bottom - 74.0 + sin(i * 0.8) * 5.0 + sin(i * 0.27 + 1.0) * 6.0, PX)
		var top := maxf(raw_top, FRAME.position.y)
		if top > FRAME.position.y:
			var h := (top - FRAME.position.y) / 4.0
			for k in 4:
				canvas.draw_rect(Rect2(x, FRAME.position.y + k * h, w, h + 1.0), sky_top.lerp(sky_bottom, k / 3.0))
		if bottom <= top:
			continue
		match style:
			"rock":
				var y := raw_top
				var row := 0
				while y < bottom:
					var step := 6.0 + ((i + row) % 3) * 3.0
					var y0 := maxf(y, FRAME.position.y)
					var y1 := minf(y + step, bottom)
					if y1 > y0:
						canvas.draw_rect(Rect2(x, y0, w, y1 - y0), pal[(row + (i / 4) * 2) % 4])
					y += step
					row += 1
				if raw_top >= FRAME.position.y:
					canvas.draw_rect(Rect2(x, raw_top, w, PX), pal[4])
				if bottom - 4.0 >= FRAME.position.y:
					canvas.draw_rect(Rect2(x, bottom - 4.0, w, 7.0), pal[5])
			"shelves":
				canvas.draw_rect(Rect2(x, top, w, bottom - top), pal[0])
				for r in 3:
					var y := raw_top + 6.0 + r * 22.0
					var book: Color = [Color("a04a4a"), Color("4a6aa0"), Color("c8a04a"), Color("4a8a5a"), Color("8a5aa0")][(i * 7 + r * 3) % 5]
					var by0 := maxf(y + 6.0 + (i % 3) * 2.0, FRAME.position.y)
					var by1 := minf(y + 18.0, bottom)
					if by1 > by0:
						canvas.draw_rect(Rect2(x + 1.0, by0, 9.0, by1 - by0), book)
					if y + 18.0 >= FRAME.position.y and y + 21.0 <= bottom:
						canvas.draw_rect(Rect2(x, y + 18.0, w, 3.0), pal[1])
				if raw_top >= FRAME.position.y:
					canvas.draw_rect(Rect2(x, raw_top, w, minf(PX * 2, bottom - raw_top)), pal[2])
				if bottom - 4.0 >= FRAME.position.y:
					canvas.draw_rect(Rect2(x, bottom - 4.0, w, 7.0), pal[3])
			_:
				canvas.draw_rect(Rect2(x, top, w, bottom - top), pal[0].lerp(pal[1], 0.5))
				if bottom - 4.0 >= FRAME.position.y:
					canvas.draw_rect(Rect2(x, bottom - 4.0, w, 7.0), pal[2])


## Water, ice or a ridge across the path along B. pal = edge, foam, water, deep, glint.
static func iso_band(canvas: CanvasItem, x: float, half: float, t: float, wide: bool, pal: Array) -> void:
	var c := Vector2(x, ground(x))
	var swell := 5.0 * sin(t * 2.2) if wide else 0.0
	var layers := [[half + 14.0 + swell, pal[0]], [half + 7.0 + swell * 0.5, pal[1]], [half, pal[2]], [half * 0.45, pal[3]]]
	for layer: Array in layers:
		var h: float = layer[0]
		_draw_clipped(canvas, PackedVector2Array([c - B * 440.0 - A * h, c + B * 440.0 - A * h, c + B * 440.0 + A * h, c - B * 440.0 + A * h]), layer[1])
	for k in 14:
		var along := fposmod(t * (70.0 if wide else 40.0) + k * 43.0, 560.0) - 280.0
		var at_point := c + B * along + A * sin(k * 2.3) * half * 0.7
		var tip := at_point + B * 22.0
		if FRAME.has_point(at_point) and FRAME.has_point(tip):
			canvas.draw_line(at_point, tip, pal[4], 3.0)

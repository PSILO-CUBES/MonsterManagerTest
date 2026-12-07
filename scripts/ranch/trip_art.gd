class_name TripArt
extends RefCounted
## Drawing pieces the expedition scenes share: shapes on the art pixel grid, props with a
## shadow, water, wind, glow, and the things that fall. A scene gets `s` from the trip screen:
##   t          seconds, for what moves
##   x, lift, sunk   where the monster is on the path, how high it leaps, how far it has fallen
##   xs, kinds  where each obstacle is and what it is
##   passed     for each obstacle, whether the monster is over it or past it
##   goal       the x of the flag
##   storm      true for the harsher twin of a trip

const FRAME := Rect2(60.0, 110.0, 1160.0, 380.0)
const PX := 3
## Where the monster's feet are.
const PATH_Y := 414.0


static func ellipse(canvas: CanvasItem, centre: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		points.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(points, color)


## A prop standing on `foot`, with a soft shadow.
static func prop(canvas: CanvasItem, picture: String, foot: Vector2, tint := Color.WHITE, shade := Color(0.1, 0.1, 0.15, 0.28)) -> void:
	var size := RanchArt.texture(picture).get_size() * PX
	ellipse(canvas, foot + Vector2(0.0, -2.0), size.x * 0.42, size.y * 0.12, shade)
	RanchArt.stamp(canvas, picture, foot, PX, tint)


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
	ellipse(canvas, Vector2(s["x"], PATH_Y - 2.0), 46.0 * shrink, 12.0 * shrink, Color(color, color.a * fade))


static func flag(canvas: CanvasItem, x: float, t: float, cloth := Color("e8423a")) -> void:
	var foot := Vector2(x, PATH_Y - 4.0)
	ellipse(canvas, foot + Vector2(10.0, 2.0), 36.0, 8.0, Color(0.1, 0.1, 0.15, 0.3))
	prop(canvas, "props/rocks", foot + Vector2(-18.0, 4.0))
	canvas.draw_rect(Rect2(foot.x, foot.y - 100.0, 6.0, 104.0), Color("5a3a20"))
	var top := foot.y - 100.0
	var wave := sin(t * 5.0) * 4.0
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top), Vector2(foot.x + 40.0, top + 6.0 + wave),
			Vector2(foot.x + 66.0, top + 14.0 - wave), Vector2(foot.x + 44.0, top + 26.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), cloth)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top + 22.0), Vector2(foot.x + 44.0, top + 22.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), cloth.darkened(0.25))


## Streaks of wind and bits blown along the floor, in front of the monster.
static func wind(canvas: CanvasItem, t: float, streak := Color(1.0, 1.0, 1.0, 0.32), mote := Color(0.95, 0.85, 0.65, 0.6), strength := 1.0) -> void:
	for i in 9:
		var speed := (150.0 + (i % 4) * 60.0) * strength
		var length := 50.0 + (i * 37) % 60
		var x := fposmod(t * speed + i * 211.0, FRAME.size.x + 160.0) + FRAME.position.x - 80.0
		var y := FRAME.position.y + 140.0 + (i * 83) % 230
		var bend := sin(t * 2.0 + i) * 5.0
		var inside := PackedVector2Array()
		for point: Vector2 in [Vector2(x, y), Vector2(x + length * 0.5, y + bend), Vector2(x + length, y)]:
			inside.append(Vector2(clampf(point.x, FRAME.position.x, FRAME.end.x), point.y))
		canvas.draw_polyline(inside, streak, 3.0)
	for i in 14:
		var x := fposmod(t * (110.0 + (i % 5) * 35.0) * strength + i * 97.0, FRAME.size.x) + FRAME.position.x
		var y := 266.0 + (i * 53) % 190 + sin(t * 3.0 + i) * 4.0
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


## Things that drop onto the path, three across, their landing spots darkening as they come.
## `look`: "boulder", "timber" or "branch". Once `passed` they lie where they fell.
static func falling(canvas: CanvasItem, x: float, t: float, passed: bool, look: String, from_y: float) -> void:
	for i in 3:
		var bx := x - 70.0 + i * 70.0
		var ground := PATH_Y - 10.0 + (i % 2) * 10.0
		if passed:
			_fallen(canvas, Vector2(bx, ground), look, i)
			continue
		var p := fposmod(t * 0.7 + i * 0.31, 1.0)
		var y := lerpf(from_y, ground, p * p)
		ellipse(canvas, Vector2(bx, ground + 6.0), 6.0 + 16.0 * p, 3.0 + 6.0 * p, Color(0.25, 0.12, 0.08, 0.1 + 0.3 * p))
		_piece(canvas, Vector2(bx, y), look, p * 6.0 + i, 1.0)
		if p > 0.93:
			for k in 3:
				canvas.draw_circle(Vector2(bx + (k - 1) * 14.0, ground + 2.0 - (p - 0.93) * 120.0), 5.0, Color(0.85, 0.78, 0.65, 0.6))


static func _piece(canvas: CanvasItem, at: Vector2, look: String, turn: float, size: float) -> void:
	match look:
		"boulder":
			ellipse(canvas, at + Vector2(0.0, 6.0 * size), 22.0 * size, 17.0 * size, Color("4a4a58"))
			ellipse(canvas, at, 22.0 * size, 18.0 * size, Color("7a7a8a"))
			ellipse(canvas, at + Vector2(-7.0, -6.0) * size, 9.0 * size, 6.0 * size, Color("a4a4b4"))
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
			for k in 4:
				ellipse(canvas, at + Vector2(-18.0 + k * 13.0, (k % 2) * 7.0 - 3.0), 7.0 + (k + i) % 3 * 2.0, 5.0, Color("7a7a8a"))
		"timber":
			canvas.draw_line(at + Vector2(-24.0, 4.0), at + Vector2(26.0, -4.0 + i * 3.0), Color("5a3a1e"), 9.0)
			canvas.draw_line(at + Vector2(-24.0, 4.0), at + Vector2(26.0, -4.0 + i * 3.0), Color("8f6038"), 4.0)
		_:
			canvas.draw_line(at + Vector2(-14.0, 4.0), at + Vector2(16.0, -2.0), Color("6a4a2a"), 5.0)
			canvas.draw_circle(at + Vector2(16.0, -2.0), 7.0, Color("4a8a32"))


## A standing stone with a glowing mark, seen from a slant: a front face and a top.
static func rune_stone(canvas: CanvasItem, foot: Vector2, t: float, glow_color: Color, seed_of: int) -> void:
	ellipse(canvas, foot + Vector2(6.0, -2.0), 34.0, 9.0, Color(0.05, 0.05, 0.1, 0.35))
	var w := 38.0
	var h := 92.0
	canvas.draw_rect(Rect2(foot.x - w / 2.0, foot.y - h, w, h), Color("6a6a7e"))
	canvas.draw_rect(Rect2(foot.x - w / 2.0, foot.y - h, 6.0, h), Color("84849a"))
	canvas.draw_rect(Rect2(foot.x + w / 2.0 - 8.0, foot.y - h, 8.0, h), Color("565668"))
	canvas.draw_rect(Rect2(foot.x - w / 2.0, foot.y - h - 8.0, w, 10.0), Color("9a9ab0"))
	var pulse := 0.55 + 0.45 * sin(t * 2.4 + seed_of)
	glow(canvas, foot + Vector2(0.0, -52.0), 30.0, Color(glow_color, pulse))
	var mark := Color(glow_color.lightened(0.4), 0.5 + 0.5 * pulse)
	canvas.draw_rect(Rect2(foot.x - 3.0, foot.y - 70.0, 6.0, 36.0), mark)
	canvas.draw_rect(Rect2(foot.x - 12.0, foot.y - 58.0, 24.0, 6.0), mark)
	canvas.draw_rect(Rect2(foot.x - 9.0, foot.y - 74.0, 6.0, 6.0), mark)


## Lights drifting over the path, five of them, each with its own glow on the ground.
static func orbs(canvas: CanvasItem, x: float, t: float, color: Color, passed: bool) -> void:
	for i in 5:
		var phase := t * 1.6 + i * 1.3
		var c := Vector2(x - 80.0 + i * 40.0, PATH_Y - 64.0 + sin(phase) * 26.0 - (22.0 if passed else 0.0))
		ellipse(canvas, Vector2(c.x, PATH_Y + 2.0), 16.0, 5.0, Color(color, 0.16))
		glow(canvas, c, 30.0, Color(color, 0.4 if passed else 0.9))
		canvas.draw_circle(c, 9.0, color.lightened(0.5))


## Something that drifts slowly down the picture: snow, petals, leaves.
static func drift(canvas: CanvasItem, t: float, color: Color, count: int, speed: float, sway: float, size := 3.0) -> void:
	for i in count:
		var x := FRAME.position.x + fposmod(i * 137.0 + sin(t * 0.8 + i) * sway, FRAME.size.x)
		var y := FRAME.position.y + fposmod(t * speed + i * 61.0, FRAME.size.y)
		canvas.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), size, size), color)

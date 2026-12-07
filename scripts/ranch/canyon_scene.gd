class_name CanyonScene
extends RefCounted
## The Windy Canyon and its stormy twin, the Thunder Plains, drawn from a slant above like
## the ranch: a cliff wall behind, a sandy floor with a path the monster walks along, and
## water running across it from the wall. Everything is drawn from shapes and a few props,
## on the art pixel grid. The trip screen gives it what is going on in `s`:
##   t           seconds, for the moving parts
##   x, lift, sunk   where the monster is on the path, how high it leaps, how far it has fallen
##   xs, kinds   where each obstacle is and what it is
##   passed      for each obstacle, whether the monster is over it or past it
##   goal        the x of the flag
##   storm       true for the Thunder Plains

const FRAME := Rect2(60.0, 110.0, 1160.0, 380.0)
const WALL_BOTTOM := 236.0
## Where the monster's feet are.
const PATH_Y := 414.0
const PX := 3
const IDS: Array[String] = ["windy_canyon", "thunder_plains"]

const SKY := Color("9fd8f0")
const WALL: Array[Color] = [Color("a8663f"), Color("9a5a3a"), Color("8a4e34"), Color("b0724a")]
const WALL_DARK := Color("5a2e22")
const SAND := Color("dcae72")
const SAND_LIGHT := Color("ebc98f")
const SAND_DARK := Color("c8965a")
const WATER := Color("3b88cc")
const WATER_DEEP := Color("2f6db0")
const WATER_LIGHT := Color("8fd0f0")
const WET := Color("a98558")

## [picture, x, y of its foot] for what lies about the floor, back to front.
const SCATTER := [
	["props/red_rocks", 120.0, 300.0], ["props/red_boulder", 215.0, 322.0], ["props/dry_bush", 330.0, 292.0],
	["props/dry_bush", 150.0, 468.0], ["props/red_rocks", 262.0, 474.0], ["props/red_boulder", 350.0, 480.0],
	["props/red_rocks", 560.0, 282.0], ["props/dry_bush", 735.0, 290.0],
	["props/red_boulder", 1010.0, 316.0], ["props/red_rocks", 1165.0, 300.0], ["props/dry_bush", 940.0, 296.0],
	["props/red_rocks", 1000.0, 470.0], ["props/dry_bush", 1100.0, 476.0], ["props/red_boulder", 930.0, 482.0],
]

static var _tops := PackedFloat32Array()
static var _specks: Array = []


static func handles(id: String) -> bool:
	return id in IDS


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	_build()
	var t: float = s["t"]
	canvas.draw_rect(FRAME, SKY)
	_wall(canvas)
	_floor(canvas)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	var things: Array = []
	for item: Array in SCATTER:
		things.append(item)
	things.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	for item: Array in things:
		_prop(canvas, item[0], Vector2(item[1], item[2]))
	for i in xs.size():
		match kinds[i]:
			"stones":
				_stream(canvas, xs[i], 70.0, t, false)
				_stones(canvas, xs[i])
			"branches":
				_grove(canvas, xs[i], t, s["passed"][i])
			"river":
				_stream(canvas, xs[i], 88.0, t, true)
	_flag(canvas, s["goal"], t)
	_shadow(canvas, s)
	# The soft dark at the edges of the picture.
	for i in 12:
		var a := 0.34 * (1.0 - i / 12.0)
		canvas.draw_rect(Rect2(FRAME.position.x + i * PX, FRAME.position.y, PX, FRAME.size.y), Color(0.1, 0.05, 0.1, a))
		canvas.draw_rect(Rect2(FRAME.end.x - (i + 1) * PX, FRAME.position.y, PX, FRAME.size.y), Color(0.1, 0.05, 0.1, a))
		canvas.draw_rect(Rect2(FRAME.position.x, FRAME.end.y - (i + 1) * PX, FRAME.size.x, PX), Color(0.1, 0.05, 0.1, a * 0.8))
	canvas.draw_rect(FRAME, Color("222034"), false, 3.0)


## What goes in front of the monster: the wind, and the storm.
static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var gust := 1.6 if s["storm"] else 1.0
	for i in 9:
		var speed := (150.0 + (i % 4) * 60.0) * gust
		var length := 50.0 + (i * 37) % 60
		var x := fposmod(t * speed + i * 211.0, FRAME.size.x + 160.0) + FRAME.position.x - 80.0
		var y := FRAME.position.y + 140.0 + (i * 83) % 230
		var bend := sin(t * 2.0 + i) * 5.0
		var line := PackedVector2Array([Vector2(x, y), Vector2(x + length * 0.5, y + bend), Vector2(x + length, y)])
		var inside := PackedVector2Array()
		for point in line:
			inside.append(Vector2(clampf(point.x, FRAME.position.x, FRAME.end.x), point.y))
		canvas.draw_polyline(inside, Color(1.0, 1.0, 1.0, 0.32), 3.0)
	# Dust blown along the ground.
	for i in 14:
		var x := fposmod(t * (110.0 + (i % 5) * 35.0) * gust + i * 97.0, FRAME.size.x) + FRAME.position.x
		var y := WALL_BOTTOM + 30.0 + (i * 53) % 190 + sin(t * 3.0 + i) * 4.0
		canvas.draw_rect(Rect2(snappedf(x, PX), snappedf(y, PX), PX * 2, PX), Color(0.95, 0.85, 0.65, 0.6))
	if s["storm"]:
		canvas.draw_rect(FRAME, Color(0.1, 0.12, 0.25, 0.32))
		var flash := maxf(0.0, sin(t * 0.9) * 6.0 - 5.0)
		if flash > 0.0:
			canvas.draw_rect(FRAME, Color(1.0, 1.0, 1.0, flash * 0.5))


static func _build() -> void:
	if not _tops.is_empty():
		return
	for i in int(FRAME.size.x / 12.0) + 1:
		_tops.append(snappedf(126.0 + sin(i * 0.8) * 7.0 + sin(i * 0.27 + 1.0) * 9.0, PX))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 340:
		_specks.append([Vector2(snappedf(rng.randf_range(FRAME.position.x, FRAME.end.x - 3.0), PX),
				snappedf(rng.randf_range(WALL_BOTTOM + 6.0, FRAME.end.y - 3.0), PX)), rng.randi() % 3])


## The cliff, in blocky bands of rock.
static func _wall(canvas: CanvasItem) -> void:
	for i in _tops.size():
		var x := FRAME.position.x + i * 12.0
		var top := _tops[i]
		var y := top
		var row := 0
		while y < WALL_BOTTOM:
			var tone := (row + (i / 4) * 2 + (1 if i % 3 == 0 else 0)) % WALL.size()
			var height := minf(6.0 + ((i + row) % 3) * 3.0, WALL_BOTTOM - y)
			canvas.draw_rect(Rect2(x, y, minf(12.0, FRAME.end.x - x), height), WALL[tone])
			y += height
			row += 1
		canvas.draw_rect(Rect2(x, top, minf(12.0, FRAME.end.x - x), PX), Color("d89a68"))
		if i % 7 == 3:
			canvas.draw_rect(Rect2(x + 3.0, top + 6.0, PX, WALL_BOTTOM - top - 12.0), Color(0.3, 0.14, 0.12, 0.35))
	# Shade at its foot, where it meets the floor.
	for i in 6:
		canvas.draw_rect(Rect2(FRAME.position.x, WALL_BOTTOM - (i + 1) * 4.0, FRAME.size.x, 4.0), Color(0.2, 0.08, 0.1, 0.08 * (6 - i)))
	canvas.draw_rect(Rect2(FRAME.position.x, WALL_BOTTOM - 3.0, FRAME.size.x, 6.0), WALL_DARK)


static func _floor(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(FRAME.position.x, WALL_BOTTOM + 3.0, FRAME.size.x, FRAME.end.y - WALL_BOTTOM - 3.0), SAND)
	# Hazier and darker the further back.
	for i in 5:
		canvas.draw_rect(Rect2(FRAME.position.x, WALL_BOTTOM + 3.0 + i * 12.0, FRAME.size.x, 12.0), Color(0.55, 0.3, 0.2, 0.1 * (5 - i)))
	for speck: Array in _specks:
		canvas.draw_rect(Rect2(speck[0], Vector2(PX, PX)), [SAND_DARK, SAND_LIGHT, Color("b98450")][speck[1]])
	# The path.
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 59:
		var x := minf(FRAME.position.x + i * 20.0, FRAME.end.x)
		top.append(Vector2(x, PATH_Y - 36.0 + sin(x * 0.021) * 5.0))
		bottom.append(Vector2(x, PATH_Y + 16.0 + sin(x * 0.017 + 1.0) * 5.0))
	bottom.reverse()
	var band := top + bottom
	canvas.draw_colored_polygon(band, SAND_LIGHT)
	canvas.draw_polyline(top, SAND_DARK, 3.0)
	bottom.reverse()
	canvas.draw_polyline(bottom, SAND_DARK, 3.0)
	for i in 34:
		var px := FRAME.position.x + 20.0 + i * 34.0 + (i * 17) % 13
		canvas.draw_rect(Rect2(snappedf(px, PX), snappedf(PATH_Y - 22.0 + (i * 29) % 36, PX), PX * 2, PX), SAND_DARK)


static func _ellipse(canvas: CanvasItem, centre: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		points.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(points, color)


static func _prop(canvas: CanvasItem, picture: String, foot: Vector2) -> void:
	var size := RanchArt.texture(picture).get_size() * PX
	_ellipse(canvas, foot + Vector2(0.0, -2.0), size.x * 0.42, size.y * 0.12, Color(0.3, 0.14, 0.1, 0.28))
	RanchArt.stamp(canvas, picture, foot)


## How far the water's slant has taken it sideways by this height.
static func _lean(y: float) -> float:
	return (y - WALL_BOTTOM) * 0.1 + sin(y * 0.03) * 9.0


## The outline of a stretch of water from the cliff to the bottom, `reach` either side of
## its middle line.
static func _band(x: float, reach: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var top := WALL_BOTTOM + 3.0
	for i in 11:
		var y := top + (FRAME.end.y - top) * i / 10.0
		left.append(Vector2(x - reach + _lean(y), y))
		right.append(Vector2(x + reach + _lean(y), y))
	right.reverse()
	return left + right


## Water running down from the cliff across the whole floor, `half` wide each side.
static func _stream(canvas: CanvasItem, x: float, half: float, t: float, wide: bool) -> void:
	var top := WALL_BOTTOM + 3.0
	var bottom := FRAME.end.y
	var swell := 0.0
	if wide:
		swell = 7.0 + 6.0 * sin(t * 2.2)
	canvas.draw_colored_polygon(_band(x, half + 14.0 + swell), WET)
	canvas.draw_colored_polygon(_band(x, half + 7.0 + swell * 0.5), Color("e8f4f8"))
	canvas.draw_colored_polygon(_band(x, half), WATER)
	canvas.draw_colored_polygon(_band(x, half * 0.45), WATER_DEEP)
	var height := bottom - top
	for k in 18:
		var y := top + fposmod(t * (46.0 if wide else 30.0) + k * 21.0, height)
		var side := sin(k * 2.3)
		var xx := x + side * half * 0.8 + _lean(y)
		canvas.draw_rect(Rect2(snappedf(xx - 12.0, PX), snappedf(y, PX), 24.0 + (k % 3) * 6.0, PX), WATER_LIGHT if k % 2 == 0 else Color(0.95, 1.0, 1.0, 0.8))
	if wide:
		# Whitecaps and a drifting log or two.
		for k in 9:
			var y := top + fposmod(t * 80.0 + k * 41.0, height)
			canvas.draw_rect(Rect2(snappedf(x + sin(k * 1.9 + t) * half * 0.7 + _lean(y), PX), snappedf(y, PX), 15.0, PX * 2), Color(1.0, 1.0, 1.0, 0.85))
		for k in 2:
			var y := top + fposmod(t * 55.0 + k * 150.0, height - 16.0) + 8.0
			var lx := x + (k * 2 - 1) * half * 0.35 + _lean(y)
			_ellipse(canvas, Vector2(lx, y + 6.0), 30.0, 5.0, Color(0.05, 0.2, 0.4, 0.35))
			canvas.draw_rect(Rect2(lx - 28.0, y - 6.0, 56.0, 12.0), Color("6a4325"))
			canvas.draw_rect(Rect2(lx - 28.0, y - 6.0, 56.0, 4.0), Color("8f6038"))
			canvas.draw_rect(Rect2(lx + 22.0, y - 6.0, 6.0, 12.0), Color("c89860"))
	else:
		# The fall from the cliff.
		canvas.draw_rect(Rect2(x - 27.0, WALL_BOTTOM - 52.0, 54.0, 52.0), WALL_DARK)
		canvas.draw_rect(Rect2(x - 21.0, WALL_BOTTOM - 46.0, 42.0, 46.0), WATER_DEEP)
		canvas.draw_rect(Rect2(x - 21.0, WALL_BOTTOM - 46.0, 42.0, 46.0), Color(0.55, 0.82, 0.95, 0.35), false, 3.0)
		for k in 4:
			var shift := fposmod(t * 90.0 + k * 11.0, 44.0)
			canvas.draw_rect(Rect2(x - 15.0 + k * 9.0, WALL_BOTTOM - 44.0 + shift, 4.0, 14.0), Color(0.95, 1.0, 1.0, 0.8))
		for k in 5:
			canvas.draw_circle(Vector2(x - 24.0 + k * 12.0 + sin(t * 4.0 + k) * 3.0, WALL_BOTTOM + 2.0 + cos(t * 3.0 + k) * 2.0), 6.0, Color(1.0, 1.0, 1.0, 0.7))


## The stones across the stream the monster hops along.
static func _stones(canvas: CanvasItem, x: float) -> void:
	for i in 3:
		var cx := x + (i - 1) * 44.0 + _lean(PATH_Y)
		var cy := PATH_Y - 8.0 + (i % 2) * 6.0
		_ellipse(canvas, Vector2(cx, cy + 12.0), 30.0, 9.0, Color(1.0, 1.0, 1.0, 0.35))
		_ellipse(canvas, Vector2(cx, cy + 7.0), 24.0, 10.0, Color("55556a"))
		_ellipse(canvas, Vector2(cx, cy), 24.0, 11.0, Color("8a8a9c"))
		_ellipse(canvas, Vector2(cx - 5.0, cy - 3.0), 12.0, 5.0, Color("b6b6c6"))


## A grove at the foot of the cliff, dropping branches onto the path.
static func _grove(canvas: CanvasItem, x: float, t: float, passed: bool) -> void:
	for tree: Array in [[-66.0, 306.0], [66.0, 308.0], [0.0, 298.0]]:
		_prop(canvas, "props/tree", Vector2(x + tree[0], tree[1]))
	for i in 3:
		var bx := x - 70.0 + i * 70.0
		var ground := PATH_Y - 10.0 + (i % 2) * 10.0
		if passed:
			canvas.draw_line(Vector2(bx - 14.0, ground + 4.0), Vector2(bx + 16.0, ground - 2.0), Color("6a4a2a"), 5.0)
			canvas.draw_circle(Vector2(bx + 16.0, ground - 2.0), 7.0, Color("4a8a32"))
			continue
		var p := fposmod(t * 0.7 + i * 0.31, 1.0)
		var y := lerpf(WALL_BOTTOM + 14.0, ground, p * p)
		# Where it will land darkens as it comes.
		_ellipse(canvas, Vector2(bx, ground + 6.0), 6.0 + 16.0 * p, 3.0 + 6.0 * p, Color(0.25, 0.12, 0.08, 0.1 + 0.3 * p))
		var turn := p * 6.0 + i
		var a := Vector2(cos(turn), sin(turn)) * 17.0
		canvas.draw_line(Vector2(bx, y) - a, Vector2(bx, y) + a, Color("6a4a2a"), 5.0)
		canvas.draw_circle(Vector2(bx, y) + a, 7.0, Color("4a8a32"))
		if p > 0.93:
			for k in 3:
				canvas.draw_circle(Vector2(bx + (k - 1) * 14.0, ground + 2.0 - (p - 0.93) * 120.0), 5.0, Color(0.9, 0.78, 0.55, 0.6))


static func _flag(canvas: CanvasItem, x: float, t: float) -> void:
	var foot := Vector2(x, PATH_Y - 4.0)
	_ellipse(canvas, foot + Vector2(10.0, 2.0), 36.0, 8.0, Color(0.3, 0.14, 0.1, 0.3))
	_prop(canvas, "props/rocks", foot + Vector2(-18.0, 4.0))
	canvas.draw_rect(Rect2(foot.x, foot.y - 100.0, 6.0, 104.0), Color("5a3a20"))
	var top := foot.y - 100.0
	var wave := sin(t * 5.0) * 4.0
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top), Vector2(foot.x + 40.0, top + 6.0 + wave),
			Vector2(foot.x + 66.0, top + 14.0 - wave), Vector2(foot.x + 44.0, top + 26.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), Color("e8423a"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(foot.x + 6.0, top + 22.0), Vector2(foot.x + 44.0, top + 22.0 + wave),
			Vector2(foot.x + 6.0, top + 34.0)]), Color("b83030"))


## Under the monster, smaller as it leaps.
static func _shadow(canvas: CanvasItem, s: Dictionary) -> void:
	var lift: float = s["lift"]
	var shrink := 1.0 - minf(lift, 90.0) / 170.0
	var fade := 1.0 - float(s["sunk"]) / 70.0
	_ellipse(canvas, Vector2(s["x"], PATH_Y - 2.0), 46.0 * shrink, 12.0 * shrink, Color(0.25, 0.12, 0.08, 0.32 * clampf(fade, 0.0, 1.0)))

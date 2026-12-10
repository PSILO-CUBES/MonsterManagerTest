class_name HexGrid
extends RefCounted
## Maths for the hex ranch: pointy-top tiles in axial coordinates (column, row),
## laid out as a strip centred on the world origin.

const SQRT3 := 1.7320508
## The six neighbours, starting east and going clockwise. Neighbour i lies
## across the edge between corners i and i + 1.
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1),
]


## Tiles you have to step across to get from one hex to another.
static func distance(from: Vector2i, to: Vector2i) -> int:
	var step := to - from
	# The short way round when the ranch wraps.
	if RanchData.WRAP_AROUND:
		step.x = posmod(step.x, RanchData.COLUMNS)
		var other := step.x - RanchData.COLUMNS
		if absi(other) + absi(other + step.y) < absi(step.x) + absi(step.x + step.y):
			step.x = other
	return maxi(maxi(absi(step.x), absi(step.y)), absi(step.x + step.y))


## The same tile with its column brought back onto the ring. A station across the join keeps
## counting columns upwards, so its picture stays in one piece; compare tiles with this.
static func wrap_hex(hex: Vector2i) -> Vector2i:
	if RanchData.WRAP_AROUND:
		hex.x = posmod(hex.x, RanchData.COLUMNS)
	return hex


static func is_on_ranch(hex: Vector2i) -> bool:
	hex = wrap_hex(hex)
	return hex.x >= RanchData.first_column() and hex.x <= RanchData.last_column() and hex.y >= 0 and hex.y < RanchData.ROWS


static func is_platform(hex: Vector2i) -> bool:
	return RanchData.PLATFORM_HEXES.has(wrap_hex(hex))


## The tiles the ground is painted under: all of them, locked or not, and a column more on
## each side when the ranch wraps, so the ground carries on over the join.
static func island_hexes() -> Array[Vector2i]:
	var first := RanchData.first_column()
	var last := RanchData.last_column()
	if RanchData.SHOW_LOCKED or RanchData.WRAP_AROUND:
		first = 0
		last = RanchData.COLUMNS - 1
	if RanchData.WRAP_AROUND:
		first -= 1
		last += 1
	var hexes: Array[Vector2i] = []
	for row in RanchData.ROWS:
		for column in range(first, last + 1):
			hexes.append(Vector2i(column, row))
	return hexes


## Where a point is, as seen from another: the copy of it round the ring that is closest.
static func nearest_copy(point: Vector2, reference: Vector2) -> Vector2:
	if not RanchData.WRAP_AROUND:
		return point
	return Vector2(reference.x + wrapf(point.x - reference.x, -period() * 0.5, period() * 0.5), point.y)


static func all_hexes() -> Array[Vector2i]:
	var hexes: Array[Vector2i] = []
	for row in RanchData.ROWS:
		for column in range(RanchData.first_column(), RanchData.last_column() + 1):
			hexes.append(Vector2i(column, row))
	return hexes


## The column coordinate and row that sit on the world origin.
static func _middle() -> Vector2:
	var row := (RanchData.ROWS - 1) * 0.5
	return Vector2(RanchData.CENTER_COLUMN, row)


static func to_world(hex: Vector2i) -> Vector2:
	var middle := _middle()
	return RanchData.HEX_RADIUS * Vector2(
			SQRT3 * (hex.x + hex.y * 0.5 - middle.x),
			1.5 * RanchData.TILT * (hex.y - middle.y))


## The tile containing a world position (it may be off the ranch).
static func from_world(point: Vector2) -> Vector2i:
	var middle := _middle()
	var r := point.y / (1.5 * RanchData.HEX_RADIUS * RanchData.TILT) + middle.y
	var q := point.x / (SQRT3 * RanchData.HEX_RADIUS) + middle.x - r * 0.5
	var s := -q - r
	var round_q := roundf(q)
	var round_r := roundf(r)
	var round_s := roundf(s)
	var error_q := absf(round_q - q)
	var error_r := absf(round_r - r)
	var error_s := absf(round_s - s)
	if error_q > error_r and error_q > error_s:
		round_q = -round_r - round_s
	elif error_r > error_s:
		round_r = -round_q - round_s
	var column := int(round_q)
	if RanchData.WRAP_AROUND:
		column = posmod(column, RanchData.COLUMNS)
	return Vector2i(column, int(round_r))


static func corners(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var corner := Vector2.from_angle(deg_to_rad(60.0 * i - 30.0)) * radius
		points.append(center + corner * Vector2(1.0, RanchData.TILT))
	return points


## The world x of the ranch's left edge and right edge now.
static func left_edge() -> float:
	var column := 0 if RanchData.SHOW_LOCKED else RanchData.first_column()
	return to_world(Vector2i(column, 0)).x - SQRT3 * RanchData.HEX_RADIUS * 0.5


static func right_edge() -> float:
	var column := RanchData.COLUMNS - 1 if RanchData.SHOW_LOCKED else RanchData.last_column()
	return to_world(Vector2i(column, RanchData.ROWS - 1)).x + SQRT3 * RanchData.HEX_RADIUS * 0.5


## How far round the ranch is when it wraps: one copy of it, side by side with the next.
static func period() -> float:
	return RanchData.COLUMNS * SQRT3 * RanchData.HEX_RADIUS


## A point brought back into the one copy of the ranch that has everything on it.
static func wrap_point(point: Vector2) -> Vector2:
	if not RanchData.WRAP_AROUND:
		return point
	var start := left_edge()
	return Vector2(start + posmod(point.x - start, period()), point.y)


## The tiles that are not open yet.
static func locked_hexes() -> Array[Vector2i]:
	var hexes: Array[Vector2i] = []
	for row in RanchData.ROWS:
		for column in RanchData.COLUMNS:
			var hex := Vector2i(column, row)
			if not is_on_ranch(hex):
				hexes.append(hex)
	return hexes


## Distance from the middle of the ranch to its top or bottom edge, in pixels.
static func half_height() -> float:
	return RanchData.HEX_RADIUS * RanchData.TILT * (1.5 * _middle().y + 1.0)


## The point itself if it is on the ranch, otherwise a spot on the nearest tile.
static func clamp_to_ranch(point: Vector2) -> Vector2:
	point = wrap_point(point)
	if is_on_ranch(from_world(point)):
		return point
	var nearest := Vector2.ZERO
	var best := INF
	for hex in all_hexes():
		var center := to_world(hex)
		var gap := center.distance_squared_to(point)
		if gap < best:
			best = gap
			nearest = center
	return nearest + (point - nearest).limit_length(RanchData.HEX_RADIUS * 0.68)

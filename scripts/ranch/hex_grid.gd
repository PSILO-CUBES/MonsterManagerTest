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
	return maxi(maxi(absi(step.x), absi(step.y)), absi(step.x + step.y))


static func is_on_ranch(hex: Vector2i) -> bool:
	return hex.x >= 0 and hex.x < RanchData.COLUMNS and hex.y >= 0 and hex.y < RanchData.ROWS


static func is_platform(hex: Vector2i) -> bool:
	return RanchData.PLATFORM_HEXES.has(hex)


static func all_hexes() -> Array[Vector2i]:
	var hexes: Array[Vector2i] = []
	for row in RanchData.ROWS:
		for column in RanchData.COLUMNS:
			hexes.append(Vector2i(column, row))
	return hexes


## The column coordinate and row that sit on the world origin.
static func _middle() -> Vector2:
	var row := (RanchData.ROWS - 1) * 0.5
	return Vector2((RanchData.COLUMNS - 1) * 0.5 + row * 0.5, row)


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
	return Vector2i(int(round_q), int(round_r))


static func corners(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var corner := Vector2.from_angle(deg_to_rad(60.0 * i - 30.0)) * radius
		points.append(center + corner * Vector2(1.0, RanchData.TILT))
	return points


## Distance from the middle of the ranch to its left or right edge, in pixels.
static func half_width() -> float:
	return SQRT3 * RanchData.HEX_RADIUS * (_middle().x + 0.5)


## Distance from the middle of the ranch to its top or bottom edge, in pixels.
static func half_height() -> float:
	return RanchData.HEX_RADIUS * RanchData.TILT * (1.5 * _middle().y + 1.0)


## The point itself if it is on the ranch, otherwise a spot on the nearest tile.
static func clamp_to_ranch(point: Vector2) -> Vector2:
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

class_name ArenaFloor
extends RefCounted
## The shape of the fighting floor: an octagon, bigger than the screen. The
## walls, the view and the arena themes all go by these numbers.

## The middle of the floor, where the spawn points in arena.gd are measured round.
const CENTER := Vector2(640.0, 370.0)
## Width and height from wall to wall, in pixels.
const SIZE := Vector2(1800.0, 1200.0)
## How much is cut off each side of every corner.
const CORNER := 360.0


## The corners of the floor, clockwise from the left end of the top wall.
static func outline() -> PackedVector2Array:
	var h := SIZE / 2.0
	var points := PackedVector2Array([
		Vector2(CORNER - h.x, -h.y), Vector2(h.x - CORNER, -h.y),
		Vector2(h.x, CORNER - h.y), Vector2(h.x, h.y - CORNER),
		Vector2(h.x - CORNER, h.y), Vector2(CORNER - h.x, h.y),
		Vector2(-h.x, h.y - CORNER), Vector2(-h.x, CORNER - h.y),
	])
	for i in points.size():
		points[i] += CENTER
	return points


## How far inside the walls a point is, measured from the nearest one. Zero or
## less is outside. `from_middle` is relative to CENTER.
static func depth(from_middle: Vector2) -> float:
	var h := SIZE / 2.0
	var p := from_middle.abs()
	return minf(minf(h.x - p.x, h.y - p.y), (h.x + h.y - CORNER - p.x - p.y) * 0.70710678)


## The rectangle round the floor.
static func bounds() -> Rect2:
	return Rect2(CENTER - SIZE / 2.0, SIZE)

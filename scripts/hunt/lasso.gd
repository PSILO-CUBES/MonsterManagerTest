class_name Lasso
extends Node2D
## The rope: the line you draw with it, and in the tug of war the line from your
## hand to the monster. It also draws rope for others.

## The shortest piece added to the line.
const SPACING := 8.0
## An end this close to the line closes a loop, as crossing it does.
const CLOSE_ENOUGH := 24.0
## Smaller loops than this do not count.
const SMALLEST_LOOP := 900.0
## The loop round a caught monster, half its width and height.
const NOOSE := Vector2(33.0, 12.0)
## The twist of the rope: the colours that repeat along each of its three strands,
## each strand a step behind the one beside it.
const TWIST: Array[Color] = [Color("eec39a"), Color("eec39a"), Color("d9a066"), Color("8f563b")]
const STRAINED := Color("ac3232")
const EDGE := Color("45283c")

## Its colours; an ordinary rope's unless set.
var twist: Array = TWIST
var trail := PackedVector2Array()
## Whether it is held between your hand and a monster, and its two ends.
var holding := false
var monster_end := Vector2.ZERO
var hand_end := Vector2.ZERO
## How far it hangs down in the middle; 0 when it is tight.
var sag := 0.0
## How close it is to breaking, 0..1.
var strain := 0.0


func start(at: Vector2) -> void:
	clear()
	trail.append(at)


func clear() -> void:
	trail.clear()
	holding = false
	strain = 0.0
	queue_redraw()


## Draws the line on to a point, no longer than `max_length`. Returns the loop
## that closes, as a polygon, or nothing.
func extend(point: Vector2, max_length: float) -> PackedVector2Array:
	if trail.is_empty() or trail[-1].distance_to(point) < SPACING:
		return PackedVector2Array()
	var loop := _close(point)
	if loop.is_empty():
		trail.append(point)
	var length := 0.0
	for i in range(trail.size() - 1, 0, -1):
		length += trail[i].distance_to(trail[i - 1])
		if length > max_length:
			trail = trail.slice(i)
			break
	queue_redraw()
	return loop


func hold(monster_at: Vector2, hand_at: Vector2, hanging: float, how_strained: float) -> void:
	holding = true
	trail.clear()
	monster_end = monster_at
	hand_end = hand_at
	sag = hanging
	strain = clampf(how_strained, 0.0, 1.0)
	queue_redraw()


## If drawing on to `point` closes a loop of the line, takes the loop out of it
## and returns it.
func _close(point: Vector2) -> PackedVector2Array:
	var from := trail[-1]
	# Crossing an earlier piece, the latest one first. The last piece only touches.
	for i in range(trail.size() - 3, -1, -1):
		var hit: Variant = Geometry2D.segment_intersects_segment(from, point, trail[i], trail[i + 1])
		if hit != null:
			var loop := PackedVector2Array([hit])
			loop.append_array(trail.slice(i + 1))
			if _area(loop) >= SMALLEST_LOOP:
				trail = trail.slice(0, i + 1)
				trail.append(hit)
				trail.append(point)
				return loop
	# Or coming back close to it, far enough along that it is not just the end.
	var back := from.distance_to(point)
	for i in range(trail.size() - 1, -1, -1):
		if i < trail.size() - 1:
			back += trail[i].distance_to(trail[i + 1])
		if back > CLOSE_ENOUGH * 4.0 and trail[i].distance_to(point) < CLOSE_ENOUGH:
			var loop := trail.slice(i)
			loop.append(point)
			if _area(loop) >= SMALLEST_LOOP:
				trail = trail.slice(0, i + 1)
				trail.append(point)
				return loop
	return PackedVector2Array()


static func _area(loop: PackedVector2Array) -> float:
	var twice := 0.0
	for i in loop.size():
		twice += loop[i].cross(loop[(i + 1) % loop.size()])
	return absf(twice) / 2.0


## Half of a loop lying round `at`: the near half, or the far one.
static func noose(at: Vector2, near: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 13:
		var angle := (0.0 if near else PI) + PI * i / 12.0
		points.append(at + Vector2(cos(angle), sin(angle)) * NOOSE)
	return points


## Draws a twisted rope along a line, in art pixels, redder the more it is
## strained.
static func draw_rope(canvas: CanvasItem, line: PackedVector2Array, strained := 0.0, colors: Array = TWIST) -> void:
	if line.size() < 2:
		return
	var p := float(RanchArt.PX)
	# A point every art pixel along it, with the way across the rope there.
	var points := PackedVector2Array()
	var across := PackedVector2Array()
	var over := 0.0
	for i in line.size() - 1:
		var piece := line[i + 1] - line[i]
		var length := piece.length()
		if length == 0.0:
			continue
		var along := over
		while along < length:
			points.append(line[i] + piece / length * along)
			across.append((piece / length).orthogonal())
			along += p
		over = along - length
	if points.is_empty():
		return
	var square := Vector2(p, p)
	# All the edge first, so it never lies over the rope.
	for point in points:
		canvas.draw_rect(Rect2(RanchArt.snap(point) - square * 2.0, square * 5.0), EDGE)
	for i in points.size():
		for strand in [-1, 0, 1]:
			var color := Color(colors[posmod(i + strand, colors.size())]).lerp(STRAINED, strained)
			var at := RanchArt.snap(points[i] + across[i] * strand * p)
			canvas.draw_rect(Rect2(at - square * 0.5, square * 2.0), color)


func _draw() -> void:
	if not holding:
		draw_rope(self, trail, 0.0, twist)
		return
	# From your hand to the near side of the monster's noose.
	var side := (hand_end - monster_end).angle()
	var end := monster_end + Vector2(cos(side), sin(side)) * NOOSE
	var middle := (hand_end + end) / 2.0 + Vector2(0.0, sag * 2.0)
	# A rope about to give shivers.
	if strain > 0.6:
		middle += (end - hand_end).orthogonal().normalized() * RanchArt.PX * 2.0 \
				* signf(sin(Time.get_ticks_msec() * 0.05))
	var line := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		line.append(hand_end.lerp(middle, t).lerp(middle.lerp(end, t), t))
	draw_rope(self, line, strain, twist)
	# The knot in your hand.
	var knot := RanchArt.snap(hand_end)
	draw_rect(Rect2(knot - Vector2(9.0, 9.0), Vector2(21.0, 21.0)), EDGE)
	draw_rect(Rect2(knot - Vector2(6.0, 6.0), Vector2(15.0, 15.0)), Color(twist[2]).lerp(STRAINED, strain))
	draw_rect(Rect2(knot - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(twist[0]).lerp(STRAINED, strain))

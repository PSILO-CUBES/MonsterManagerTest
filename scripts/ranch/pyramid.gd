class_name Pyramid
extends Control
## A solid you can turn, with one choice on every face: a pyramid with one side
## per choice but the last, which is on the base. Four choices make a three sided
## pyramid, and more choices add sides. Drag to turn it, click a face to pick it.
##
## It is drawn by hand: each corner is turned in 3D and flattened straight onto
## the screen, so the writing on a face leans with it.

signal chosen(index: int)

## From the middle of the base to its corners, in screen pixels.
const RADIUS := 231.0
## Radians turned per pixel dragged.
const TURN := 0.009
## Moving the mouse further than this while holding turns a click into a drag.
const DRAG_DISTANCE := 8.0
const SETTLE_SPEED := 10.0
## At rest it sits turned a little aside and leaning, so a second face shows, and
## rocks gently.
const ASIDE := -0.6
const SWAY := 0.14
const LEAN := 0.25
const LIGHT := Vector3(0.35, 0.55, 0.76)

## One entry per face, with its "name" (a list of lines) and "color".
var faces: Array = []
## The face turned towards you.
var front := 0
## The face under the mouse, -1 for none.
var hovered := -1
## A face with something waiting on it, which glows and pulses; -1 for none.
var calling := -1

## Per face: its corners, outward direction, middle and which way is up on it.
var _corners: Array[PackedVector3Array] = []
var _normals: Array[Vector3] = []
var _middles: Array[Vector3] = []
var _ups: Array[Vector3] = []
## How the solid is turned now, and where it is settling.
var _facing := Basis.IDENTITY
var _goal := Basis.IDENTITY
## How much of the resting turn is applied, 0..1; none while you turn it.
var _sway := 1.0
var _time := 0.0
var _pressed := false
var _dragging := false
var _press_at := Vector2.ZERO
var _mouse := -Vector2.ONE


func _init(entries: Array = []) -> void:
	faces = entries
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: _mouse = -Vector2.ONE)
	if not faces.is_empty():
		_build()
		turn_to(0)
		_facing = _goal


## Turns a face towards you.
func turn_to(index: int) -> void:
	front = index
	var up := _ups[index]
	var out := _normals[index]
	_goal = Basis(up.cross(out), up, out).inverse().orthonormalized()


## The corners of a face on screen, from this control's top left corner.
func outline(index: int) -> PackedVector2Array:
	var view := _view()
	var points := PackedVector2Array()
	for corner in _corners[index]:
		points.append(_project(view * corner))
	return points


func is_showing(index: int) -> bool:
	return (_view() * _normals[index]).z > 0.02


## The face at a point, -1 for none.
func face_at(point: Vector2) -> int:
	for i in faces.size():
		if is_showing(i) and Geometry2D.is_point_in_polygon(point, outline(i)):
			return i
	return -1


func _build() -> void:
	var sides := faces.size() - 1
	var height := RADIUS * sqrt(2.0)
	var apex := Vector3(0.0, height * 0.75, 0.0)
	var ring: Array[Vector3] = []
	for i in sides:
		# The first side faces you.
		var angle := TAU * i / sides - PI / sides
		ring.append(Vector3(sin(angle) * RADIUS, -height * 0.25, cos(angle) * RADIUS))
	for i in sides:
		var next := ring[(i + 1) % sides]
		_add_face(PackedVector3Array([apex, ring[i], next]),
				(apex - (ring[i] + next) / 2.0).normalized())
	_add_face(PackedVector3Array(ring), Vector3(0.0, 0.0, -1.0))


func _add_face(corners: PackedVector3Array, up: Vector3) -> void:
	var middle := Vector3.ZERO
	for corner in corners:
		middle += corner / corners.size()
	var out := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	if out.dot(middle) < 0.0:
		out = -out
	_corners.append(corners)
	_normals.append(out)
	_middles.append(middle)
	# Square to the face.
	_ups.append((up - out * up.dot(out)).normalized())


func _view() -> Basis:
	var aside := Basis(Vector3.UP, (ASIDE + sin(_time * 0.9) * SWAY) * _sway)
	return Basis(Vector3.RIGHT, LEAN * _sway) * aside * _facing


func _project(point: Vector3) -> Vector2:
	return size / 2.0 + Vector2(point.x, -point.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.position
		if event.pressed:
			_pressed = true
			_press_at = event.position
			return
		if not _pressed:
			return
		_pressed = false
		if _dragging:
			_dragging = false
			_settle()
			return
		var index := face_at(event.position)
		if index >= 0:
			turn_to(index)
			chosen.emit(index)
	elif event is InputEventMouseMotion:
		_mouse = event.position
		if not _pressed:
			return
		if not _dragging and event.position.distance_to(_press_at) > DRAG_DISTANCE:
			_dragging = true
			_facing = _view().orthonormalized()
			_sway = 0.0
		if _dragging:
			_facing = (Basis(Vector3.UP, event.relative.x * TURN)
					* Basis(Vector3.RIGHT, event.relative.y * TURN) * _facing).orthonormalized()


## Lets it come to rest on whichever face is nearest to facing you.
func _settle() -> void:
	var best := 0
	for i in faces.size():
		if (_facing * _normals[i]).z > (_facing * _normals[best]).z:
			best = i
	turn_to(best)


func _process(delta: float) -> void:
	if faces.is_empty() or not is_visible_in_tree():
		return
	if not _dragging:
		_time += delta
		_facing = _facing.slerp(_goal, minf(1.0, delta * SETTLE_SPEED)).orthonormalized()
		_sway = move_toward(_sway, 1.0, delta * 2.0)
	hovered = -1 if _dragging else face_at(_mouse)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered >= 0 or _dragging \
			else Control.CURSOR_ARROW
	queue_redraw()


func _draw() -> void:
	var view := _view()
	for i in faces.size():
		if not is_showing(i):
			continue
		var out := view * _normals[i]
		var color := Color(faces[i]["color"])
		color = color.darkened(0.45 * (1.0 - clampf(out.dot(LIGHT.normalized()), 0.0, 1.0)))
		if i == hovered:
			color = color.lightened(0.15)
		if i == calling:
			color = color.lightened(0.28 * _pulse())
		var points := outline(i)
		draw_colored_polygon(points, color)

		# A raised rim, like the rooms on the ranch.
		var middle := _project(view * _middles[i])
		var rim := PackedVector2Array()
		for point in points:
			rim.append(point.lerp(middle, 0.07))
		rim.append(rim[0])
		draw_polyline(rim, color.lightened(0.25), 3.0)
		points.append(points[0])
		draw_polyline(points, color.darkened(0.45), 6.0)

		var up := view * _ups[i]
		var right := view * _ups[i].cross(_normals[i])
		draw_set_transform_matrix(Transform2D(Vector2(right.x, -right.y), Vector2(-up.x, up.y), middle))
		var lines: Array = faces[i]["name"]
		var print_size := 54 if lines.size() == 1 else 36
		for line in lines.size():
			RanchArt.text(self, lines[line], Vector2(0.0, 24.0 + (line - (lines.size() - 1) / 2.0) * 45.0),
					print_size, Color("fff1d6"), RanchArt.INK)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if calling >= 0 and is_showing(calling):
		_draw_glow(calling)
	if hovered >= 0:
		var edge := outline(hovered)
		edge.append(edge[0])
		draw_polyline(edge, RanchArt.GOLD, 6.0)


## 0 to 1 and back, about once a second.
func _pulse() -> float:
	return 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 5.0)


## A golden light round a face that swells and fades.
func _draw_glow(index: int) -> void:
	var points := outline(index)
	var middle := _project(_view() * _middles[index])
	var grow := 1.0 + 0.05 * _pulse()
	for i in points.size():
		points[i] = middle + (points[i] - middle) * grow
	points.append(points[0])
	for layer: Array in [[30.0, 0.12], [18.0, 0.22], [9.0, 0.5], [4.0, 1.0]]:
		draw_polyline(points, Color(RanchArt.GOLD, layer[1] * (0.45 + 0.55 * _pulse())), layer[0])

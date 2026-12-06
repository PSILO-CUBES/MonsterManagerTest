class_name Terrain
extends RefCounted
## The shape of a hunting ground on a grid of square cells: how high each one is,
## which block the way, and the ways round. Positions here are where feet touch
## the ground. It is read from the rows of a map in data/hunt_maps.gd.

## World pixels along a side of a cell.
const CELL := 96
## The letters of a map's "things" rows that cannot be walked on.
const BLOCKING := "~#TrkhslpCc_"
## Where around its feet a monster needs room.
const PROBES: Array[Vector2] = [Vector2.ZERO, Vector2(-18.0, 0.0), Vector2(18.0, 0.0),
		Vector2(0.0, -12.0), Vector2(0.0, 12.0)]

## In cells.
var size := Vector2i.ZERO
## Per cell: the height (a ramp has the height of its top), whether it is a ramp,
## whether it is the face of a cliff, whether it can be walked on, and its letter.
var _level := PackedByteArray()
var _ramp := PackedByteArray()
var _face := PackedByteArray()
var _open := PackedByteArray()
var _thing := PackedByteArray()
var _paths := AStar2D.new()
## Which stretch of joined ground each cell is part of, 0 for none.
var _area := PackedInt32Array()


## `ground` has "heights" and "things", rows of one letter for each cell.
func _init(ground: Dictionary) -> void:
	var heights: Array = ground["heights"]
	var things: Array = ground["things"]
	size = Vector2i(heights[0].length(), heights.size())
	_level.resize(size.x * size.y)
	_ramp.resize(size.x * size.y)
	_face.resize(size.x * size.y)
	_open.resize(size.x * size.y)
	_thing.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var i := y * size.x + x
			var height: String = heights[y][x]
			_ramp[i] = 1 if height in "=+" else 0
			_level[i] = 1 if height == "=" else 2 if height == "+" else height.to_int()
			_thing[i] = things[y].unicode_at(x)
	# The lowest row of anything raised is the face of its cliff.
	for y in size.y - 1:
		for x in size.x:
			var i := y * size.x + x
			var below := i + size.x
			if _ramp[i] == 0 and _ramp[below] == 0 and _level[below] < _level[i]:
				_face[i] = 1
	for i in _open.size():
		_open[i] = 1 if _face[i] == 0 and not String.chr(_thing[i]) in BLOCKING else 0
	_link()
	_find_areas()


func level(cell: Vector2i) -> int:
	return _level[_index(cell)]


func is_ramp(cell: Vector2i) -> bool:
	return _ramp[_index(cell)] == 1


func is_face(cell: Vector2i) -> bool:
	return _face[_index(cell)] == 1


func thing(cell: Vector2i) -> String:
	return String.chr(_thing[_index(cell)])


func is_open(cell: Vector2i) -> bool:
	return _inside(cell) and _open[_index(cell)] == 1


## The cell a point is in; one off the map counts as the nearest on it.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)


func middle_of(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Whether you can walk from a cell straight into the same or a touching one. Cliffs
## can only be got up and down by their ramps.
func can_step(from: Vector2i, to: Vector2i) -> bool:
	if from == to:
		return is_open(to)
	var step := to - from
	if absi(step.x) > 1 or absi(step.y) > 1:
		return false
	if step.x != 0 and step.y != 0:
		# No cutting corners.
		var across := from + Vector2i(step.x, 0)
		var down := from + Vector2i(0, step.y)
		return _joined(from, across) and _joined(across, to) \
				and _joined(from, down) and _joined(down, to)
	return _joined(from, to)


## Whether a monster has room to stand at a point.
func fits(point: Vector2) -> bool:
	return _may_move(point, point)


## Where a walk from one point towards another ends: it slides along whatever is in
## the way.
func move(from: Vector2, to: Vector2) -> Vector2:
	var steps := maxi(1, ceili(from.distance_to(to) / 24.0))
	var stride := (to - from) / steps
	var at := from
	for i in steps:
		var next := at + stride
		if _may_move(at, next):
			at = next
		elif _may_move(at, Vector2(next.x, at.y)):
			at.x = next.x
		elif _may_move(at, Vector2(at.x, next.y)):
			at.y = next.y
		else:
			break
	return at


## Whether you can walk straight from one point to another.
func clear_line(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 24.0))
	var last := from
	for i in range(1, steps + 1):
		var next := from.lerp(to, float(i) / steps)
		if not _may_move(last, next):
			return false
		last = next
	return true


## The nearest point to a wanted one where a monster can stand.
func nearest_open(point: Vector2) -> Vector2:
	if fits(point):
		return point
	var home := cell_at(point)
	var best := Vector2.INF
	var inset := Vector2(19.0, 13.0)
	for ring in maxi(size.x, size.y):
		# One ring further than the first find may still hold something nearer.
		if best != Vector2.INF and (ring - 1) * CELL > point.distance_to(best):
			break
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var cell := home + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != ring or not is_open(cell):
					continue
				var corner := Vector2(cell) * CELL
				var spot := point.clamp(corner + inset, corner + Vector2.ONE * CELL - inset)
				if point.distance_squared_to(spot) < point.distance_squared_to(best):
					best = spot
	return best


## Whether there is any way on foot from one point to another.
func reachable(from: Vector2, to: Vector2) -> bool:
	var a := _point_for(from)
	var b := _point_for(to)
	return _area[a] == _area[b]


func _find_areas() -> void:
	_area.resize(size.x * size.y)
	var found := 0
	for id in _paths.get_point_ids():
		if _area[id] != 0:
			continue
		found += 1
		var todo: Array = [id]
		_area[id] = found
		while not todo.is_empty():
			for next in _paths.get_point_connections(todo.pop_back()):
				if _area[next] == 0:
					_area[next] = found
					todo.append(next)


## The points to walk through to get from one place to another, ending on it.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _point_for(from)
	var end := _point_for(to)
	var way := _paths.get_point_path(start, end)
	if way.is_empty():
		return PackedVector2Array([to])
	if _index(cell_at(to)) == end:
		if way.size() > 1:
			way[way.size() - 1] = to
		else:
			way.append(to)
	return way


## Every walkable cell on the edge of the map.
func border_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if (x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1) and is_open(cell):
				result.append(cell)
	return result


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x


## Two cells side by side that a walker can pass between.
func _joined(a: Vector2i, b: Vector2i) -> bool:
	if not is_open(a) or not is_open(b):
		return false
	var i := _index(a)
	var j := _index(b)
	if _ramp[i] == _ramp[j]:
		return _level[i] == _level[j]
	var ramp := i if _ramp[i] == 1 else j
	var flat := j if ramp == i else i
	return _level[flat] == _level[ramp] or _level[flat] == _level[ramp] - 1


func _may_move(from: Vector2, to: Vector2) -> bool:
	var here := cell_at(from)
	for probe in PROBES:
		if not can_step(here, cell_at(to + probe)):
			return false
	return true


func _point_for(point: Vector2) -> int:
	var cell := cell_at(point)
	if is_open(cell):
		return _index(cell)
	return _paths.get_closest_point(point)


## Joins up the cells for finding ways between them.
func _link() -> void:
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if not is_open(cell):
				continue
			# Monsters keep off the top and bottom rows unless they are leaving.
			var weight := 3.0 if y < 2 or y >= size.y - 2 else 1.0
			_paths.add_point(_index(cell), middle_of(cell), weight)
	for id in _paths.get_point_ids():
		var cell := Vector2i(id % size.x, id / size.x)
		# The four neighbours that come later; the others were linked from there.
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if can_step(cell, cell + step):
				_paths.connect_points(id, _index(cell + step))

extends Node2D
## Drawn over the map: the station being dragged and the outline of the place
## you are about to drop something. The ranch script sets these, then calls
## refresh().

const GOOD := Color("99e550")
const BAD := Color("e8454f")

## Tiles to outline; empty means none.
var highlight_cells: Array = []
var highlight_ok := true
## The station being dragged, "" if none.
var ghost_station := ""
## Where it would land. Empty while it is not over the ranch.
var ghost_cells: Array = []
## The ranch wraps: how far round the ring the tiles above are shown, to be where the
## cursor is.
var lap_shift := 0.0
## Cursor position, used when there is nowhere to land.
var ghost_point := Vector2.ZERO

var _ghost_holder := Node2D.new()
## The tile outline lies on the ground; the dragged station's sign or icon is
## above everything standing on it, like the dragged room.
var _marks := Node2D.new()
var _carried := Node2D.new()
## What the ghost room currently shows, so it is only rebuilt when it changes.
var _ghost_key := ""


func _ready() -> void:
	_ghost_holder.modulate.a = 0.75
	_ghost_holder.z_index = 5
	add_child(_ghost_holder)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_carried.z_index = 6
	_carried.draw.connect(_draw_carried)
	add_child(_carried)


func refresh() -> void:
	var key := "" if ghost_cells.is_empty() else "%s %s" % [ghost_station, ghost_cells]
	if key != _ghost_key:
		_ghost_key = key
		for old in _ghost_holder.get_children():
			_ghost_holder.remove_child(old)
			old.queue_free()
		if key != "":
			_ghost_holder.add_child(RoomView.new(ghost_station, ghost_cells.duplicate()))
	_ghost_holder.position.x = lap_shift
	_marks.position.x = lap_shift
	_carried.position.x = lap_shift if not ghost_cells.is_empty() else 0.0
	_marks.queue_redraw()
	_carried.queue_redraw()


func _draw_marks() -> void:
	if highlight_cells.is_empty():
		return
	var color := GOOD if highlight_ok else BAD
	# Over the dragged room while there is one.
	_marks.z_index = 5 if ghost_station != "" else 0
	var picture := RoomPainter.frame_of(highlight_cells, color, Color(color, 0.22), 1, 3)
	RanchArt.paint(_marks, picture, HexGrid.to_world(highlight_cells[0]))


func _draw_carried() -> void:
	if ghost_station == "":
		return
	if ghost_cells.is_empty():
		RanchArt.paint(_carried, RoomPainter.icon(ghost_station, 14), RanchArt.snap(ghost_point),
				RanchArt.PX, Color(1.0, 1.0, 1.0, 0.9))
	else:
		RanchMap.draw_plate(_carried, ghost_station, ghost_cells, 0.95)

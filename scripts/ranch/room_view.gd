class_name RoomView
extends Node2D
## One raised garden bed: a station's room, or the central platform. Build it
## with RoomView.new(style, cells, layer); its tiles never change afterwards.
##
## Whatever stands up in the room goes into `layer`, to be depth sorted with the
## monsters. Without a layer it is simply drawn on the bed.

const WATER_FPS := 4.0

var style := ""
var cells: Array = []
## The depth sorted nodes this room put into its layer.
var props: Array[Node2D] = []

var _layer: Node2D
var _ground := Sprite2D.new()
var _frames: Array[Texture2D] = []
var _time := 0.0


func _init(room_style := "", room_cells: Array = [], layer: Node2D = null) -> void:
	style = room_style
	cells = room_cells
	_layer = layer


func _ready() -> void:
	var look := RanchData.theme_of(style)
	var count := RoomPainter.WATER_FRAMES if RanchArt.FLOORS[look][0] == "water" else 1
	var corner := Vector2.ZERO
	for frame in count:
		var picture := RoomPainter.room(look, cells, frame)
		_frames.append(picture.texture)
		corner = Vector2(picture.corner)
	_ground.centered = false
	_ground.texture = _frames[0]
	_ground.scale = Vector2.ONE * RanchArt.PX
	_ground.position = HexGrid.to_world(cells[0]) + corner * RanchArt.PX
	add_child(_ground)
	set_process(count > 1)

	var flat: Array = []
	var standing: Array[Dictionary] = RoomPainter.fittings(look, cells, HexGrid.to_world(cells[0]))
	var sets: Array = RanchArt.PROPS.get(look, [])
	for i in cells.size():
		if sets.is_empty():
			break
		var center := HexGrid.to_world(cells[i])
		for entry: Array in sets[i % sets.size()]:
			if entry[0] in RanchArt.FLAT_PROPS:
				flat.append([entry[0], center + Vector2(entry[1], entry[2])])
			else:
				standing.append(RanchArt.standing(entry[0], center + Vector2(entry[1], entry[2])))
	# Nearer things overlap farther ones.
	standing.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ground"].y < b["ground"].y)

	for piece: Array in flat:
		add_child(RanchArt.flat_sprite(piece[0], piece[1]))
	var floor_things := Node2D.new()
	floor_things.draw.connect(_draw_floor_things.bind(floor_things, standing))
	add_child(floor_things)
	if _layer != null:
		for thing in standing:
			var sprite := RanchArt.standing_sprite(thing)
			var picture: String = thing.get("picture", "")
			Wind.stir(sprite, picture)
			if picture == "lantern":
				sprite.add_child(Lamp.new(Vector2(0.0, -15.0)))
			sprite.modulate = modulate
			_layer.add_child(sprite)
			props.append(sprite)


func _exit_tree() -> void:
	for prop in props:
		prop.queue_free()
	props.clear()


func _process(delta: float) -> void:
	_time += delta
	_ground.texture = _frames[int(_time * WATER_FPS) % _frames.size()]


## Fades the room together with what stands in it.
func fade(alpha: float) -> void:
	modulate.a = alpha
	for prop in props:
		prop.modulate.a = alpha


func _draw_floor_things(canvas: Node2D, standing: Array[Dictionary]) -> void:
	for thing in standing:
		RanchArt.shadow(canvas, thing)
	if _layer == null:
		for thing in standing:
			var image: Texture2D = thing["texture"]
			canvas.draw_texture_rect(image, Rect2(RanchArt.corner_of(image, thing["ground"]),
					image.get_size() * RanchArt.PX), false)

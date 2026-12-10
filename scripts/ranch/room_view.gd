class_name RoomView
extends Node2D
## One raised garden bed: a station's room, or the central platform. Build it
## with RoomView.new(style, cells, layer); its tiles never change afterwards.
##
## Whatever stands up in the room goes into `layer`, to be depth sorted with the
## monsters. Without a layer it is simply drawn on the bed.

var style := ""
var cells: Array = []
## The depth sorted nodes this room put into its layer.
var props: Array[Node2D] = []

var _layer: Node2D
var _ground := Sprite2D.new()

static var _patches: Texture2D


func _init(room_style := "", room_cells: Array = [], layer: Node2D = null) -> void:
	style = room_style
	cells = room_cells
	_layer = layer


func _ready() -> void:
	var look := RanchData.theme_of(style)
	var ground := RoomPainter.room(look, cells)
	_ground.centered = false
	_ground.texture = ground.texture
	_ground.scale = Vector2.ONE * RanchArt.PX
	_ground.position = HexGrid.to_world(cells[0]) + Vector2(ground.corner) * RanchArt.PX
	if RanchArt.floor_of(look)[0] == "water":
		_ground.material = _water(RanchArt.floor_of(look))
	add_child(_ground)

	var flat: Array = []
	var standing: Array[Dictionary] = RoomPainter.fittings(look, cells, HexGrid.to_world(cells[0]))
	# The wall along every back edge with nothing of the room behind it.
	var wall: String = RanchArt.WALLS.get(look, "")
	if wall != "":
		for hex: Vector2i in cells:
			var center := HexGrid.to_world(hex)
			if not cells.has(hex + HexGrid.NEIGHBORS[4]):
				flat.append([wall + "_l", center + RanchArt.WALL_LEFT])
			if not cells.has(hex + HexGrid.NEIGHBORS[5]):
				flat.append([wall + "_r", center + RanchArt.WALL_RIGHT])
	# The platform is "platform_<skin>" and has the props of "platform".
	var sets: Array = RanchArt.PROPS.get(look.get_slice("_", 0), [])
	for i in cells.size():
		if sets.is_empty():
			break
		var center := HexGrid.to_world(cells[i])
		var pick := i % sets.size()
		# A track ends in its finish line however long it is.
		if look == "track" and i == cells.size() - 1:
			pick = sets.size() - 1
		for entry: Array in sets[pick]:
			# A fourth item, an edge or a list of edges: only where the room is
			# open across all of them.
			if entry.size() > 3 and not _open(cells, cells[i], entry[3]):
				continue
			if RanchArt.lies_flat(entry[0]):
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
			if picture in ["lantern", "candles"]:
				sprite.add_child(Lamp.new(Vector2(0.0, -15.0)))
			if thing.has("post"):
				sprite.set_meta("post_at", thing["ground"])
			sprite.set_meta("ground_at", thing["ground"])
			sprite.modulate = modulate
			_layer.add_child(sprite)
			props.append(sprite)


## Whether none of the room lies across these edges of a tile (HexGrid.NEIGHBORS order).
static func _open(room: Array, hex: Vector2i, edges) -> bool:
	for edge: int in (edges if edges is Array else [edges]):
		if room.has(hex + HexGrid.NEIGHBORS[edge]):
			return false
	return true


func _exit_tree() -> void:
	for prop in props:
		prop.queue_free()
	props.clear()


## Ripples that move on the still water the painter left: floor is a FLOORS entry.
static func _water(floor: Array) -> ShaderMaterial:
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/visuals/water_ripples.gdshader")
	water.set_shader_parameter("base", Color(floor[1]))
	water.set_shader_parameter("deep", Color(floor[2]))
	water.set_shader_parameter("crest", Color(floor[3]))
	water.set_shader_parameter("glint", Color(floor[4]))
	water.set_shader_parameter("patches", _patch_tile())
	return water


## A seamless tile of the same noise the painter used for the water's patches.
static func _patch_tile() -> Texture2D:
	if _patches == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.035
		_patches = ImageTexture.create_from_image(noise.get_seamless_image(160, 160, false, false, 0.1, true))
	return _patches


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

class_name RanchMap
extends Node2D
## Builds the ranch itself, bottom to top: the floating island, empty plots,
## the central platform and station rooms. Whatever stands up (scenery,
## furniture, posts and name plates) goes into the World/Scenery node, where it
## is depth sorted with the monsters. It rebuilds only when the layout changes.

## How far the island sticks out past the outer tiles, in world pixels.
const SHORE := RoomPainter.SHORE * RanchArt.PX
## Scenery for empty tiles: [picture, x, y] from the tile's middle. The skin of the
## island swaps some pictures for its own.
const SCENERY := [
	[["tree", -93, 9], ["flowers", 102, 93]],
	[["bush", 87, -66], ["flowers", -93, 84]],
	[["rocks", -102, -51], ["flowers", 84, 75]],
	[["bush", -93, 78]],
	[["flowers", 96, -60], ["flowers", -60, 102]],
	[["tree", 105, 0], ["rocks", -93, 84]],
	[["bush", -84, -69], ["bush", 96, 84]],
]

## A name plate stands this far below the top of its station when depth sorting,
## so monsters inside the station are in front of it.
const PLATE_DEPTH := -194.0

## Outline every tile, for building.
var show_grid := false:
	set(value):
		if value != show_grid:
			show_grid = value
			_plots.queue_redraw()
## A station being dragged is drawn faded where it came from.
var lifted_station := "":
	set(value):
		if value != lifted_station:
			lifted_station = value
			_fade_lifted()

## The one station whose name plate shows, "" for none.
var plate_station := "":
	set(value):
		if value != plate_station:
			plate_station = value
			_show_plate()

var _island := Node2D.new()
var _plots := Node2D.new()
var _rooms := Node2D.new()
## Station id -> its name plate.
var _plates := {}
## The trees, bushes, rocks and flowers on empty tiles.
var _scenery: Array[Node2D] = []
## How big the print on the name plates is.
var _plate_size := 0

@onready var _standing: Node2D = $"../World/Scenery"


## Paints the ground that is always there, ahead of the ranch being shown, while
## the loading bar runs.
static func prepare(theme_id := Game.island_theme) -> void:
	await Transition.work(func() -> void:
		RoomPainter.island(HexGrid.all_hexes(), theme_id)
		RoomPainter.room("platform", RanchData.PLATFORM_HEXES))


func _ready() -> void:
	_island.draw.connect(func() -> void:
		var hexes := HexGrid.all_hexes()
		RanchArt.paint(_island, RoomPainter.island(hexes, Game.island_theme), HexGrid.to_world(hexes[0])))
	add_child(_island)
	_plots.draw.connect(_draw_plots)
	add_child(_plots)
	add_child(RoomView.new("platform", RanchData.PLATFORM_HEXES, _standing))
	add_child(_rooms)

	Game.layout_changed.connect(_rebuild)
	dress()


## Shows the island in the skin it has now.
func dress() -> void:
	_island.material = Wind.ground_material(Game.island_theme)
	_island.queue_redraw()
	_rebuild()


func _process(_delta: float) -> void:
	var note := RanchArt.note_size(self)
	if note != _plate_size:
		_plate_size = note
		for plate: Node2D in _plates.values():
			plate.queue_redraw()


func _rebuild() -> void:
	for room in _rooms.get_children():
		_rooms.remove_child(room)
		room.queue_free()
	# Lower rooms last, so they overlap the ones behind.
	var ids := Game.stations.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return Game.stations[a].y < Game.stations[b].y)
	for station_id: String in ids:
		var room := RoomView.new(station_id, Game.station_cells(station_id), _standing)
		room.name = station_id
		_rooms.add_child(room)
	_rebuild_plates()
	_rebuild_scenery()
	_fade_lifted()
	_plots.queue_redraw()


func _rebuild_plates() -> void:
	for plate: Node2D in _plates.values():
		plate.queue_free()
	_plates.clear()
	for station_id: String in Game.stations:
		var cells := Game.station_cells(station_id)
		var top := INF
		for hex in cells:
			top = minf(top, HexGrid.to_world(hex).y)
		var plate := Node2D.new()
		plate.position.y = top + PLATE_DEPTH
		plate.draw.connect(func() -> void:
			# draw_plate() works in ranch coordinates.
			plate.draw_set_transform(-plate.position)
			draw_plate(plate, station_id, cells))
		_standing.add_child(plate)
		_plates[station_id] = plate
	_show_plate()


func _show_plate() -> void:
	for station_id: String in _plates:
		_plates[station_id].visible = station_id == plate_station


func _rebuild_scenery() -> void:
	for prop in _scenery:
		prop.queue_free()
	_scenery.clear()
	for thing in _tile_things(true):
		var flat := RanchArt.flat_sprite(thing["picture"], thing["ground"])
		_plots.add_child(flat)
		_scenery.append(flat)
	for thing in _tile_things(false):
		var sprite := RanchArt.standing_sprite(thing)
		Wind.stir(sprite, thing["picture"])
		_standing.add_child(sprite)
		_scenery.append(sprite)


## What grows on the empty tiles: the flat pieces or the standing ones.
func _tile_things(flat: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for hex in HexGrid.all_hexes():
		if HexGrid.is_platform(hex) or Game.station_at(hex) != "":
			continue
		for entry: Array in SCENERY[(hex.x * 3 + hex.y * 5) % SCENERY.size()]:
			if (entry[0] in RanchArt.FLAT_PROPS) == flat:
				result.append(RanchArt.standing(ThemeLooks.prop(Game.island_theme, entry[0]),
						HexGrid.to_world(hex) + Vector2(entry[1], entry[2])))
	return result


func _fade_lifted() -> void:
	for room: RoomView in _rooms.get_children():
		room.fade(0.4 if room.style == lifted_station else 1.0)
	for station_id: String in _plates:
		_plates[station_id].modulate.a = 0.4 if station_id == lifted_station else 1.0


## Empty tiles: a faint bed, the shadows of the scenery and, while
## building, a clear outline.
func _draw_plots() -> void:
	var free: Array[Vector2i] = []
	for hex in HexGrid.all_hexes():
		if not HexGrid.is_platform(hex) and Game.station_at(hex) == "":
			free.append(hex)
	var mark: Color = ThemeLooks.of(Game.island_theme)["ground"][0][2]
	var line := Color("fbe4c4") if show_grid else Color(mark.darkened(0.24), 0.45)
	var tint := Color(1.0, 1.0, 0.7, 0.2) if show_grid else Color(1.0, 1.0, 0.7, 0.05)
	for hex in free:
		var bed := RoomPainter.frame_of([hex], line, tint, 3, 2 if show_grid else 1, show_grid)
		RanchArt.paint(_plots, bed, HexGrid.to_world(hex))
	for thing in _tile_things(false):
		RanchArt.shadow(_plots, thing)


## A station's sign: name and effect.
static func draw_plate(canvas: CanvasItem, station_id: String, cells: Array, alpha := 1.0) -> void:
	var top := INF
	for hex: Vector2i in cells:
		top = minf(top, HexGrid.to_world(hex).y)
	var sum := 0.0
	var count := 0
	for hex: Vector2i in cells:
		var center := HexGrid.to_world(hex)
		if is_equal_approx(center.y, top):
			sum += center.x
			count += 1
	var at := RanchArt.snap(Vector2(sum / count, top - 216.0))

	var title: String = RanchData.STATIONS[station_id]["name"]
	var effect := RanchData.effect_text(station_id)
	var note := RanchArt.note_size(canvas)
	var large := note == RanchArt.BIG
	var width := maxf(RanchArt.text_width(title, RanchArt.BIG),
			RanchArt.text_width(effect, note)) + 36.0
	var plate := Rect2(at - Vector2(width / 2.0, 33.0), Vector2(width, 69.0 if large else 63.0))
	RanchArt.panel(canvas, plate, RanchArt.PAPER, RanchArt.WOOD, alpha)
	RanchArt.text(canvas, title, at + Vector2(0.0, -6.0), RanchArt.BIG, Color(RanchArt.INK, alpha))
	RanchArt.text(canvas, effect, at + Vector2(0.0, 24.0 if large else 18.0), note,
			Color(RanchArt.ACCENT, alpha))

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
			for copy in _ghost_plots:
				copy.queue_redraw()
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

## How near a wall corner a post has to stand to be in its way, in pixels.
const POST_REACH := 45.0
## How near a walled edge a prop from next door has to stand to be in its way.
const WALL_REACH := 55.0

static var _laps := {}
var _island := Node2D.new()
var _platform: RoomView
var _ghost_islands: Array[Node2D] = []
var _ghost_plots: Array[Node2D] = []
var _plots := Node2D.new()
var _rooms := Node2D.new()
## Station id -> its name plate.
var _plates := {}
## The trees, bushes, rocks and flowers on empty tiles.
var _scenery: Array[Node2D] = []
## How big the print on the name plates is.
var _plate_size := 0

@onready var _standing: Node2D = $"../World/Scenery"


## Paints the ground that is always there and the rooms of the stations you own,
## ahead of the ranch being shown, while the loading bar runs.
static func prepare(theme_id := Game.island_theme) -> void:
	await Transition.work(func() -> void:
		RoomPainter.island(HexGrid.island_hexes(), theme_id)
		RoomPainter.room("platform_" + theme_id, RanchData.PLATFORM_HEXES)
		# Every station you own, so picking one up in build mode does not stall.
		for station_id: String in Game.owned:
			RoomPainter.room(RanchData.theme_of(station_id), RanchData.STATIONS[station_id]["shape"])
			for props: Array in RanchArt.PROPS.get(RanchData.theme_of(station_id), []):
				for entry: Array in props:
					if not RanchArt.lies_flat(entry[0]):
						RanchArt.standing(entry[0], Vector2.ZERO))


func _ready() -> void:
	_island.draw.connect(_paint_island.bind(_island))
	add_child(_island)
	# The ranch wraps, so a copy of the ground stands on each side of it.
	if RanchData.WRAP_AROUND:
		for side in [-1.0, 1.0]:
			var copy := Node2D.new()
			copy.position.x = side * HexGrid.period()
			copy.draw.connect(_paint_island.bind(copy))
			add_child(copy)
			_ghost_islands.append(copy)
	_plots.draw.connect(_draw_plots.bind(_plots, true))
	add_child(_plots)
	if RanchData.WRAP_AROUND:
		for side in [-1.0, 1.0]:
			var copy := Node2D.new()
			copy.position.x = side * HexGrid.period()
			copy.draw.connect(_draw_plots.bind(copy, true))
			add_child(copy)
			_ghost_plots.append(copy)
	_dress_platform()
	add_child(_rooms)

	Game.layout_changed.connect(_rebuild)
	dress()


## The ranch wraps, so each thing on it is shown in the lap of the ring nearest the camera at
## x, and moves round as the camera does. Only the far side, which nobody sees, ever jumps.
func wrap_objects(center: float) -> void:
	var lap := HexGrid.period()
	var views: Array[RoomView] = [_platform]
	for room: RoomView in _rooms.get_children():
		views.append(room)
	for view in views:
		var shift := lap * roundf((center - middle_x(view.cells)) / lap)
		view.position.x = shift
		for prop in view.props:
			prop.position.x = _home_x(prop) + shift
	for station_id: String in _plates:
		var plate: Node2D = _plates[station_id]
		plate.position.x = lap * roundf((center - float(plate.get_meta("hx"))) / lap)
	for prop in _scenery:
		prop.position.x = _home_x(prop) + lap * roundf((center - _home_x(prop)) / lap)


## The x of the middle of some tiles.
static func middle_x(cells: Array) -> float:
	var sum := 0.0
	for hex: Vector2i in cells:
		sum += HexGrid.to_world(hex).x
	return sum / cells.size()


## Where a node stands on the ranch itself, before it is moved round the ring.
func _home_x(node: Node2D) -> float:
	if not node.has_meta("hx"):
		node.set_meta("hx", node.position.x)
	return node.get_meta("hx")


## A corner post or a prop of the room next door would stick out over a wall, so
## any post at a corner of a walled back edge is hidden, and so is any prop of
## another room standing against that edge.
func _hide_posts_on_walls() -> void:
	var corners: Array[Vector2] = []
	# Each walled back edge: the station, then its two ends.
	var edges: Array = []
	for station_id: String in Game.stations:
		if not RanchArt.WALLS.has(RanchData.theme_of(station_id)):
			continue
		var cells := Game.station_cells(station_id)
		for hex in cells:
			var points := HexGrid.corners(HexGrid.to_world(hex), RanchData.HEX_RADIUS)
			# Across the upper left edge and the upper right one, with their corners.
			if not cells.has(hex + HexGrid.NEIGHBORS[4]):
				corners.append_array([points[4], points[5]])
				edges.append([station_id, points[4], points[5]])
			if not cells.has(hex + HexGrid.NEIGHBORS[5]):
				corners.append_array([points[5], points[0]])
				edges.append([station_id, points[5], points[0]])
	var views: Array = [_platform]
	views.append_array(_rooms.get_children())
	for view: RoomView in views:
		for prop in view.props:
			if not prop.has_meta("post_at"):
				var stands: Vector2 = prop.get_meta("ground_at")
				prop.visible = not edges.any(func(edge: Array) -> bool:
						if edge[0] == view.style:
							return false
						var near := HexGrid.nearest_copy(edge[1], stands)
						var far: Vector2 = near + edge[2] - edge[1]
						return Geometry2D.get_closest_point_to_segment(stands, near, far).distance_to(stands) < WALL_REACH)
				continue
			var at: Vector2 = prop.get_meta("post_at")
			prop.visible = not corners.any(func(corner: Vector2) -> bool:
					return HexGrid.nearest_copy(corner, at).distance_to(at) < POST_REACH)


func _paint_island(canvas: Node2D) -> void:
	var hexes := HexGrid.island_hexes()
	var picture := RoomPainter.island(hexes, Game.island_theme)
	if RanchData.WRAP_AROUND:
		picture = _one_lap(picture, Game.island_theme)
	RanchArt.paint(canvas, picture, HexGrid.to_world(hexes[0]))


## The island is painted with a column more each side, and cut to exactly one lap of the
## ring, so that a copy of it fits against the next with nothing overlapping.
static func _one_lap(picture: RoomPainter.Picture, theme: String) -> RoomPainter.Picture:
	var cached: Variant = _laps.get(theme)
	if cached != null and cached[0] == picture.texture:
		return cached[1]
	var start := RoomPainter.HALF - picture.corner.x
	var lap := RanchData.COLUMNS * RoomPainter.HALF * 2
	var image := picture.texture.get_image().get_region(Rect2i(start, 0, lap, picture.texture.get_height()))
	var result := RoomPainter.Picture.new()
	result.texture = ImageTexture.create_from_image(image)
	result.corner = Vector2i(RoomPainter.HALF, picture.corner.y)
	_laps[theme] = [picture.texture, result]
	return result


## Shows the island in the skin it has now.
func dress() -> void:
	_island.material = Wind.ground_material(Game.island_theme)
	for copy in _ghost_islands:
		copy.material = _island.material
	_island.queue_redraw()
	_dress_platform()
	_rebuild()


## The platform in the paving of the skin the island has now.
func _dress_platform() -> void:
	var style := "platform_" + Game.island_theme
	if _platform != null:
		if _platform.style == style:
			return
		remove_child(_platform)
		_platform.queue_free()
	_platform = RoomView.new(style, RanchData.PLATFORM_HEXES, _standing)
	add_child(_platform)
	# It stays under the stations.
	if _rooms.get_parent() == self:
		move_child(_platform, _rooms.get_index())


func _process(_delta: float) -> void:
	var note := RanchArt.note_size(self)
	if note != _plate_size:
		_plate_size = note
		for plate: Node2D in _plates.values():
			plate.queue_redraw()


func _rebuild() -> void:
	_island.queue_redraw()
	for copy in _ghost_islands:
		copy.queue_redraw()
	for copy in _ghost_plots:
		copy.queue_redraw()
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
	_hide_posts_on_walls()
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
		plate.set_meta("hx", middle_x(cells))
		plate.draw.connect(func() -> void:
			# draw_plate() works in ranch coordinates.
			plate.draw_set_transform(Vector2(0.0, -plate.position.y))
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
				result.append(RanchArt.standing(ThemeLooks.prop(Game.island_theme, entry[0], hex.x + hex.y),
						HexGrid.to_world(hex) + Vector2(entry[1], entry[2])))
	return result


func _fade_lifted() -> void:
	for room: RoomView in _rooms.get_children():
		room.fade(0.4 if room.style == lifted_station else 1.0)
	for station_id: String in _plates:
		_plates[station_id].modulate.a = 0.4 if station_id == lifted_station else 1.0


## Empty tiles: a faint bed, the shadows of the scenery and, while
## building, a clear outline.
func _draw_plots(canvas: Node2D, with_scenery: bool) -> void:
	var free: Array[Vector2i] = []
	for hex in HexGrid.all_hexes():
		if not HexGrid.is_platform(hex) and Game.station_at(hex) == "":
			free.append(hex)
	var mark: Color = ThemeLooks.of(Game.island_theme)["ground"][0][2]
	var line := Color("fbe4c4") if show_grid else Color(mark.darkened(0.24), 0.45)
	var tint := Color(1.0, 1.0, 0.7, 0.2) if show_grid else Color(1.0, 1.0, 0.7, 0.05)
	for hex in free:
		var bed := RoomPainter.frame_of([hex], line, tint, 3, 2 if show_grid else 1, show_grid)
		RanchArt.paint(canvas, bed, HexGrid.to_world(hex))
	if with_scenery:
		for thing in _tile_things(false):
			RanchArt.shadow(canvas, thing)
	if RanchData.SHOW_LOCKED:
		for hex in HexGrid.locked_hexes():
			_draw_locked(canvas, HexGrid.to_world(hex))


## A tile that is not open yet: dark, with a padlock.
func _draw_locked(canvas: Node2D, center: Vector2) -> void:
	var shape := HexGrid.corners(center, RanchData.HEX_RADIUS * 0.97)
	canvas.draw_colored_polygon(shape, Color(0.05, 0.07, 0.14, 0.62))
	var closed := shape.duplicate()
	closed.append(shape[0])
	canvas.draw_polyline(closed, Color(0.75, 0.8, 0.95, 0.5), 6.0)
	var body := Rect2(center + Vector2(-42.0, -4.0), Vector2(84.0, 66.0))
	canvas.draw_arc(center + Vector2(0.0, -4.0), 28.0, PI, TAU, 16, Color(0.8, 0.84, 0.95, 0.8), 12.0)
	canvas.draw_rect(body, Color(0.8, 0.84, 0.95, 0.85))
	canvas.draw_rect(Rect2(center + Vector2(-8.0, 18.0), Vector2(16.0, 24.0)), Color(0.15, 0.18, 0.3, 0.9))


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

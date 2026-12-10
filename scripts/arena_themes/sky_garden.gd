extends Node2D
## The battle arena, in the look of any theme: a walled lawn, or sand, on an octagon of an island in the
## sky, in the shape given by ArenaFloor. It is only a backdrop, painted once in
## art pixels apart from the plants, which move in the wind. Everything that stands up is outside the wall, and the tall things
## only along the far side, so no monster can get behind any of it.

const SkyView := preload("res://scripts/ranch/sky.gd")
## Screen pixels per art pixel, as on the ranch.
const PIXEL := 2
## Width of the wall and of the grass outside it, in art pixels.
const WALL := RoomPainter.BORDER
const SHORE := 32
## Room round the floor in the picture, more above it for the tree tops and
## below it for the cliff.
const EDGE := WALL + SHORE + 10
const HEADROOM := 24
const CLIFF := RoomPainter.CLIFF + 12
## The chalk ring in the middle: centre-to-side and centre-to-top.
const RING := Vector2(150.0, 112.0)
## Flowers on the lawn, from the middle of the floor.
const FLOWERS: Array[Vector2i] = [
	Vector2i(-372, -86), Vector2i(-300, 118), Vector2i(-322, -178), Vector2i(-208, -236),
	Vector2i(-190, 44), Vector2i(-236, 222), Vector2i(-96, -164), Vector2i(-120, 190),
	Vector2i(-38, -262), Vector2i(24, 246), Vector2i(88, -208), Vector2i(150, 152),
	Vector2i(214, -118), Vector2i(262, 214), Vector2i(196, -250), Vector2i(334, -168),
	Vector2i(300, 36), Vector2i(368, 124), Vector2i(404, -50), Vector2i(-410, 42),
]
## What grows and stands outside the wall, before the theme swaps some for its own:
## [picture, wall, how far along it,
## how far out]. Walls are counted clockwise from the top one (0), as the
## corners of ArenaFloor.outline() are.
const SCENERY := [
	# The far side.
	["tree", 0, 0.08, 20], ["bush", 0, 0.2, 18], ["rocks", 0, 0.34, 16],
	["bush", 0, 0.47, 17], ["bush", 0, 0.5, 22], ["tree", 0, 0.72, 22],
	["rocks", 0, 0.86, 18], ["tree", 7, 0.5, 21], ["bush", 7, 0.22, 17],
	["tree", 1, 0.42, 21], ["bush", 1, 0.7, 18], ["bush", 1, 0.78, 24],
	# The sides.
	["bush", 6, 0.28, 18], ["tree", 6, 0.78, 22], ["rocks", 2, 0.3, 18],
	["bush", 2, 0.68, 19], ["bush", 2, 0.74, 25],
	# The near side, kept low.
	["rocks", 3, 0.4, 22], ["flowers", 3, 0.7, 18], ["flowers", 4, 0.12, 20],
	["bush", 4, 0.3, 27], ["rocks", 4, 0.58, 22], ["flowers", 4, 0.76, 19],
	["flowers", 4, 0.9, 24], ["bush", 5, 0.55, 27], ["flowers", 5, 0.24, 18],
]
## The corners of the far side that have a lantern.
const LANTERNS: Array[int] = [7, 0, 1, 2]

## Look -> the painted backdrop.
static var _pictures := {}
static var _pictures_mutex := Mutex.new()

var theme_id: String

var _sky := SkyView.new()


func _init(theme := "sky_garden") -> void:
	theme_id = theme


func _ready() -> void:
	var behind := CanvasLayer.new()
	behind.layer = -1
	add_child(behind)
	behind.add_child(_sky)
	material = Wind.ground_material(theme_id)
	_add_plants()


func _process(_delta: float) -> void:
	# The clouds drift past as the view moves.
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		_sky.scroll = camera.position.x


## What moves in the wind stands on the picture, and the lanterns get their light.
func _add_plants() -> void:
	var corners := _corners()
	var plants: Array[Dictionary] = []
	for spot in FLOWERS:
		plants.append({"picture": ThemeLooks.prop(theme_id, "flowers"), "at": spot})
	for entry: Array in SCENERY:
		var picture := ThemeLooks.prop(theme_id, entry[0])
		if Wind.PLANTS.has(picture):
			plants.append({"picture": picture, "at": _scenery_spot(entry, corners)})
	plants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)
	var holder := Node2D.new()
	holder.position = ArenaFloor.CENTER
	holder.scale = Vector2.ONE * PIXEL
	add_child(holder)
	for plant in plants:
		var sprite := Sprite2D.new()
		sprite.texture = RanchArt.texture("props/" + plant["picture"])
		sprite.centered = false
		sprite.position = plant["at"]
		sprite.offset = -Vector2(sprite.texture.get_width() / 2, sprite.texture.get_height() - 3)
		Wind.stir(sprite, plant["picture"])
		holder.add_child(sprite)
	for i in LANTERNS:
		holder.add_child(Lamp.new(_lantern_spot(corners[i]) - Vector2(0.0, 18.0)))


## The corners of the floor, in art pixels from its middle.
static func _corners() -> PackedVector2Array:
	var corners := ArenaFloor.outline()
	for i in corners.size():
		corners[i] = (corners[i] - ArenaFloor.CENTER) / PIXEL
	return corners


## Where an entry of SCENERY stands, in art pixels from the middle of the floor.
static func _scenery_spot(entry: Array, corners: PackedVector2Array) -> Vector2i:
	var from := corners[entry[1]]
	var to := corners[(entry[1] + 1) % corners.size()]
	var spot := from.lerp(to, entry[2]) + (to - from).normalized().orthogonal() * float(entry[3])
	return Vector2i(spot.round())


static func _lantern_spot(corner: Vector2) -> Vector2:
	return (corner + corner.normalized() * 20.0).round()


## Paints the backdrop ahead of a battle, while the loading bar runs.
static func prepare(theme: String) -> void:
	var look: String = ThemeData.THEMES[theme]["look"]
	_pictures_mutex.lock()
	var ready := _pictures.has(look)
	_pictures_mutex.unlock()
	if not ready:
		var disk_key := _disk_key(theme, look)
		var job := RoomPainter.cache_load.bind(disk_key) if RoomPainter.cache_has(disk_key) \
				else _paint.bind(_art(theme), theme)
		var image: Image = await Transition.await_warm("arena:" + look, job)
		if image == null:
			image = await Transition.work(_paint.bind(_art(theme), theme))
		if not RoomPainter.cache_has(disk_key):
			RoomPainter.cache_save_async(disk_key, image)
		var tex := ImageTexture.create_from_image(image)
		_pictures_mutex.lock()
		if not _pictures.has(look):
			_pictures[look] = tex
		_pictures_mutex.unlock()


## Pre-paints the backdrop silently in the background so entering battle is instant.
static func warm(theme: String) -> void:
	var look: String = ThemeData.THEMES[theme]["look"]
	_pictures_mutex.lock()
	var ready := _pictures.has(look)
	_pictures_mutex.unlock()
	if ready:
		return
	var disk_key := _disk_key(theme, look)
	var has_disk := RoomPainter.cache_has(disk_key)
	var job := RoomPainter.cache_load.bind(disk_key) if has_disk else _paint.bind(_art(theme), theme)
	Transition.warm("arena:" + look, job, func(image: Image) -> void:
		if image == null:
			return
		if not has_disk:
			RoomPainter.cache_save_async(disk_key, image)
		var tex := ImageTexture.create_from_image(image)
		_pictures_mutex.lock()
		if not _pictures.has(look):
			_pictures[look] = tex
		_pictures_mutex.unlock())


func _draw() -> void:
	# Run on its own, the arena has not been prepared.
	var look: String = ThemeData.THEMES[theme_id]["look"]
	_pictures_mutex.lock()
	var picture: ImageTexture = _pictures.get(look)
	_pictures_mutex.unlock()
	if picture == null:
		var disk_key := _disk_key(theme_id, look)
		var image := RoomPainter.cache_load(disk_key)
		if image == null:
			image = _paint(_art(theme_id), theme_id)
			RoomPainter.cache_save_async(disk_key, image)
		picture = ImageTexture.create_from_image(image)
		_pictures_mutex.lock()
		if not _pictures.has(look):
			_pictures[look] = picture
		picture = _pictures[look]
		_pictures_mutex.unlock()
	var corner := ArenaFloor.bounds().position - Vector2(EDGE, EDGE + HEADROOM) * PIXEL
	draw_texture_rect(picture, Rect2(corner, picture.get_size() * PIXEL), false)


static func _disk_key(theme: String, look_name: String) -> String:
	return "arena_%s_%dx%d_%s" % [look_name, int(ArenaFloor.SIZE.x), int(ArenaFloor.SIZE.y), str(ThemeLooks.of(theme)["ground"][0])]


## The pictures the backdrop is painted with, fetched before painting starts.
static func _art(theme: String) -> Dictionary:
	var art := {"post": RoomPainter.post_image(ThemeLooks.of(theme)["rim"]), "shade": RoomPainter.shadow_image(10)}
	var props: Array = ["lantern"]
	for entry: Array in SCENERY:
		var picture := ThemeLooks.prop(theme, entry[0])
		if not Wind.PLANTS.has(picture):
			props.append(picture)
	for prop: String in props:
		if not art.has(prop):
			var image := RanchArt.texture("props/" + prop).get_image()
			image.convert(Image.FORMAT_RGBA8)
			art[prop] = image
	return art


static func _paint(art: Dictionary, theme: String) -> Image:
	var look := ThemeLooks.of(theme)
	var floor_size := Vector2i(ArenaFloor.SIZE) / PIXEL
	var size := floor_size + Vector2i(EDGE * 2, EDGE * 2 + HEADROOM + CLIFF)
	# Where the middle of the floor is in the picture.
	var middle := Vector2i(EDGE, EDGE + HEADROOM) + floor_size / 2
	var image := RoomPainter.ground_image(size.x, size.y, look)
	_paint_lawn(image, middle, floor_size)
	image = _paint_outside(image, middle, floor_size, look)

	var corners := _corners()
	for entry: Array in SCENERY:
		var picture := ThemeLooks.prop(theme, entry[0])
		if not Wind.PLANTS.has(picture):
			_stand(image, art[picture], middle + _scenery_spot(entry, corners))

	var post: Image = art["post"]
	var shade: Image = art["shade"]
	for i in corners.size():
		var at := middle + Vector2i((corners[i] + corners[i].normalized() * WALL * 0.5).round())
		image.blend_rect(shade, Rect2i(Vector2i.ZERO, shade.get_size()), at + Vector2i(-7, 0))
		image.blend_rect(post, Rect2i(0, 0, 7, 10), at - Vector2i(3, 5))
		if i in LANTERNS:
			_stand(image, art["lantern"], middle + Vector2i(_lantern_spot(corners[i])))
	return image


## The ring in the middle, and the shade the far walls cast on the floor.
static func _paint_lawn(image: Image, middle: Vector2i, floor_size: Vector2i) -> void:
	var chalk := Color(RanchArt.PAPER)
	var reach := Vector2i(RING) + Vector2i(2, 2)
	for y in range(middle.y - reach.y, middle.y + reach.y):
		for x in range(middle.x - reach.x, middle.x + reach.x):
			var out := (Vector2(x + 0.5 - middle.x, y + 0.5 - middle.y) / RING).length()
			if absf(out - 1.0) * RING.y < 1.4:
				image.set_pixel(x, y, image.get_pixel(x, y).lerp(chalk, 0.35))
	# Pixels on the floor with the wall within 3, then 5, pixels above them.
	for y in range(middle.y - floor_size.y / 2, middle.y):
		var from_middle := y + 0.5 - middle.y
		var wide := _half_width(from_middle)
		var clear := _half_width(from_middle - 5.0)
		for x: int in range(middle.x - wide, middle.x - clear) + range(middle.x + clear, middle.x + wide):
			var at := Vector2(x + 0.5 - middle.x, from_middle)
			var darker := 0.1 if _on_floor(at - Vector2(0.0, 3.0)) else 0.22
			image.set_pixel(x, y, image.get_pixel(x, y).darkened(darker))


## The stone wall, the grass outside it, the cliff and the empty sky around.
static func _paint_outside(image: Image, middle: Vector2i, floor_size: Vector2i, look: Dictionary) -> Image:
	var w := image.get_width()
	var h := image.get_height()
	var src_data := image.get_data()
	var stone: Array = RanchArt.RIMS[look["rim"]]
	var stone0 := RoomPainter.abgr(Color(stone[0]))
	var stone1 := RoomPainter.abgr(Color(stone[1]))
	var stone2 := RoomPainter.abgr(Color(stone[2]))
	var edge_light := RoomPainter.abgr(look["island"][0].lerp(look["ground"][0][0], 0.35))
	var straight := floor_size.y / 2 - int(ArenaFloor.CORNER) / PIXEL
	var half_x := ArenaFloor.SIZE.x / (2.0 * PIXEL)
	var half_y := ArenaFloor.SIZE.y / (2.0 * PIXEL)
	var diag_lim := half_x + half_y - ArenaFloor.CORNER / PIXEL
	var wall_limit := -float(WALL)
	var shore_base := -float(WALL + SHORE) + 5.0

	var row_faces: Array = []
	row_faces.resize(h)

	var out_data := RoomPainter.paint_rows(h, w * 4, func(y0: int, y1: int) -> PackedByteArray:
		var band := src_data.slice(y0 * w * 4, y1 * w * 4)
		for y in range(y0, y1):
			var ay := y + 0.5 - middle.y
			var half := _half_width(ay)
			var dst_row := (y - y0) * w * 4
			var src_row := y * w * 4
			var zy := _zigzag(y, 56, 5)
			var zy_up := _zigzag(y - 2, 56, 5)
			var faces_in_row := PackedInt32Array()
			for span in 2:
				var x_start := 0 if span == 0 else middle.x + half
				var x_end := middle.x - half if span == 0 else w
				for x in range(x_start, x_end):
					var ax := x + 0.5 - middle.x
					var abs_x := absf(ax)
					var abs_y := absf(ay)
					var d := minf(minf(half_x - abs_x, half_y - abs_y), (diag_lim - abs_x - abs_y) * 0.70710678)
					if d > 0.0:
						continue
					var out_off := dst_row + x * 4
					if d > wall_limit:
						var along := y if abs_y < straight else x
						var up2_y := absf(ay - 2.0)
						var d_up2 := minf(minf(half_x - abs_x, half_y - up2_y), (diag_lim - abs_x - up2_y) * 0.70710678)
						var color := stone0
						if d_up2 <= wall_limit:
							color = stone1
						elif d > -1.0 or posmod(along, 22) == 0:
							color = stone2
						band.encode_u32(out_off, color)
						var below_y := absf(ay + 1.0)
						var d_below := minf(minf(half_x - abs_x, half_y - below_y), (diag_lim - abs_x - below_y) * 0.70710678)
						if d_below <= wall_limit:
							faces_in_row.append(x)
					elif d > shore_base - _zigzag(x, 72, 5) - zy:
						var zx := _zigzag(x, 72, 5)
						var up2_y := absf(ay - 2.0)
						var d_up2 := minf(minf(half_x - abs_x, half_y - up2_y), (diag_lim - abs_x - up2_y) * 0.70710678)
						if d_up2 <= shore_base - zx - zy_up:
							band.encode_u32(out_off, edge_light)
						else:
							var lx := absf(ax - 2.0)
							var rx := absf(ax + 2.0)
							var d_l := minf(minf(half_x - lx, half_y - abs_y), (diag_lim - lx - abs_y) * 0.70710678)
							var d_r := minf(minf(half_x - rx, half_y - abs_y), (diag_lim - rx - abs_y) * 0.70710678)
							if d_l <= shore_base - _zigzag(x - 2, 72, 5) - zy \
									or d_r <= shore_base - _zigzag(x + 2, 72, 5) - zy:
								var px := src_data.decode_u32(src_row + x * 4)
								var c := Color.from_rgba8(px & 0xFF, (px >> 8) & 0xFF, (px >> 16) & 0xFF, (px >> 24) & 0xFF).darkened(0.25)
								band.encode_u32(out_off, RoomPainter.abgr(c))
					else:
						band.encode_u32(out_off, 0)
			if not faces_in_row.is_empty():
				row_faces[y] = faces_in_row
		return band
	)

	var lowest := PackedInt32Array()
	lowest.resize(w)
	lowest.fill(-1)
	for x in w:
		for y in range(h - 1, -1, -1):
			if out_data.decode_u32((y * w + x) * 4) != 0:
				lowest[x] = y
				break

	var out_image := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out_data)
	var side := Color(stone[2])
	var side_dark := side.darkened(0.2)
	for y in h:
		if row_faces[y] == null:
			continue
		for x: int in row_faces[y]:
			for drop in range(1, RoomPainter.LIFT + 3):
				var sy: int = y + drop
				if drop <= RoomPainter.LIFT:
					out_image.set_pixel(x, sy, side if drop < RoomPainter.LIFT else side_dark)
				else:
					out_image.set_pixel(x, sy, out_image.get_pixel(x, sy).darkened(0.3))
	RoomPainter.hang_cliff(out_image, lowest, look)
	return out_image


## How far the floor reaches each side of the middle, in the row of art pixels
## this far below it. Zero for rows off the floor.
static func _half_width(down: float) -> int:
	var half := ArenaFloor.SIZE / (2.0 * PIXEL)
	var across := minf(half.x, half.x + half.y - ArenaFloor.CORNER / PIXEL - absf(down))
	return int(across) if absf(down) < half.y else 0


## ArenaFloor.depth() in art pixels.
static func _depth(at: Vector2) -> float:
	return ArenaFloor.depth(at * PIXEL) / PIXEL


static func _on_floor(at: Vector2) -> bool:
	return _depth(at) > 0.0


static func _on_wall(at: Vector2) -> bool:
	var d := _depth(at)
	return d <= 0.0 and d > -WALL


## The island reaches SHORE past the wall, with a jagged edge.
static func _on_island(at: Vector2, x: int, y: int) -> bool:
	return _depth(at) > -(WALL + SHORE) - _zigzag(x, 72, 5) - _zigzag(y, 56, 5) + 5


## A jagged edge: 0 up to `height` and back, every `period` pixels.
static func _zigzag(along: int, period: int, height: int) -> int:
	var half := period / 2
	return absi(posmod(along, period) - half) * height / half


## Puts a prop picture, shadow and all, on a spot of the ground.
static func _stand(image: Image, prop: Image, ground: Vector2i) -> void:
	var corner := ground - Vector2i(prop.get_width() / 2, prop.get_height() - 3)
	image.blend_rect(prop, Rect2i(Vector2i.ZERO, prop.get_size()), corner)

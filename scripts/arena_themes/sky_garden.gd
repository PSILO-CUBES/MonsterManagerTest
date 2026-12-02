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
	if not _pictures.has(look):
		var image: Image = await Transition.work(_paint.bind(_art(theme), theme))
		_pictures[look] = ImageTexture.create_from_image(image)


func _draw() -> void:
	# Run on its own, the arena has not been prepared.
	var look: String = ThemeData.THEMES[theme_id]["look"]
	if not _pictures.has(look):
		_pictures[look] = ImageTexture.create_from_image(_paint(_art(theme_id), theme_id))
	var picture: ImageTexture = _pictures[look]
	var corner := ArenaFloor.bounds().position - Vector2(EDGE, EDGE + HEADROOM) * PIXEL
	draw_texture_rect(picture, Rect2(corner, picture.get_size() * PIXEL), false)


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
	_paint_outside(image, middle, floor_size, look)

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
static func _paint_outside(image: Image, middle: Vector2i, floor_size: Vector2i, look: Dictionary) -> void:
	var stone: Array = RanchArt.RIMS[look["rim"]]
	var edge_light: Color = look["island"][0].lerp(look["ground"][0][0], 0.35)
	var lowest := PackedInt32Array()
	lowest.resize(image.get_width())
	lowest.fill(-1)
	# Wall pixels with grass below them: the wall's side shows there.
	var faces: Array[Vector2i] = []
	var straight := floor_size.y / 2 - int(ArenaFloor.CORNER) / PIXEL
	for y in image.get_height():
		# The floor's own pixels in this row are left as they are.
		var half := _half_width(y + 0.5 - middle.y)
		for x: int in range(0, middle.x - half) + range(middle.x + half, image.get_width()):
			var at := Vector2(x + 0.5 - middle.x, y + 0.5 - middle.y)
			if _on_floor(at):
				continue
			if _on_wall(at):
				var color := Color(stone[0])
				var along := y if absf(at.y) < straight else x
				if not _on_wall(at - Vector2(0.0, 2.0)) and not _on_floor(at - Vector2(0.0, 2.0)):
					color = Color(stone[1])
				elif _depth(at) > -1.0 or posmod(along, 22) == 0:
					color = Color(stone[2])
				image.set_pixel(x, y, color)
				var below := at + Vector2(0.0, 1.0)
				if not _on_wall(below) and not _on_floor(below):
					faces.append(Vector2i(x, y))
			elif _on_island(at, x, y):
				lowest[x] = y
				if not _on_island(at - Vector2(0.0, 2.0), x, y - 2):
					image.set_pixel(x, y, edge_light)
				elif not _on_island(at - Vector2(2.0, 0.0), x - 2, y) \
						or not _on_island(at + Vector2(2.0, 0.0), x + 2, y):
					image.set_pixel(x, y, image.get_pixel(x, y).darkened(0.25))
			else:
				image.set_pixel(x, y, Color.TRANSPARENT)
	var side := Color(stone[2])
	for face in faces:
		for drop in range(1, RoomPainter.LIFT + 3):
			var spot := face + Vector2i(0, drop)
			if drop <= RoomPainter.LIFT:
				image.set_pixel(spot.x, spot.y, side if drop < RoomPainter.LIFT else side.darkened(0.2))
			else:
				image.set_pixel(spot.x, spot.y, image.get_pixel(spot.x, spot.y).darkened(0.3))
	RoomPainter.hang_cliff(image, lowest, look)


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

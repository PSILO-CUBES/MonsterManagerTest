class_name RanchArt
extends RefCounted
## The look of the ranch, a pixel art garden floating in the sky: colours,
## where furniture goes and the shared drawing helpers.
##
## Pictures are PNGs under res://art and can be painted over. The ground is
## painted by room_painter.gd.

## World pixels per art pixel.
const PX := 3
## Text sizes (multiples of the pixel font's height).
const SMALL := 18
const BIG := 27

const INK := Color("222034")
const CREAM := Color("eec39a")
const PAPER := Color("fbe4c4")
const GOLD := Color("fbf236")
const WOOD := Color("8f563b")
const WOOD_DARK := Color("663931")
const ACCENT := Color("ac3232")

## Floor materials: pattern, then base, patch, detail and light colours.
const FLOORS := {
	"platform": ["plaza", "a9b4bd", "98a4af", "6f7882", "c9d4dc"],
	"post": ["sand", "d9a066", "cf955c", "a8704a", "eec39a"],
	"track": ["track", "bf6446", "b35a40", "eec39a", "d27a55"],
	"pool": ["water", "3b6f9e", "326089", "5fcde4", "cbdbfc"],
	"log": ["planks", "9a6040", "8f563b", "5d352c", "b57a50"],
	"garden": ["grass", "99bf4a", "8fb443", "6f9636", "b9d965"],
	"spar": ["tiles", "6e647c", "665c74", "4a4258", "7a7088"],
	"nest": ["straw", "bf9040", "b28437", "8a6f30", "e8c366"],
	"shrine": ["stone", "6fa8a0", "659d96", "47776f", "9fd0c4"],
	"clinic": ["tiles", "dbe6f2", "c4d3e6", "9badb7", "f4f8ff"],
}
## The raised border around a floor: top, highlight and side colours.
const RIMS := {
	"platform": ["c9d4dc", "eef4fa", "6f7882"],
	"post": ["8f563b", "d9a066", "663931"],
	"track": ["eec39a", "fff1d6", "a8704a"],
	"pool": ["9badb7", "cbdbfc", "595652"],
	"log": ["8a6f30", "d9a066", "524b24"],
	"garden": ["8b6cae", "d77bba", "45283c"],
	"spar": ["4a2e1c", "6a4228", "2a1a10"],
	"nest": ["8f563b", "d9a066", "45283c"],
	"shrine": ["5b6ee1", "8fa6f5", "3f3f74"],
	"clinic": ["f4f8ff", "ffffff", "9badb7"],
}
## The wall standing along the back edges of a room, by theme: pictures <name>_l
## and <name>_r, each as long as one edge of a tile.
const WALLS := {"post": "fence", "spar": "shelves", "pool": "pool_wall", "track": "rail", "clinic": "tile_wall",
		"shrine": "bamboo", "garden": "hedge", "log": "log_wall", "nest": "twig_wall"}
## Where those pictures go, from the middle of the tile.
const WALL_LEFT := Vector2(-120, -87)
const WALL_RIGHT := Vector2(120, -87)
## Furniture on each tile of a station: [picture, x, y] in world pixels from the
## tile's middle. It stays near the edges so the monsters can be seen. A station
## with several tiles goes through the list tile by tile. An optional fourth item,
## an edge or a list of edges in HexGrid.NEIGHBORS order, keeps a piece to tiles
## where the room is open across them (0 right, 2 lower left, 3 left, ...).
const PROPS := {
	"post": [[
		["scuffs", 0, 84], ["glove_rack", -168, -15, 3], ["post", 198, 0, 0], ["dummy", 0, 45],
	]],
	"track": [
		[["start_line", -144, 111, 3], ["cone", -186, -75, 3], ["cone", -180, 120, 3]],
		[["hurdle", -90, -60], ["hurdle", 75, 75]],
		[["finish_line", 159, 111, 0], ["flag", 180, 132, 0]],
	],
	"pool": [[
		["pool_shallows", -153, 171, [2, 3]], ["reeds", -186, 90, [2, 3]], ["reeds", -165, 114, [2, 3]],
		["reeds", -207, 120, [2, 3]], ["lilypad", -126, 96, [2, 3]], ["lilypad", -120, 156, [2, 3]],
		["pool_ladder", 198, 6, 0], ["float", 30, -108],
	], [["lilypad", 66, 30]], [["pool_ladder", 198, 6, 0], ["lilypad", -60, 60]]],
	"log": [
		[["sawdust", -120, -6], ["chopping_block", -120, -45]],
		[["logs", 165, 0, 0]],
		[["sawdust", 120, 60], ["stump", -150, 60, 3]],
	],
	"garden": [
		[["garden_path", 0, 102], ["lantern", -90, -60], ["flowers", -120, 120]],
		[["tree", 165, 15, 0], ["bush", -150, -60], ["flowers", 90, 135]],
		[["bench", -120, 90], ["flowers", 120, -90]],
	],
	"spar": [
		[["pages", 0, 105], ["lectern", 0, -36], ["candles", -168, -12, 3]],
		[["book_stack", 165, 15, 0], ["pages", -30, 75]],
		[["candles", 168, -12, 0], ["book_stack", -150, 90, 3]],
	],
	"shrine": [
		[["stepping_stones", 0, 147], ["torii", 0, -36], ["stone_lantern", -168, -12, 3], ["rocks", 174, 90, 0]],
		[["stone_lantern", 168, -12, 0], ["rocks", -60, 150]],
	],
	"nest": [
		[["feathers", 0, 117], ["nest", 0, 75], ["pillow", 111, -60]],
		[["pillow", -111, -60], ["feathers", 30, 60]],
		[["feathers", -30, 30]],
	],
	"clinic": [
		[["bed", -156, 0, 3], ["rug", -156, 6, 3], ["cabinet", 180, -12, 0], ["plant", 156, 126, [0, 1]]],
		[["bed", 156, 0, 0], ["plant", -60, 120]],
		[["cabinet", -180, -12, 3], ["plant", 150, 60]],
	],
	"platform": [
		[["lantern", -45, -84]], [["lantern", 66, -84]],
		[["lantern", -66, 93]], [["lantern", 45, 93]],
	],
}

## How far below its position a monster's feet are. Everything standing on the
## ranch is depth sorted by a point this far above where it touches the ground.
const FEET := 27.0
## Props that lie flat on the ground or the water: nothing can be behind them.
const FLAT_PROPS: Array[String] = ["flowers", "lilypad", "float", "scuffs", "pool_shallows", "start_line",
		"finish_line", "rug", "stepping_stones", "garden_path", "ring_paint", "sawdust", "feathers",
		"pages"]
## Props whose shadow is not as wide as their picture, in art pixels.
const SHADOW_WIDTHS := {"flag": 11, "lantern": 11}
## Props a monster can sit on top of, and how far behind their lowest point the
## monster has to be to count as behind them.
const SITS_ON := {"nest": 48.0, "bed": 48.0, "pillow": 48.0}
## The see-through shadow painted at the foot of the prop pictures.
const PAINTED_SHADOW := Color8(0x21, 0x1e, 0x33, 0x51)

static var _textures := {}
static var _icons := {}
static var _standing := {}
static var _outlines := {}


## Whether a prop lies on the ground: a flat prop, or a wall, which stands
## behind everything in its room anyway.
static func lies_flat(picture: String) -> bool:
	if picture in FLAT_PROPS:
		return true
	for wall: String in WALLS.values():
		if picture == wall + "_l" or picture == wall + "_r":
			return true
	return false


static func font() -> Font:
	return PixelFont.get_font()


## A picture under res://art, such as "props/cone".
static func texture(picture: String) -> Texture2D:
	if not _textures.has(picture):
		_textures[picture] = load("res://art/%s.png" % picture)
	return _textures[picture]


## A picture enlarged a whole number of times, for buttons.
static func icon(picture: String, times: int) -> Texture2D:
	var key := "%s %d" % [picture, times]
	if not _icons.has(key):
		var image := texture(picture).get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(image.get_width() * times, image.get_height() * times, Image.INTERPOLATE_NEAREST)
		_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]


## The size for small print out on the ranch. Zoomed out, only the big size
## still gives every letter pixel a whole number of screen pixels.
static func note_size(canvas: CanvasItem) -> int:
	return SMALL if canvas.get_viewport().get_canvas_transform().x.x > 0.9 else BIG


## The nearest point on the art pixel grid.
static func snap(point: Vector2) -> Vector2:
	return (point / PX).round() * PX


## Draws a picture standing on a point of the ground.
static func stamp(canvas: CanvasItem, picture: String, ground: Vector2, scale := PX, tint := Color.WHITE) -> void:
	var image := texture(picture)
	var size := image.get_size() * scale
	canvas.draw_texture_rect(image, Rect2(corner_of(image, ground, scale), size), false, tint)


## Draws a one-pixel rim around the solid part of a picture that stamp() put on
## the same point.
static func outline(canvas: CanvasItem, picture: String, ground: Vector2) -> void:
	if not _outlines.has(picture):
		_outlines[picture] = rim_of(texture(picture).get_image())
	var corner := corner_of(texture(picture), ground) - Vector2.ONE * PX
	var edge: Texture2D = _outlines[picture]
	canvas.draw_texture_rect(edge, Rect2(corner, edge.get_size() * PX), false)


## The white rim of a picture: one pixel wider all round than the picture, and
## empty apart from the pixels just outside its solid ones.
static func rim_of(source: Image) -> ImageTexture:
	var solid := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < source.get_width() and y < source.get_height() \
				and source.get_pixel(x, y).a > 0.9
	var rim := Image.create_empty(source.get_width() + 2, source.get_height() + 2,
			false, Image.FORMAT_RGBA8)
	for y in rim.get_height():
		for x in rim.get_width():
			if not solid.call(x - 1, y - 1) and (solid.call(x - 2, y - 1) \
					or solid.call(x, y - 1) or solid.call(x - 1, y - 2) or solid.call(x - 1, y)):
				rim.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(rim)


## Where the top left of a picture goes for it to stand on a point.
static func corner_of(image: Texture2D, ground: Vector2, scale := PX) -> Vector2:
	# The art leaves a little room under its feet for the shadow.
	return snap(ground - Vector2(floorf(image.get_width() * 0.5), image.get_height() - 3) * scale)


## Something that stands up off the ground, ready for standing_sprite() and
## shadow(): its picture without the painted shadow, where it touches the ground,
## and how wide a shadow it throws and where.
static func standing(picture: String, ground: Vector2) -> Dictionary:
	if not _standing.has(picture):
		var image := texture("props/" + picture).get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).is_equal_approx(PAINTED_SHADOW):
					image.set_pixel(x, y, Color.TRANSPARENT)
		_standing[picture] = measured(ImageTexture.create_from_image(image),
				SHADOW_WIDTHS.get(picture, 0))
	var result: Dictionary = _standing[picture].duplicate()
	result["picture"] = picture
	result["ground"] = ground
	result["behind"] = SITS_ON.get(picture, 0.0)
	return result


## The shadow measurements of any picture: as wide as what is painted (or
## `width`), under the middle of its lowest pixels.
static func measured(picture: Texture2D, width := 0) -> Dictionary:
	var image := picture.get_image()
	var used := image.get_used_rect()
	var low := image.get_region(Rect2i(used.position.x, used.end.y - 2, used.size.x, 2)).get_used_rect()
	var foot := used.position.x + low.position.x + low.size.x / 2.0
	return {
		"texture": picture,
		"shadow": width if width > 0 else used.size.x + 4,
		"foot": roundi(foot - floorf(image.get_width() * 0.5)),
		"behind": 0.0,
	}


## A sprite for a standing thing, positioned so that it depth sorts correctly.
static func standing_sprite(thing: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = thing["texture"]
	sprite.centered = false
	sprite.scale = Vector2.ONE * PX
	var ground: Vector2 = thing["ground"]
	sprite.position = snap(ground - Vector2(0.0, FEET + thing["behind"]))
	sprite.offset = (corner_of(thing["texture"], ground) - sprite.position) / PX
	return sprite


## A sprite for a prop that lies flat or grows low on the ground, moving in the
## wind if it can.
static func flat_sprite(picture: String, ground: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture("props/" + picture)
	sprite.centered = false
	sprite.scale = Vector2.ONE * PX
	sprite.position = snap(ground)
	sprite.offset = (corner_of(sprite.texture, ground) - sprite.position) / PX
	Wind.stir(sprite, picture)
	return sprite


## The shadow a standing thing throws, a little to the left as the light comes
## from the upper right.
static func shadow(canvas: CanvasItem, thing: Dictionary) -> void:
	if thing.has("strip"):
		canvas.draw_rect(thing["strip"], Color(0.08, 0.08, 0.16, 0.22))
		return
	var picture := RoomPainter.shadow(thing["shadow"])
	var size := picture.get_size() * PX
	var middle: Vector2 = thing["ground"] + Vector2(
			thing["foot"] - roundi(thing["shadow"] * 0.12), -1.0) * PX
	canvas.draw_texture_rect(picture, Rect2(snap(middle - size / 2.0), size), false)


## Draws something the room painter made, with its first tile at `at`.
static func paint(canvas: CanvasItem, picture: RoomPainter.Picture, at: Vector2, scale := PX, tint := Color.WHITE) -> void:
	var corner := at + Vector2(picture.corner) * scale
	canvas.draw_texture_rect(picture.texture,
			Rect2(corner, picture.texture.get_size() * scale), false, tint)


## Text centred on a point; `center.y` is the line the letters stand on.
static func text(canvas: CanvasItem, what: String, center: Vector2, size: int, color: Color, shadow := Color.TRANSPARENT) -> void:
	var step := float(size) / PixelFont.HEIGHT
	var at := Vector2(roundf((center.x - text_width(what, size) / 2.0) / step),
			roundf(center.y / step)) * step
	if shadow.a > 0.0:
		canvas.draw_string(font(), at + Vector2(step, step), what,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, shadow)
	canvas.draw_string(font(), at, what, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


static func text_width(what: String, size: int) -> float:
	# The last letter's trailing gap does not count.
	return font().get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x \
			- float(size) / PixelFont.HEIGHT


## A pixel panel: clipped corners, a one-pixel edge and a thicker underside.
static func panel(canvas: CanvasItem, rect: Rect2, fill: Color, edge: Color, alpha := 1.0) -> void:
	var area := Rect2(snap(rect.position), snap(rect.size))
	var p := float(PX)
	_clipped(canvas, Rect2(area.position + Vector2(0.0, p), area.size), Color(edge.darkened(0.25), alpha))
	_clipped(canvas, area, Color(edge, alpha))
	_clipped(canvas, area.grow(-p), Color(fill, alpha))


## A filled rectangle without its four corner pixels.
static func _clipped(canvas: CanvasItem, area: Rect2, color: Color) -> void:
	var p := float(PX)
	canvas.draw_rect(Rect2(area.position + Vector2(p, 0.0), area.size - Vector2(p * 2.0, 0.0)), color)
	# The two sides, kept apart from the middle so fading looks even.
	for x in [area.position.x, area.end.x - p]:
		canvas.draw_rect(Rect2(x, area.position.y + p, p, area.size.y - p * 2.0), color)


## The floor of a room, an entry like those of FLOORS. The platform's is named
## "platform_<theme>" and paved in the colour of that skin.
static func floor_of(style: String) -> Array:
	if not style.begins_with("platform_"):
		return FLOORS[style]
	var paving: String = ThemeData.THEMES[style.trim_prefix("platform_")].get("paving", "")
	if paving == "":
		return FLOORS["platform"]
	var base := Color(paving)
	return ["plaza", paving, base.darkened(0.07).to_html(false), base.darkened(0.32).to_html(false),
			base.lightened(0.22).to_html(false)]


## The border of a room, like floor_of().
static func border_of(style: String) -> Array:
	if not style.begins_with("platform_"):
		return RIMS[style]
	if ThemeData.THEMES[style.trim_prefix("platform_")].get("paving", "") == "":
		return RIMS["platform"]
	var base := Color(floor_of(style)[1])
	return [base.lightened(0.22).to_html(false), base.lightened(0.45).to_html(false),
			base.darkened(0.38).to_html(false)]

class_name SkinCard
extends Button
## A skin of the hub island in the gem shop: a bit of the island in its colours, and
## what it costs, or whether it is yours.

const SIZE := Vector2(182.0, 188.0)

var skin := ""


func _init(theme_id: String) -> void:
	skin = theme_id
	name = theme_id
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	theme_type_variation = "StationCard"
	if Game.skins.has(skin):
		disabled = Game.island_theme == skin
	else:
		disabled = Game.gems < ThemeData.SKIN_PRICES[skin]


func _draw() -> void:
	var middle := size.x / 2.0
	RanchArt.text(self, ThemeData.SKINS[skin], Vector2(middle, 28.0), RanchArt.SMALL, RanchArt.INK)
	var picture := RoomPainter.island([Vector2i.ZERO], skin).texture
	# At half size, so three rows of cards fit the shop. Its picture has empty rows
	# along the top, and the rock under it is cut short to leave room for the price.
	var corner := (Vector2(middle - picture.get_width() / 4.0, 94.0 - picture.get_height() / 4.0)).round()
	var rows := minf(picture.get_height(), (SIZE.y - 36.0 - corner.y) * 2.0)
	draw_texture_rect_region(picture, Rect2(corner, Vector2(picture.get_width(), rows) / 2.0),
			Rect2(0.0, 0.0, picture.get_width(), rows))
	var line := Vector2(middle, SIZE.y - 16.0)
	if not Game.skins.has(skin):
		paint_gems(self, str(ThemeData.SKIN_PRICES[skin]), line, RanchArt.INK)
	elif Game.island_theme == skin:
		RanchArt.text(self, "In use", line, RanchArt.SMALL, RanchArt.INK)
	else:
		RanchArt.text(self, "Use", line, RanchArt.SMALL, RanchArt.ACCENT)


## A gem with some words after it, the two together in the middle.
static func paint_gems(canvas: CanvasItem, words: String, middle: Vector2, color: Color,
		shadow := Color.TRANSPARENT) -> void:
	var gem := RanchArt.icon("items/gem", 2)
	var width := RanchArt.text_width(words, RanchArt.SMALL)
	var left := middle.x - (gem.get_width() + 8.0 + width) / 2.0
	canvas.draw_texture(gem, Vector2(left, middle.y - 7.0 - gem.get_height() / 2.0).round())
	RanchArt.text(canvas, words, Vector2(left + gem.get_width() + 8.0 + width / 2.0, middle.y),
			RanchArt.SMALL, color, shadow)

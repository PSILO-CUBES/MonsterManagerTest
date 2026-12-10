class_name RanchTheme
extends RefCounted
## The menus' look: pixel art wooden buttons and paper cards.

## Screen pixels per menu art pixel.
const PIXEL := 3

static var _boxes := {}


static func create() -> Theme:
	var theme := Theme.new()
	theme.default_font = RanchArt.font()
	theme.default_font_size = RanchArt.SMALL

	var edge := Color("45283c")
	theme.set_stylebox("normal", "Button", box(Color("8f563b"), edge, Color("b57a50"), 2))
	theme.set_stylebox("hover", "Button", box(Color("a8704a"), edge, Color("d9a066"), 2))
	theme.set_stylebox("pressed", "Button", box(Color("df7126"), edge, Color("fbf236"), 1))
	theme.set_stylebox("hover_pressed", "Button", box(Color("e8853a"), edge, Color("fbf236"), 1))
	theme.set_stylebox("disabled", "Button", box(Color("847e87"), edge, Color("9badb7"), 2))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", Color("fff1d6"))
	theme.set_color("font_disabled_color", "Button", Color("dbd5d0"))
	theme.set_constant("h_separation", "Button", 9)

	theme.set_type_variation("StationCard", "Button")
	var paper := RanchArt.PAPER
	var rim := RanchArt.WOOD_DARK
	theme.set_stylebox("normal", "StationCard", box(paper, rim, Color("fff1d6"), 2, 3))
	theme.set_stylebox("hover", "StationCard", box(Color("fff4e0"), rim, Color("ffffff"), 2, 3))
	theme.set_stylebox("pressed", "StationCard", box(RanchArt.GOLD, rim, Color("ffffff"), 1, 3))
	theme.set_stylebox("hover_pressed", "StationCard", box(RanchArt.GOLD, rim, Color("ffffff"), 1, 3))

	theme.set_stylebox("panel", "PanelContainer", box(paper, rim, Color("fff1d6"), 2))
	theme.set_color("font_color", "Label", RanchArt.INK)
	theme.set_constant("line_spacing", "Label", 6)

	# A wooden scrollbar, so you can see a row goes on past the edge.
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("45283c")
	groove.set_content_margin_all(0.0)
	groove.content_margin_top = 6.0
	groove.content_margin_bottom = 6.0
	theme.set_stylebox("scroll", "HScrollBar", groove)
	theme.set_stylebox("scroll_focus", "HScrollBar", groove)
	for state: Array in [["grabber", "b57a50"], ["grabber_highlight", "d9a066"], ["grabber_pressed", "df7126"]]:
		var grip := StyleBoxFlat.new()
		grip.bg_color = Color(state[1])
		theme.set_stylebox(state[0], "HScrollBar", grip)
	return theme


## A box with clipped corners, a highlight along the top and a thick underside
## `depth` art pixels tall. `side` is the room left and right of what is inside.
static func box(fill: Color, edge: Color, light: Color, depth: int, side := 18) -> StyleBoxTexture:
	var key := [fill, edge, light, depth, side]
	if not _boxes.has(key):
		var size := Vector2i(9, 9 + depth)
		var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		_clipped(image, Rect2i(0, 0, size.x, size.y), edge.darkened(0.2))
		_clipped(image, Rect2i(0, 0, size.x, size.y - depth), edge)
		_clipped(image, Rect2i(1, 1, size.x - 2, size.y - depth - 2), fill)
		image.fill_rect(Rect2i(2, 1, size.x - 4, 1), light)
		image.resize(size.x * PIXEL, size.y * PIXEL, Image.INTERPOLATE_NEAREST)
		var style := StyleBoxTexture.new()
		style.texture = ImageTexture.create_from_image(image)
		style.texture_margin_left = 4 * PIXEL
		style.texture_margin_right = 4 * PIXEL
		style.texture_margin_top = 4 * PIXEL
		style.texture_margin_bottom = (4 + depth) * PIXEL
		style.set_content_margin_all(9.0)
		style.content_margin_left = side
		style.content_margin_right = side
		_boxes[key] = style
	return _boxes[key]


static func _clipped(image: Image, area: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(area.position + Vector2i(1, 0), area.size - Vector2i(2, 0)), color)
	image.fill_rect(Rect2i(area.position + Vector2i(0, 1), area.size - Vector2i(0, 2)), color)

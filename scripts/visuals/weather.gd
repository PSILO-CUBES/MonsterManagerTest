class_name Weather
extends Node2D
## What the wind carries through the air of a place: add Weather.new() with
## a key of ThemeData.THEMES over the ground and the monsters. It also keeps
## the wind blowing, so a place needs one of these (one only) for plants to move.

## The pieces are spread over an area this big that repeats in every direction. It
## covers the whole screen when zoomed all the way out, with some to spare.
const SPAN := Vector2(4080.0, 2400.0)
## How much of the world the screen shows at the normal zoom.
const SCREEN := Vector2(1920.0, 1080.0)
const MARGIN := 60.0

## An entry of ThemeData.THEMES, and what it has in the air.
var theme: Dictionary
var look: Dictionary

var _pieces: Array[Dictionary] = []
## Its own dice, so the weather never changes how anything else turns out.
var _random := RandomNumberGenerator.new()


func _init(theme_id := "sky_garden") -> void:
	theme = ThemeData.THEMES[theme_id]
	look = Wind.WEATHER[theme["weather"]]
	# Over the monsters, under their signs and hearts.
	z_index = 4


func _ready() -> void:
	var count := roundi(theme["amount"] * (SPAN.x * SPAN.y) / (SCREEN.x * SCREEN.y))
	for i in count:
		_pieces.append({
			"at": Vector2(_random.randf(), _random.randf()) * SPAN,
			"drift": _random.randf_range(look["drift"][0], look["drift"][1]),
			"fall": _random.randf_range(look["fall"][0], look["fall"][1]),
			"color": look["colors"][_random.randi() % look["colors"].size()],
			# Where it starts in its flutter and turning.
			"own": _random.randf() * TAU,
		})


func _process(delta: float) -> void:
	Wind.blow(delta, theme["wind"])
	var gust: float = look["gust"]
	var corner := _view().position
	for piece in _pieces:
		var speed: float = piece["drift"] + gust * Wind.gust_at(_seen_at(piece, corner))
		piece["at"] += (Wind.DIRECTION * speed + Vector2(0.0, piece["fall"])) * delta
	queue_redraw()


func _draw() -> void:
	var shapes: Array = look["shapes"]
	var view := _view()
	for piece in _pieces:
		var at := _seen_at(piece, view.position)
		if not view.has_point(at):
			continue
		var own: float = piece["own"]
		at.y += sin(Wind.now * 1.8 + own) * look["flutter"]
		var shape: Array = shapes[int(Wind.now * look["turn"] + own * look["turn"]) % shapes.size()]
		# Whole art pixels, like everything else.
		var corner := RanchArt.snap(at)
		for i in shape.size():
			var part: Rect2 = shape[i]
			var color: Color = piece["color"]
			draw_rect(Rect2(corner + part.position * RanchArt.PX, part.size * RanchArt.PX),
					color.darkened(0.16) if i > 0 else color)


## The part of the world on screen, and a little around it. A place with smaller
## art pixels scales this node down, so this is in the node's own pixels.
func _view() -> Rect2:
	return (get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(MARGIN)


## The place a piece has in the repeat of the area that the screen is in.
func _seen_at(piece: Dictionary, corner: Vector2) -> Vector2:
	return corner + (piece["at"] - corner).posmodv(SPAN)

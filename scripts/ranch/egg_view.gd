extends Node2D
## An egg spotted in its monster's colour.

## Where it stands, below the monster's position.
const GROUND := Vector2(0.0, 27.0)

var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
## Outlined, to show that a click would act on it.
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			# It feels your hand coming.
			if value:
				_stir = maxf(_stir, 0.6)
			_rim.queue_redraw()

## How close it is to hatching, 0 to 1. The closer, the more it wobbles.
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()

## Pixels of the egg's picture that crack, and how far along it must be to show
## them. A second crack opens on the other side after the first.
const CRACKS := [
	[0.5, [Vector2i(10, 3), Vector2i(11, 4), Vector2i(10, 5), Vector2i(10, 6), Vector2i(9, 7), Vector2i(8, 8)]],
	[0.75, [Vector2i(8, 9), Vector2i(7, 10), Vector2i(8, 11), Vector2i(8, 12),
			Vector2i(13, 4), Vector2i(14, 5), Vector2i(14, 6), Vector2i(15, 7), Vector2i(15, 8), Vector2i(16, 9)]],
]
## Seconds from one breath to the next, calm and about to hatch.
const BREATH := Vector2(2.4, 0.9)
const CRACK_COLOR := Color("5a4a5a")

## The highlight, drawn over everything so it shows even behind something.
var _rim := Node2D.new()
var _time := randf() * 10.0
var _breath := randf()
## Something moving inside: a wriggle that dies away, how many seconds until the
## next, and whether it comes with a hop.
var _stir := 0.0
var _stir_in := randf_range(0.5, 2.5)
var _jump := false
## A shake that dies away after a click.
var _shake := 0.0


func _ready() -> void:
	_rim.z_index = 1
	_rim.draw.connect(_draw_rim)
	add_child(_rim)


func shake() -> void:
	_shake = 1.0


## It breathes and wriggles now and then from the start, more often as it gets closer.
## It also rocks on its base: gently at first, then faster and harder, with a hop or
## two once it is nearly out.
func _process(delta: float) -> void:
	_time += delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	_stir = maxf(0.0, _stir - delta * 1.4)
	_stir_in -= delta
	if _stir_in <= 0.0:
		_stir = 1.0
		_jump = randf() < 0.35
		_stir_in = lerpf(randf_range(2.0, 4.5), 1.2, progress)
	var rock := sin(_time * (2.0 + progress * 9.0)) * progress * progress * 0.18
	# It rests between rocks at first and hardly stops near the end.
	rock *= clampf(0.5 + progress + sin(_time * 1.7) * 0.5, 0.0, 1.0)
	rock += sin(_time * 38.0) * _shake * 0.12
	rock += sin(_stir * 16.0) * _stir * 0.16
	rock = snappedf(rock, 0.02)
	var hop := 0.0
	if progress >= 0.5:
		hop = pow(maxf(sin(_time * (1.5 + progress * 3.0)), 0.0), 6.0) * progress * 9.0
	if _jump:
		hop = maxf(hop, sin(clampf((1.0 - _stir) * 2.5, 0.0, 1.0) * PI) * 12.0)
	# A breath makes it one art pixel taller; landing and wriggling leave it alone.
	_breath = fmod(_breath + delta / lerpf(BREATH.x, BREATH.y, progress), 1.0)
	var rows := float(RanchArt.texture("items/egg").get_height())
	scale.y = (rows + 1.0) / rows if _breath < 0.45 else 1.0
	# Turns about its base, not its middle.
	position = RanchArt.snap(GROUND - (GROUND * scale).rotated(rock) + Vector2(0.0, -hop))
	rotation = rock


func _draw() -> void:
	RanchArt.stamp(self, "items/egg", GROUND)
	RanchArt.stamp(self, "items/egg_spots", GROUND, RanchArt.PX, tint)
	var corner := RanchArt.corner_of(RanchArt.texture("items/egg"), GROUND)
	for crack: Array in CRACKS:
		if progress >= crack[0]:
			for spot: Vector2i in crack[1]:
				draw_rect(Rect2(corner + Vector2(spot) * RanchArt.PX, Vector2.ONE * RanchArt.PX), CRACK_COLOR)


func _draw_rim() -> void:
	if highlighted:
		RanchArt.outline(_rim, "items/egg", GROUND)

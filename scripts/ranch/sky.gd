extends Node2D
## A banded pixel sky with clouds drifting the way the wind blows, below the
## floating ranch.

const BANDS := ["4a9ee0", "5aade6", "6cbbea", "80c9ee", "97d6f1", "b0e1f5", "c8ecf8"]
const NIGHT_BANDS := ["232f58", "293763", "30406e", "384a79", "415584", "4c6190", "586e9c"]
## Each cloud: picture number, x, y (screen pixels) and how near it is (0..1).
const CLOUDS := [
	[2, 90, 90, 0.2], [1, 560, 48, 0.2], [2, 1010, 150, 0.25], [1, 330, 252, 0.35],
	[0, 830, 330, 0.45], [2, 1380, 282, 0.3], [0, 90, 486, 0.7], [1, 640, 570, 0.65],
	[0, 1160, 600, 0.9], [1, 1500, 81, 0.2],
]
## Clouds wrap around after this many screen pixels.
const SPAN := 1700.0
const PIXEL := 3.0
const STARS := 70

## How far the view has scrolled, in screen pixels, for parallax.
var scroll := 0.0

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size
	var band := ceilf(screen.y / BANDS.size() / PIXEL) * PIXEL
	var shade := Daylight.shade()
	var dark := Daylight.darkness()
	for i in BANDS.size():
		draw_rect(Rect2(0.0, i * band, screen.x, band),
				(Color(BANDS[i]) * shade).lerp(Color(NIGHT_BANDS[i]), dark))
	if dark > 0.0:
		_draw_stars(screen, dark)
	for cloud: Array in CLOUDS:
		var near: float = cloud[3]
		var x := fposmod(cloud[1] - scroll * near * 0.25 + signf(Wind.DIRECTION.x) * _time * (3.0 + near * 9.0), SPAN) - 300.0
		var texture := RanchArt.texture("sky/cloud%d" % cloud[0])
		var size := PIXEL * (2.0 if near > 0.6 else 1.0)
		var at := (Vector2(x, cloud[2]) / PIXEL).round() * PIXEL
		draw_texture_rect(texture, Rect2(at, texture.get_size() * size), false,
				Color(shade.lerp(shade * shade, dark * 0.5), 0.5 + near * 0.45))


## Always the same ones, fewer and fainter lower down.
func _draw_stars(screen: Vector2, dark: float) -> void:
	var spots := RandomNumberGenerator.new()
	spots.seed = 3
	for i in STARS:
		var at := Vector2(spots.randf(), pow(spots.randf(), 1.5) * 0.8)
		var bright := spots.randf_range(0.25, 0.75) * (1.0 - at.y) * dark
		draw_rect(Rect2((at * screen / PIXEL).floor() * PIXEL, Vector2.ONE * PIXEL),
				Color(1.0, 0.98, 0.9, bright))

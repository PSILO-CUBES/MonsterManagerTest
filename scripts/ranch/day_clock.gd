extends Control
## The day you are on and the time of day, in the top corner of the ranch.

## Clicking it opens the calendar.
signal pressed

## The hour a new day starts: dawn, as in Daylight.
const FIRST_HOUR := 6
## The clock moves on this many minutes at a time.
const STEP := 10

var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _process(_delta: float) -> void:
	var minutes := (FIRST_HOUR * 60 + int(Daylight.time() * 24 * 60) / STEP * STEP) % (24 * 60)
	var date := RanchData.date(Game.day())
	var now := "Year %d  %s %d   %d:%02d" % [date["year"], date["season"], date["day"], minutes / 60, minutes % 60]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	RanchArt.panel(self, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)), RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.text(self, _shown, Vector2(size.x / 2.0, 24.0), RanchArt.SMALL, RanchArt.INK)

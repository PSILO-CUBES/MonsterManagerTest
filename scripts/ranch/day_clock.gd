extends Control
## The day you are on and the time left in it, in the top corner of the ranch.

## Clicking it opens the calendar.
signal pressed

var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _process(_delta: float) -> void:
	var left := ceili(Game.day_time_left())
	var date := RanchData.date(Game.day())
	var now := "Year %d  %s %d   %d:%02d" % [date["year"], date["season"], date["day"], left / 60, left % 60]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	RanchArt.panel(self, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)), RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.text(self, _shown, Vector2(size.x / 2.0, 24.0), RanchArt.SMALL, RanchArt.INK)

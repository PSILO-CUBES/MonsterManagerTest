extends Control
## How much your monsters weigh together out of what the ranch has room for, under
## the day clock. Red when evolving took you over.

var _shown := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var now := "Room %d/%d" % [Game.room_used(), RanchData.ROOM]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	RanchArt.panel(self, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)), RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.text(self, _shown, Vector2(size.x / 2.0, 24.0), RanchArt.SMALL,
			RanchArt.ACCENT if Game.room_used() > RanchData.ROOM else RanchArt.INK)

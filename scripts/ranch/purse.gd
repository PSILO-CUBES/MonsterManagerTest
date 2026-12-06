class_name Purse
extends Control
## Your credits with a coin, and your gems under them, in the top right corner of the ranch.

const SIZE := Vector2(150.0, 72.0)

var _shown := ""


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var now := "%d/%d" % [Game.money, Game.gems]
	if now != _shown:
		_shown = now
		queue_redraw()


## A gold coin; greyed when you could not pay with it.
static func paint_coin(canvas: CanvasItem, at: Vector2, radius := 11.0, bright := true) -> void:
	var gold := Color("f0c030") if bright else Color("8a7a60")
	canvas.draw_circle(at, radius, Color("2b2018"))
	canvas.draw_circle(at, radius - 2.0, gold)
	canvas.draw_circle(at, radius * 0.45, gold.darkened(0.2))
	canvas.draw_circle(at + Vector2(-1.0, -1.0), radius * 0.35, gold.lightened(0.25))


func _draw() -> void:
	RanchArt.panel(self, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)), RanchArt.PAPER, RanchArt.WOOD)
	paint_coin(self, Vector2(26.0, 21.0))
	RanchArt.text(self, str(Game.money), Vector2(106.0, 27.0), RanchArt.SMALL, RanchArt.INK)
	var gem := RanchArt.icon("items/gem", 2)
	draw_texture(gem, Vector2(26.0 - gem.get_width() / 2.0, 52.0 - gem.get_height() / 2.0).round())
	RanchArt.text(self, str(Game.gems), Vector2(106.0, 57.0), RanchArt.SMALL, RanchArt.INK)

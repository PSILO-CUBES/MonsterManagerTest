class_name AchievementScreen
extends CanvasLayer
## Everything you can achieve, the gems each one pays, and which are done. Opened
## from Manage; the list is in achievement_data.gd.

const ROW := Vector2(700.0, 64.0)
const GAP := 14.0
const TOP := 150.0
const PAPER := Color("fff1d6")
const TODO_PAPER := Color("c9bda6")
const INK := Color("222034")

var close_button := Button.new()

var _screen := Control.new()
var _page := Control.new()


func _ready() -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_screen.add_child(_page)
	close_button.text = "Close (Esc)"
	close_button.position = Vector2(540.0, 640.0)
	close_button.size = Vector2(200.0, 48.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	_screen.add_child(close_button)


func open() -> void:
	visible = true
	_page.queue_redraw()


func close() -> void:
	visible = false


func _draw_page() -> void:
	RanchArt.text(_page, "Achievements", Vector2(640.0, 70.0), RanchArt.BIG, PAPER, INK)
	SkinCard.paint_gems(_page, "Gems %d" % Game.gems, Vector2(640.0, 108.0), PAPER, INK)
	var row := Rect2(Vector2(640.0 - ROW.x / 2.0, TOP), ROW)
	for id: String in AchievementData.ACHIEVEMENTS:
		var what: Dictionary = AchievementData.ACHIEVEMENTS[id]
		var done := Game.achievements.has(id)
		RanchArt.panel(_page, row, PAPER if done else TODO_PAPER, RanchArt.WOOD_DARK)
		var line := row.get_center().y + 7.0
		var width := RanchArt.text_width(what["name"], RanchArt.SMALL)
		RanchArt.text(_page, what["name"], Vector2(row.position.x + 28.0 + width / 2.0, line),
				RanchArt.SMALL, RanchArt.INK)
		if done:
			RanchArt.text(_page, "Done", Vector2(row.end.x - 190.0, line), RanchArt.SMALL, RanchArt.ACCENT)
		SkinCard.paint_gems(_page, "+%d" % what["gems"], Vector2(row.end.x - 70.0, line), RanchArt.INK)
		row.position.y += ROW.y + GAP

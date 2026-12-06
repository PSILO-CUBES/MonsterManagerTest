class_name AchievementScreen
extends MenuScreen
## Everything you can achieve, in groups, the gems each one pays, and which are done.
## Opened from Manage; the list is in achievement_data.gd. The wheel scrolls it.

const ROW := Vector2(760.0, 46.0)
const GAP := 8.0
const HEADER := 40.0
const PAPER := Color("fff1d6")
const TODO_PAPER := Color("c9bda6")
const INK := Color("222034")
## The window the list scrolls in.
const VIEW := Rect2(240.0, 142.0, 800.0, 484.0)
const SCROLL := 60.0

var _page := Control.new()
var _window := Control.new()
var _scroll := 0.0
var _title := Control.new()


func _ready() -> void:
	build(0.82)
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.draw.connect(_draw_title)
	_screen.add_child(_title)
	_window.position = VIEW.position
	_window.size = VIEW.size
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_window)
	_page.size = VIEW.size
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_window.add_child(_page)
	add_close_button("Close (Esc)", Rect2(540.0, 644.0, 200.0, 48.0))


func open() -> void:
	_scroll = 0.0
	visible = true
	_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouseButton or not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_move(-SCROLL)
		MOUSE_BUTTON_WHEEL_DOWN:
			_move(SCROLL)


func _move(by: float) -> void:
	_scroll = clampf(_scroll + by, 0.0, maxf(0.0, _height() - VIEW.size.y))
	_redraw()


func _redraw() -> void:
	_title.queue_redraw()
	_page.queue_redraw()


func _height() -> float:
	var total := 0.0
	for group: String in AchievementData.GROUPS:
		total += HEADER + _in_group(group).size() * (ROW.y + GAP)
	return total


func _in_group(group: String) -> Array:
	return AchievementData.ACHIEVEMENTS.keys().filter(func(id: String) -> bool:
			return AchievementData.ACHIEVEMENTS[id]["group"] == group)


func _draw_title() -> void:
	RanchArt.text(_title, "Achievements", Vector2(640.0, 66.0), RanchArt.BIG, PAPER, INK)
	var done := Game.achievements.size()
	RanchArt.text(_title, "%d of %d" % [done, AchievementData.ACHIEVEMENTS.size()],
			Vector2(430.0, 112.0), RanchArt.SMALL, PAPER, INK)
	SkinCard.paint_gems(_title, "Gems %d" % Game.gems, Vector2(840.0, 112.0), PAPER, INK)


func _draw_page() -> void:
	var y := -_scroll
	for group: String in AchievementData.GROUPS:
		RanchArt.text(_page, group, Vector2(40.0 + RanchArt.text_width(group, RanchArt.SMALL) / 2.0, y + 22.0),
				RanchArt.SMALL, RanchArt.GOLD, INK)
		y += HEADER
		for id: String in _in_group(group):
			var what: Dictionary = AchievementData.ACHIEVEMENTS[id]
			var done := Game.achievements.has(id)
			var row := Rect2(Vector2((VIEW.size.x - ROW.x) / 2.0, y), ROW)
			RanchArt.panel(_page, row, PAPER if done else TODO_PAPER, RanchArt.WOOD_DARK)
			var line := row.get_center().y + 6.0
			var width := RanchArt.text_width(what["name"], RanchArt.SMALL)
			RanchArt.text(_page, what["name"], Vector2(row.position.x + 24.0 + width / 2.0, line),
					RanchArt.SMALL, RanchArt.INK)
			if done:
				RanchArt.text(_page, "Done", Vector2(row.end.x - 190.0, line), RanchArt.SMALL, RanchArt.ACCENT)
			SkinCard.paint_gems(_page, "+%d" % what["gems"], Vector2(row.end.x - 70.0, line), RanchArt.INK)
			y += ROW.y + GAP

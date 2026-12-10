class_name DayScreen
extends MenuScreen
## What shows when a new day starts: a black backdrop, the season as a grid of its eight
## days with the light sliding from yesterday to today, and below it today's challenge
## battles, ticked or not as you left them in the calendar. Click or press a key to go on.

const CELL := Vector2(200.0, 100.0)
const GRID_AT := Vector2(222.0, 150.0)
const GAP := 12.0
const LIST := Rect2(222.0, 388.0, 836.0, 190.0)
const MOST_ROWS := 4
const INK := Color("222034")
const CREAM := Color("fff1d6")
const TODAY := Color("e8b64a")
const FIGHT := Color("df7126")
## When the calendar starts to come up.
const CALENDAR_AT := 2.2
const Summary := preload("res://scripts/battle_summary.gd")

## The day it was and the day it is, as counted by Game.day().
var from_day := 1
var to_day := 1
## Seconds since it opened, which runs the show: fade in, slide the light, list the fights.
var elapsed := 0.0
## Seconds since it was told to go, or -1 while it stays.
var leaving := -1.0

var _page := Control.new()
## The big "Day 5, Summer" that comes first, on its own.
var _title := Control.new()


func _ready() -> void:
	build(1.0)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.draw.connect(_draw_page)
	_page.gui_input.connect(_clicked)
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.draw.connect(_draw_title)
	_screen.add_child(_title)
	_screen.add_child(_page)


func show_day(previous: int, now: int) -> void:
	from_day = previous
	to_day = now
	open()


func open() -> void:
	elapsed = 0.0
	leaving = -1.0
	_screen.modulate.a = 0.0
	visible = true
	_page.queue_redraw()


func _process(delta: float) -> void:
	if visible:
		elapsed += delta
		if leaving >= 0.0:
			leaving += delta
			if leaving >= 0.4:
				close()
		_page.queue_redraw()
		_title.queue_redraw()
		_screen.modulate.a = fade() * (1.0 - clampf(maxf(leaving, 0.0) / 0.4, 0.0, 1.0))


func _clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_leave()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		_leave()
		get_viewport().set_input_as_handled()


## Not until the day has landed, so a held key does not skip it unseen.
func _leave() -> void:
	if leaving >= 0.0:
		return
	# Before the calendar is up a click only brings it up.
	if elapsed < CALENDAR_AT + 0.4:
		elapsed = CALENDAR_AT + 0.4
	else:
		leaving = 0.0


func back() -> void:
	_leave()


## The fade in, the slide of the light and the list, each from 0 to 1 in turn.
func fade() -> float:
	return clampf(elapsed / 0.6, 0.0, 1.0)


## The title shows on its own, then gives way to the calendar.
func title_alpha() -> float:
	return clampf((elapsed - 0.5) / 0.5, 0.0, 1.0) * (1.0 - clampf((elapsed - 2.0) / 0.4, 0.0, 1.0))


func calendar_alpha() -> float:
	return clampf((elapsed - CALENDAR_AT) / 0.5, 0.0, 1.0)


func slide() -> float:
	return clampf((elapsed - CALENDAR_AT - 0.6) / 0.8, 0.0, 1.0)


func listed() -> float:
	return clampf((elapsed - CALENDAR_AT - 1.4) / 0.4, 0.0, 1.0)


func cell_rect(day: int) -> Rect2:
	var i := day - 1
	return Rect2(GRID_AT + Vector2(i % 4 * (CELL.x + GAP), i / 4 * (CELL.y + GAP)), CELL)


## The fights of a day in sight at this rank.
func fights_on(date: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rank := Game.effective_rank()
	for fight: Dictionary in ChallengeData.in_season(date["season"]):
		if fight["day"] == date["day"] and not ChallengeData.hidden(fight, rank):
			result.append(fight)
	return result


func _draw_title() -> void:
	var a := title_alpha()
	if a <= 0.0:
		return
	var now := RanchData.date(to_day)
	RanchArt.text(_title, "Day %d" % now["day"], Vector2(640.0, 320.0), RanchArt.BIG * 3, Color(CREAM, a), Color(INK, a))
	RanchArt.text(_title, "%s, Year %d" % [now["season"], now["year"]], Vector2(640.0, 390.0), RanchArt.BIG, Color(TODAY, a), Color(INK, a))


func _draw_page() -> void:
	var now := RanchData.date(to_day)
	var before := RanchData.date(from_day)
	var same_season: bool = now["season"] == before["season"] and now["year"] == before["year"]
	_page.modulate.a = calendar_alpha()
	RanchArt.text(_page, "Year %d   %s" % [now["year"], now["season"]], Vector2(640.0, 70.0), RanchArt.BIG, CREAM, INK)
	for day in range(1, RanchData.DAYS_PER_SEASON + 1):
		var date := {"season": now["season"], "day": day}
		var held := fights_on(date)
		RanchArt.panel(_page, cell_rect(day), Color("e7dcc2") if day <= 4 else Color("d6caae"),
				FIGHT if not held.is_empty() else Color("8f7a56"))
		RanchArt.text(_page, str(day), cell_rect(day).position + Vector2(24.0, 36.0), RanchArt.BIG, INK)
		_draw_counts(cell_rect(day).position, held)
	# The light: where it was, sliding to where it is.
	var at_from := cell_rect(before["day"] if same_season else now["day"]).position
	var at_to := cell_rect(now["day"]).position
	var spot := at_from.lerp(at_to, ease(slide(), -2.0))
	var glow := 0.5 + 0.5 * sin(elapsed * 6.0) if slide() >= 1.0 else 1.0
	_page.draw_rect(Rect2(spot, CELL).grow(4.0), Color(TODAY, 0.35 + 0.3 * glow))
	_page.draw_rect(Rect2(spot, CELL).grow(4.0), TODAY, false, 5.0)
	_draw_list(now)
	if listed() >= 1.0:
		RanchArt.text(_page, "Click to go on", Vector2(640.0, 680.0), RanchArt.SMALL, Color(CREAM, 0.6 + 0.4 * sin(elapsed * 4.0)))


## The box and number for ticked and unticked fights of a day, and the medals won.
func _draw_counts(at: Vector2, held: Array) -> void:
	var ticked := 0
	var open := 0
	var won := 0
	for fight: Dictionary in held:
		if Game.medals.has(fight["id"]):
			won += 1
		elif Game.tracked.has(fight["id"]):
			ticked += 1
		else:
			open += 1
	var rows: Array = []
	if ticked + open > 0:
		rows.append(["box", true, ticked])
		rows.append(["box", false, open])
	if won > 0:
		rows.append(["medal", true, won])
	for r in mini(rows.size(), 3):
		var spot := at + Vector2(96.0, 14.0 + r * 28.0)
		if rows[r][0] == "box":
			_paint_box(spot, rows[r][1])
		else:
			Summary.paint_medal(_page, spot + Vector2(9.0, 9.0), 9.0, Color("e0b030"))
		RanchArt.text(_page, "x%d" % rows[r][2], spot + Vector2(54.0, 17.0), RanchArt.SMALL, INK)


func _paint_box(at: Vector2, ticked: bool) -> void:
	_page.draw_rect(Rect2(at, Vector2(20.0, 20.0)), INK)
	_page.draw_rect(Rect2(at + Vector2(2.0, 2.0), Vector2(16.0, 16.0)), CREAM)
	if ticked:
		_page.draw_polyline(PackedVector2Array([at + Vector2(4.0, 11.0), at + Vector2(8.0, 15.0), at + Vector2(16.0, 5.0)]),
				Color("b8336a"), 3.0)


## Today's fights, a row each with the box the calendar ticked.
func _draw_list(now: Dictionary) -> void:
	var a := listed()
	if a <= 0.0:
		return
	var fights := fights_on(now)
	RanchArt.panel(_page, LIST, Color(0.18, 0.29, 0.24, a), Color(0.56, 0.48, 0.34, a))
	RanchArt.text(_page, "Day %d" % now["day"], LIST.position + Vector2(60.0, 29.0), RanchArt.BIG, Color(0.98, 0.95, 0.21, a), INK)
	if fights.is_empty():
		RanchArt.text(_page, "No challenge battles today.", LIST.get_center() + Vector2(0.0, 10.0), RanchArt.SMALL, Color(CREAM, a))
		return
	for i in mini(fights.size(), MOST_ROWS):
		var row := Rect2(LIST.position + Vector2(12.0, 44.0 + i * 33.0), Vector2(LIST.size.x - 24.0, 29.0))
		var won: bool = Game.medals.has(fights[i]["id"])
		RanchArt.panel(_page, row, Color(0.23, 0.42, 0.19, a), Color(0.56, 0.48, 0.34, a))
		var enemies: Array = fights[i]["team"]
		var label: String = "%s   %dv%d" % [fights[i]["name"], enemies.size(), enemies.size()]
		RanchArt.text(_page, label, Vector2(row.position.x + 14.0 + RanchArt.text_width(label, RanchArt.SMALL) / 2.0, row.position.y + 19.0),
				RanchArt.SMALL, Color(CREAM, a), INK)
		if won:
			Summary.paint_medal(_page, Vector2(row.end.x - 24.0, row.get_center().y), 10.0, Color("e0b030"))
		else:
			_paint_box(Vector2(row.end.x - 34.0, row.position.y + 4.0), Game.tracked.has(fights[i]["id"]))
	if fights.size() > MOST_ROWS:
		RanchArt.text(_page, "+%d more" % (fights.size() - MOST_ROWS), Vector2(LIST.end.x - 70.0, LIST.position.y + 29.0), RanchArt.SMALL, Color(CREAM, a))

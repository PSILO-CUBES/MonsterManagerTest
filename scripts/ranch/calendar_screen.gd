class_name CalendarScreen
extends MenuScreen
## The calendar: one season at a time as a grid of its eight days, today lit. A day with
## challenge battles shows how many you have ticked and how many not (as in a checklist)
## and how many medals you won there. Click a day to see its fights below, and tick the
## ones you want to see coming. The medal case at the bottom shows how far you are from the
## next rank. Opened from the day clock or with C; the days and fights are in ranch_data.gd
## and challenge_data.gd.

const CELL := Vector2(210.0, 104.0)
const GRID_AT := Vector2(150.0, 130.0)
const GAP := 12.0
const DAY_PAPER := Color("e7dcc2")
const TODAY := Color("e8b64a")
const FIGHT := Color("df7126")
const INK := Color("222034")
const GREEN := Color("2d4a3e")

const Summary := preload("res://scripts/battle_summary.gd")
## The fights of the picked day, and the case under them.
const DAY_PANEL := Rect2(150.0, 362.0, 876.0, 204.0)
const TRAY := Rect2(150.0, 576.0, 876.0, 60.0)
const ROW_TOP := 41.0
const ROW_STEP := 52.0
const MOST_ROWS := 3

## Which season is showing, 0 to 3, and the day of it picked, 1 to 8, or 0 for none.
var season := 0
var picked_day := 0
var left_button := Button.new()
var right_button := Button.new()

var _page := Control.new()
## Takes the clicks on the days and the boxes, and draws nothing.
var _clicks := Control.new()


func _ready() -> void:
	build(0.82)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_screen.add_child(_page)
	# Under the buttons, so they still work.
	_clicks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clicks.gui_input.connect(_clicked)
	_screen.add_child(_clicks)

	for arrow: Button in [left_button, right_button]:
		arrow.text = "<" if arrow == left_button else ">"
		arrow.size = Vector2(60.0, 80.0)
		arrow.position.y = 250.0
		arrow.focus_mode = Control.FOCUS_NONE
		_screen.add_child(arrow)
	left_button.position.x = 60.0
	right_button.position.x = 1160.0
	left_button.pressed.connect(step.bind(-1))
	right_button.pressed.connect(step.bind(1))
	add_close_button("Close (C)", Rect2(540.0, 652.0, 200.0, 48.0))


## Opens on the season it is now, with today picked.
func open() -> void:
	season = RanchData.SEASONS.find(RanchData.date(Game.day())["season"])
	_pick_today()
	visible = true
	_page.queue_redraw()


## The next season along, round to the other end.
func step(by: int) -> void:
	season = posmod(season + by, RanchData.SEASONS.size())
	_pick_today()
	_page.queue_redraw()


## Today's day if the season showing is this one, no day otherwise.
func _pick_today() -> void:
	var now := RanchData.date(Game.day())
	picked_day = now["day"] if RanchData.SEASONS[season] == now["season"] else 0


## Where a day's square is.
func cell_rect(day: int) -> Rect2:
	var i := day - 1
	return Rect2(GRID_AT + Vector2(i % 4 * (CELL.x + GAP), i / 4 * (CELL.y + GAP)), CELL)


## The fights of a day of the season showing that are in sight.
func fights_on(day: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rank := Game.effective_rank()
	for fight: Dictionary in ChallengeData.in_season(RanchData.SEASONS[season]):
		if fight["day"] == day and not ChallengeData.hidden(fight, rank):
			result.append(fight)
	return result


## Where a fight of the picked day is listed, and the box that ticks it.
func row_rect(index: int) -> Rect2:
	return Rect2(DAY_PANEL.position + Vector2(12.0, ROW_TOP + index * ROW_STEP), Vector2(DAY_PANEL.size.x - 24.0, ROW_STEP - 4.0))


func box_rect(index: int) -> Rect2:
	var row := row_rect(index)
	return Rect2(row.end.x - 44.0, row.position.y, 44.0, row.size.y)


## A click on a day picks it; a click on a fight's box ticks it.
func _clicked(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for day in range(1, RanchData.DAYS_PER_SEASON + 1):
		if cell_rect(day).has_point(event.position):
			picked_day = day
			_page.queue_redraw()
			return
	var fights := fights_on(picked_day)
	for i in mini(fights.size(), MOST_ROWS):
		if box_rect(i).has_point(event.position) and not Game.medals.has(fights[i]["id"]):
			Game.toggle_track(fights[i]["id"])
			_page.queue_redraw()
			return


func _draw_page() -> void:
	var now := RanchData.date(Game.day())
	var season_name: String = RanchData.SEASONS[season]
	RanchArt.text(_page, "Year %d   %s" % [now["year"], season_name], Vector2(640.0, 70.0),
			RanchArt.BIG, Color("fff1d6"), INK)
	for day in range(1, RanchData.DAYS_PER_SEASON + 1):
		var at := cell_rect(day).position
		var is_today: bool = season_name == now["season"] and day == now["day"]
		var held := fights_on(day)
		RanchArt.panel(_page, cell_rect(day), TODAY if is_today else (DAY_PAPER if day <= 4 else Color("d6caae")),
				FIGHT if not held.is_empty() else Color("8f7a56"))
		if day == picked_day:
			_page.draw_rect(cell_rect(day).grow(2.0), INK, false, 10.0)
			_page.draw_rect(cell_rect(day).grow(1.0), Color("b8336a"), false, 6.0)
			_page.draw_rect(cell_rect(day).grow(-2.0), Color("fff1d6"), false, 2.0)
		RanchArt.text(_page, str(day), at + Vector2(24.0, 38.0), RanchArt.BIG, INK)
		_draw_counts(at, held)
	_draw_day()
	_draw_case()


## The ticked and unticked fights of a day as a box and a number each, and the medals won.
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
	for r in rows.size():
		var spot := at + Vector2(96.0, 30.0 + r * 28.0)
		if rows[r][0] == "box":
			_paint_box(spot, rows[r][1])
		else:
			Summary.paint_medal(_page, spot + Vector2(9.0, 9.0), 9.0, Color("e0b030"))
		RanchArt.text(_page, "x%d" % rows[r][2], spot + Vector2(54.0, 17.0), RanchArt.SMALL, INK)


## A small box, with a tick in it when ticked.
func _paint_box(at: Vector2, ticked: bool) -> void:
	_page.draw_rect(Rect2(at, Vector2(20.0, 20.0)), INK)
	_page.draw_rect(Rect2(at + Vector2(2.0, 2.0), Vector2(16.0, 16.0)), Color("fff1d6"))
	if ticked:
		_page.draw_polyline(PackedVector2Array([at + Vector2(4.0, 11.0), at + Vector2(8.0, 15.0), at + Vector2(16.0, 5.0)]),
				Color("b8336a"), 3.0)


## The fights of the picked day: name, who is there, credits and the box.
func _draw_day() -> void:
	RanchArt.panel(_page, DAY_PANEL, GREEN, Color("8f7a56"))
	var middle := Vector2(DAY_PANEL.get_center().x, 0.0)
	if picked_day == 0:
		RanchArt.text(_page, "Click a day to see its challenge battles.", Vector2(middle.x, DAY_PANEL.position.y + 90.0),
				RanchArt.SMALL, Color("fff1d6"))
		return
	var fights := fights_on(picked_day)
	RanchArt.text(_page, "Day %d" % picked_day, Vector2(DAY_PANEL.position.x + 60.0, DAY_PANEL.position.y + 29.0),
			RanchArt.BIG, Color("fbf236"), INK)
	if fights.is_empty():
		RanchArt.text(_page, "No challenge battles.", Vector2(middle.x, DAY_PANEL.position.y + 90.0),
				RanchArt.SMALL, Color("fff1d6"))
		return
	for i in mini(fights.size(), MOST_ROWS):
		_draw_row(fights[i], row_rect(i), box_rect(i))
	if fights.size() > MOST_ROWS:
		RanchArt.text(_page, "+%d more" % (fights.size() - MOST_ROWS), Vector2(DAY_PANEL.end.x - 70.0, DAY_PANEL.position.y + 29.0),
				RanchArt.SMALL, Color("fff1d6"))


func _draw_row(fight: Dictionary, row: Rect2, box: Rect2) -> void:
	var won: bool = Game.medals.has(fight["id"])
	RanchArt.panel(_page, row, Color("3a6b30"), Color("8f7a56"))
	var ink := Color("fff1d6") if not won else Color("b7c9a8")
	var enemies: Array = fight["team"]
	var names: Array = enemies.map(func(id: String) -> String: return MonsterData.MONSTERS[id]["name"])
	_text_from(fight["name"], row.position + Vector2(14.0, 19.0), ink)
	_text_from("%dv%d  %s" % [enemies.size(), enemies.size(), ", ".join(names)], row.position + Vector2(230.0, 19.0), ink)
	var rank: int = fight.get("rank", 0)
	if rank > 0:
		_text_from("Rank %d" % rank, row.position + Vector2(640.0, 19.0), Color("e8b64a"))
	_text_to("%d" % ChallengeData.reward(fight), Vector2(box.position.x - 12.0, row.position.y + 19.0), RanchArt.GOLD)
	var rules := ChallengeData.rule_line(fight)
	_text_from(rules if rules != "" else "No rules", row.position + Vector2(14.0, 39.0), Color("fbf236") if rules != "" else Color("b7c9a8"))
	if won:
		Summary.paint_medal(_page, box.get_center(), 10.0, Color("e0b030"))
	else:
		_paint_box(box.get_center() - Vector2(10.0, 10.0), Game.tracked.has(fight["id"]))


func _text_from(what: String, at: Vector2, color: Color) -> void:
	RanchArt.text(_page, what, Vector2(at.x + RanchArt.text_width(what, RanchArt.SMALL) / 2.0, at.y),
			RanchArt.SMALL, color, INK)


func _text_to(what: String, at: Vector2, color: Color) -> void:
	_text_from(what, Vector2(at.x - RanchArt.text_width(what, RanchArt.SMALL), at.y), color)


## Your rank and credits, and a slot for each medal the next rank asks for, lit for yours.
func _draw_case() -> void:
	RanchArt.panel(_page, TRAY, Color("4d3a2a"), Color("2b2018"))
	var rank := Game.effective_rank()
	var needed: int = ChallengeData.TITLE_MEDALS[rank] if rank < ChallengeData.TITLE_MEDALS.size() \
			else ChallengeData.MASTER_MEDALS
	var owned: Array = Game.medals.keys()
	var left := TRAY.position.x + 150.0
	var width := TRAY.size.x - 150.0 - 190.0
	var step_x := minf(44.0, width / maxf(1.0, needed - 1.0))
	var radius := clampf(step_x * 0.42, 6.0, 13.0)
	var start := left + (width - step_x * (needed - 1)) / 2.0
	for i in needed:
		var spot := Vector2(start + step_x * i, TRAY.get_center().y)
		if i < owned.size():
			Summary.paint_medal(_page, spot, radius, Summary.medal_color(owned[i]))
		else:
			_page.draw_circle(spot, radius * 0.85, Color("2b2018"))
	RanchArt.text(_page, "Rank %d" % rank, Vector2(TRAY.position.x + 75.0, TRAY.get_center().y + 8.0),
			RanchArt.BIG, Color("fff1d6"), INK)
	RanchArt.text(_page, "%d" % Game.money, Vector2(TRAY.end.x - 95.0, TRAY.get_center().y + 8.0),
			RanchArt.BIG, RanchArt.GOLD, INK)

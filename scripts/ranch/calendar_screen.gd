class_name CalendarScreen
extends MenuScreen
## The calendar: one season at a time as a grid of its eight days, today lit, the
## days with a challenge battle marked, and what each one is below. Also your rank,
## credits and medals. Opened from the day clock or with C; the days and fights are in
## ranch_data.gd and challenge_data.gd.

const CELL := Vector2(210.0, 118.0)
const GRID_AT := Vector2(150.0, 130.0)
const GAP := 12.0
const DAY_PAPER := Color("e7dcc2")
const NIGHT := Color("6d6a85")
const TODAY := Color("e8b64a")
const FIGHT := Color("df7126")
const INK := Color("222034")

const ROWS_PER_COLUMN := 7

## Which season is showing, 0 to 3.
var season := 0
var left_button := Button.new()
var right_button := Button.new()

var _page := Control.new()


func _ready() -> void:
	build(0.82)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_screen.add_child(_page)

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
	add_close_button("Close (C)", Rect2(540.0, 640.0, 200.0, 48.0))


## Opens on the season it is now.
func open() -> void:
	season = RanchData.SEASONS.find(RanchData.date(Game.day())["season"])
	visible = true
	_page.queue_redraw()


## The next season along, round to the other end.
func step(by: int) -> void:
	season = posmod(season + by, RanchData.SEASONS.size())
	_page.queue_redraw()


func _draw_page() -> void:
	var now := RanchData.date(Game.day())
	var season_name: String = RanchData.SEASONS[season]
	RanchArt.text(_page, "Year %d   %s" % [now["year"], season_name], Vector2(640.0, 70.0),
			RanchArt.BIG, Color("fff1d6"), INK)
	RanchArt.text(_page, "Rank %d    Credits %d    Medals %d%s" % [Game.rank, Game.money, Game.medals.size(), _next_rank_text()],
			Vector2(640.0, 104.0), RanchArt.SMALL, Color("fff1d6"), INK)

	var fights := ChallengeData.in_season(season_name).filter(
			func(c: Dictionary) -> bool: return not ChallengeData.hidden(c, Game.rank))
	for i in RanchData.DAYS_PER_SEASON:
		var day := i + 1
		var at := GRID_AT + Vector2(i % 4 * (CELL.x + GAP), i / 4 * (CELL.y + GAP))
		var is_today: bool = season_name == now["season"] and day == now["day"]
		var held := fights.filter(func(c: Dictionary) -> bool: return c["day"] == day)
		RanchArt.panel(_page, Rect2(at, CELL), TODAY if is_today else (DAY_PAPER if i < 4 else Color("d6caae")),
				FIGHT if not held.is_empty() else Color("8f7a56"))
		RanchArt.text(_page, str(day), at + Vector2(24.0, 38.0), RanchArt.BIG, INK)
		# Two names fit in a day; more are only counted.
		for k in mini(held.size(), 2):
			var label: String = held[k]["name"] + (" *" if Game.medals.has(held[k]["id"]) else "")
			RanchArt.text(_page, label, at + Vector2(CELL.x / 2.0, 70.0 + k * 22.0), RanchArt.SMALL,
					FIGHT, Color.TRANSPARENT)
		if held.size() > 2:
			RanchArt.text(_page, "+%d more" % (held.size() - 2), at + Vector2(CELL.x / 2.0, 70.0 + 44.0),
					RanchArt.SMALL, FIGHT, Color.TRANSPARENT)

	# What each fight is, in two columns: day, name, the team, credits, and its mark
	# (R3: the rank it waits for).
	var rows := ROWS_PER_COLUMN
	for i in fights.size():
		var fight: Dictionary = fights[i]
		var line := "%d  %s: %s  %d" % [fight["day"], fight["name"],
				", ".join(fight["team"].map(func(id: String) -> String: return id.capitalize())), fight["money"]]
		var mark := ""
		if Game.medals.has(fight["id"]):
			mark = " (won)"
		elif fight.get("title", false):
			mark = " (rank up)"
		elif fight.get("rank", 0) > 0:
			mark = " R%d" % fight["rank"]
		_write(line + mark, Vector2(50.0 + i / rows * 590.0, 430.0 + i % rows * 25.0), Color("fff1d6"))
	if fights.is_empty():
		RanchArt.text(_page, "No challenge battles this season.", Vector2(640.0, 430.0), RanchArt.SMALL,
				Color("fff1d6"), INK)


## Small text starting at a point.
func _write(what: String, at: Vector2, color: Color) -> void:
	RanchArt.text(_page, what, Vector2(at.x + RanchArt.text_width(what, RanchArt.SMALL) / 2.0, at.y),
			RanchArt.SMALL, color, INK)


## " (rank up at 7)": the medals in all that the next step needs.
func _next_rank_text() -> String:
	if Game.rank < ChallengeData.TITLE_MEDALS.size():
		return " (rank up at %d)" % ChallengeData.TITLE_MEDALS[Game.rank]
	return " (master at %d)" % ChallengeData.MASTER_MEDALS if Game.medals.size() < ChallengeData.MASTER_MEDALS else ""

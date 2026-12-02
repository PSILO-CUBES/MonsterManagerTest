class_name CalendarScreen
extends CanvasLayer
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

## Which season is showing, 0 to 3.
var season := 0
var left_button := Button.new()
var right_button := Button.new()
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
	close_button.text = "Close (C)"
	close_button.position = Vector2(540.0, 640.0)
	close_button.size = Vector2(200.0, 48.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	_screen.add_child(close_button)


## Opens on the season it is now.
func open() -> void:
	season = RanchData.SEASONS.find(RanchData.date(Game.day())["season"])
	visible = true
	_page.queue_redraw()


func close() -> void:
	visible = false


## The next season along, round to the other end.
func step(by: int) -> void:
	season = posmod(season + by, RanchData.SEASONS.size())
	_page.queue_redraw()


func _draw_page() -> void:
	var now := RanchData.date(Game.day())
	var season_name: String = RanchData.SEASONS[season]
	RanchArt.text(_page, "Year %d   %s" % [now["year"], season_name], Vector2(640.0, 70.0),
			RanchArt.BIG, Color("fff1d6"), INK)
	RanchArt.text(_page, "Rank %d    Credits %d    Medals %d" % [Game.rank, Game.money, Game.medals.size()],
			Vector2(640.0, 104.0), RanchArt.SMALL, Color("fff1d6"), INK)

	var fights := ChallengeData.in_season(season_name)
	for i in RanchData.DAYS_PER_SEASON:
		var day := i + 1
		var at := GRID_AT + Vector2(i % 4 * (CELL.x + GAP), i / 4 * (CELL.y + GAP))
		var is_today: bool = season_name == now["season"] and day == now["day"]
		var held := fights.filter(func(c: Dictionary) -> bool: return c["day"] == day)
		RanchArt.panel(_page, Rect2(at, CELL), TODAY if is_today else (DAY_PAPER if i < 4 else Color("d6caae")),
				FIGHT if not held.is_empty() else Color("8f7a56"))
		RanchArt.text(_page, str(day), at + Vector2(24.0, 38.0), RanchArt.BIG, INK)
		for k in held.size():
			var done: bool = Game.medals.has(held[k]["id"])
			var label: String = held[k]["name"] + (" *" if done else "")
			RanchArt.text(_page, label, at + Vector2(CELL.x / 2.0, 70.0 + k * 24.0), RanchArt.SMALL,
					FIGHT, Color.TRANSPARENT)

	# What each fight is.
	var y := 440.0
	for fight in fights:
		var lines := "Day %d   %s   %s   %d credits" % [fight["day"], fight["name"],
				", ".join(fight["team"].map(func(id: String) -> String: return id.capitalize())), fight["money"]]
		if fight.has("medal"):
			lines += "   " + fight["medal"]
		if fight.get("title", false):
			lines += "   Title match (needs %s medals)" % ChallengeData.TITLE_MEDALS[mini(Game.rank, ChallengeData.TITLE_MEDALS.size() - 1)]
		if fight.get("hard", false):
			lines += "   Very hard"
		RanchArt.text(_page, lines, Vector2(640.0, y), RanchArt.SMALL, Color("fff1d6"), INK)
		y += 30.0
	if fights.is_empty():
		RanchArt.text(_page, "No challenge battles this season.", Vector2(640.0, y), RanchArt.SMALL,
				Color("fff1d6"), INK)

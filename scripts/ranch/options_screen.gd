class_name OptionsScreen
extends MenuScreen
## Options: the controls, saving by hand, and starting over. Opened from Manage. A
## reset takes two clicks on the same button, so that it is quick but not by accident.
## A release has only the reset of everything, called "Reset game".

const PAPER := Color("fbe4c4")
const INK := Color("222034")
const DANGER := Color("ffb0a0")
## The sheet in the middle of the screen, and what is on it.
const SHEET := Rect2(340.0, 40.0, 600.0, 640.0)
const BUTTON := Vector2(440.0, 52.0)
## Seconds a reset button waits for its second click.
const CONFIRM_SECONDS := 3.0

var controls_button := Button.new()
var save_button := Button.new()
var reset_button := Button.new()
var reset_all_button := Button.new()

var _page := Control.new()
var _asked := ""
var _timer: SceneTreeTimer


func _ready() -> void:
	build(0.82)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_sheet)
	_screen.add_child(_page)
	var x := 640.0 - BUTTON.x / 2.0
	for entry: Array in [[controls_button, 138.0], [save_button, 204.0],
			[reset_button, 340.0], [reset_all_button, 458.0]]:
		var button: Button = entry[0]
		button.position = Vector2(x, entry[1])
		button.size = BUTTON
		button.focus_mode = Control.FOCUS_NONE
		_screen.add_child(button)
	for button: Button in [reset_button, reset_all_button]:
		button.add_theme_color_override("font_color", DANGER)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
	if not Game.dev:
		reset_button.visible = false
		reset_all_button.position.y = reset_button.position.y
	controls_button.pressed.connect(func() -> void:
		Game.choose_controls(not Game.wasd_controls)
		_refresh())
	save_button.pressed.connect(func() -> void:
		Game.save_ranch()
		save_button.text = "Saved")
	reset_button.pressed.connect(_reset.bind("ranch"))
	reset_all_button.pressed.connect(_reset.bind("all"))
	add_close_button("Close (Esc)", Rect2(540.0, 600.0, 200.0, 48.0))


func _draw_sheet() -> void:
	RanchArt.panel(_page, SHEET, RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.panel(_page, Rect2(SHEET.position.x + 12.0, SHEET.position.y + 12.0, SHEET.size.x - 24.0, 48.0),
			Color("df7126"), Color("8f4a24"))
	RanchArt.text(_page, "Options", Vector2(640.0, 77.0), RanchArt.BIG, Color.WHITE, INK)
	_label("Game", 120.0, Color("37946e"))
	_label("Start over", 322.0, Color("9a4f50"))
	if Game.dev:
		_note("Keeps your gems and achievements", 416.0)
	_note("Erases everything, gems and achievements too", 534.0 if Game.dev else 416.0)


## A heading with a line under it, across the sheet.
func _label(what: String, y: float, color: Color) -> void:
	var left := SHEET.position.x + 40.0
	RanchArt.text(_page, what, Vector2(left + RanchArt.text_width(what, RanchArt.SMALL) / 2.0, y), RanchArt.SMALL, color)
	_page.draw_rect(Rect2(left, y + 6.0, SHEET.size.x - 80.0, 3.0), color)


func _note(what: String, y: float) -> void:
	RanchArt.text(_page, what, Vector2(640.0, y), RanchArt.SMALL, Color("847e87"))


func open() -> void:
	_asked = ""
	_refresh()
	visible = true


func close() -> void:
	_asked = ""
	visible = false


## One click asks, a second one on the same button does it.
func _reset(which: String) -> void:
	if _asked != which:
		_asked = which
		_timer = get_tree().create_timer(CONFIRM_SECONDS)
		var timer := _timer
		timer.timeout.connect(func() -> void:
			if _timer == timer:
				_asked = ""
				_refresh())
		_refresh()
		return
	Game.reset(which == "all")
	_asked = ""
	visible = false
	# The ranch builds itself from the game's state once more.
	get_tree().reload_current_scene.call_deferred()


func _refresh() -> void:
	controls_button.text = "Controls: %s" % ("WASD" if Game.wasd_controls else "MOBA")
	save_button.text = "Save now"
	reset_button.text = "Click again to reset the ranch" if _asked == "ranch" \
			else "Reset the ranch"
	var all := "everything" if Game.dev else "game"
	reset_all_button.text = "Click again to reset %s" % all if _asked == "all" else "Reset %s" % all

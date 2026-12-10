extends MenuScreen
## The first screen of a release: carry on, start over or quit. Not on the ranch, so
## it has no line in _add_menus(); boot.gd shows it.

signal play_chosen

const SkyView := preload("res://scripts/ranch/sky.gd")
const CreatureScene := preload("res://scenes/creature_view.tscn")
const DANGER := Color("ffb0a0")
const BUTTON := Vector2(320.0, 56.0)
const TITLE_SIZE := 99
## Where Zygot sits, and what it might become: sheet and place, floating small over it.
const ZYGOT := Vector2(640.0, 327.0)
const MIGHT_BECOME := [["embereen", Vector2(465.0, 270.0)], ["keewee", Vector2(560.0, 207.0)],
		["sealeon", Vector2(720.0, 207.0)], ["lopper", Vector2(815.0, 270.0)]]
## How far the small ones drift up and down, and how fast.
const HOVER := 6.0
const HOVER_SPEED := 2.0
## Dots lead from Zygot to each of them, with a light running up.
const DOTS := 5
## Seconds "New game" waits for its second click.
const CONFIRM_SECONDS := 3.0

var play_button := Button.new()
var new_button := Button.new()
var quit_button := Button.new()

var _asked := false
var _timer: SceneTreeTimer
var _time := 0.0
var _floating: Array[Node2D] = []
var _trails := Control.new()


func _ready() -> void:
	build(0.0)
	_screen.add_child(SkyView.new())
	_trails.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trails.draw.connect(_draw_trails)
	_screen.add_child(_trails)
	var title := Control.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.draw.connect(func() -> void:
		RanchArt.text(title, "Monstronium", Vector2(640.0, 130.0), TITLE_SIZE, Color.WHITE))
	_screen.add_child(title)
	_add_creature("zygot", ZYGOT, 2.0)
	for entry: Array in MIGHT_BECOME:
		_floating.append(_add_creature(entry[0], entry[1], 1.0))
	play_button.text = "Continue" if Game.had_save else "Play"
	new_button.text = "New game"
	new_button.visible = Game.had_save
	new_button.add_theme_color_override("font_color", DANGER)
	new_button.add_theme_color_override("font_hover_color", Color.WHITE)
	quit_button.text = "Quit"
	# A browser tab cannot be closed from inside the game.
	quit_button.visible = not OS.has_feature("web")
	var y := 396.0
	for button: Button in [play_button, new_button, quit_button]:
		button.size = BUTTON
		button.position = Vector2(640.0 - BUTTON.x / 2.0, y)
		button.focus_mode = Control.FOCUS_NONE
		_screen.add_child(button)
		if button.visible:
			y += BUTTON.y + 16.0
	play_button.pressed.connect(_play)
	new_button.pressed.connect(_new_game)
	quit_button.pressed.connect(func() -> void:
		Game.save_ranch()
		get_tree().quit())


func _process(delta: float) -> void:
	_time += delta
	for i in _floating.size():
		var home: Vector2 = MIGHT_BECOME[i][1]
		_floating[i].position = RanchArt.snap(home + Vector2(0.0, sin(_time * HOVER_SPEED + i * 1.7) * HOVER))
	_trails.queue_redraw()


func _add_creature(sprite: String, at: Vector2, size: float) -> Node2D:
	var view: Node2D = CreatureScene.instantiate()
	view.position = at
	_screen.add_child(view)
	view.show_sprite(sprite)
	view.scale = Vector2.ONE * size
	return view


func _draw_trails() -> void:
	var from := ZYGOT + Vector2(0.0, -12.0)
	for entry: Array in MIGHT_BECOME:
		var to: Vector2 = entry[1] + Vector2(0.0, 12.0)
		# Only the stretch between the two sprites.
		for i in DOTS:
			var along := lerpf(0.3, 0.72, float(i) / (DOTS - 1))
			var lit := posmod(int(_time * 8.0) - i, DOTS + 3) == 0
			_trails.draw_rect(Rect2(RanchArt.snap(from.lerp(to, along)), Vector2.ONE * (6.0 if lit else 3.0)),
					Color(1.0, 1.0, 1.0, 1.0 if lit else 0.6))


func _play() -> void:
	Game.saving = true
	play_chosen.emit()


## One click asks, a second one starts over: everything goes, as with "Reset game".
func _new_game() -> void:
	if not _asked:
		_asked = true
		new_button.text = "Click again to erase"
		_timer = get_tree().create_timer(CONFIRM_SECONDS)
		_timer.timeout.connect(func() -> void:
			_asked = false
			new_button.text = "New game")
		return
	Game.saving = true
	Game.reset(true)
	play_chosen.emit()

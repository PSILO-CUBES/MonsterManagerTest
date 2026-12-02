class_name BattleMenu
extends CanvasLayer
## Choosing a battle: turn the pyramid and click a kind of battle, pick one to
## three of your monsters, then the team to fight, which starts the battle. The
## kinds and the teams are listed in ranch_data.gd.

signal battle_chosen(fighters: Array[RaisedMonster], wild: Array)
## A challenge battle was picked: your team and the challenge (challenge_data.gd).
signal challenge_chosen(fighters: Array[RaisedMonster], challenge: Dictionary)

enum Step { PYRAMID, FIGHTERS, OPPONENTS }

## The most monsters you can bring.
const TEAM_LIMIT := 3

var pyramid := Pyramid.new(RanchData.BATTLE_MODES)
var step := Step.PYRAMID
## The face of the pyramid that was chosen.
var mode := 0
## Your monsters picked so far, in the order picked. You start in control of the
## first.
var picked: Array[RaisedMonster] = []

var _screen := Control.new()
var _title := Label.new()
var _caption := Label.new()
var fighters := HFlowContainer.new()
## Holds the fighters, and scrolls when there are more than fit in one row.
var _fighter_scroll := ScrollContainer.new()
var opponents := HFlowContainer.new()
var next_button := Button.new()
var back_button := Button.new()
## The two ways to control a battle. The one in use stays pressed.
var moba_button := Button.new()
var wasd_button := Button.new()


func _ready() -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	# Covers the ranch, so clicks stay in the menu.
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)

	_add_label(_title, 21.0, 36)
	pyramid.position = Vector2(340.0, 72.0)
	pyramid.size = Vector2(600.0, 520.0)
	pyramid.chosen.connect(_choose_mode)
	_screen.add_child(pyramid)

	for cards: HFlowContainer in [fighters, opponents]:
		cards.position = Vector2(40.0, 120.0)
		cards.size = Vector2(1200.0, 330.0)
		cards.alignment = FlowContainer.ALIGNMENT_CENTER
		cards.add_theme_constant_override("h_separation", 18)
		cards.add_theme_constant_override("v_separation", 18)
	_screen.add_child(opponents)
	_fighter_scroll.position = fighters.position
	_fighter_scroll.size = fighters.size
	_fighter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fighters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fighter_scroll.add_child(fighters)
	_screen.add_child(_fighter_scroll)

	next_button.position = Vector2(490.0, 465.0)
	next_button.size = Vector2(300.0, 56.0)
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.pressed.connect(_show_opponents)
	_screen.add_child(next_button)

	_add_label(_caption, 600.0, 18)
	back_button.position = Vector2(550.0, 651.0)
	back_button.size = Vector2(180.0, 48.0)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.text = "Back (Esc)"
	back_button.pressed.connect(back)
	_screen.add_child(back_button)
	_add_control_choice()


## In the bottom right corner of every step.
func _add_control_choice() -> void:
	var heading := Label.new()
	_add_label(heading, 666.0, 18)
	heading.position.x = 880.0
	heading.size.x = 130.0
	heading.text = "Controls"
	var group := ButtonGroup.new()
	var left := 1016.0
	for button: Button in [moba_button, wasd_button]:
		button.position = Vector2(left, 651.0)
		button.size = Vector2(112.0, 48.0)
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.button_group = group
		_screen.add_child(button)
		left += 120.0
	moba_button.text = "MOBA"
	wasd_button.text = "WASD"
	wasd_button.toggled.connect(Game.choose_controls)


func _add_label(label: Label, top: float, print_size: int) -> void:
	label.position = Vector2(0.0, top)
	label.size = Vector2(1280.0, 45.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", print_size)
	label.add_theme_color_override("font_color", Color("fff1d6"))
	label.add_theme_color_override("font_shadow_color", RanchArt.INK)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	_screen.add_child(label)


func open() -> void:
	visible = true
	picked.clear()
	(wasd_button if Game.wasd_controls else moba_button).button_pressed = true
	pyramid.turn_to(0)
	_show_pyramid()


func close() -> void:
	visible = false


## One step back: from the teams to your monsters, from those to the pyramid,
## from there to the ranch.
func back() -> void:
	match step:
		Step.OPPONENTS:
			_show_fighters()
		Step.FIGHTERS:
			_show_pyramid()
		Step.PYRAMID:
			close()


func _process(_delta: float) -> void:
	if not visible or step != Step.PYRAMID:
		return
	var index := pyramid.hovered if pyramid.hovered >= 0 else pyramid.front
	_caption.text = RanchData.BATTLE_MODES[index]["about"]


func _show_pyramid() -> void:
	_show_step(Step.PYRAMID, "Battles")
	_caption.text = RanchData.BATTLE_MODES[pyramid.front]["about"]


func _choose_mode(index: int) -> void:
	if RanchData.BATTLE_MODES[index]["open"]:
		mode = index
		_show_fighters()


func _show_fighters() -> void:
	_show_step(Step.FIGHTERS, "Who fights?")
	_clear(fighters)
	for monster in Game.monsters:
		if not monster.hatched:
			continue
		var button := FighterButton.new(monster)
		button.button_pressed = monster in picked
		button.toggled.connect(_toggle.bind(button))
		fighters.add_child(button)
	_refresh_picks()


## Adds a monster to your team, or takes it out again.
func _toggle(on: bool, button: FighterButton) -> void:
	if not on:
		picked.erase(button.monster)
	elif picked.size() < TEAM_LIMIT:
		picked.append(button.monster)
	else:
		button.set_pressed_no_signal(false)
	_refresh_picks()


func _refresh_picks() -> void:
	for button: FighterButton in fighters.get_children():
		button.place = picked.find(button.monster) + 1
		button.queue_redraw()
	next_button.disabled = picked.is_empty()
	if RanchData.BATTLE_MODES[mode].get("challenges", false):
		next_button.text = "Choose a fight"
	else:
		next_button.text = "Choose opponents" if picked.is_empty() \
				else "Choose opponents (%dv%d)" % [picked.size(), picked.size()]
	_caption.text = "Hatch a monster first." if fighters.get_child_count() == 0 \
			else "Pick up to three. One that gets knocked out ends up hurt."


## The teams as big as yours. Clicking one starts the battle.
func _show_opponents() -> void:
	if picked.is_empty():
		return
	_show_step(Step.OPPONENTS, "Fight which team?")
	_clear(opponents)
	if RanchData.BATTLE_MODES[mode].get("challenges", false):
		_show_challenges()
		return
	for team: Array in RanchData.FREE_BATTLE_TEAMS[picked.size()]:
		var button := TeamButton.new(team)
		button.pressed.connect(func() -> void: battle_chosen.emit(picked.duplicate(), team))
		opponents.add_child(button)
	_caption.text = "Click a team to start the battle."


func _show_step(new_step: Step, title: String) -> void:
	step = new_step
	_title.text = title
	pyramid.visible = step == Step.PYRAMID
	fighters.visible = step == Step.FIGHTERS
	_fighter_scroll.visible = fighters.visible
	next_button.visible = step == Step.FIGHTERS
	opponents.visible = step == Step.OPPONENTS


func _clear(cards: Container) -> void:
	for old in cards.get_children():
		cards.remove_child(old)
		old.queue_free()


## The challenge battles held today. Clicking one starts it.
func _show_challenges() -> void:
	_title.text = "Today's challenges"
	var held := Game.challenges_today()
	for challenge in held:
		var refusal := Game.challenge_refusal(challenge)
		var button := Button.new()
		button.custom_minimum_size = Vector2(330.0, 190.0)
		button.focus_mode = Control.FOCUS_NONE
		var enemies: Array = challenge["team"].map(func(id: String) -> String: return id.capitalize())
		var lines := [challenge["name"], ", ".join(enemies), "%d credits" % challenge["money"]]
		if challenge.has("medal"):
			lines.append("%s%s" % [challenge["medal"], " (won)" if Game.medals.has(challenge["id"]) else ""])
		if challenge.get("title", false):
			lines.append("Win to rank up")
		if challenge.get("hard", false):
			lines.append("Very hard")
		if refusal != "":
			lines.append(refusal)
		button.text = "\n".join(lines)
		button.disabled = refusal != ""
		button.pressed.connect(func() -> void: challenge_chosen.emit(picked.duplicate(), challenge))
		opponents.add_child(button)
	_caption.text = "Click a fight to start it." if not held.is_empty() \
			else "No challenge battles today. The calendar (C) shows when they are held."

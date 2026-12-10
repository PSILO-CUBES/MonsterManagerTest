class_name BattleMenu
extends MenuScreen
## Choosing a battle: turn the pyramid and click a kind of battle, pick the fight, then
## bring up to as many of your monsters as it has opponents, which starts the battle. The
## kinds and the teams are listed in ranch_data.gd. The steps on top take you back.

signal battle_chosen(fighters: Array[RaisedMonster], wild: Array)
## A challenge battle was picked: your team and the challenge (challenge_data.gd).
signal challenge_chosen(fighters: Array[RaisedMonster], challenge: Dictionary)

enum Step { PYRAMID, OPPONENTS, FIGHTERS }

## The most monsters you can bring, and the most opponents a fight has.
const TEAM_LIMIT := 3
const STEP_NAMES: Array[String] = ["Battles", "Fight", "Team"]

var pyramid := Pyramid.new(RanchData.BATTLE_MODES)
var step := Step.PYRAMID
## The face of the pyramid that was chosen.
var mode := 0
## Your monsters picked so far, in the order picked. You start in control of the
## first.
var picked: Array[RaisedMonster] = []
## The fight picked: a team of ids, and for a challenge battle the challenge too. You may
## bring as many monsters as it has opponents.
var fight_team: Array = []
var fight_challenge := {}
var limit := 1
## The steps along the top, to go back to one.
var step_buttons: Array[Button] = []

var _title := Label.new()
var _caption := Label.new()
var fighters := HFlowContainer.new()
## Holds the fighters, and scrolls when there are more than fit in one row.
var _fighter_scroll := ScrollContainer.new()
var opponents := HFlowContainer.new()
var _opponent_scroll := ScrollContainer.new()
var next_button := Button.new()
var back_button := Button.new()
## The two ways to control a battle. The one in use stays pressed.
var moba_button := Button.new()
var wasd_button := Button.new()


func _ready() -> void:
	build(0.82)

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
	# The fights scroll, as there are many of them.
	_opponent_scroll.position = Vector2(40.0, 112.0)
	_opponent_scroll.size = Vector2(1200.0, 480.0)
	_opponent_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opponents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opponent_scroll.add_child(opponents)
	_screen.add_child(_opponent_scroll)
	_add_steps()
	_fighter_scroll.position = fighters.position
	_fighter_scroll.size = fighters.size
	_fighter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fighters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fighter_scroll.add_child(fighters)
	_screen.add_child(_fighter_scroll)

	next_button.position = Vector2(490.0, 465.0)
	next_button.size = Vector2(300.0, 56.0)
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.pressed.connect(_start)
	_screen.add_child(next_button)

	_add_label(_caption, 600.0, 18)
	back_button.position = Vector2(550.0, 651.0)
	back_button.size = Vector2(180.0, 48.0)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.text = "Back (Esc)"
	back_button.pressed.connect(back)
	_screen.add_child(back_button)
	_add_control_choice()


## The steps along the top: Battles, Fight, Team. The ones behind you take you back.
func _add_steps() -> void:
	var left := 640.0 - (STEP_NAMES.size() * 156.0 - 6.0) / 2.0
	for i in STEP_NAMES.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, STEP_NAMES[i]]
		button.position = Vector2(left + i * 156.0, 68.0)
		button.size = Vector2(150.0, 36.0)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_go_to.bind(i))
		_screen.add_child(button)
		step_buttons.append(button)


## A step along the top was clicked: only the ones behind this one work.
func _go_to(index: int) -> void:
	if index >= int(step):
		return
	if index == Step.PYRAMID:
		_show_pyramid()
	else:
		_show_opponents()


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


## One step back: from your monsters to the fights, from those to the pyramid, from
## there to the ranch.
func back() -> void:
	match step:
		Step.FIGHTERS:
			_show_opponents()
		Step.OPPONENTS:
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
		_show_opponents()


## The fights to pick from, by how many opponents they have. Clicking one picks it.
func _show_opponents() -> void:
	_show_step(Step.OPPONENTS, "Choose a fight")
	_clear(opponents)
	if RanchData.BATTLE_MODES[mode].get("challenges", false):
		_show_challenges()
		return
	for count in range(1, TEAM_LIMIT + 1):
		var teams: Array = RanchData.FREE_BATTLE_TEAMS.filter(func(team: Array) -> bool:
			return team.size() == count and RanchData.team_rank(team) <= Game.effective_rank())
		if teams.is_empty():
			continue
		_heading("%dv%d" % [count, count])
		for team: Array in teams:
			var button := TeamButton.new(team, team.map(_seen))
			button.fee = RanchData.free_fee(team)
			button.affordable = RanchData.free_fee(team) <= Game.money
			button.disabled = not button.affordable
			button.pressed.connect(_choose_fight.bind(team, {}))
			opponents.add_child(button)
	_caption.text = "Click a fight. You bring as many monsters as it has opponents."


## A title over the cards that follow, on a line of its own.
func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 1180.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color("fff1d6"))
	label.add_theme_color_override("font_shadow_color", RanchArt.INK)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	opponents.add_child(label)


## Whether you have come across a wild monster, by its id: owned, met on a hunt or in a fight.
func _seen(id: String) -> bool:
	var sprite: String = RanchData.FREE_BATTLE_ENEMIES[id]
	return Game.reveal_evolutions or Game.evolution_seen.has(sprite) or Game.evolution_spotted.has(sprite)


## A fight was picked: now your monsters, as many as it has opponents.
func _choose_fight(team: Array, challenge: Dictionary) -> void:
	fight_team = team
	fight_challenge = challenge
	limit = mini(TEAM_LIMIT, team.size())
	if not challenge.is_empty():
		limit = ChallengeData.team_limit(challenge, limit)
	while picked.size() > limit:
		picked.pop_back()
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
	elif picked.size() < limit:
		picked.append(button.monster)
	else:
		button.set_pressed_no_signal(false)
	_refresh_picks()


func _refresh_picks() -> void:
	for button: FighterButton in fighters.get_children():
		button.place = picked.find(button.monster) + 1
		button.queue_redraw()
	var fee: int = RanchData.free_fee(fight_team) if fight_challenge.is_empty() else ChallengeData.fee(fight_challenge)
	var broke: bool = fee > Game.money
	var broken := ChallengeData.team_refusal(fight_challenge, picked) if not fight_challenge.is_empty() else ""
	next_button.disabled = picked.is_empty() or broke or broken != ""
	next_button.text = "Fight!" if picked.is_empty() else "Fight! (%dv%d)" % [picked.size(), fight_team.size()]
	var against: Array = fight_team.map(func(id: String) -> String: return MonsterData.MONSTERS[id]["name"])
	_title.text = "Who fights? Up to %d" % limit
	_caption.text = "Hatch a monster first." if fighters.get_child_count() == 0 \
			else "Against %s. One that gets knocked out ends up hurt." % ", ".join(against)
	var rules := ChallengeData.rule_line(fight_challenge) if not fight_challenge.is_empty() else ""
	if rules != "":
		_caption.text += "
Rules: %s%s" % [rules, "   (not met: %s)" % broken if broken != "" and not picked.is_empty() else ""]


## Starts the fight with the monsters picked.
func _start() -> void:
	if picked.is_empty() or fight_team.is_empty():
		return
	if fight_challenge.is_empty():
		battle_chosen.emit(picked.duplicate(), fight_team)
	else:
		challenge_chosen.emit(picked.duplicate(), fight_challenge)


func _show_step(new_step: Step, title: String) -> void:
	step = new_step
	_title.text = title
	pyramid.visible = step == Step.PYRAMID
	fighters.visible = step == Step.FIGHTERS
	_fighter_scroll.visible = fighters.visible
	next_button.visible = step == Step.FIGHTERS
	opponents.visible = step == Step.OPPONENTS
	_opponent_scroll.visible = opponents.visible
	for i in step_buttons.size():
		step_buttons[i].visible = step != Step.PYRAMID
		# Only the steps behind this one are open to click.
		step_buttons[i].disabled = i >= int(step)


func _clear(cards: Container) -> void:
	for old in cards.get_children():
		cards.remove_child(old)
		old.queue_free()


## The challenge battles held today. Clicking one starts it.
func _show_challenges() -> void:
	_title.text = "Today's challenges"
	var held := Game.challenges_today()
	for challenge in held:
		var entry := ChallengeData.fee(challenge)
		var payout := ChallengeData.reward(challenge)
		var refusal := Game.challenge_refusal(challenge)
		if refusal == "" and Game.money < entry:
			refusal = "Needs %d credits" % entry
		var button := Button.new()
		button.custom_minimum_size = Vector2(330.0, 220.0)
		button.focus_mode = Control.FOCUS_NONE
		var enemies: Array = challenge["team"].map(func(id: String) -> String: return id.capitalize())
		var lines := [challenge["name"], ", ".join(enemies), "Entry %d  |  Win %d credits" % [entry, payout]]
		if ChallengeData.rule_line(challenge) != "":
			lines.append(ChallengeData.rule_line(challenge))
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
		button.pressed.connect(_choose_fight.bind(challenge["team"], challenge))
		opponents.add_child(button)
	_caption.text = "Click a fight to start it." if not held.is_empty() \
			else "No challenge battles today. The calendar (C) shows when they are held."

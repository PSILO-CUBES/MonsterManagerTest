class_name ExpeditionScreen
extends MenuScreen
## An expedition (expedition_data.gd): the monster walks a map to a goal, and at each
## obstacle you pick a careful way or a risky one. Its stat decides if it gets through; a
## slip ends the trip there. Opened over a monster with E on the ranch. It is kept simple
## on purpose: the map is drawn from shapes, ready to be dressed up later.

enum Phase { PICK, WALK, CHOOSE, RESOLVE, DONE }

const FLOOR_Y := 440.0
const START_X := 160.0
const GOAL_X := 1120.0
const SKY := Color("8fd3f4")
const RESOLVE_SPLIT := 0.48
const TWO_STAGE_ACTIONS := [
	"strike", "fell_tree", "levers", "gather", "resonate", "hold_light",
	"brace", "brace_ledge", "brace_slide", "inspect", "converse", "watch_orbs", "meditate",
]
const WATER_ACTIONS := ["hop", "sprint", "wade"]
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

## Who is going, set before open().
var monster: RaisedMonster
var phase := Phase.PICK
var expedition_id := ""
## The trip under way, in full.
var _trip := {}
var beat := 0
## Points earned so far, and how many obstacles were cleared.
var points := 0.0
var cleared := 0
## What the trip did, in lines, once it is over.
var result_lines: Array[String] = []
var rng := RandomNumberGenerator.new()
## Tests set this to 0..1 to decide the roll instead of chance.
var forced_roll := -1.0
var start_buttons: Array[Button] = []
var choice_buttons: Array[Button] = []
var done_button := Button.new()

var _stage := Control.new()
## A trip with a scene (TripScenes) draws it in _view, behind the monster, and what goes in
## front of it and the text over the picture in _front. Both are cut off at the picture.
var _view := Control.new()
var _front := Control.new()
var _figure := Sprite2D.new()
var _depth: Array = []
var _clock := 0.0
var _from_x := START_X
var _to_x := START_X
var _x := START_X
var _y_off := 0.0
var _lift := 0.0
var _sunk := 0.0
var _success := false
var _option := 0
var _pose := "idle"


func _ready() -> void:
	build(0.92)
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	_screen.add_child(_stage)
	for pane: Control in [_view, _front]:
		pane.position = TripArt.FRAME.position
		pane.size = TripArt.FRAME.size
		pane.clip_contents = true
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	_front.draw.connect(_draw_front)
	_stage.add_child(_view)
	_stage.add_child(_figure)
	_stage.add_child(_front)
	for i in 2:
		var button := Button.new()
		button.size = Vector2(380.0, 64.0)
		button.position = Vector2(220.0 + i * 460.0, 560.0)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(choose.bind(i))
		_screen.add_child(button)
		choice_buttons.append(button)
	done_button.text = "Done"
	done_button.size = Vector2(200.0, 52.0)
	done_button.position = Vector2(540.0, 600.0)
	done_button.focus_mode = Control.FOCUS_NONE
	done_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	done_button.pressed.connect(close)
	_screen.add_child(done_button)
	rng.randomize()


## Opens on the trips this monster can take.
func open() -> void:
	phase = Phase.PICK
	expedition_id = ""
	_x = START_X
	_y_off = 0.0
	_lift = 0.0
	_sunk = 0.0
	_clear_start_buttons()
	# The plain trips on the left, the harsh ones on the right.
	var at := {false: 0, true: 0}
	for id in ExpeditionData.ids():
		var harsh := ExpeditionData.is_harsh(id)
		var info := ExpeditionData.trip(id)
		var button := Button.new()
		button.text = "%s  (%s)\n%s" % [info["name"], MonsterData.STAT_LABELS[info["stat"]], info["about"]]
		button.size = Vector2(560.0, 62.0)
		button.position = Vector2(70.0 + (600.0 if harsh else 0.0), 160.0 + at[harsh] * 70.0)
		at[harsh] += 1
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(begin.bind(id))
		_screen.add_child(button)
		start_buttons.append(button)
	_update_buttons()
	visible = true
	_stage.queue_redraw()


func back() -> void:
	if phase == Phase.PICK or phase == Phase.DONE:
		close()


## Starts a trip.
func begin(id: String) -> void:
	if monster == null or not monster.can_expedition():
		return
	expedition_id = id
	_trip = ExpeditionData.trip(id)
	beat = 0
	points = 0.0
	cleared = 0
	result_lines.clear()
	_x = START_X
	_y_off = 0.0
	_lift = 0.0
	_sunk = 0.0
	_walk_to_obstacle()


func current() -> Dictionary:
	return _trip


func obstacle_x(i: int) -> float:
	return START_X + 220.0 + (GOAL_X - START_X - 440.0) * (i + 0.5) / current()["obstacles"].size()


## The chance the option at this index gets through the obstacle it is facing.
func chance_of(option: int) -> float:
	var obstacle: Dictionary = current()["obstacles"][beat]
	var stat: String = current()["stat"]
	return ExpeditionData.chance(stat, monster.stats[stat], obstacle["options"][option]["hard"], monster.stage)


## The monster picks a way across the obstacle in front of it.
func choose(option: int) -> void:
	if phase != Phase.CHOOSE:
		return
	var roll := forced_roll if forced_roll >= 0.0 else rng.randf()
	_success = roll < chance_of(option)
	if _success:
		points += current()["obstacles"][beat]["options"][option]["points"]
		cleared += 1
	_from_x = _x
	_to_x = obstacle_x(beat) + 110.0 if _success else obstacle_x(beat) - 20.0
	_option = option
	_clock = 0.0
	phase = Phase.RESOLVE
	_update_buttons()


func _walk_to_obstacle() -> void:
	_from_x = _x
	_to_x = obstacle_x(beat) - 110.0
	_clock = 0.0
	_y_off = 0.0
	_pose = "walk"
	phase = Phase.WALK
	_update_buttons()


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	match phase:
		Phase.WALK:
			var t := clampf(_clock / 1.0, 0.0, 1.0)
			_x = lerpf(_from_x, _to_x, t)
			_lift = absf(sin(_clock * 9.0)) * 6.0
			_pose = "walk"
			if t >= 1.0:
				_lift = 0.0
				_y_off = 0.0
				_pose = "idle"
				phase = Phase.CHOOSE
				_update_buttons()
		Phase.RESOLVE:
			var t := _resolve_progress()
			_step_resolve(t)
			if t >= 1.0:
				_lift = 0.0
				if _success:
					_y_off = 0.0
				if not _success:
					_finish()
				elif beat + 1 >= current()["obstacles"].size():
					_walk_to_goal()
				else:
					beat += 1
					_walk_to_obstacle()
		Phase.DONE:
			_pose = "happy" if cleared == current()["obstacles"].size() else "hurt"
	_place_figure()
	_stage.queue_redraw()
	_view.queue_redraw()
	_front.queue_redraw()


func _action_kind() -> String:
	if expedition_id == "" or beat >= current()["obstacles"].size():
		return "hop"
	var base := ExpeditionData.base_id(expedition_id)
	var kind: String = current()["obstacles"][beat]["kind"]
	match [base, kind]:
		["windy_canyon", "stones"]: return "hop"
		["windy_canyon", "branches"]: return "dodge"
		["windy_canyon", "river"]: return "sprint"
		["mountain_trek", "slope"]: return "haul" if beat == 2 else "climb"
		["mountain_trek", "river"]: return "wade"
		["moonlit_spring", "orbs"]: return "hold_light" if beat == 2 else "gather"
		["moonlit_spring", "runes"]: return "resonate"
		["logging_camp", "logs"]: return "fell_tree" if beat == 2 else "strike"
		["logging_camp", "boulders"]: return "strike"
		["rockfall_pass", "boulders"]: return "brace_slide" if beat == 2 else "brace"
		["rockfall_pass", "branches"]: return "brace_ledge"
		["ruined_library", "runes"]: return "inspect"
		["ruined_library", "gate"]: return "levers"
		["old_shrine", "gate"]: return "meditate" if beat == 2 else "converse"
		["old_shrine", "orbs"]: return "watch_orbs"
	return "hop"


func _resolve_duration() -> float:
	return 1.25 if _action_kind() in TWO_STAGE_ACTIONS else 1.1


func _resolve_progress() -> float:
	return clampf(_clock / _resolve_duration(), 0.0, 1.0)


func _step_resolve(t: float) -> void:
	var act := _action_kind()
	if act in TWO_STAGE_ACTIONS:
		_step_interact(act, t)
	else:
		_step_crossing(act, t)


func _step_interact(act: String, t: float) -> void:
	var engage_x := obstacle_x(beat) - 64.0
	_y_off = 0.0
	if t < RESOLVE_SPLIT:
		var walk_t := clampf(t / 0.16, 0.0, 1.0)
		_x = lerpf(_from_x, engage_x, walk_t)
		if walk_t < 1.0:
			_pose = "walk"
			_lift = absf(sin(t * 14.0)) * 5.0
			if act == "brace_ledge" and _option == 0:
				_y_off = lerpf(0.0, -22.0, walk_t)
			return
		var p := (t - 0.16) / (RESOLVE_SPLIT - 0.16)
		match act:
			"strike", "fell_tree":
				_pose = "train"
				if _option == 0:
					_x = engage_x + absf(sin(p * 2.0 * PI)) * 14.0
					_lift = absf(sin(p * 2.0 * PI)) * 5.0
				else:
					_x = engage_x + (-10.0 if p < 0.45 else sin((p - 0.45) / 0.55 * PI) * 20.0)
					_lift = sin(p * PI) * 14.0
			"levers":
				_lift = 0.0
				if _option == 0:
					# Step across the three levers along B without punching.
					_y_off = lerpf(-22.0, 22.0, p)
					_x = engage_x + 8.0
					_pose = "idle" if fmod(p * 3.0, 1.0) > 0.45 else "walk"
				else:
					_pose = "train"
					_x = engage_x + maxf(0.0, sin(p * PI)) * 12.0
			"gather":
				_lift = 0.0
				if _option == 0:
					_x = engage_x
					_pose = "happy" if p > 0.72 and _success else "idle"
				else:
					_x = lerpf(engage_x, obstacle_x(beat) - 20.0, minf(p * 1.4, 1.0))
					_pose = "walk" if p < 0.45 else ("cast" if p < 0.85 else "happy")
			"resonate":
				_lift = 0.0
				_x = engage_x
				if _option == 0:
					_pose = "happy" if p > 0.78 and _success else "idle"
				else:
					_pose = "idle" if p < 0.25 else ("cast" if p < 0.75 else "happy")
			"hold_light":
				_lift = 0.0
				if _option == 0:
					_x = engage_x
					_pose = "happy" if p > 0.65 and _success else "idle"
				else:
					_x = lerpf(engage_x, obstacle_x(beat) - 26.0, minf(p * 1.3, 1.0))
					_pose = "cast" if p < 0.75 else "happy"
			"inspect":
				_lift = 0.0
				if _option == 0:
					_x = lerpf(engage_x, obstacle_x(beat) + 18.0, p)
					_pose = "idle" if fmod(p * 3.0, 1.0) > 0.35 else "walk"
				else:
					_x = lerpf(engage_x, obstacle_x(beat) - 10.0, minf(p * 1.6, 1.0))
					_pose = "walk" if p < 0.45 else ("happy" if p > 0.75 and _success else "idle")
			"converse":
				_lift = 0.0
				_x = engage_x
				if _option == 0:
					_pose = "happy" if p > 0.72 else "idle"
				else:
					_x = engage_x + minf(p * 2.0, 1.0) * 14.0
					_pose = "happy" if p > 0.2 else "idle"
			"watch_orbs":
				_lift = 0.0
				if _option == 0:
					_x = engage_x
					_pose = "idle"
				else:
					_x = lerpf(engage_x, obstacle_x(beat) + 10.0, p)
					_y_off = sin(p * TAU) * 14.0
					_pose = "walk"
			"meditate":
				_lift = 0.0
				_x = engage_x
				if _option == 0:
					_pose = "happy" if p > 0.78 and _success else "idle"
				else:
					_x = lerpf(engage_x, obstacle_x(beat) - 24.0, minf(p * 1.4, 1.0))
					_pose = "walk" if p < 0.35 else ("cast" if p < 0.8 else "happy")
			"brace":
				_lift = 0.0
				if _option == 0:
					_pose = "tired"
					_x = engage_x - 12.0 + sin(t * 40.0) * 1.5
				else:
					_pose = "train" if p > 0.45 and p < 0.75 else "idle"
					_x = engage_x + (sin(t * 60.0) * 3.0 if p > 0.45 and p < 0.75 else 0.0)
			"brace_ledge":
				_lift = 0.0
				if _option == 0:
					_y_off = -22.0
					_x = engage_x - 8.0
					_pose = "tired"
				else:
					_x = engage_x + 12.0 + (sin(t * 55.0) * 3.0 if p > 0.4 else 0.0)
					_pose = "tired" if p > 0.4 and p < 0.8 else "idle"
			"brace_slide":
				_lift = 0.0
				if _option == 0:
					_pose = "tired"
					_x = engage_x - 14.0 + sin(t * 35.0) * 2.0
				else:
					_pose = "train"
					_x = engage_x + (14.0 if p < 0.6 else 14.0 + sin((p - 0.6) * 20.0) * 3.0)
		return
	var u := (t - RESOLVE_SPLIT) / (1.0 - RESOLVE_SPLIT)
	if _success:
		if act == "fell_tree" and u < 0.30:
			_x = engage_x
			_lift = 0.0
			_pose = "happy"
			return
		var walk_u := (u - 0.30) / 0.70 if act == "fell_tree" else u
		if act == "levers" and _option == 0:
			_y_off = lerpf(22.0, 0.0, minf(u * 2.5, 1.0))
		elif act == "brace_ledge" and _option == 0:
			_y_off = lerpf(-22.0, 0.0, minf(u * 2.8, 1.0))
		elif act == "watch_orbs" and _option == 1:
			_x = lerpf(obstacle_x(beat) + 10.0, _to_x, u)
			_lift = absf(sin(u * 2.5 * PI)) * 5.0
			_pose = "walk"
			return
		elif act == "inspect":
			var start_walk := obstacle_x(beat) + (18.0 if _option == 0 else -10.0)
			_x = lerpf(start_walk, _to_x, u)
			_lift = absf(sin(u * 2.5 * PI)) * 5.0
			_pose = "walk"
			return
		_x = lerpf(engage_x, _to_x, walk_u)
		_lift = absf(sin(walk_u * 3.0 * PI)) * 5.0
		_pose = "walk"
	else:
		_x = lerpf(engage_x, obstacle_x(beat) - 94.0, minf(u * 2.0, 1.0))
		_lift = sin(minf(u * 1.5, 1.0) * PI) * 10.0 if act in ["strike", "fell_tree", "brace_slide"] else 0.0
		_pose = "hurt"


func _step_crossing(act: String, t: float) -> void:
	_y_off = 0.0
	if _success:
		_x = lerpf(_from_x, _to_x, t)
		match act:
			"hop":
				if _option == 0:
					_lift = absf(sin(t * 3.0 * PI)) * 42.0
					_pose = "walk"
				else:
					_lift = sin(t * PI) * 84.0
					_pose = "happy" if t > 0.25 and t < 0.75 else "walk"
			"dodge":
				if _option == 0:
					# Wait, step, wait, step past each falling branch.
					if t < 0.22:
						_x = _from_x
						_pose = "idle"
						_lift = 0.0
					elif t < 0.50:
						var s1 := (t - 0.22) / 0.28
						_x = lerpf(_from_x, obstacle_x(beat), s1)
						_pose = "walk"
						_lift = absf(sin(s1 * 2.0 * PI)) * 5.0
					elif t < 0.68:
						_x = obstacle_x(beat)
						_pose = "idle"
						_lift = 0.0
					else:
						var s2 := (t - 0.68) / 0.32
						_x = lerpf(obstacle_x(beat), _to_x, s2)
						_pose = "walk"
						_lift = absf(sin(s2 * 2.0 * PI)) * 5.0
				else:
					var ease_t := 1.0 - (1.0 - t) * (1.0 - t)
					_x = lerpf(_from_x, _to_x, ease_t)
					_pose = "walk"
					_lift = absf(sin(t * 14.0)) * 5.0
			"sprint":
				if _option == 0:
					# High path along the cliffside edge.
					_y_off = -sin(t * PI) * 28.0
					_pose = "walk"
					_lift = absf(sin(t * 11.0)) * 5.0
				else:
					var dash_t := 1.0 - (1.0 - t) * (1.0 - t)
					_x = lerpf(_from_x, _to_x, dash_t)
					_pose = "walk"
					_lift = absf(sin(t * 18.0)) * 6.0
			"climb":
				if _option == 0:
					# Slow and steady steps up the ridge (no bouncing).
					var steady := t if t < 0.44 else (0.44 if t < 0.54 else lerpf(0.44, 1.0, (t - 0.54) / 0.46))
					_x = lerpf(_from_x, _to_x, steady)
					_pose = "idle" if t >= 0.44 and t < 0.54 else "walk"
					_lift = 0.0 if _pose == "idle" else absf(sin(t * 12.0)) * 3.0
				else:
					var charge := 1.0 - (1.0 - t) * (1.0 - t)
					_x = lerpf(_from_x, _to_x, charge)
					_pose = "train" if t < 0.6 else "walk"
					_lift = absf(sin(t * 16.0)) * 4.0
			"wade":
				var frozen := expedition_id == "frozen_peak"
				if frozen:
					if _option == 0:
						_pose = "idle" if fmod(t * 3.0, 1.0) > 0.7 else "walk"
						_lift = 0.0
					else:
						var glide := 1.0 - (1.0 - t) * (1.0 - t)
						_x = lerpf(_from_x, _to_x, glide)
						_pose = "happy" if t > 0.2 and t < 0.8 else "walk"
						_lift = 0.0
				elif _option == 0:
					# Step cautiously from stone to stone.
					_pose = "idle" if fmod(t * 3.0, 1.0) > 0.65 else "walk"
					_lift = absf(sin(t * 3.0 * PI)) * 8.0
					_sunk = 2.0
				else:
					_pose = "walk"
					_lift = absf(sin(t * 8.0)) * 3.0
					_sunk = sin(t * PI) * 16.0
			"haul":
				if _option == 0:
					# Climb halfway, rest in tired pose, then finish.
					if t < 0.40:
						_x = lerpf(_from_x, obstacle_x(beat), t / 0.40)
						_pose = "walk"
						_lift = absf(sin(t * 12.0)) * 3.0
					elif t < 0.68:
						_x = obstacle_x(beat)
						_pose = "tired"
						_lift = 0.0
					else:
						_x = lerpf(obstacle_x(beat), _to_x, (t - 0.68) / 0.32)
						_pose = "walk"
						_lift = absf(sin(t * 12.0)) * 3.0
				else:
					_pose = "train" if t < 0.75 else "walk"
					_lift = absf(sin(t * 10.0)) * 3.0
		return
	var u := minf(t * 2.0, 1.0)
	if act in WATER_ACTIONS:
		_x = lerpf(_from_x, _to_x, u)
		_lift = sin(u * PI) * 44.0 if (t < 0.5 and act == "hop") else 0.0
		_sunk = maxf(0.0, t - 0.5) * 2.0 * 50.0
		_pose = "walk" if t < 0.5 else "hurt"
	elif act in ["climb", "haul"]:
		if t < 0.45:
			_x = lerpf(_from_x, obstacle_x(beat), t / 0.45)
			_pose = "tired" if act == "haul" else "walk"
		else:
			_x = lerpf(obstacle_x(beat), _from_x + 20.0, (t - 0.45) / 0.55)
			_pose = "hurt"
		_lift = 0.0
	else:
		_x = lerpf(_from_x, _to_x, u)
		_lift = sin(u * PI) * 10.0 if t < 0.5 else 0.0
		_pose = "walk" if t < 0.35 else "hurt"


func _walk_to_goal() -> void:
	# Past the last obstacle and on to the flag.
	_x = GOAL_X - 60.0
	_finish()


## The trip is over: what it brought home goes into the monster.
func _finish() -> void:
	var exp := current()
	var count: int = exp["obstacles"].size()
	var full := cleared == count
	var gains := ExpeditionData.gains(exp, monster.stage, points, count)
	var costs := ExpeditionData.costs(exp, monster.stage)
	var all := gains.duplicate()
	for stat: String in costs:
		all[stat] = all.get(stat, 0) + costs[stat]
	monster.finish_expedition(all, exp["stat"] if full else "")
	result_lines.clear()
	result_lines.append("Reached the goal!" if full else "Slipped at obstacle %d of %d." % [cleared + 1, count])
	for stat: String in gains:
		result_lines.append("%s +%d" % [MonsterData.STAT_LABELS[stat], gains[stat]])
	for stat: String in costs:
		result_lines.append("%s %d" % [MonsterData.STAT_LABELS[stat], costs[stat]])
	if full:
		result_lines.append("%s IV +1" % MonsterData.STAT_LABELS[exp["stat"]])
	phase = Phase.DONE
	_update_buttons()


func _clear_start_buttons() -> void:
	for button in start_buttons:
		button.queue_free()
	start_buttons.clear()


func _update_buttons() -> void:
	for button in start_buttons:
		button.visible = phase == Phase.PICK
		button.disabled = monster == null or not monster.can_expedition()
	for i in 2:
		choice_buttons[i].visible = phase == Phase.CHOOSE
		if phase == Phase.CHOOSE:
			var option: Dictionary = current()["obstacles"][beat]["options"][i]
			choice_buttons[i].text = "%s\n%d%%%s" % [option["label"], roundi(chance_of(i) * 100.0), "  (risky)" if i == 1 else ""]
	done_button.visible = phase == Phase.DONE
	if close_button != null:
		close_button.visible = phase == Phase.PICK


func _place_figure() -> void:
	if monster == null:
		return
	_figure.visible = phase != Phase.PICK
	var shrink := MonsterShade.fit_shrink(monster.sprite, Vector2(150.0, 150.0))
	var ground_y := TripScenes.ground(expedition_id, _x) if TripScenes.of(expedition_id) != null else FLOOR_Y + 36.0
	var pose := _pose if phase != Phase.CHOOSE else "idle"
	MonsterShade.show_pose(_figure, monster.sprite, Vector2(_x, ground_y + _y_off - _lift + _sunk), pose, _clock, shrink,
			Color(1.0, 1.0, 1.0, 1.0 - _sunk / 90.0), monster.color())


func _draw_stage() -> void:
	if phase == Phase.PICK:
		RanchArt.text(_stage, "Expedition", Vector2(640.0, 60.0), RanchArt.BIG, Color("fff1d6"), RanchArt.INK)
		var note := "%s: pick a trip, one for each tier." % monster.nickname if monster != null else ""
		if monster != null and not monster.can_expedition():
			note = "It has been on a trip at this tier." if monster.stage in ExpeditionData.TIERS else "Only challengers and above go on trips."
		RanchArt.text(_stage, note, Vector2(640.0, 120.0), RanchArt.SMALL, Color("fff1d6"), RanchArt.INK)
		RanchArt.text(_stage, "Plain trips", Vector2(350.0, 150.0), RanchArt.SMALL, Color("fbf236"), RanchArt.INK)
		RanchArt.text(_stage, "Harsh trips: more, but they cost", Vector2(950.0, 150.0), RanchArt.SMALL, Color("ff7a7a"), RanchArt.INK)
		return
	var obstacles: Array = current()["obstacles"]
	RanchArt.text(_stage, _heading(), Vector2(640.0, 60.0), RanchArt.BIG, Color("fff1d6"), RanchArt.INK)
	if TripScenes.of(expedition_id) != null:
		return
	var frame := Rect2(60.0, 110.0, 1160.0, 380.0)
	_stage.draw_rect(frame, SKY)
	# Canyon walls.
	_stage.draw_rect(Rect2(60.0, 110.0, 70.0, 380.0), Color("8a6a4a"))
	_stage.draw_rect(Rect2(1150.0, 110.0, 70.0, 380.0), Color("8a6a4a"))
	_stage.draw_rect(Rect2(60.0, FLOOR_Y + 36.0, 1160.0, 54.0), Color("6a4a30"))
	_stage.draw_rect(Rect2(60.0, FLOOR_Y + 30.0, 1160.0, 10.0), Color("5a8a3a"))
	for i in obstacles.size():
		_draw_obstacle(obstacles[i]["kind"], obstacle_x(i), i < beat or (i == beat and phase == Phase.RESOLVE and _success))
	_draw_flag()
	_draw_hud(_stage, false)


## The progress dots, what is in the way, and the result, over the picture. `boxed` puts
## the first two on plates so they read over a scene.
func _draw_hud(canvas: CanvasItem, boxed: bool) -> void:
	var obstacles: Array = current()["obstacles"]
	if boxed:
		RanchArt.panel(canvas, Rect2(640.0 - 20.0 - obstacles.size() * 17.0 + 17.0, 128.0, 6.0 + obstacles.size() * 34.0, 34.0), Color("2d2438"), Color("8f7a56"), 0.8)
	for i in obstacles.size():
		var done := i < cleared
		canvas.draw_circle(Vector2(640.0 + (i - (obstacles.size() - 1) / 2.0) * 34.0, 145.0), 10.0,
				Color("2d6a2d") if done else Color("222034"))
	if phase == Phase.CHOOSE or phase == Phase.RESOLVE:
		if boxed:
			var width := RanchArt.text_width(obstacles[beat]["text"], RanchArt.SMALL) + 36.0
			RanchArt.panel(canvas, Rect2(640.0 - width / 2.0, 164.0, width, 36.0), Color("2d2438"), Color("8f7a56"), 0.85)
			RanchArt.text(canvas, obstacles[beat]["text"], Vector2(640.0, 189.0), RanchArt.SMALL, Color("fff1d6"), RanchArt.INK)
		else:
			RanchArt.text(canvas, obstacles[beat]["text"], Vector2(640.0, 195.0), RanchArt.SMALL, Color("222034"))
	if phase == Phase.DONE:
		RanchArt.panel(canvas, Rect2(400.0, 215.0, 480.0, 40.0 + 34.0 * result_lines.size()), Color("2d4a3e"), Color("8f7a56"))
		for i in result_lines.size():
			RanchArt.text(canvas, result_lines[i], Vector2(640.0, 248.0 + i * 34.0), RanchArt.SMALL,
					Color("fbf236") if i > 0 else Color("fff1d6"), RanchArt.INK)


func _obstacle_passed(i: int) -> bool:
	if i < beat:
		return true
	if i > beat or phase != Phase.RESOLVE or not _success:
		return false
	var t := _resolve_progress()
	return t >= (RESOLVE_SPLIT if _action_kind() in TWO_STAGE_ACTIONS else 0.65)


## What the canyon needs to know to draw itself.
func _canyon_state() -> Dictionary:
	var xs: Array = []
	var kinds: Array = []
	var passed: Array = []
	for i in current()["obstacles"].size():
		xs.append(obstacle_x(i))
		kinds.append(current()["obstacles"][i]["kind"])
		passed.append(_obstacle_passed(i))
	return {"t": Time.get_ticks_msec() / 1000.0, "x": _x, "y_off": _y_off, "lift": _lift, "sunk": _sunk, "xs": xs, "kinds": kinds,
			"passed": passed, "goal": GOAL_X, "storm": expedition_id == "thunder_plains", "mood": expedition_id,
			"depth": _depth, "beat": beat if phase == Phase.RESOLVE else -1,
			"act_t": _resolve_progress() if phase == Phase.RESOLVE else 0.0, "act_opt": _option,
			"act_kind": _action_kind(), "act_ok": _success}


func _draw_view() -> void:
	var scene := TripScenes.of(expedition_id)
	if phase != Phase.PICK and scene != null:
		_depth.clear()
		_view.draw_set_transform(-TripArt.FRAME.position)
		scene.draw(_view, _canyon_state())


func _draw_front() -> void:
	var scene := TripScenes.of(expedition_id)
	if phase != Phase.PICK and scene != null:
		_front.draw_set_transform(-TripArt.FRAME.position)
		var state := _canyon_state()
		TripArt.flush(_front, state, true)
		scene.draw_front(_front, state)
		_draw_hud(_front, true)


func _heading() -> String:
	return "Expedition" if expedition_id == "" else current()["name"]


func _draw_flag() -> void:
	_stage.draw_rect(Rect2(GOAL_X + 20.0, FLOOR_Y - 90.0, 6.0, 126.0), Color("5a3a20"))
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(GOAL_X + 26.0, FLOOR_Y - 90.0),
			Vector2(GOAL_X + 86.0, FLOOR_Y - 68.0), Vector2(GOAL_X + 26.0, FLOOR_Y - 46.0)]), Color("e8423a"))


## One obstacle, drawn from shapes. `passed` when the monster is over it.
func _draw_obstacle(kind: String, x: float, passed: bool) -> void:
	match kind:
		"stones":
			_stage.draw_rect(Rect2(x - 130.0, FLOOR_Y + 30.0, 260.0, 60.0), Color("3a7ac8"))
			for i in 3:
				_stage.draw_circle(Vector2(x - 80.0 + i * 80.0, FLOOR_Y + 34.0), 24.0, Color("8a8a96"))
				_stage.draw_circle(Vector2(x - 84.0 + i * 80.0, FLOOR_Y + 28.0), 12.0, Color("a8a8b4"))
		"branches":
			for i in 3:
				var top := 235.0 + (i % 2) * 30.0
				var bx := x - 70.0 + i * 70.0
				_stage.draw_rect(Rect2(bx, top, 18.0, FLOOR_Y - top - (30.0 if passed else 60.0 - i * 10.0)), Color("6a4a2a"))
				_stage.draw_circle(Vector2(bx + 9.0, top), 16.0, Color("3a7a2a"))
		"slope":
			_stage.draw_colored_polygon(PackedVector2Array([Vector2(x - 150.0, FLOOR_Y + 36.0), Vector2(x + 40.0, FLOOR_Y - 120.0), Vector2(x + 150.0, FLOOR_Y + 36.0)]), Color("7a6a52"))
			_stage.draw_colored_polygon(PackedVector2Array([Vector2(x + 10.0, FLOOR_Y - 90.0), Vector2(x + 40.0, FLOOR_Y - 120.0), Vector2(x + 70.0, FLOOR_Y - 75.0)]), Color("f2f2f6"))
		"boulders":
			for i in 3:
				var fall := 0.0 if passed else 40.0 * absf(sin(Time.get_ticks_msec() / 400.0 + i * 1.7))
				_stage.draw_circle(Vector2(x - 70.0 + i * 70.0, FLOOR_Y - 30.0 - fall - i * 14.0), 28.0 - i * 3.0, Color("5a5a66"))
				_stage.draw_circle(Vector2(x - 78.0 + i * 70.0, FLOOR_Y - 38.0 - fall - i * 14.0), 10.0, Color("7a7a88"))
		"logs":
			for row in 3:
				for i in 3 - row:
					var spot := Vector2(x - 66.0 + i * 44.0 + row * 22.0, FLOOR_Y + 8.0 - row * 30.0)
					_stage.draw_rect(Rect2(spot, Vector2(40.0, 26.0)), Color("7a4a22"))
					_stage.draw_circle(spot + Vector2(36.0, 13.0), 12.0, Color("c89860"))
		"runes":
			for i in 3:
				var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0 + i)
				_stage.draw_rect(Rect2(x - 80.0 + i * 60.0, FLOOR_Y - 60.0, 44.0, 96.0), Color("6a6a7a"))
				_stage.draw_circle(Vector2(x - 58.0 + i * 60.0, FLOOR_Y - 20.0), 11.0, Color(0.5, 0.7, 1.0, 0.4 + 0.5 * glow))
		"gate":
			_stage.draw_rect(Rect2(x - 70.0, FLOOR_Y - 100.0, 140.0, 136.0), Color("6a6a7a"))
			_stage.draw_rect(Rect2(x - 40.0, FLOOR_Y - 70.0, 80.0, 106.0), Color("3a2a1a") if not passed else Color("1a1a22"))
			_stage.draw_circle(Vector2(x + 24.0, FLOOR_Y - 14.0), 5.0, Color("e8b64a"))
		"orbs":
			for i in 5:
				var t := Time.get_ticks_msec() / 500.0 + i * 1.3
				_stage.draw_circle(Vector2(x - 80.0 + i * 40.0, FLOOR_Y - 60.0 + sin(t) * 30.0), 11.0, Color(0.6, 0.95, 1.0, 0.85))
				_stage.draw_circle(Vector2(x - 80.0 + i * 40.0, FLOOR_Y - 60.0 + sin(t) * 30.0), 18.0, Color(0.6, 0.95, 1.0, 0.25))
		"river":
			var rise := 50.0 + 20.0 * sin(Time.get_ticks_msec() / 250.0)
			_stage.draw_rect(Rect2(x - 130.0, FLOOR_Y + 36.0 - rise, 260.0, rise + 54.0), Color(0.23, 0.48, 0.78, 0.8))

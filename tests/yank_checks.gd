extends SceneTree
# Plays the catching stage through real mouse and key events. Saves screenshots
# when there is a window. Pass "quick" after -- to skip the long wandering run.

var failures := 0
var at := Vector2.ZERO  # cursor, on screen
var down := false
var shots := ""
var game
var hunt

const FREE := 0
const HIDDEN := 1
const ROPED := 2
const TUGGING := 3
const KNOCKED := 4


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/hunt_shots"
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.device = 32
	event.position = to
	event.global_position = to
	event.relative = to - at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	at = to
	root.push_input(event, true)


func _button(pressed: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.device = 32
	event.position = at
	event.global_position = at
	event.button_index = index
	event.pressed = pressed
	if index == MOUSE_BUTTON_LEFT:
		down = pressed
	root.push_input(event, true)


func _click(to: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	_move(to)
	await _frames(2)
	_button(true, index)
	await _frames(2)
	_button(false, index)
	await _frames(2)
	await _settled()


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await _frames(2)
	await _settled()


## Waits until any change of screen is over.
func _settled() -> void:
	while root.get_node("Transition").busy:
		await process_frame


## Holds a key down for a number of frames.
func _hold(code: Key, frames: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			await _frames(frames)
	await _frames(2)


func _screen(world: Vector2) -> Vector2:
	return root.get_canvas_transform() * world


## Looks at a point of the map.
func _look(point: Vector2) -> void:
	hunt._view = point
	await _frames(2)


## Puts a monster somewhere, standing still, and looks at it.
func _place(monster, point: Vector2) -> void:
	monster.state = FREE
	monster.visible = true
	monster.modulate.a = 1.0
	monster.position = hunt.keep_clear(point)
	monster._rest()
	monster._wait = 1000.0
	await _look(monster.position)


## Holds the button and goes round a monster until the rope is on it.
func _circle(monster, radius := 100.0) -> bool:
	_move(_screen(monster.middle() + Vector2(radius, 0)))
	await _frames(2)
	_button(true)
	await _frames(1)
	var done := false
	for i in range(1, 80):
		_move(_screen(monster.middle() + Vector2.from_angle(TAU * i / 40.0) * radius))
		await _frames(1)
		if monster.state == ROPED:
			done = true
			break
	_button(false)
	await _frames(2)
	return done


## Puts a monster somewhere with the rope already on it.
func _rope(monster, point: Vector2) -> void:
	await _place(monster, point)
	monster.hp = monster.max_hp
	monster.rope_up()
	await _frames(1)


## Presses the button on a roped monster and keeps it down.
func _grip(monster) -> void:
	_move(_screen(monster.middle()))
	_button(true)
	await _frames(1)


func _let_go() -> void:
	_button(false)
	await _frames(1)


## Keeps the cursor a distance from the held monster for a while: on the side away
## from where it is heading, or towards it.
func _keep(monster, distance: float, seconds: float, shot := "", towards := false) -> float:
	var spent := 0.0
	# Out to there at an ordinary pace.
	var out: float = (hunt.mouse_world() - monster.middle()).length()
	var angle: float = (monster.position - monster._escape_point()).angle()
	if towards:
		angle += PI
	while spent < seconds and is_instance_valid(monster) and hunt.target == monster:
		spent += 1.0 / 60.0
		out = move_toward(out, distance, 600.0 / 60.0)
		_move(_screen(monster.middle() + Vector2.from_angle(angle) * out))
		await _frames(1)
	return spent


## A monster that does not run, to measure the rope with.
func _still(monster) -> void:
	monster.temper = monster.temper.duplicate()
	monster.temper["speed"] = 0.0


func _visit(ranch) -> void:
	await _key(KEY_H)
	await _click(ranch.globe.places["plains"].get_global_rect().get_center())
	hunt = ranch.hunt
	await _frames(5)
	for monster in hunt.wild():
		monster._wait = 1000.0


func _free_one():
	return hunt.wild().filter(func(m) -> bool: return m.state == FREE)[0]


## Takes hold with the rope at the draining distance, then moves the cursor by a
## vector over a few frames: x away from the monster, y across.
func _trial(monster, spot: Vector2, move: Vector2, frames: int, start := 220.0) -> Dictionary:
	await _rope(monster, spot)
	_still(monster)
	await _grip(monster)
	await _keep(monster, start, 0.8)
	var side: Vector2 = (hunt.mouse_world() - monster.middle()).normalized()
	var way := side * move.x + side.orthogonal() * move.y
	var from: Vector2 = monster.position
	var seen := {"top": 0.0, "lean": 0.0, "dust": 0, "hurt": false, "shot": ""}
	var cursor: Vector2 = hunt.mouse_world()
	for i in 20:
		if i < frames:
			cursor += way / frames
			_move(_screen(cursor))
		await _frames(1)
		seen["top"] = maxf(seen["top"], monster._yank.length())
		seen["lean"] = maxf(seen["lean"], absf(monster.creature.rotation) + (monster.creature.scale - Vector2.ONE).length())
		seen["dust"] = maxi(seen["dust"], monster._dust.size())
		seen["hurt"] = seen["hurt"] or monster.creature.pose == "hurt"
	seen["went"] = (monster.position - from).dot(way.normalized())
	seen["held"] = hunt.target == monster
	await _let_go()
	monster.state = FREE
	monster._wait = 1000.0
	return seen


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	await _visit(ranch)
	var middle := Vector2(2900, 1650)
	var m = hunt.wild()[0]
	for other in hunt.wild().slice(1):
		other.position = hunt.keep_clear(other.position + Vector2(0, 2500))

	var slow: Dictionary = await _trial(m, middle, Vector2(60, 0), 12)
	_check(slow["top"] == 0.0 and slow["lean"] < 0.01, "an ordinary pull is no yank (went %.0f)" % slow["went"])
	var sharp: Dictionary = await _trial(m, middle, Vector2(120, 0), 5)
	_check(sharp["held"] and sharp["top"] > 200.0 and sharp["went"] > slow["went"] + 20.0, "a sharp one jerks it your way (went %.0f, %.0f a second)" % [sharp["went"], sharp["top"]])
	_check(sharp["lean"] > 0.1 and sharp["dust"] > 0 and sharp["hurt"], "it tips, stretches, flinches and kicks up dust (%.2f, %d puffs)" % [sharp["lean"], sharp["dust"]])
	m.state = ROPED
	await _frames(40)
	_check(absf(m.creature.rotation) < 0.01 and m._dust.is_empty(), "then rights itself and the dust settles")
	var side: Dictionary = await _trial(m, middle, Vector2(0, 140), 5)
	_check(side["held"] and side["went"] > 30.0, "a sideways yank drags it sideways (%.0f)" % side["went"])
	var push: Dictionary = await _trial(m, middle, Vector2(-100, 0), 4, 290.0)
	_check(push["top"] == 0.0, "pushing back towards it does not")
	var slack: Dictionary = await _trial(m, middle, Vector2(0, 80), 3, 60.0)
	_check(slack["top"] == 0.0, "nor does flicking a slack rope")

	# Heavier stages.
	var base: Dictionary = m.entry
	var went := {}
	for stage in ["baby", "rookie", "challenger", "master"]:
		m.entry = base.duplicate()
		m.entry["stage"] = stage
		var r: Dictionary = await _trial(m, middle, Vector2(0, 150), 5)
		went[stage] = roundi(r["went"])
	print("sideways yank by stage: ", went)
	_check(went["baby"] > went["rookie"] and went["rookie"] > went["challenger"] and went["challenger"] > went["master"], "each stage up is harder to yank")
	m.entry = base

	# Better ropes, and the limit.
	var basic: Dictionary = hunt.rope
	var ropes := {}
	for strength in [0.6, 1.2, 10.0]:
		hunt.rope = basic.duplicate()
		hunt.rope["yank"] = strength
		ropes[strength] = await _trial(m, middle, Vector2(0, 90), 6)
	print("sideways yank by rope: 0.6 -> %.0f, 1.2 -> %.0f, 10 -> %.0f" % [ropes[0.6]["went"], ropes[1.2]["went"], ropes[10.0]["went"]])
	_check(ropes[1.2]["went"] > ropes[0.6]["went"] + 10.0, "a better rope yanks further")
	_check(ropes[10.0]["top"] <= 600.01 and ropes[10.0]["went"] < 120.0, "never past the limit (%.0f a second, %.0f far)" % [ropes[10.0]["top"], ropes[10.0]["went"]])
	hunt.rope = basic.duplicate()
	hunt.rope["yank"] = 10.0
	# Yank after yank cannot launch it either.
	await _rope(m, middle)
	_still(m)
	await _grip(m)
	await _keep(m, 240.0, 0.8)
	var fastest := 0.0
	var base_angle: float = (hunt.mouse_world() - m.middle()).angle()
	var swing := base_angle
	for i in 90:
		swing = move_toward(swing, base_angle + (0.5 if (i / 6) % 2 == 0 else -0.5), 0.17)
		var before: Vector2 = m.position
		_move(_screen(m.middle() + Vector2.from_angle(swing) * 240.0))
		await _frames(1)
		fastest = maxf(fastest, m.position.distance_to(before) * 60.0)
		if hunt.target != m:
			break
	_check(fastest > 200.0 and fastest < 680.0, "shaken hard it still moves at a limited speed (%.0f)" % fastest)
	await _let_go()
	hunt.rope = basic

	# The rope still breaks when whipped.
	m.state = FREE
	await _rope(m, middle)
	_still(m)
	await _grip(m)
	await _keep(m, 240.0, 0.8)
	var whip: Vector2 = hunt.mouse_world()
	for i in 12:
		if hunt.target == null:
			break
		_move(_screen(whip + Vector2(0, 150.0 if i % 2 == 0 else -150.0)))
		await _frames(1)
	_check(hunt.target == null, "whipping it back and forth breaks it")
	await _let_go()

	# Knocked out halfway through a yank, it stays put.
	await _rope(m, middle)
	_still(m)
	await _grip(m)
	await _keep(m, 240.0, 0.8)
	m.yank(Vector2(0, 100))
	m.hurt(1000.0)
	_check(m._yank == Vector2.ZERO and m.jerk() == 0.0, "a knockout ends the yank")
	await _let_go()
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

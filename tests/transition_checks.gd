extends SceneTree
# Plays through every change of screen from a cold start. Saves screenshots when
# there is a window.

var failures := 0
var shots := ""
var transition


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/transition_shots"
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


func _esc() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = KEY_ESCAPE
		event.keycode = KEY_ESCAPE
		event.pressed = pressed
		root.push_input(event, true)


## Watches a change of screen to its end.
func _watch(label: String, shot := "", during := Callable()) -> Dictionary:
	var seen := {"frames": 0, "worst": 0.0, "bar": false, "paused": true, "backwards": 0, "top": 0.0, "runner": 0.0, "poses": {}}
	var prior := Time.get_ticks_usec()
	var started := prior
	var last := 0.0
	while transition.busy:
		await process_frame
		var now := Time.get_ticks_usec()
		seen["worst"] = maxf(seen["worst"], (now - prior) / 1000.0)
		prior = now
		seen["frames"] += 1
		if transition.busy:
			seen["paused"] = seen["paused"] and paused
		if transition._loading.visible:
			seen["bar"] = true
			if transition._shown < last - 0.0001:
				seen["backwards"] += 1
			last = transition._shown
			seen["top"] = maxf(seen["top"], last)
			seen["runner"] = maxf(seen["runner"], transition._runner.position.x)
			seen["poses"][transition._runner.body.region_rect.position.x] = true
			if shot != "" and last > 0.4 and transition._screen.modulate.a >= 1.0:
				await _shot(shot)
				shot = ""
				prior = Time.get_ticks_usec()
		if during.is_valid() and seen["frames"] == 5:
			during.call()
	seen["ms"] = (Time.get_ticks_usec() - started) / 1000.0
	print("%s: %.0f ms, %d frames, longest %.0f ms%s" % [label, seen["ms"], seen["frames"], seen["worst"], ", bar" if seen["bar"] else ""])
	return seen


func _loaded(seen: Dictionary, what: String) -> void:
	_check(seen["bar"] and seen["top"] >= 1.0 and seen["backwards"] == 0, what + ": the bar fills, never backwards")
	_check(seen["runner"] > 930.0 and seen["poses"].size() >= 3, what + ": the Zygot runs along it (%.0f, %d frames of its walk)" % [seen["runner"], seen["poses"].size()])
	_check(seen["paused"] and not paused and not transition.visible, what + ": the game waits, then carries on")


func _run() -> void:
	await process_frame
	transition = root.get_node("Transition")
	var game = root.get_node("Game")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	_check(transition.busy and transition._screen.modulate.a == 1.0, "starting the game goes straight to the loading screen")
	var seen := await _watch("start", "1_start")
	_loaded(seen, "start")
	var ranch = current_scene
	_check(ranch != null and ranch.name == "Ranch", "and opens the ranch")
	var painter = load("res://scripts/ranch/room_painter.gd")
	var globe_script = load("res://scripts/hunt/globe_menu.gd")
	_check(globe_script._map != null and painter._cache.keys().any(func(k) -> bool: return k.begins_with("island")), "with the ground and globe painted")
	await _frames(20)
	await _shot("2_ranch")
	if ranch.build_mode:
		ranch.toggle_build()
	var data = load("res://data/ranch_data.gd")
	var Raised = load("res://scripts/ranch/raised_monster.gd")
	var team: Array[RaisedMonster] = []
	for entry in ranch.debug_menu.SPAWNS:
		var m = Raised.create_grown(entry)
		if m.battle_refusal() == "" and team.size() < 3:
			team.append(m)
			game.monsters.append(m)
			ranch._arrive(m)
	var wild: Array = data.FREE_BATTLE_ENEMIES.keys().slice(0, 3)

	for round_number in [1, 2]:
		ranch.open_menu(ranch.battle_menu)
		await _frames(3)
		var clock: float = game.ranch_seconds
		ranch.battle_menu.battle_chosen.emit(team, wild)
		# A second pick while loading does nothing.
		seen = await _watch("to battle %d" % round_number, "3_to_battle" if round_number == 1 else "",
				func() -> void: ranch.go_to_battle(team, wild))
		if round_number == 1 and seen["bar"]:
			_loaded(seen, "to battle %d" % round_number)
		else:
			_check(not seen["bar"] and seen["paused"] and not paused and not transition.visible, "to battle %d: cached battle skips the loading bar" % round_number)
		var battle = ranch.battle
		var arenas := root.get_children().filter(func(n) -> bool: return n.scene_file_path == "res://scenes/arena.tscn")
		_check(battle != null and not ranch.visible and arenas.size() == 1, "one battle starts")
		_check(game.ranch_seconds == clock, "no ranch time passed")
		var at: Vector2 = battle.enemies[0].position
		await _frames(60)
		_check(battle.enemies[0].position != at, "the battle runs once you can see it")
		await _shot("4_battle")
		for enemy in battle.enemies.duplicate():
			enemy.receive_hit(100000.0, true)
		await _frames(100)
		var button = battle.hud.get_node("Return")
		button.pressed.emit()
		button.pressed.emit()
		seen = await _watch("back from battle")
		_check(not seen["bar"] and ranch.battle == null and ranch.visible and not paused and ranch.camera.is_current(), "a fade takes you home")
		for m in game.monsters:
			m.injured = false

	ranch.open_menu(ranch.globe)
	await _frames(3)
	ranch.globe.places["plains"].pressed.emit()
	seen = await _watch("to plains", "5_to_plains", _esc)
	if seen["bar"]:
		_loaded(seen, "to plains")
	else:
		_check(seen["paused"] and not paused and not transition.visible, "to plains: cached hunt skips the loading bar")
	var hunt = ranch.hunt
	_check(hunt != null and not ranch.globe.visible and hunt.camera.is_current(), "you arrive, an Esc pressed on the way ignored")
	await _frames(3)
	var wanted: Vector2 = Vector2(640, 360) - hunt.camera.position * (2.0 / 3.0)
	_check(root.get_canvas_transform().origin.distance_to(wanted) < 3.0, "with the view where it should be")
	await _frames(20)
	await _shot("6_plains")
	_esc()
	seen = await _watch("back from plains", "", _esc)
	_check(not seen["bar"] and ranch.hunt == null and ranch.visible and not paused, "and a fade takes you home")
	await _frames(3)
	var mine: float = game.ranch_seconds
	await _frames(30)
	_check(game.ranch_seconds > mine, "where time runs again")
	print("failures: %d" % failures)
	quit()

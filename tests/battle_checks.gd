extends "bag_checks.gd"
# The battle menu, then a 3v3 with each way of controlling it, won and lost.

var battle


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/battle_shots"
	_run()


func _press(control: Control) -> void:
	await _click(control.get_global_rect().get_center())


## From the ranch: picks all three and the first team. Only the one you control acts.
func _start(ranch, wasd: bool) -> void:
	var menu = ranch.battle_menu
	await _key(KEY_F)
	_check(menu.visible and menu.step == 0 and not ranch.hud.visible, "F opens the pyramid")
	await _press(menu.wasd_button if wasd else menu.moba_button)
	_check(game.wasd_controls == wasd, "the controls are picked there")
	menu.pyramid.chosen.emit(0)
	await _frames(3)
	_check(menu.step == 1 and menu.next_button.disabled, "nobody picked yet")
	# The first card is the baby's when it has hatched.
	var cards: Array = menu.fighters.get_children().filter(func(c) -> bool: return not c.disabled)
	for card in cards:
		await _press(card)
	_check(menu.picked.size() == 3 and menu.next_button.text.ends_with("(3v3)"), "three picked")
	await _press(menu.next_button)
	_check(menu.step == 2 and menu.opponents.get_child_count() == load("res://data/ranch_data.gd").FREE_BATTLE_TEAMS[3].size(), "the teams of three are listed")
	await _key(KEY_ESCAPE)
	_check(menu.step == 1 and menu.picked.size() == 3, "Esc goes back and keeps the picks")
	await _press(menu.next_button)
	await _press(menu.opponents.get_child(0))
	await _frames(5)
	battle = ranch.battle
	_check(battle != null and battle.team.size() == 3 and battle.enemies.size() == 3 and not ranch.visible, "a 3v3 starts")
	_hold_still()
	var middle: Vector2 = load("res://scripts/arena_floor.gd").CENTER
	battle.controlled.position = middle + Vector2(-300, 0)
	for i in 3:
		battle.enemies[i].position = middle + Vector2(700, (i - 1) * 90)
	await _frames(60)


func _hold_still() -> void:
	for m in battle.team + battle.enemies:
		if m != battle.controlled:
			m.brain = null
			m.move_intent = Vector2.ZERO


func _finish(ranch) -> void:
	await _frames(90)
	await _shot("end")
	await _press(battle.hud.get_node("Return"))
	await _frames(5)
	_check(ranch.battle == null and ranch.visible and ranch.hud.visible, "back on the ranch")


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
	var spawns: Array = load("res://scripts/ranch/debug_menu.gd").SPAWNS
	for entry in spawns:
		if entry["sprite"] in ["embereen", "keewee", "sealeon"]:
			ranch.spawn_monster(entry)

	await _start(ranch, true)
	var hero = battle.controlled
	for pair in [[KEY_W, Vector2.UP], [KEY_A, Vector2.LEFT], [KEY_S, Vector2.DOWN], [KEY_D, Vector2.RIGHT]]:
		var from: Vector2 = hero.position
		await _hold(pair[0], 20)
		_check((hero.position - from).normalized().dot(pair[1]) > 0.98 and hero.position.distance_to(from) > 20.0, "%s walks" % OS.get_keycode_string(pair[0]))
	await _key(KEY_TAB)
	_check(battle.controlled == battle.team[1], "Tab switches")
	await _key(KEY_1)
	_check(battle.controlled == battle.team[0], "1 switches back")
	_hold_still()
	await _shot("wasd")
	battle.team[1].receive_hit(100000.0, true)
	for enemy in battle.enemies:
		enemy.receive_hit(100000.0, true)
	_check(battle.battle_over and game.monsters.filter(func(m) -> bool: return m.injured).size() == 1, "won: only the knocked out one is hurt")
	await _finish(ranch)
	for m in game.monsters:
		m.injured = false

	await _start(ranch, false)
	hero = battle.controlled
	var stood: Vector2 = hero.position
	await _hold(KEY_D, 20)
	_check(hero.position == stood, "D does not walk with MOBA controls")
	# The battle reads held buttons, which events pushed at the window do not set.
	_move(battle.get_canvas_transform() * (stood + Vector2(200, 0)))
	Input.action_press("move_order")
	await _frames(2)
	Input.action_release("move_order")
	await _frames(150)
	_check(hero.position.x > stood.x + 150.0, "right-click walks: %s to %s" % [stood, hero.position])
	await _hold(KEY_Q, 3)
	_check(hero.state != 0, "Q attacks")
	for fighter in battle.team:
		for other in battle.team:
			other._invulnerable = 0.0
		fighter.receive_hit(100000.0, true)
	_check(battle.battle_over and game.monsters.filter(func(m) -> bool: return m.injured).size() == 3, "lost: all three are hurt")
	await _finish(ranch)
	print("failures: ", failures)
	quit()

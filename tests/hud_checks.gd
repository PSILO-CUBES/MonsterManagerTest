extends "bag_checks.gd"
# The ranch taskbar: Food, Medicine, Broom, Play, Manage.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/hud_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	var hud = ranch.hud
	if ranch.build_mode:
		await _key(KEY_B)
	_check(not hud.play_menu.visible and not hud.manage_menu.visible, "menus start closed")
	await _click(hud.play_button.get_global_rect().get_center())
	_check(hud.play_menu.visible and not hud.manage_menu.visible, "Play opens its list")
	var rect: Rect2 = hud.play_menu.get_global_rect()
	_check(rect.end.y <= hud.play_button.get_global_rect().position.y, "the list sits above the button")
	await _shot("play")
	await _click(hud.manage_button.get_global_rect().get_center())
	_check(hud.manage_menu.visible and not hud.play_menu.visible and not hud.play_button.button_pressed, "Manage swaps it")
	await _shot("manage")
	await _click(Vector2(640.0, 200.0))
	_check(not hud.manage_menu.visible, "a click elsewhere closes it")
	await _click(hud.play_button.get_global_rect().get_center())
	await _key(KEY_ESCAPE)
	_check(not hud.play_menu.visible, "Esc closes it")
	await _click(hud.manage_button.get_global_rect().get_center())
	await _click(hud.calendar_button.get_global_rect().get_center())
	_check(ranch.calendar.visible and not hud.manage_menu.visible, "Calendar opens the calendar and closes the list")
	await _key(KEY_ESCAPE)
	await _click(hud.manage_button.get_global_rect().get_center())
	await _click(hud.build_button.get_global_rect().get_center())
	_check(ranch.build_mode and hud.manage_button.text.begins_with("Done") and hud.play_button.disabled, "Build starts building")
	await _shot("build")
	await _click(hud.manage_button.get_global_rect().get_center())
	_check(not ranch.build_mode and hud.manage_button.text == "Manage" and not hud.play_button.disabled, "the Manage button ends it")
	await _key(KEY_B)
	_check(ranch.build_mode, "B still builds")
	await _key(KEY_B)
	await _click(hud.play_button.get_global_rect().get_center())
	await _click(hud.battle_button.get_global_rect().get_center())
	_check(ranch.battle_menu.visible and not hud.play_menu.visible, "Battle opens the battle menu")
	# Speed and skipping a day.
	await _key(KEY_ESCAPE)
	game.ranch_seconds = 100.0
	var rex = ranch.hud
	_check(rex.speed_button.text == "x1", "speed starts at x1")
	for want in [2, 3, 4, 1]:
		await _click(rex.speed_button.get_global_rect().get_center())
		_check(game.time_speed == want and rex.speed_button.text == "x%d" % want, "speed button goes to x%d" % want)
	game.time_speed = 4
	var before: float = game.ranch_seconds
	await _frames(30)
	_check(game.ranch_seconds - before > 1.5, "x4 runs the clock faster: %.2f" % (game.ranch_seconds - before))
	game.time_speed = 1
	var day: int = game.day()
	rex.skip_day_pressed.emit()
	_check(game.day() == day + 1 and game.day_time_left() > 719.0, "skip day goes to the start of the next day")
	print("failures: ", failures)
	quit(failures)

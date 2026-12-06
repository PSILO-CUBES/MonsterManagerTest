extends "bag_checks.gd"
# The window that shows when a new day starts.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/day_shots"
	_run()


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
	var screen = ranch.day_screen
	_check(not screen.visible, "no window while the day is the same")
	var today: int = game.day()
	ranch.skip_day()
	await _frames(3)
	_check(game.day() == today + 1 and screen.visible and not ranch.hud.visible, "skipping a day opens the window")
	_check(screen.from_day == today and screen.to_day == today + 1, "it knows yesterday and today")
	await _key(KEY_SPACE)
	_check(screen.visible, "a key right away does not skip it unseen")
	await _frames(40)
	_check(screen.slide() > 0.0, "the light slides")
	await _frames(80)
	_check(screen.listed() == 1.0, "the fights are listed")
	await _key(KEY_SPACE)
	_check(not screen.visible and ranch.hud.visible, "a key closes it")
	# Time passing on its own does it too, and a closed window stays shut until the next day.
	game.ranch_seconds += game.day_time_left() + 0.01
	await _frames(3)
	_check(screen.visible, "a day passing on its own opens it")
	await _click(Vector2(640.0, 360.0))
	await _frames(60)
	await _click(Vector2(640.0, 360.0))
	_check(not screen.visible, "a click closes it")
	print("failures: ", failures)
	quit()

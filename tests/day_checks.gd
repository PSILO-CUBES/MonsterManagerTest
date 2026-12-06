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
	var hero = ranch.critters.get_child(0).monster if ranch.critters.get_child_count() > 0 else null
	var spoil = load("res://scripts/ranch/ranch_item.gd")
	ranch.skip_day()
	await _frames(3)
	_check(game.day() == today + 1 and screen.visible and not ranch.hud.visible, "skipping a day opens the window")
	_check(screen.from_day == today and screen.to_day == today + 1, "it knows yesterday and today")
	await _key(KEY_SPACE)
	_check(screen.visible and screen.leaving < 0.0 and screen.calendar_alpha() > 0.0, "a key right away only brings the calendar up")
	await _frames(60)
	_check(screen.slide() > 0.0, "the light slides")
	await _frames(90)
	_check(screen.listed() == 1.0, "the fights are listed")
	await _key(KEY_SPACE)
	_check(screen.visible and screen.leaving >= 0.0, "a key starts the fade out")
	await _frames(40)
	_check(not screen.visible and ranch.hud.visible, "and then it closes")
	# Time passing on its own does it too, and a closed window stays shut until the next day.
	game.ranch_seconds += game.day_time_left() + 0.01
	await _frames(3)
	_check(screen.visible, "a day passing on its own opens it")
	await _click(Vector2(640.0, 360.0))
	await _frames(60)
	_check(screen.title_alpha() == 0.0 or screen.elapsed < 2.4, "the title comes first")
	await _click(Vector2(640.0, 360.0))
	await _click(Vector2(640.0, 360.0))
	await _frames(40)
	_check(not screen.visible, "clicks bring up the calendar and then close it")
	# The night itself.
	var raised = load("res://scripts/ranch/raised_monster.gd")
	var sleeper = ranch.critters.get_child(0).monster
	sleeper.hp = 1.0
	sleeper.pass_night()
	_check(sleeper.hp == sleeper.stats["hp"], "sleeping heals the HP")
	sleeper.enter_station("clinic", Vector2i.ZERO, sleeper.position)
	sleeper.injured = true
	sleeper.pass_night()
	_check(not sleeper.injured and not sleeper.in_station(), "a night at the clinic cures it")
	sleeper.enter_station("post", Vector2i.ZERO, sleeper.position)
	sleeper.pass_night()
	_check(sleeper.hp < sleeper.stats["hp"] * 0.2 and not sleeper.in_station(), "a night of training leaves it worn out")
	game.ranch_seconds += game.day_time_left() + 0.01
	await _frames(3)
	for item in ranch.items.get_children():
		_check(item.kind != "food" or item.spoiled, "food left out goes bad")
	print("failures: ", failures)
	quit()

extends "bag_checks.gd"
# Expeditions: the trip, the bonus on top of training, the IV, once for each tier.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/expedition_shots"
	_run()


func _until(screen, phase: int) -> void:
	for i in 400:
		if screen.phase == phase:
			return
		await process_frame


func _make(stage: String):
	var raised = load("res://scripts/ranch/raised_monster.gd")
	return raised.create_grown({"name": "Mach", "sprite": "mach", "species": "mach", "stage": stage, "color": Color.GRAY})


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
	var screen = ranch.expedition_screen
	var data = load("res://data/expedition_data.gd")
	_check(data.chance(20, 20, "challenger") == 0.5 and data.chance(100, 20, "challenger") == 0.95 and data.chance(0, 90, "challenger") == 0.1, "even stats are even odds, capped either side")
	_check(data.gains(data.EXPEDITIONS["windy_canyon"], "challenger", 3.0, 3)["speed"] == 6 and data.gains(data.EXPEDITIONS["windy_canyon"], "master", 3.0, 3)["speed"] == 10, "careful all the way is the whole reward, more at a higher tier")

	var baby = _make("baby")
	_check(not baby.can_expedition(), "a baby cannot go")
	var mach = _make("challenger")
	_check(mach.can_expedition(), "a challenger can")
	var gains_before: float = mach.trained_gains()["speed"]
	var speed_before: int = mach.stats["speed"]
	var range_before = load("res://data/ranch_data.gd").stat_range("speed", mach.stage_stats["speed"], mach.stage)
	var iv_before: int = mach.iv["speed"]
	screen.monster = mach
	ranch.open_menu(screen)
	await _frames(3)
	_check(screen.visible and screen.phase == 0 and not ranch.hud.visible, "opens on the trips")
	screen.begin("windy_canyon")
	for i in 3:
		await _until(screen, 2)
		_check(screen.phase == 2 and screen.choice_buttons[0].visible, "stops at obstacle %d with a choice" % (i + 1))
		if i == 1:
			await _shot("choose")
		screen.forced_roll = 0.0
		screen.choose(0)
		await _frames(100)
	await _until(screen, 4)
	_check(screen.phase == 4 and screen.cleared == 3 and screen.done_button.visible, "all three cleared, trip over: %s" % [screen.result_lines])
	_check(mach.stats["speed"] >= speed_before + 6 and mach.expeditions == ["challenger"], "the bonus is in the stats: %d to %d" % [speed_before, mach.stats["speed"]])
	_check(mach.iv["speed"] == iv_before + 1 or iv_before == 15, "a full run raises the IV")
	_check(is_equal_approx(mach.trained_gains()["speed"], gains_before), "it uses none of the training")
	var range_after = load("res://data/ranch_data.gd").stat_range("speed", mach.stage_stats["speed"], mach.stage)
	_check(range_after.y - mach.stats["speed"] == range_before.y - speed_before, "the room left to train is the same")
	_check(not mach.can_expedition(), "once for the tier")
	await _shot("done")
	await _key(KEY_ESCAPE)
	_check(not screen.visible and ranch.hud.visible, "Esc leaves when it is over")

	# A slip ends it there, with a smaller reward and no IV.
	var veteran = _make("master")
	screen.monster = veteran
	var iv2: int = veteran.iv["speed"]
	ranch.open_menu(screen)
	await _frames(3)
	screen.begin("windy_canyon")
	await _until(screen, 2)
	screen.forced_roll = 0.0
	screen.choose(0)
	await _frames(100)
	await _until(screen, 2)
	screen.forced_roll = 0.999
	screen.choose(1)
	await _frames(100)
	await _until(screen, 4)
	_check(screen.cleared == 1 and screen.phase == 4 and veteran.iv["speed"] == iv2 and veteran.expeditions == ["master"], "a slip ends it: %s" % [screen.result_lines])
	_check(not veteran.can_expedition(), "and it still uses the tier's trip")
	await _key(KEY_ESCAPE)

	# Reincarnating gives the trips back; saving keeps them.
	var saved = mach.to_save()
	var back = load("res://scripts/ranch/raised_monster.gd").from_save(saved)
	_check(back.expeditions == ["challenger"], "saved with the monster")
	print("failures: ", failures)
	quit()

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
	_check(data.chance("speed", 20, 20, "challenger") == 0.5 and data.chance("speed", 100, 20, "challenger") == 0.95 and data.chance("speed", 0, 90, "challenger") == 0.1 and data.chance("hp", 46, 20, "challenger") == 0.5, "even stats are even odds, capped either side")
	_check(data.gains(data.trip("windy_canyon"), "challenger", 3.0, 3)["speed"] == 6 and data.gains(data.trip("windy_canyon"), "master", 3.0, 3)["speed"] == 10, "careful all the way is the whole reward, more at a higher tier")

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

	# Every trip is made right: a plain one for each stat, a harsh one for each of those.
	var stats: Array = load("res://data/monster_data.gd").STAT_NAMES
	var plain: Array = []
	for id in data.ids():
		var info: Dictionary = data.trip(id)
		var okay: bool = info["stat"] in stats and info["obstacles"].size() == 3 and info["reward"].has(info["stat"])
		for obstacle in info["obstacles"]:
			okay = okay and obstacle["options"].size() == 2 and obstacle["options"][1]["hard"] == obstacle["options"][0]["hard"] + 8 and obstacle["options"][1]["points"] > obstacle["options"][0]["points"]
		for stat in info["costs"]:
			okay = okay and stat in stats and stat != info["stat"]
		_check(okay, "the %s trip is made right" % id)
		if not data.is_harsh(id):
			plain.append(info["stat"])
	plain.sort()
	var every: Array = stats.duplicate()
	every.sort()
	_check(plain == every and data.ids().size() == 14, "one plain trip for each of the 7 stats, and 7 harsh ones")
	var harsh_ok := true
	for id in data.HARSH:
		var h: Dictionary = data.trip(id)
		var b: Dictionary = data.trip(data.HARSH[id]["base"])
		harsh_ok = harsh_ok and h["reward"][h["stat"]] > b["reward"][b["stat"]] and h["costs"].size() == 2 and h["obstacles"][0]["options"][0]["hard"] > b["obstacles"][0]["options"][0]["hard"]
	_check(harsh_ok, "harsh trips give more, cost two stats and are harder")

	# A harsh trip, all the way: the bonus, and what it takes away.
	var hard_one = _make("challenger")
	screen.monster = hard_one
	var before_stats: Dictionary = hard_one.stats.duplicate()
	ranch.open_menu(screen)
	await _frames(3)
	_check(screen.start_buttons.size() == 14, "the pick screen lists all 14")
	await _shot("pick")
	screen.begin("thunder_plains")
	for i in 3:
		await _until(screen, 2)
		screen.forced_roll = 0.0
		screen.choose(0)
		await _frames(100)
	await _until(screen, 4)
	_check(hard_one.stats["speed"] >= before_stats["speed"] + 11 and hard_one.stats["def"] == before_stats["def"] - 3 and hard_one.stats["wis"] == before_stats["wis"] - 3, "a harsh trip gives +11 SPEED and takes 3 DEF and 3 WIS: %s" % [screen.result_lines])
	await _key(KEY_ESCAPE)

	# Y-sorting splits behind/front items around the monster's ground Y in back-to-front order.
	var depth: Array = []
	var order: Array = []
	var state := {"x": 640.0, "depth": depth}
	var my: float = load("res://scripts/ranch/trip_art.gd").ground(640.0)
	var TA = load("res://scripts/ranch/trip_art.gd")
	TA.put(null, state, my + 20.0, func(_c): order.append("front_far"))
	TA.put(null, state, my - 10.0, func(_c): order.append("back"))
	TA.put(null, state, my + 5.0, func(_c): order.append("front_near"))
	TA.put(null, state, my, func(_c): order.append("same"))
	TA.flush(null, state, false)
	TA.flush(null, state, true)
	_check(order == ["back", "same", "front_near", "front_far"], "depth sort draws back-to-front split at monster ground Y: %s" % [order])

	# Every trip scene draws both passes without error and queues depth items.
	for id in data.ids():
		var viewer = _make("challenger")
		screen.monster = viewer
		ranch.open_menu(screen)
		await _frames(1)
		screen.begin(id)
		await _frames(2)
		_check(screen.visible and load("res://scripts/ranch/trip_scenes.gd").of(id) != null, "scene %s renders" % id)
		screen.phase = 0
		await _key(KEY_ESCAPE)

	# Task-matched animations: striking logs/rocks waits to break until impact, then walks past instead of jumping.
	var logger = _make("challenger")
	screen.monster = logger
	ranch.open_menu(screen)
	await _frames(2)
	screen.begin("logging_camp")
	await _until(screen, 2)
	await _shot("logging_camp")
	screen.forced_roll = 0.0
	screen.choose(0)
	await _frames(25)
	var mid_state: Dictionary = screen._canyon_state()
	_check(not mid_state["passed"][0] and screen._pose == "train", "strikes the logs before they break (%s)" % screen._pose)
	await _frames(35)
	var walk_state: Dictionary = screen._canyon_state()
	_check(walk_state["passed"][0] and screen._pose == "walk" and screen._lift < 10.0, "logs break on impact and monster walks past")
	# Finish boulder and giant tree on logging_camp.
	await _until(screen, 2)
	screen.choose(1)
	await _until(screen, 2)
	_check(screen._action_kind() == "fell_tree", "stop 3 of logging camp uses fell_tree (%s)" % screen._action_kind())
	screen.choose(0)
	await _until(screen, 4)
	_check(screen.cleared == 3, "logging camp clears logs, boulder, and giant tree")
	await _key(KEY_ESCAPE)

	# Calm tasks wait/inspect instead of jumping or punching, and haul rests halfway.
	var reader = _make("challenger")
	screen.monster = reader
	ranch.open_menu(screen)
	await _frames(2)
	screen.begin("ruined_library")
	await _until(screen, 2)
	screen.forced_roll = 0.0
	screen.choose(0)
	await _frames(22)
	_check(screen._pose in ["idle", "walk"], "reading runes does not attack (%s)" % screen._pose)
	await _until(screen, 2)
	screen.choose(0)
	await _frames(16)
	_check(screen._pose in ["idle", "walk"] and not is_zero_approx(screen._y_off), "trying levers steps across them (%s, y_off=%.1f)" % [screen._pose, screen._y_off])
	await _until(screen, 2)
	screen.choose(0)
	await _until(screen, 4)
	_check(screen.cleared == 3, "ruined library completes cleanly")
	await _key(KEY_ESCAPE)

	var hiker = _make("challenger")
	screen.monster = hiker
	ranch.open_menu(screen)
	await _frames(2)
	screen.begin("mountain_trek")
	await _until(screen, 2)
	screen.forced_roll = 0.0
	screen.choose(0)
	await _until(screen, 2)
	screen.choose(0)
	await _until(screen, 2)
	screen.choose(0)
	await _frames(35)
	_check(screen._pose == "tired", "hauling pack with rest pauses in tired pose (%s)" % screen._pose)
	await _until(screen, 4)
	_check(screen.cleared == 3, "mountain trek completes cleanly")
	await _key(KEY_ESCAPE)

	for extra_trip in ["moonlit_spring", "rockfall_pass", "old_shrine"]:
		var tester = _make("challenger")
		screen.monster = tester
		ranch.open_menu(screen)
		await _frames(2)
		screen.begin(extra_trip)
		for _s in 3:
			await _until(screen, 2)
			screen.forced_roll = 0.0
			screen.choose(0)
		await _until(screen, 4)
		_check(screen.cleared == 3, "%s completes all task animations" % extra_trip)
		await _key(KEY_ESCAPE)

	# The debug switches.
	var RM = load("res://scripts/ranch/raised_monster.gd")
	RM.unlimited_trips = true
	_check(mach.can_expedition() and not _make("rookie").can_expedition(), "infinite trips: used tiers open again, rookies still cannot")
	RM.unlimited_trips = false
	game.infinite_credits = true
	game.money = 0
	await _frames(3)
	_check(game.money >= 999999, "infinite credits tops up")
	game.infinite_credits = false

	# Reincarnating gives the trips back; saving keeps them.
	var saved = mach.to_save()
	var back = load("res://scripts/ranch/raised_monster.gd").from_save(saved)
	_check(back.expeditions == ["challenger"], "saved with the monster")
	print("failures: ", failures)
	quit()

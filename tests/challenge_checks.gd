extends "bag_checks.gd"
# The calendar screen, challenge battles, medals and rank.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/challenge_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	_check(game.money == 0 and game.rank == 0 and game.monster_limit() == 6, "a new ranch: no bits, rank 0, room for 6")

	# Which fights are held when.
	var d6 := ChallengeData.on(6)
	_check(d6.size() == 1 and d6[0]["id"] == "meadow", "day 6 is the Meadow Match")
	_check(ChallengeData.on(1).is_empty(), "nothing on day 1")
	_check(ChallengeData.on(38).size() == 1 and ChallengeData.on(38)[0]["id"] == "meadow", "it comes round again in year 2")
	_check(ChallengeData.on(30)[0]["id"] == "grand" and ChallengeData.on(30)[0]["rare"], "the big fight is day 30 with a rare medal")
	_check(ChallengeData.in_season("Summer").map(func(c) -> String: return c["id"]) == ["gauntlet", "brawl"], "a season lists its fights by day")

	# Paying out.
	var meadow: Dictionary = ChallengeData.CHALLENGES[0]
	var said: String = game.win_challenge(meadow)
	_check(game.money == 100 and game.medals.has("meadow") and "Meadow Medal" in said, "a win pays and gives the medal: " + said)
	said = game.win_challenge(meadow)
	_check(game.money == 200 and game.medals.size() == 1 and not "Medal" in said, "a second win pays again but the medal counts once")

	# The title match.
	var title: Dictionary = ChallengeData.CHALLENGES[4]
	_check(game.challenge_refusal(title) != "", "the title match needs 3 medals: " + game.challenge_refusal(title))
	game.win_challenge(ChallengeData.CHALLENGES[2])
	game.win_challenge(ChallengeData.CHALLENGES[3])
	_check(game.medals.size() == 3 and game.challenge_refusal(title) == "", "3 medals open it")
	_check(is_equal_approx(ChallengeData.strength_of(title, 0), 0.6) and is_equal_approx(ChallengeData.strength_of(title, 1), 0.9), "it gets stronger with rank")
	said = game.win_challenge(title)
	_check(game.rank == 1 and game.monster_limit() == 7 and "Rank up" in said, "winning it raises rank and room: " + said)
	_check(game.challenge_refusal(title) != "", "the next rank needs 5 medals")
	game.rank = ChallengeData.TITLE_MEDALS.size()
	_check(game.challenge_refusal(title) == "You are the top rank", "nothing past the top rank")
	game.new_ranch()
	_check(game.rank == 0 and game.medals.is_empty() and game.money == 0, "a new ranch starts over")

	# On the ranch.
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	await _key(KEY_B)
	var spawns: Array = load("res://scripts/ranch/debug_menu.gd").SPAWNS
	ranch.spawn_monster(spawns[1])
	var cal = ranch.calendar
	_check(not cal.visible, "the calendar starts closed")
	await _key(KEY_C)
	_check(cal.visible and not ranch.hud.visible, "C opens it")
	_check(cal.season == 0, "on the season it is now")
	await _click(cal.right_button.get_global_rect().get_center())
	_check(cal.season == 1, "> goes to the next season")
	await _click(cal.left_button.get_global_rect().get_center())
	await _click(cal.left_button.get_global_rect().get_center())
	_check(cal.season == 3, "< goes back, round to winter")
	await _shot("calendar")
	await _key(KEY_C)
	_check(not cal.visible and ranch.hud.visible, "C closes it")
	var clock = ranch.hud.clock
	await _click(clock.get_global_rect().get_center())
	_check(cal.visible, "clicking the clock opens it")
	await _key(KEY_ESCAPE)
	_check(not cal.visible, "Esc closes it")

	# The battle menu's Challenge face.
	game.ranch_seconds = 5.0 * RanchData.DAY_SECONDS + 1.0
	_check(game.day() == 6 and game.challenges_today().size() == 1, "set the clock to day 6")
	var menu = ranch.battle_menu
	menu.open()
	menu._choose_mode(1)
	menu.picked.assign([game.monsters.filter(func(m) -> bool: return m.hatched)[0]])
	menu._show_opponents()
	await _frames(3)
	_check(menu.opponents.get_child_count() == 1 and menu.opponents.get_child(0).text.begins_with("Meadow Match"), "today's challenge is listed")
	game.ranch_seconds = 1.0
	menu._show_opponents()
	await _frames(3)
	_check(menu.opponents.get_child_count() == 0 and "No challenge battles" in menu._caption.text, "no fights on day 1")
	game.ranch_seconds = 5.0 * RanchData.DAY_SECONDS + 1.0
	menu._show_opponents()
	await _frames(3)
	var picked: Array[RaisedMonster] = []
	picked.assign(menu.picked)
	menu.close()
	ranch.start_battle(picked, meadow["team"], meadow)
	for i in 40:
		await process_frame
	_check(ranch.battle != null and is_equal_approx(ranch.battle.wild_strength, 0.3), "the battle starts at the challenge's strength")
	ranch._finish_battle(true)
	_check(game.money == 100 and game.medals.has("meadow"), "winning pays: bits %d" % game.money)
	_check(ranch.battle == null and ranch._challenge.is_empty(), "the ranch is back to normal")

	print("failures: ", failures)
	quit(failures)

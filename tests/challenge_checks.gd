extends "bag_checks.gd"
# The calendar screen, challenge battles, medals and rank.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/challenge_shots"
	_run()


func _fight(id: String) -> Dictionary:
	for fight in ChallengeData.CHALLENGES:
		if fight["id"] == id:
			return fight
	return {}


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	_check(game.money == 30 and game.rank == 0 and game.room_used() == 6, "a new ranch: no bits, rank 0, one egg's weight")

	# Which fights are held when.
	var d2 := ChallengeData.on(2)
	_check(d2.size() == 1 and d2[0]["id"] == "meadow", "day 2 has the Meadow Match")
	_check(ChallengeData.on(1).is_empty(), "nothing on day 1")
	_check(ChallengeData.on(34).size() == 1 and ChallengeData.on(34)[0]["id"] == "meadow", "it comes round again in year 2")
	_check(ChallengeData.on(31).any(func(c: Dictionary) -> bool: return c["id"] == "grand" and c["rare"]), "the big fight is day 31 with a rare medal")
	var medalled := ChallengeData.CHALLENGES.filter(func(c: Dictionary) -> bool: return c.has("medal") and not c.get("master", false))
	var ids := {}
	var medal_names := {}
	for fight in ChallengeData.CHALLENGES:
		ids[fight["id"]] = true
		if fight.has("medal"):
			medal_names[fight["medal"]] = true
	_check(medalled.size() == 35 and ids.size() == ChallengeData.CHALLENGES.size(), "35 fights with a medal, all different")
	_check(medal_names.size() == 36, "every medal is its own, the master's too")
	var normal := medalled.filter(func(c: Dictionary) -> bool: return c.get("rank", 0) == 0)
	_check(normal.size() == 12, "12 are open from the start")
	var per_rank := {1: 4, 2: 4, 3: 4, 4: 6, 5: 5}
	for rank: int in per_rank:
		_check(medalled.filter(func(c: Dictionary) -> bool: return c.get("rank", 0) == rank).size() == per_rank[rank], "%d more open at rank %d" % [per_rank[rank], rank])
	for season: String in RanchData.SEASONS:
		var in_season := ChallengeData.in_season(season)
		var days := {}
		for fight in in_season:
			days[fight["day"]] = days.get(fight["day"], 0) + 1
		_check(days.size() >= 3 and days.size() <= 7 and in_season.size() >= 4 and days.values().all(func(n: int) -> bool: return n <= 3),
				"%s: %d fights over %d days" % [season, in_season.size(), days.size()])
	var order := ChallengeData.in_season("Summer").map(func(c: Dictionary) -> int: return c["day"])
	var sorted := order.duplicate()
	sorted.sort()
	_check(order == sorted, "a season lists its fights by day")

	# Entry fees and paying out.
	var meadow: Dictionary = ChallengeData.CHALLENGES[0]
	var baby_challenge := {"team": ["pip"]}
	_check(ChallengeData.fee(baby_challenge) == 15 and ChallengeData.reward(baby_challenge) == 30, "a 1-baby challenge costs 15 and pays 30 (net 15 vs free battle's 5)")
	_check(ChallengeData.fee(meadow) == 30 and ChallengeData.reward(meadow) == 60, "Meadow Match costs 30 and pays 60 (2x entry fee)")
	var said: String = game.win_challenge(meadow)
	_check(game.money == 90 and game.medals.has("meadow") and "Meadow Medal" in said, "a win pays and gives the medal: " + said)
	said = game.win_challenge(meadow)
	_check(game.money == 150 and game.medals.size() == 1 and not "Medal" in said, "a second win pays again but the medal counts once")

	# The title match: medals from any fight count.
	var title := _fight("title_spring")
	_check(game.challenge_refusal(title) != "", "the title match needs 3 medals: " + game.challenge_refusal(title))
	game.win_challenge(_fight("puddle"))
	game.win_challenge(_fight("slime"))
	_check(game.medals.size() == 3 and game.challenge_refusal(title) == "", "3 medals open it")
	_check(is_equal_approx(ChallengeData.training_of(title, 0), 0.4) and is_equal_approx(ChallengeData.training_of(title, 1), 0.52), "it gets stronger with rank")
	said = game.win_challenge(title)
	_check(game.rank == 1 and "Rank up" in said, "winning it raises rank: " + said)
	_check(game.challenge_refusal(title) == "Needs 7 medals (you have 3)", "the next rank needs 7 in all: " + game.challenge_refusal(title))
	_check(ChallengeData.TITLE_MEDALS == [3, 7, 12, 18, 25] and ChallengeData.MASTER_MEDALS == 35, "3, 4, 5, 6 and 7 more, then 10 more")

	# Fights that wait for a rank, and the master challenge.
	# Day 6 of summer holds a rank 3 fight and a rank 4 one: you only see those you can reach.
	game.ranch_seconds = 13.0 * RanchData.DAY_SECONDS + 1.0
	game.rank = 1
	_check(game.challenges_today().is_empty(), "fights above your rank are kept out of sight")
	game.rank = 3
	_check(game.challenges_today().size() == 1, "one shows at rank 3")
	game.rank = 4
	_check(game.challenges_today().size() == 2, "and both at rank 4")
	game.rank = 1
	var gears := _fight("gears")
	_check(game.challenge_refusal(gears) == "Needs rank 3", "a fight can wait for a rank")
	game.rank = 3
	_check(game.challenge_refusal(gears) == "", "and opens with it")
	var master := _fight("master")
	_check(game.challenge_refusal(master) == "Needs rank 5", "the master challenge needs the top rank")
	game.rank = 5
	_check(game.challenge_refusal(master) == "Needs 35 medals (you have 3)", "and 35 medals")
	for fight in medalled:
		game.medals[fight["id"]] = true
	_check(game.challenge_refusal(master) == "", "then it opens")
	_check(game.challenge_refusal(title) == "You are the top rank", "nothing past the top rank")
	game.new_ranch()
	_check(game.rank == 0 and game.medals.is_empty() and game.money == 30, "a new ranch starts over")

	# What you may bring.
	var rooks := load("res://scripts/ranch/raised_monster.gd")
	var kee = rooks.create_grown({"name": "Keewee", "sprite": "keewee", "species": "keewee", "stage": "rookie", "color": Color.GRAY})
	var kee2 = rooks.create_grown({"name": "Keewee", "sprite": "keewee", "species": "keewee", "stage": "rookie", "color": Color.GRAY})
	var no_rules := ChallengeData.CHALLENGES.filter(func(c: Dictionary) -> bool: return not ChallengeData.RULES.has(c["id"]))
	_check(no_rules.all(func(c: Dictionary) -> bool: return c.get("rank", 0) == 0 or c.get("title", false)), "only the first rank and the title matches have no rules")
	_check(ChallengeData.RULES.size() == 24 and ChallengeData.RULES.keys().all(func(id: String) -> bool: return ChallengeData.CHALLENGES.any(func(c: Dictionary) -> bool: return c["id"] == id)), "24 fights have rules, all real")
	var snow := _fight("snow")
	_check(ChallengeData.rule_line(snow) == "Bring only 1" and ChallengeData.team_limit(snow, 3) == 1 and ChallengeData.team_limit(_fight("meadow"), 3) == 3, "a 1v3 takes only one")
	_check(ChallengeData.team_refusal(_fight("deep"), [kee]) == "" and ChallengeData.team_refusal(_fight("fang"), [kee]) == "Challenger only", "tier rules")
	_check(ChallengeData.team_refusal(_fight("spore"), [kee, kee2]) == "All different species" and ChallengeData.team_refusal(_fight("spore"), [kee]) == "", "different species")
	kee.stats["def"] = 12
	kee2.stats["def"] = 1
	_check(ChallengeData.team_refusal(_fight("helm"), [kee]) == "" and ChallengeData.team_refusal(_fight("helm"), [kee, kee2]) != "", "each needs the stat")
	_check(ChallengeData.team_refusal(_fight("gauntlet"), [kee2, kee]) != "" or kee.stats["atk"] >= 25, "one needs the stat")

	# On the ranch.
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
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
	game.rank = 5
	cal.picked_day = 7
	cal._page.queue_redraw()
	await _frames(3)
	await _shot("calendar")
	game.rank = 0
	await _key(KEY_C)
	_check(not cal.visible and ranch.hud.visible, "C closes it")
	var clock = ranch.hud.clock
	await _click(clock.get_global_rect().get_center())
	_check(cal.visible, "clicking the clock opens it")
	await _key(KEY_ESCAPE)
	_check(not cal.visible, "Esc closes it")
	game.rank = 2
	cal.open()
	cal.season = 0
	await _frames(3)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = cal.cell_rect(5).get_center()
	cal._clicked(click)
	_check(cal.picked_day == 5 and cal.fights_on(5).size() > 0, "a click on a day picks it and it has fights")
	click.position = cal.cell_rect(5).get_center()
	cal._clicked(click)
	var that_day: Array = cal.fights_on(5)
	click.position = cal.box_rect(1).get_center()
	cal._clicked(click)
	_check(game.tracked.has(that_day[1]["id"]), "the box of a fight ticks it")
	click.position = cal.row_rect(0).position + Vector2(100.0, 10.0)
	cal._clicked(click)
	_check(not game.tracked.has(that_day[0]["id"]), "a click on the row itself does nothing")
	await _frames(3)
	game.toggle_track(that_day[1]["id"])
	_check(not game.tracked.has(that_day[1]["id"]), "and unticks")
	cal.close()

	# The battle menu's Challenge face.
	game.ranch_seconds = 1.0 * RanchData.DAY_SECONDS + 1.0
	_check(game.day() == 2 and game.challenges_today().size() == 1, "set the clock to day 2")
	var menu = ranch.battle_menu
	menu.open()
	menu._choose_mode(1)
	menu.picked.assign([game.monsters.filter(func(m) -> bool: return m.hatched)[0]])
	menu._show_opponents()
	await _frames(3)
	_check(menu.opponents.get_child_count() == 1 and menu.opponents.get_child(0).text.begins_with("Meadow Match"), "today's challenges are listed")
	game.ranch_seconds = 1.0
	menu._show_opponents()
	await _frames(3)
	_check(menu.opponents.get_child_count() == 0 and "No challenge battles" in menu._caption.text, "no fights on day 1")
	game.ranch_seconds = 1.0 * RanchData.DAY_SECONDS + 1.0
	menu._show_opponents()
	await _frames(3)
	var picked: Array[RaisedMonster] = []
	picked.assign(menu.picked)
	menu.close()
	var money_before_meadow: int = game.money
	ranch.start_battle(picked, meadow["team"], meadow)
	for i in 40:
		await process_frame
	_check(ranch.battle != null and is_equal_approx(ranch.battle.wild_training, 0.0), "the battle starts with the challenge training")
	_check(game.money == money_before_meadow - ChallengeData.fee(meadow), "starting a challenge deducts the entry fee")
	ranch._finish_battle(true)
	_check(game.money == money_before_meadow - ChallengeData.fee(meadow) + ChallengeData.reward(meadow) and game.medals.has("meadow"), "winning pays 2x the fee: bits %d" % game.money)
	_check(ranch.battle == null and ranch._challenge.is_empty(), "the ranch is back to normal")
	# Losing keeps the fee, and being broke blocks entry.
	var before_loss: int = game.money
	ranch.start_battle(picked, meadow["team"], meadow)
	for i in 30:
		await process_frame
	ranch._finish_battle(false)
	_check(game.money == before_loss - ChallengeData.fee(meadow), "losing a challenge keeps the entry fee: %d" % game.money)
	game.money = ChallengeData.fee(meadow) - 1
	ranch.start_battle(picked, meadow["team"], meadow)
	_check(ranch.battle == null, "cannot enter a challenge without the entry fee")

	# Every kind of team can be fought: veterans and legends too.
	game.money = 5000
	for id in ["gears", "wind", "ascent", "master"]:
		var fight := _fight(id)
		picked[0].injured = false
		ranch.start_battle(picked, fight["team"], fight)
		for i in 30:
			await process_frame
		_check(ranch.battle != null and ranch.battle.enemies.size() == fight["team"].size(), "%s starts with its team" % fight["name"])
		ranch._finish_battle(false)
		await _frames(5)

	# Debug "Ignore rank" acts as top rank across challenges, calendar and free battles.
	game.rank = 0
	game.ranch_seconds = 13.0 * RanchData.DAY_SECONDS + 1.0
	_check(game.effective_rank() == 0 and game.challenges_today().is_empty(), "at rank 0, Summer day 6 fights are hidden")
	HuntData.ignore_rank = true
	_check(game.effective_rank() == ChallengeData.TITLE_MEDALS.size(), "ignore_rank raises effective_rank to max")
	_check(game.challenges_today().size() == 2, "ignore_rank shows both rank 3 and rank 4 fights today")
	_check(game.challenge_refusal(gears) == "", "ignore_rank lets you enter rank-gated challenges")
	_check(game.challenge_refusal(master).begins_with("Needs 35 medals"), "master still asks for medals at effective max rank")
	cal.season = 1
	_check(cal.fights_on(6).size() == 2, "calendar shows rank-gated fights when ignore_rank is on")
	menu.open()
	menu._choose_mode(0)
	await _frames(3)
	var free_cards: Array = menu.opponents.get_children().filter(func(n) -> bool: return n is TeamButton)
	_check(free_cards.size() == RanchData.FREE_BATTLE_TEAMS.size(), "ignore_rank shows all free battle teams (%d)" % free_cards.size())
	menu.close()
	HuntData.ignore_rank = false

	print("failures: ", failures)
	quit(failures)

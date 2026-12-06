extends SceneTree
# The summary sheet at the end of a battle.
var failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	for i in 20:
		await process_frame
	var kid = game.monsters[0]
	kid.hatch()
	kid.sprite = "leaf_guardian"
	var fighters: Array[RaisedMonster] = [kid]
	ranch.start_battle(fighters, ["gablino", "shroomie"])
	for i in 30:
		await process_frame
	var battle = ranch.battle
	var summary = battle.hud.summary
	var sum_script = load("res://scripts/battle_summary.gd")
	_check(not summary.visible, "no summary during the fight")
	battle.team[0].dealt = 55.0
	battle.team[0].tanked = 12.0
	_check(sum_script.best_of(battle.team, "dealt") == battle.team[0], "best_of finds the leader")
	_check(sum_script.best_of(battle.team, "healed") == null, "and null when nobody did any")
	battle.reward = 50
	battle.medal_id = "meadow"
	battle.medal_name = "Meadow Medal"
	battle.medals_before = ["pibble"]
	battle.medals_needed = 3
	battle.money_before = 100
	battle._end_battle(true)
	for i in 320:
		await process_frame
	_check(summary.visible, "the summary shows when it is over")
	_check(roundi(summary._money) == 150, "the credits counted up to what you have now")
	_check(summary._stage.size() == 1, "your monster is on the stage")
	_check(summary._landed, "the medal landed in the case")
	_check(not battle.hud.tracker.visible, "the tracker steps aside")
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(get_script().resource_path.get_base_dir() + "/summary_shots/summary.png")
	battle.medal_id = ""
	battle.rank_up_to = 1
	battle.rank_up_lines.assign(["Fights: Gear Grinder, Holy Ground", "Hunting places: Caverns, Volcano", "Shop: Tough Rope, Draining Rope, Strong Cage, Tasty Bait, Temper Analyzer, Cave Radar, Level 2 stations", "Next goal: 7 medals"])
	summary.show_summary(battle, true, "", 100, 50)
	for i in 200:
		await process_frame
	_check(summary._has_rank_up() and summary._rank_a == 1.0, "a title win shows the rank up")
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png(get_script().resource_path.get_base_dir() + "/summary_shots/rank.png")
	print("failures: ", failures)
	quit(failures)

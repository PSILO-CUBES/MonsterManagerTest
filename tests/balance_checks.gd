extends SceneTree
# The battle curve, rolled cage gains, and the training caps.

var failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	await process_frame
	root.get_node("Game").new_ranch()

	_check(MonsterData.effective(50.0) == 50.0 and MonsterData.effective(80.0) == 80.0, "a stat up to 80 counts fully")
	_check(is_equal_approx(MonsterData.effective(120.0), 100.0), "past 80 each point counts half (120 -> 100)")
	_check(MonsterData.damage_for(200.0, 1.0, 40.0) < MonsterData.damage_for(140.0 + 60.0, 1.0, 40.0) + 0.001, "200 attack is worth 140")

	_check(RanchData.gain_range(2) == Vector2i(1, 3) and RanchData.gain_range(4) == Vector2i(2, 6), "cages roll 1~3 and 2~6")
	_check(RanchData.gain_range(6) == Vector2i(3, 9), "HP cages roll in threes")

	var m := RaisedMonster.create_egg({"name": "Zygot", "sprite": "zygot", "color": Color.GRAY})
	m.hatch()
	_check(m.rolled_gain("atk", 2, 0.5) == 2 and m.rolled_gain("atk", 2, 0.0) == 1 and m.rolled_gain("atk", 2, 1.0) == 3, "an empty stat rolls the full range")
	m.stats["atk"] += 5
	_check(m.rolled_gain("atk", 4, 1.0) < 6, "a fuller stat rolls lower at the top")
	m.stats["atk"] = m.stage_stats["atk"] + RanchData.POTENTIAL["baby"]["up"]
	_check(m.rolled_gain("atk", 4, 1.0) == 2, "a full stat only gives the least")

	# The total room: three stats' worth.
	var n := RaisedMonster.create_egg({"name": "Zygot", "sprite": "zygot", "color": Color.GRAY})
	n.hatch()
	for i in 40:
		n.train_rep("post", 1.0, 0.5)
		n.train_rep("spar", 1.0, 0.5)
		n.train_rep("track", 1.0, 0.5)
		n.train_rep("log", 1.0, 0.5)
	_check(n.stage_used_total() <= RanchData.total_room("baby") + 0.01, "all the training stays inside the total (%.1f)" % n.stage_used_total())
	_check(n.stage_used_total() > RanchData.total_room("baby") - 3.0, "and it does fill it up (%.1f)" % n.stage_used_total())
	for stat: String in n.stats:
		_check(n.stage_used(stat) <= RanchData.POTENTIAL["baby"]["up"] + 0.01, "%s stays inside its own room" % stat)

	_check(not HuntData.open({"rank": 3}, 0), "a rank 3 item is shut at rank 0")
	HuntData.ignore_rank = true
	_check(HuntData.open({"rank": 3}, 0), "the debug switch opens it")
	HuntData.ignore_rank = false

	_check(RanchData.free_training(0) == 0.0 and is_equal_approx(RanchData.free_training(3), 0.36) and is_equal_approx(RanchData.free_training(9), 0.6), "free battle training rises with rank, up to 60%")
	var dog := RanchData.trained_stats("fire_dog", "challenger", 1.0)
	_check(dog["atk"] == 14 + 8 + 24 and dog["speed"] == 14 + 8 + 24 and dog["hp"] == 48 + roundi(32 * 2.3), "a fully trained wild one has its top three stats trained: %s" % [dog])
	_check(dog["def"] == 6 + 8 and dog["int"] == 8 + 8 and dog["wis"] == 6 + 8, "and only individual values in the rest")
	_check(RanchData.trained_stats("fire_dog", "challenger", 0.0) == MonsterData.MONSTERS["fire_dog"]["stats"], "none at 0%")

	print("failures: ", failures)
	quit(failures)

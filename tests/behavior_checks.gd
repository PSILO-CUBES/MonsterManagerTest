extends "bag_checks.gd"
# Idle behaviors: who naps, hops, dashes and visits, decided by stats.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/behavior_shots"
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
	var spawns: Array = load("res://scripts/ranch/debug_menu.gd").SPAWNS
	for i in [1, 2, 3, 4]:
		ranch.spawn_monster(spawns[i])
	await _frames(5)
	var by := {}
	for critter in ranch.critters.get_children():
		if critter.monster.hatched:
			by[critter.monster.sprite] = critter
	var fast: Dictionary = by["embereen"]._traits()
	var slow: Dictionary = by["keewee"]._traits()
	var clever: Dictionary = by["sealeon"]._traits()
	var plain: Dictionary = by["lopper"]._traits()
	print("embereen ", fast, " keewee ", slow, " sealeon ", clever, " lopper ", plain)
	_check(fast["lively"] > slow["lively"], "Embereen is livelier than Keewee")
	_check(slow["lazy"] > fast["lazy"], "Keewee is lazier than Embereen")
	_check(clever["social"] > fast["social"], "Sealeon is more social than Embereen")

	# Count what each one does over a long idle stretch.
	var puffed := {}
	var seen := {}
	var last := {}
	for sprite in by:
		seen[sprite] = {}
		last[sprite] = ""
	for i in 5400:
		await process_frame
		for sprite in by:
			if not by[sprite]._dust._puffs.is_empty():
				puffed[sprite] = true
		for sprite in by:
			var c = by[sprite]
			var act: String = c._mood + ("dash" if c._pace > 1.0 else "")
			if act != last[sprite] and act != "":
				seen[sprite][act] = seen[sprite].get(act, 0) + 1
			last[sprite] = act
	print(seen)
	for sprite in by:
		_check(seen[sprite].size() >= 2, "%s did a few different things: %s" % [sprite, seen[sprite]])
	var naps_slow: int = seen["keewee"].get("nap", 0)
	var naps_fast: int = seen["embereen"].get("nap", 0)
	var hops_fast: int = seen["embereen"].get("hop", 0)
	var hops_slow: int = seen["keewee"].get("hop", 0)
	_check(naps_slow >= naps_fast, "Keewee naps at least as often as Embereen (%d vs %d)" % [naps_slow, naps_fast])
	_check(hops_fast >= hops_slow, "Embereen bounces at least as often as Keewee (%d vs %d)" % [hops_fast, hops_slow])
	_check(puffed.size() == by.size(), "every monster kicked up dust: %s" % [puffed.keys()])
	var visits := 0
	for sprite in by:
		visits += seen[sprite].get("visit", 0)
	_check(visits > 0, "somebody went to see a friend")
	print("failures: ", failures)
	quit(failures)

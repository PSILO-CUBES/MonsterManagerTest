extends "bag_checks.gd"
# An egg takes several clicks to hatch and wobbles more as it gets closer.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/egg_shots"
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
	var critter = ranch.critters.get_child(0)
	var egg = critter.egg
	_check(not critter.monster.hatched and egg.progress < 0.02, "starts as an egg")
	var seen := []
	for i in RanchData.EGG_TAPS - 1:
		await _click(_screen(critter.monster.position + Vector2(0.0, -10.0)))
		await _frames(6)
		_check(not critter.monster.hatched and critter.monster.taps == i + 1, "click %d: still an egg" % (i + 1))
		var worst := 0.0
		for f in 90:
			await _frames(1)
			worst = maxf(worst, absf(egg.rotation))
		seen.append(worst)
		print("tap ", i + 1, " progress ", egg.progress, " max tilt ", worst)
	_check(seen[3] > seen[0], "it rocks harder the closer it is (%s)" % [seen])
	await _click(_screen(critter.monster.position + Vector2(0.0, -10.0)))
	await _frames(6)
	_check(critter.monster.hatched, "the last click hatches it")
	print("failures: ", failures)
	quit()

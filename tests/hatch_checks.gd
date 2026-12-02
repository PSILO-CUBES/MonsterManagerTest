extends "bag_checks.gd"


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/hatch_shots"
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
	var tilt := 0.0
	var hop := 0.0
	var tall := 0
	for i in 600:
		await _frames(1)
		tilt = maxf(tilt, absf(critter.egg.rotation))
		hop = maxf(hop, 0.0 - critter.egg.position.y)
		tall += 1 if critter.egg.scale.y > 1.0 else 0
	_check(tilt > 0.05 and tilt < 0.4, "a fresh egg wriggles (%.2f)" % tilt)
	_check(tall > 100 and tall < 500, "and breathes (%d of 600)" % tall)
	for share in [0.1, 0.6, 0.9]:
		critter.monster.brooded = RanchData.EGG_SECONDS * share
		for i in 6:
			await _frames(9)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var at := _screen(critter.monster.position)
				DirAccess.make_dir_recursive_absolute(shots)
				var part := root.get_texture().get_image().get_region(Rect2i(Vector2i(at) - Vector2i(70, 80), Vector2i(140, 130)))
				part.save_png("%s/%d_%d.png" % [shots, int(share * 10), i])
	critter.carried = true
	critter.monster.brooded = RanchData.EGG_SECONDS + 1.0
	await _frames(10)
	_check(not critter.monster.hatched, "not while you carry it")
	critter.carried = false
	await _frames(10)
	_check(critter.monster.hatched, "hatches by itself")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	var start: float = game.ranch_seconds
	game.time_speed = 4
	for i in 4000:
		await _frames(1)
		if game.monsters[0].hatched:
			break
	_check(game.monsters[0].hatched and absf(game.ranch_seconds - start - 120.0) < 2.0, "untouched, after %.0f s" % (game.ranch_seconds - start))
	print("failures: ", failures)
	quit()

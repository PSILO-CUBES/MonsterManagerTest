extends "hunt_checks.gd"
# Saving the ranch and how far you have got, and the Options screen with its resets.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/save_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)

	# What is saved comes back.
	game.reset_collection()
	game.money = 777
	game.rank = 2
	game.medals["first"] = true
	game.upgrades.append("iv_reader")
	game.ranch_seconds = 5000.0
	var grown := RaisedMonster.create_grown(HuntData.entry_of("slimie", "baby"))
	grown.position = Vector2(41.5, -12.0)
	grown.tint = Color("12ab34")
	grown.stats["atk"] += 9
	grown.older_forms.append("zygot")
	game.monsters.append(grown)
	var count: int = game.monsters.size()
	game.save_ranch()
	game.new_ranch()
	_check(game.money == 30 and game.monsters.size() != count, "a new ranch is empty again")
	_check(game.load_ranch(), "the saved ranch opens")
	var back: RaisedMonster = game.monsters.back()
	_check(game.money == 777 and game.rank == 2 and game.medals.has("first") and game.upgrades.has("iv_reader")
			and game.ranch_seconds == 5000.0, "money, rank, medals and upgrades are back")
	_check(game.monsters.size() == count and back.stats["atk"] == grown.stats["atk"] and back.position == grown.position
			and back.tint == grown.tint and back.older_forms == grown.older_forms and back.iv == grown.iv
			and back.hatched and back.sprite == "slimie" and game.stations.size() > 0, "and every monster as it was")

	_check(RanchData.first_column() == 1 and RanchData.last_column() == 8, "the ranch is the size of the saved rank")
	# A save from before the ranch was resized has its stations moved one column over.
	var before: Vector2i = game.stations["pool"]
	game.save_ranch()
	var old_file := FileAccess.open(game.RANCH_PATH, FileAccess.READ)
	var old_data: Dictionary = old_file.get_var()
	old_file.close()
	old_data["version"] = 1
	var old_out := FileAccess.open(game.RANCH_PATH, FileAccess.WRITE)
	old_out.store_var(old_data)
	old_out.close()
	game.load_ranch()
	_check(game.stations["pool"] == before + Vector2i(1, 0), "an old save's stations move to the new layout")
	game.save_ranch()

	# A file that cannot be read starts a new ranch and is kept.
	var bad := FileAccess.open(game.RANCH_PATH, FileAccess.WRITE)
	bad.store_string("not a save")
	bad.close()
	_check(not game.load_ranch() and FileAccess.file_exists(game.RANCH_PATH + ".bad"), "a broken save is put aside")
	DirAccess.remove_absolute(game.RANCH_PATH + ".bad")

	# Starting over.
	game.gems = 55
	game.achievements.append("hatch_egg")
	game.evolution_seen["zygot"] = true
	game.reset()
	_check(game.money == 30 and game.rank == 0 and game.medals.is_empty() and game.gems == 55
			and game.evolution_seen.has("zygot"), "a reset keeps gems, achievements and what you found")
	_check(game.load_ranch() and game.money == 30, "and saves the empty ranch")
	game.money = 5
	game.reset(true)
	_check(game.money == 30 and game.gems == 0 and game.achievements.is_empty() and game.evolution_seen.is_empty(),
			"resetting everything clears those too")

	# The Options screen, from Manage.
	if ranch.build_mode:
		await _key(KEY_B)
	var options = ranch.options_screen
	await _click(ranch.hud.manage_button.get_global_rect().get_center())
	await _click(ranch.hud.options_button.get_global_rect().get_center())
	_check(options.visible and not ranch.hud.visible, "Manage has Options")
	await _shot("1_options")
	var wasd: bool = game.wasd_controls
	await _click(options.controls_button.get_global_rect().get_center())
	_check(game.wasd_controls != wasd, "the controls switch")
	await _click(options.controls_button.get_global_rect().get_center())
	game.money = 321
	await _click(options.reset_button.get_global_rect().get_center())
	_check(game.money == 321 and options.visible and options.reset_button.text.begins_with("Click again"), "one click only asks")
	await _shot("2_asked")
	await _click(options.reset_all_button.get_global_rect().get_center())
	_check(game.money == 321 and options.reset_all_button.text.begins_with("Click again"), "and asks again for the other one")
	await _click(options.reset_button.get_global_rect().get_center())
	await _click(options.reset_button.get_global_rect().get_center())
	_check(game.money == 30, "a second click resets")
	await _frames(30)
	_check(current_scene != ranch and current_scene.hud != null and game.monsters.all(
			func(m: RaisedMonster) -> bool: return not m.hatched), "and the ranch starts over with eggs")
	# Only what the camera shows counts as seen.
	game.reset_collection()
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	ranch = current_scene
	await _frames(20)
	ranch.start_hunt("swamp")
	for i in 600:
		await process_frame
		if ranch.hunt != null:
			break
	var hunt = ranch.hunt
	await _frames(20)
	var sprites := {}
	for monster in hunt.wild():
		sprites[monster.entry["sprite"]] = monster
	var shown: String = sprites.keys()[0]
	var hidden: Array = sprites.keys().filter(func(sprite: String) -> bool: return sprite != shown)
	game.evolution_spotted.clear()
	for monster in hunt.wild():
		monster.position = hunt.camera.position + Vector2(40.0, 30.0) if monster == sprites[shown] else Vector2(hunt.size.x - 5.0, hunt.size.y - 5.0) if hunt.camera.position.x < hunt.size.x / 2.0 else Vector2(5.0, 5.0)
	await _frames(40)
	_check(game.evolution_spotted.has(shown) and hidden.all(func(sprite: String) -> bool: return not game.evolution_spotted.has(sprite)), "in a hunt, only the monsters the camera shows are seen: %s" % [game.evolution_spotted.keys()])
	# Achievements.
	game.reset_collection()
	game.new_ranch()
	game.review_achievements()
	_check(not game.achievements.has("first_catch") and not game.achievements.has("evolve_first"), "nothing is done at the start")
	game.note_catch("glow", "baby")
	_check(game.achievements.has("first_catch") and game.achievements.has("rare_catch") and not game.achievements.has("challenger_catch"), "a catch pays")
	game.count("evolved")
	_check(game.achievements.has("evolve_first"), "an evolution pays")
	for sprite: String in ["embereen", "keewee", "sealeon"]:
		game.evolution_routes["zygot>" + sprite] = true
	game.review_achievements()
	_check(not game.achievements.has("starter_all"), "three of Zygot four are not all")
	game.evolution_routes["zygot>lopper"] = true
	game.review_achievements()
	_check(game.achievements.has("starter_all"), "all four are")
	var gems: int = game.gems
	game.review_achievements()
	_check(game.gems == gems, "and it pays once")
	game.progress["places"] = {}
	for place: String in HuntData.NODES:
		game.note_place(place)
	_check(game.achievements.has("all_places"), "every place visited")
	await _key(KEY_ESCAPE)
	for i in 3:
		await process_frame
	var shelf = current_scene.achievement_screen
	shelf.open()
	await _frames(4)
	await _shot("3_achievements")
	shelf._move(300.0)
	await _frames(4)
	await _shot("4_scrolled")
	_check(shelf._scroll == 300.0, "the list scrolls")
	print("failures: %d" % failures)
	quit()

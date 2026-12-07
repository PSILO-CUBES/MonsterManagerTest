extends "bag_checks.gd"
# The balance fight from the debug menu: picked builds, no fee, and a note of the result.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/buildtest_shots"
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
	var money: int = game.money
	var data = load("res://data/ranch_data.gd")
	var base: Dictionary = load("res://data/monster_data.gd").MONSTERS["fire_dog"]["stats"]
	var glass: Dictionary = data.test_stats("fire_dog", "glass")
	_check(glass["atk"] == base["atk"] + 65 and glass["def"] == base["def"] and glass["hp"] == base["hp"], "a build adds its points to the base stats")
	_check(data.test_stats("fire_dog", "hp+def")["hp"] == base["hp"] + roundi(65 * data.POTENTIAL_SCALE["hp"]), "and HP counts in its own scale")
	ranch.start_build_session()
	await _frames(40)
	_check(ranch.battle != null and ranch.battle.team.size() == 1 and ranch.battle.enemies.size() == 1, "one fighter each side")
	_check(ranch.battle.team[0].stats["atk"] == base["atk"] and ranch.battle.enemies[0].stats["atk"] == base["atk"] + 65, "the first fight is hp+def against atk+spd")
	_check(game.money == money, "and it costs nothing")
	ranch.battle._end_battle(true)
	await _frames(10)
	ranch.battle.return_requested.emit(true)
	await _frames(200)
	_check(ranch.battle != null and ranch.battle.team[0].stats["def"] == base["def"] and ranch.battle.team[0].stats["atk"] == base["atk"] + 65, "the next one is set up on its own: hp+atk against def+spd")
	var note := FileAccess.open("user://build_tests.txt", FileAccess.READ)
	_check(note != null and note.get_as_text().contains("fire_dog | you: hp+def | foe: atk+spd | WON"), "and the first result is noted")
	print("failures: %d" % failures)
	quit(failures)

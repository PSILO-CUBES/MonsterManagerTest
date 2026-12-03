extends "bag_checks.gd"
# The bag listing and releasing ranch monsters.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/release_shots"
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
	ranch.spawn_monster(spawns[1])
	ranch.spawn_monster(spawns[4])
	var owned: int = game.monsters.size()
	_check(owned == 3, "an egg and two grown monsters")
	await _visit(ranch)
	var menu = hunt.bag_menu
	await _click(hunt.bag_button.position + hunt.bag_button.size / 2.0)
	await _frames(3)
	_check(menu.visible and menu.cards.get_child_count() == 2, "the bag lists the two hatched ranch monsters, not the egg")
	var names: Array = menu.cards.get_children().map(func(c) -> String: return c.get_child(0).get_child(0).text)
	_check(names == ["Embereen", "Lopper"], "by name: %s" % str(names))
	var wild_before: int = hunt.wild().size()
	var button: Button = menu.cards.get_child(0).find_child("Release", true, false)
	await _click(button.get_global_rect().get_center())
	_check(game.monsters.size() == owned - 1 and not game.monsters.any(func(m) -> bool: return m.sprite == "embereen"), "releasing frees a ranch slot")
	_check(not menu.visible and hunt.wild().size() == wild_before + 1, "it is out on the hunt")
	var out = hunt.wild().back()
	_check(out.state == KNOCKED and out.entry["sprite"] == "embereen" and out.entry["species"] == "embereen", "knocked out, as Embereen")
	# Home again: its critter is gone.
	var none: Array[RaisedMonster] = []
	ranch._finish_hunt(none)
	await _frames(3)
	_check(ranch.critters.get_child_count() == game.monsters.size(), "the ranch shows the monsters that are left (%d)" % ranch.critters.get_child_count())

	print("failures: ", failures)
	quit(failures)

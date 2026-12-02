extends "hunt_checks.gd"
# The evolution tree menu, through real mouse and key events.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/evo_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	await _key(KEY_B)
	await _shot("0_ranch")
	var menu = ranch.monstropedia
	_check(not menu.visible, "closed to begin with")
	await _key(KEY_M)
	_check(menu.visible and not ranch.hud.visible, "M opens it, over the ranch")
	_check(menu.ids == ["zygot", "tidlet", "slimie"] and menu.selected == 0, "opens on the baby you have")
	_check(menu.tree()["into"].size() == 4, "four evolutions")
	await _shot("1_hidden")
	await _key(KEY_M)
	_check(not menu.visible and ranch.hud.visible, "M closes it")
	await _click(ranch.hud.play_button.get_global_rect().get_center())
	await _click(ranch.hud.monstropedia_button.get_global_rect().get_center())
	_check(menu.visible, "the button opens it")
	await _key(KEY_ESCAPE)
	_check(not menu.visible and ranch.hud != null, "Esc closes it and stays on the ranch")

	# Found out.
	game.evolution_seen["keewee"] = true
	game.evolution_seen["embereen"] = true
	game.evolution_hinted["embereen"] = true
	game.evolution_hinted["keewee"] = true
	game.evolution_known["embereen"] = true
	var wild: Dictionary = HuntData.NODES["plains"]["wild"][0]
	game.monsters.append(RaisedMonster.create_grown(wild))
	await _key(KEY_M)
	_check(menu.found("slimie") and menu.selected == 0, "a second baby is now known")
	await _shot("2_found")
	await _click(menu.right_button.get_global_rect().get_center())
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 2 and menu.tree()["into"].size() == 4, "the arrow shows Slimie four")
	await _shot("3_slimie")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 0, "and round again")
	await _click(menu._picks[2].get_global_rect().get_center())
	_check(menu.selected == 2, "clicking a baby in the strip picks it")
	await _hold(KEY_D, 3)
	_check(menu.selected == 0, "D moves along it, round to the start")
	await _hold(KEY_A, 3)
	_check(menu.selected == 2, "A moves back")
	await _click(menu.all_tab.get_global_rect().get_center())
	_check(menu.all and not menu.left_button.visible and menu.all_tab.button_pressed, "the All trees tab shows every tree")
	await _shot("4_all")
	menu.data = {"zygot": {"name": "Zygot", "into": [{"sprite": "embereen", "name": "Embereen", "how": ""}, {"sprite": "keewee", "name": "Keewee", "how": ""}, {"sprite": "chubby", "name": "Chubby", "how": ""}]},
		"slimie": {"name": "Slimie", "into": [{"sprite": "gablino", "name": "Gablino", "how": ""}, {"sprite": "chubby", "name": "Chubby", "how": ""}, {"sprite": "brainy", "name": "Brainy", "how": ""}]},
		"embereen": {"name": "Embereen", "into": [{"sprite": "sealeon", "name": "Sealeon", "how": ""}]},
		"chubby": {"name": "Chubby", "into": [{"sprite": "shroomie", "name": "Shroomie", "how": ""}]}}
	menu.show_all(true)
	_check(menu._nodes.size() == 9 and menu._arrows.size() == 8, "a shared evolution stands once, with an arrow from each parent")
	await _shot("5_graph")
	menu.data = EvolutionData.TREES
	menu.show_all(true)
	await _click(menu.single_tab.get_global_rect().get_center())
	_check(not menu.all and menu.left_button.visible, "the Monster tab goes back")
	await _click(menu.close_button.get_global_rect().get_center())
	_check(not menu.visible, "Close closes it")
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

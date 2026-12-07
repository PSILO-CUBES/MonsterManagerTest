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
	if ranch.build_mode:
		await _key(KEY_B)
	await _shot("0_ranch")
	var menu = ranch.monstropedia
	_check(not menu.visible, "closed to begin with")
	await _key(KEY_M)
	_check(menu.visible and not ranch.hud.visible, "M opens it, over the ranch")
	_check(menu.ids.slice(0, 10) == ["zygot", "tidlet", "slimie", "puff", "glow", "lizard", "redhorn", "pibble", "fluff", "egg"] and menu.ids.size() == 57 and menu.selected == 0, "opens on the baby you have")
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
	var wild: Dictionary = HuntData.entry_of("slimie", "baby")
	game.monsters.append(RaisedMonster.create_grown(wild))
	await _key(KEY_M)
	_check(menu.found("slimie") and menu.selected == 0, "a second baby is now known")
	await _shot("2_found")
	await _click(menu.right_button.get_global_rect().get_center())
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 2 and menu.tree()["into"].size() == 4, "the arrow shows Slimie four")
	await _shot("3_slimie")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 3 and menu.tree()["into"].size() == 5, "Puff has five")
	await _shot("3_puff")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 4 and menu.tree()["into"].size() == 4, "Glow has four")
	await _shot("3_glow")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 5 and menu.tree()["into"].size() == 5, "Lizard has five")
	await _shot("3_lizard")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 6 and menu.tree()["into"].size() == 5, "Redhorn has five")
	await _shot("3_redhorn")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 7 and menu.tree()["into"].size() == 4, "Pibble has four")
	await _shot("3_pibble")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 8 and menu.tree()["into"].size() == 4, "Fluff has four")
	await _shot("3_fluff")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 9 and menu.tree()["into"].size() == 4, "Egg has four")
	await _shot("3_egg")
	await _click(menu.right_button.get_global_rect().get_center())
	_check(menu.selected == 10 and menu.tree()["name"] == "Embereen" and menu.tree()["before"].size() == 2 and menu.tree()["into"].size() == 3, "then the rookies, with what they grow from and into")
	await _shot("3_rookie")
	menu.select(0)
	await _click(menu._picks[3].get_global_rect().get_center())
	_check(menu.selected == 3, "clicking a baby in the strip picks it")
	await _hold(KEY_D, 3)
	_check(menu.selected == 4, "D moves along it")
	menu.select(56)
	await _hold(KEY_D, 3)
	_check(menu.selected == 0, "and round to the start")
	await _hold(KEY_A, 3)
	_check(menu.selected == 56, "A moves back")
	menu.select(menu.ids.find("sob"))
	_check(menu.tree()["before"].size() == 2 and menu.tree()["into"].size() == 2, "a rookie shows both ends")
	await _shot("3_both_ends")
	menu.select(menu.ids.find("mourner"))
	_check(menu.tree()["name"] == "Mourner" and menu.tree()["before"].any(func(b: Dictionary) -> bool: return b["sprite"] == "sob") and menu.tree()["into"].is_empty(), "a challenger shows its rookie")
	await _shot("3_challenger")
	game.reveal_evolutions = true
	for look in ["gablino", "luna", "croc", "seraph", "slimie"]:
		menu.select(menu.ids.find(look))
		await _shot("6_" + look)
	game.reveal_evolutions = false
	for pair in [["sob", "mourner"], ["chubby", "snoobb"], ["gablino", "crasher"]]:
		var rookie := RaisedMonster.create_grown({"name": pair[0].capitalize(), "sprite": pair[0],
				"species": pair[0], "stage": "rookie", "color": Color.GRAY})
		rookie.lived = rookie.stage_since + RanchData.STAGE_DAYS["rookie"] * RanchData.DAY_SECONDS
		rookie.grow_up()
		_check(rookie.sprite == pair[1] and rookie.stage == "challenger", "%s grows into %s" % pair)
		rookie.lived = rookie.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
		rookie.grow_up()
		_check(rookie.sprite == rookie.root and rookie.stage == "baby", "and %s is then reincarnated" % pair[1])
	var twisted := RaisedMonster.create_grown({"name": "Abomination", "sprite": "abomination",
			"species": "abomination", "stage": "challenger", "color": Color.GRAY})
	twisted.lived = twisted.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
	twisted.grow_up()
	_check(twisted.sprite == "yaldabaoth" and twisted.stage == "master" and twisted.grew_from == "abomination", "Abomination grows into Yaldabaoth")
	twisted.lived = twisted.stage_since + RanchData.STAGE_DAYS["master"] * RanchData.DAY_SECONDS
	var before_legend: String = twisted.grow_up()
	_check(before_legend == "Reincarnated!" and twisted.stage == "baby" and twisted.stage == "baby", "a veteran whose stats are too low starts over: " + before_legend)
	# Brought back up to a veteran with a stat high enough.
	twisted.sprite = "yaldabaoth"
	twisted.species_id = "yaldabaoth"
	twisted.stage = "master"
	twisted.grew_from = "abomination"
	twisted.stats["atk"] = RanchData.LEGEND_STAT
	twisted.stats["int"] = 60
	twisted.stats["speed"] = 40
	twisted.iv["int"] = 12
	twisted.iv["atk"] = 10
	twisted.lived = twisted.stage_since + RanchData.STAGE_DAYS["master"] * RanchData.DAY_SECONDS
	twisted.grow_up()
	_check(twisted.sprite == "serpent" and twisted.stage == "legend", "with a stat that high it grows into the Serpent")
	for from in ["mach"]:
		var hound := RaisedMonster.create_grown({"name": from.capitalize(), "sprite": from,
				"species": from, "stage": "challenger", "color": Color.GRAY})
		hound.stats["atk"] += 30
		hound.stats["speed"] += 30
		hound.battles = 5
		hound.lived = hound.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
		hound.grow_up()
		_check(hound.sprite == "twin_dog" and hound.stage == "master" and hound.grew_from == from, "%s grows into Twin Dog" % from)
	var digger := RaisedMonster.create_grown({"name": "Drillop", "sprite": "drillop",
			"species": "drillop", "stage": "challenger", "color": Color.GRAY})
	digger.stats["atk"] += 30
	digger.stats["hp"] += 60
	digger.lived = digger.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
	digger.grow_up()
	_check(digger.sprite == "sand_bear" and digger.stage == "master", "Drillop grows into Sand Bear")
	var guard := RaisedMonster.create_grown({"name": "Bird Knight", "sprite": "bird_knight",
			"species": "bird_knight", "stage": "challenger", "color": Color.GRAY})
	guard.lived = guard.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
	guard.grow_up()
	_check(guard.stage == "baby" and guard.grew_from == "", "an untrained Bird Knight is neglected and reincarnates")
	var quick := RaisedMonster.create_grown({"name": "Mach", "sprite": "mach",
			"species": "mach", "stage": "challenger", "color": Color.GRAY})
	quick.stats["speed"] += 40
	quick.iv["speed"] = 9
	quick.lived = quick.stage_since + RanchData.STAGE_DAYS["challenger"] * RanchData.DAY_SECONDS
	quick.grow_up()
	_check(quick.sprite == "needle_wyrm", "Mach with speed and the IV grows into Needle Wyrm")
	menu.select(0)
	# Dragged by distances on the screen, whatever size the window is.
	var to_window: Transform2D = root.get_final_transform()
	var middle: Vector2 = menu._window.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = to_window * middle
	Input.parse_input_event(press)
	await process_frame
	for i in 5:
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.position = to_window * (middle + Vector2(-40.0 * (i + 1), 0.0))
		drag.relative = to_window.basis_xform(Vector2(-40.0, 0.0))
		Input.parse_input_event(drag)
		await process_frame
	var let_go := press.duplicate()
	let_go.pressed = false
	let_go.position = to_window * (middle + Vector2(-200.0, 0.0))
	Input.parse_input_event(let_go)
	await process_frame
	var released_at: float = menu._strip.position.x
	await _frames(20)
	_check(released_at < -150.0 and menu._strip.position.x < released_at, "dragging swings the strip, and it slides on")
	_check(menu.selected == 0, "without picking anything")
	await _shot("3_swung")
	await _click(menu.all_tab.get_global_rect().get_center())
	_check(menu.all and not menu.left_button.visible and menu.all_tab.button_pressed, "the All trees tab shows every tree")
	await _shot("4_all")
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * menu._nodes["zygot"]
	Input.parse_input_event(motion)
	for i in 3:
		await process_frame
	_check(menu._traced == "zygot", "the mouse over a monster traces it")
	_check(menu._traced_arrows().size() == 75,   "pointing at a baby traces its arrows, and on from them")
	await _shot("4_trace_baby")
	menu.trace("keewee")
	_check(menu._traced_arrows().size() == 23,   "and at a shared evolution, both ways to it and one on")
	await _shot("4_trace_shared")
	menu.trace("")
	var seen_before: Dictionary = game.evolution_seen.duplicate()
	for sprite: String in menu._nodes:
		game.evolution_seen[sprite] = true
	menu.show_all(true)
	await _shot("4_all_found")
	game.evolution_seen.assign(seen_before)
	menu.show_all(true)
	menu.data = {"zygot": {"name": "Zygot", "into": [{"sprite": "embereen", "name": "Embereen", "how": ""}, {"sprite": "keewee", "name": "Keewee", "how": ""}, {"sprite": "chubby", "name": "Chubby", "how": ""}]},
		"slimie": {"name": "Slimie", "into": [{"sprite": "gablino", "name": "Gablino", "how": ""}, {"sprite": "chubby", "name": "Chubby", "how": ""}, {"sprite": "brainy", "name": "Braindy", "how": ""}]},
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
	game.reset_collection()
	_check(not menu.revealed("croc") and menu._tint("croc") == Color.BLACK, "a monster never seen is a black shape")
	game.spot("croc")
	_check(menu.revealed("croc") and not menu.found("croc") and menu._tint("croc") == menu.SPOTTED, "one seen hunting or fighting is half shown")
	_check(not menu.known({"sprite": "croc", "from": "lizard", "to": "croc"}) and menu.hinted({"sprite": "croc", "from": "lizard", "to": "croc"}), "seen, but the exact way needs that very evolution")
	game.remember("croc", "lizard")
	_check(menu.known({"sprite": "croc", "from": "lizard", "to": "croc"}) and not menu.known({"sprite": "croc", "from": "redhorn", "to": "croc"}), "done from one monster, not from another")
	game.remember("keewee", "zygot")
	game.new_ranch()
	_check(game.evolution_seen.has("zygot") and game.evolution_seen.has("keewee") and game.evolution_routes.has("zygot>keewee"), "what it grew from stays found, through a new ranch")
	game.reset_collection()
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

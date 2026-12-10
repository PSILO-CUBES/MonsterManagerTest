extends "bag_checks.gd"
# Buying modules, plugging them in by dragging, and what they show on a hunt.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/module_shots"
	_run()


func _drag(from: Vector2, to: Vector2, shot := "") -> void:
	_move(from)
	await _frames(2)
	_button(true)
	await _frames(2)
	_move(from.lerp(to, 0.5))
	await _frames(2)
	_move(to)
	await _frames(2)
	if shot != "":
		await _shot(shot)
	_button(false)
	await _frames(2)


func _run() -> void:
	# These count on easy baby Slimies; places have all sorts.
	(func() -> void: load("res://scripts/hunt/hunt.gd").only = "slimie").call_deferred()
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	_check(game.sockets == ["", "", "", ""] and not game.buy_module("hp_analyzer"), "four empty sockets, no credits")
	game.money = 5000
	# High enough a rank for the shop to sell every module.
	game.rank = 5
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	await _key(KEY_P)
	await _click(ranch.shop.tabs["Modules"].get_global_rect().get_center())
	# The headings are not cards.
	var cards := func() -> Array: return ranch.shop._cards.get_children().filter(func(c) -> bool: return c is Button and not c.is_queued_for_deletion())
	_check(cards.call().size() == ModuleData.MODULES.size(), "the shop has a modules tab: %d of %d" % [cards.call().size(), ModuleData.MODULES.size()])
	await _shot("shop")
	for i in ModuleData.MODULES.size():
		await _click(cards.call()[0].get_global_rect().get_center())
		await _frames(2)
	var total := 0
	for each: Dictionary in ModuleData.MODULES.values():
		total += each["price"]
	_check(game.modules.size() == ModuleData.MODULES.size() and game.money == 5000 - total, "bought each once: %s" % [game.modules])
	await _key(KEY_P)

	await _key(KEY_H)
	await _frames(5)
	_check(ranch.globe.visible, "globe open")
	await _shot("globe")
	ranch.globe.modules_pressed.emit()
	await _frames(30)
	var menu = ranch.module_menu
	_check(menu.visible and not ranch.globe.visible and not ranch.hud.visible, "module menu over the globe")
	var half: Vector2 = menu.KEY / 2.0
	await _shot("menu_empty")
	await _drag(menu.place_of("hp_analyzer") + half, menu.socket_at(0) + Vector2(half.x + 30.0, 12.0), "menu_drag")
	_check(game.sockets[0] == "hp_analyzer" and menu.held == "", "dragged into socket 1")
	await _frames(13)
	await _shot("menu_spark")
	await _drag(menu.place_of("iv_analyzer") + half, menu.socket_at(1) + half)
	await _click(menu.tabs["radar"].get_global_rect().get_center())
	_check(menu.in_drawer() == ModuleData.MODULES.keys().filter(func(id) -> bool: return ModuleData.MODULES[id]["type"] == "radar"), "radar tab: %s" % [menu.in_drawer()])
	await _drag(menu.place_of("baby_radar") + half, menu.socket_at(2) + half)
	_check(game.sockets == ["hp_analyzer", "iv_analyzer", "baby_radar", ""], "three in: %s" % [game.sockets])
	await _drag(menu.place_of("hp_analyzer") + half, menu.socket_at(1) + half)
	_check(game.sockets == ["iv_analyzer", "hp_analyzer", "baby_radar", ""], "two swap: %s" % [game.sockets])
	await _drag(menu.place_of("cave_radar") + half, menu.socket_at(0) + half)
	_check(game.sockets[0] == "cave_radar" and not game.sockets.has("iv_analyzer"), "replaces the one there")
	await _drag(menu.place_of("cave_radar") + half, Vector2(640, 400))
	_check(game.sockets[0] == "", "dragged out")
	await _frames(40)
	_move(menu.place_of("baby_radar") + half)
	await _frames(3)
	await _shot("menu_full")
	await _key(KEY_ESCAPE)
	_check(not menu.visible and ranch.globe.visible and not ranch.hud.visible, "Esc goes back to the globe")
	await _key(KEY_ESCAPE)
	_check(not ranch.globe.visible and ranch.hud.visible, "and then to the ranch")
	ranch.hud.modules_pressed.emit()
	await _frames(3)
	await _key(KEY_ESCAPE)
	_check(not menu.visible and not ranch.globe.visible and ranch.hud.visible, "from Manage it goes back to the ranch")

	ranch.start_hunt("plains")
	await _frames(10)
	hunt = ranch.hunt
	var wild = hunt.wild()[0]
	_move(hunt.on_screen(wild.middle()))
	await _frames(3)
	_check(hunt.pointed_at() != null, "points at a monster")
	_check(hunt.panel.reading(wild, "hp") == "%d/%d" % [int(wild.max_hp), int(wild.max_hp)] and hunt.panel.reading(wild, "stage") == "???" \
			and hunt.panel.reading(wild, "iv") == "???", "only HP is known")
	_check(hunt.panel.found().size() >= 8, "the baby radar finds them: %d" % hunt.panel.found().size())
	await _shot("hunt_some")
	game.sockets.assign(["iv_analyzer", "stage_analyzer", "temper_analyzer", "cave_radar"])
	await _frames(3)
	_check(hunt.panel.found().is_empty() and hunt.panel.reading(wild, "stage") == "Baby" and hunt.panel.reading(wild, "temper") == "Easy", "other modules, other readings")
	await _shot("hunt_other")
	game.sockets.fill("")
	await _frames(3)
	await _shot("hunt_none")
	var iv: Dictionary = wild.entry["iv"].duplicate()
	hunt.grab(wild)
	_check(hunt.caught[0].iv == iv, "caught with the IVs it had")
	print("failures: ", failures)
	quit()

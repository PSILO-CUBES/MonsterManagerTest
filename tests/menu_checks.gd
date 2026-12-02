extends "bag_checks.gd"
# Every full-screen menu on the ranch: its key or opener, its Back or Close button,
# Esc, and that only one is open at a time. With --shots, a picture of each.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/menu_shots"
	_run()


func _button_of(node: Node) -> Button:
	for child in node.find_children("*", "Button", true, false):
		if child.is_visible_in_tree() and (child.text.begins_with("Back") or child.text.begins_with("Close")):
			return child
	return null


func _run() -> void:
	await process_frame
	seed(5)
	game = root.get_node("Game")
	game.new_ranch()
	game.money = 5000
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	var menus := {
		"battle": [ranch.battle_menu, KEY_F, ranch.open_battle_menu],
		"globe": [ranch.globe, KEY_H, ranch.open_globe],
		"monstropedia": [ranch.monstropedia, KEY_M, ranch.open_monstropedia],
		"calendar": [ranch.calendar, KEY_C, ranch.open_calendar],
		"shop": [ranch.shop, KEY_P, ranch.open_shop],
		"achievements": [ranch.achievement_screen, KEY_NONE, ranch.open_achievements],
		"modules": [ranch.module_menu, KEY_NONE, ranch.open_modules],
	}
	var others := func(menu) -> bool:
		return menus.values().all(func(row: Array) -> bool: return row[0] == menu or not row[0].visible)
	for name: String in menus:
		var menu = menus[name][0]
		var key: Key = menus[name][1]
		_move(Vector2(1275, 400))
		if key != KEY_NONE:
			await _key(key)
			_check(menu.visible and not ranch.hud.visible and others.call(menu), name + ": its key opens it")
			await _key(key)
			_check(not menu.visible and ranch.hud.visible, name + ": and closes it")
		menus[name][2].call()
		await _frames(60)
		_check(menu.visible and not ranch.hud.visible and ranch._menu_open(), name + ": opens")
		await _shot(name)
		for wrong in [KEY_F, KEY_H, KEY_M, KEY_C, KEY_P]:
			if wrong != key:
				await _key(wrong)
		_check(menu.visible and others.call(menu), name + ": the keys of the others do nothing")
		await _click(_button_of(menu).get_global_rect().get_center())
		_check(not menu.visible and ranch.hud.visible, name + ": its button closes it")
		menus[name][2].call()
		await _key(KEY_ESCAPE)
		_check(not menu.visible and ranch.hud.visible and not ranch._menu_open(), name + ": Esc closes it")

	# The two that go back to the globe.
	for pair in [[Vector2(1174, 681), ranch.module_menu], [Vector2(106, 681), ranch.belt_menu]]:
		await _key(KEY_H)
		await _click(pair[0])
		_check(pair[1].visible and not ranch.globe.visible and not ranch.hud.visible, "opens from the globe")
		_move(Vector2(1275, 400))
		await _frames(60)
		await _shot("from_globe_" + ("modules" if pair[1] == ranch.module_menu else "belt"))
		await _key(KEY_ESCAPE)
		_check(not pair[1].visible and ranch.globe.visible and not ranch.hud.visible, "and goes back to it")
		await _key(KEY_ESCAPE)
		_check(not ranch.globe.visible and ranch.hud.visible, "then to the ranch")
	print("failures: ", failures)
	quit()

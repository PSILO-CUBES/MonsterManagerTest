extends "bag_checks.gd"
# Credits, starter stations, stock, buying and upgrading.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/shop_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	_check(game.owned == ["post", "pool", "shrine", "clinic"] and game.stored_stations().is_empty(), "starts with four stations, all placed: %s" % [game.stations])
	_check(game.stock["food"] == 5 and game.stock["medicine"] == 2, "starts with supplies")
	_check(not game.buy_supply("food"), "cannot buy with no credits")
	_check(game.for_sale("garden") and not game.for_sale("post") and game.for_sale("post2") and not game.for_sale("garden2"), "shop lists new stations and only owned upgrades")
	game.money = 1000
	_check(game.buy_station("garden") and game.stored_stations().has("garden") and game.money == 850, "buys a station")
	game.place_station("post", Vector2i(1, 0))
	_check(game.buy_station("post2") and not game.owned.has("post") and game.owned.has("post2") and not game.is_placed("post"), "upgrade replaces the old one")
	_check(game.buy_supply("food") and game.stock["food"] == 6, "buys food")
	_check(game.use_supply("medicine") and game.use_supply("medicine") and not game.use_supply("medicine"), "stock runs out")
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	await _key(KEY_P)
	_check(ranch.shop.visible and ranch._menu_open(), "P opens the shop")
	await _key(KEY_P)
	_check(not ranch.shop.visible, "P closes it")
	ranch.drop_item("medicine", Vector2.ZERO)
	_check(game.stock["medicine"] == 0, "no medicine left stays zero")
	print("failures: ", failures)
	quit()

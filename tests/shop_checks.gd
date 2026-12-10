extends "bag_checks.gd"
# Credits, starter stations, stock, buying and upgrading.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/shop_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	game.rank = 5
	# The ranch grows with the rank: 8 free cells at first, 18 at the top, the rest locked.
	var free_cells := func(rank: int) -> int:
		game.rank = rank
		return HexGrid.all_hexes().filter(func(h: Vector2i) -> bool: return not HexGrid.is_platform(h)).size()
	_check(free_cells.call(0) == 8 and free_cells.call(3) == 14 and free_cells.call(5) == 22, "the ranch has 8 free cells, 22 at the top rank")
	game.rank = 0
	_check(HexGrid.locked_hexes().size() == 14 and HexGrid.is_on_ranch(Vector2i(3, 0)) and HexGrid.is_on_ranch(Vector2i(8, 1))
			and not HexGrid.is_on_ranch(Vector2i(2, 0)) and not HexGrid.is_on_ranch(Vector2i(9, 1)), "at the start six columns are open and the rest locked")
	_check(game.placement_problem("post", Vector2i(0, 0)) != "" and game.placement_problem("post", Vector2i(5, 0)) != "" and game.placement_problem("post", Vector2i(3, 1)) == "",
			"nothing goes on a locked tile or the platform")
	game.rank = 5
	# The stations: level 2 lowers another stat than level 1, sizes are 5 at most and rare when big.
	var lowered := func(id: String) -> String:
		for stat: String in RanchData.STATIONS[id]["gains"]:
			if RanchData.STATIONS[id]["gains"][stat] < 0:
				return stat
		return ""
	var different := true
	for id: String in ["pool", "garden", "post", "log", "spar", "track", "shrine"]:
		different = different and lowered.call(id) != lowered.call(id + "2") and lowered.call(id + "2") != ""
	_check(different, "each level 2 station lowers a different stat from its level 1")
	var fives := 0
	var biggest := 0
	for id: String in RanchData.STATIONS:
		var size: int = RanchData.STATIONS[id]["shape"].size()
		biggest = maxi(biggest, size)
		fives += 1 if size == 5 else 0
	_check(biggest == 5 and fives == 1, "the biggest station is 5 cells and there is one of them")
	_check(RanchData.STATIONS.has("nest2") and RanchData.STATIONS.has("clinic2") and RanchData.STATIONS["nest2"]["rest"] > RanchData.STATIONS["nest"]["rest"]
			and RanchData.STATIONS["clinic2"]["heal"] < RanchData.STATIONS["clinic"]["heal"], "Nest and Clinic have a level 2 that is better")
	game.money = 0
	_check(game.owned == ["post", "pool", "shrine", "clinic"] and game.stored_stations().is_empty(), "starts with four stations, all placed: %s" % [game.stations])
	_check(game.stock["food"] == 5 and game.stock["medicine"] == 2, "starts with supplies")
	_check(not game.buy_supply("food"), "cannot buy with no credits")
	_check(game.for_sale("garden") and not game.for_sale("post") and game.for_sale("post2") and not game.for_sale("garden2"), "shop lists new stations and only owned upgrades")
	game.money = 1000
	_check(game.buy_station("garden") and game.stored_stations().has("garden") and game.money == 850, "buys a station")
	game.place_station("post", Vector2i(1, 0))
	_check(game.buy_station("post2") and game.owned.has("post") and game.owned.has("post2") and game.is_placed("post"), "level 2 is bought alongside level 1, which stays placed")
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
	var owner = load("res://scripts/ranch/raised_monster.gd").create_grown({"name": "Keewee", "sprite": "keewee", "species": "keewee", "stage": "rookie", "color": Color.GRAY})
	owner.iv = {"atk": 3}
	var shows := func() -> bool: return str(load("res://scripts/ranch/monster_card.gd").monster_rows(owner, "")).contains("(iv 3)")
	_check(not shows.call(), "IVs are hidden without the IV Reader")
	game.money = 600
	game.rank = 3
	await _key(KEY_P)
	await _frames(5)
	await _shot("ranch_tab")
	var reader: Button = ranch.shop._cards.get_children().filter(func(c: Node) -> bool: return c.get("upgrade") == "iv_reader")[0]
	await _click(reader.get_global_rect().get_center())
	await _frames(5)
	_check(game.upgrades == ["iv_reader"] and game.money == 0 and shows.call(), "buying the IV Reader shows them")
	_check(not game.buy_upgrade("iv_reader"), "it is bought only once")
	await _shot("ranch_tab_owned")
	await _key(KEY_P)
	ranch.drop_item("medicine", Vector2.ZERO)
	_check(game.stock["medicine"] == 0, "no medicine left stays zero")
	print("failures: ", failures)
	quit()

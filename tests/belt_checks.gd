extends "bag_checks.gd"
# Ropes, cage, baits, the tool belt, and sleep bait on a hunt.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/belt_shots"
	DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _home(ranch) -> void:
	hunt.leave()
	var started := Time.get_ticks_msec()
	while (ranch.hunt != null or root.get_node("Transition").busy) and Time.get_ticks_msec() - started < 20000:
		await process_frame


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	game.money = 100000
	_check(not game.buy_gear("steel_rope") and not game.buy_gear("rare_lure"), "better gear waits for the rank")
	game.money = 0
	game.rank = 2
	_check(game.belt == HuntData.START_BELT and not game.buy_gear("tough_rope"), "starts with the basics, no credits no gear")
	_check(game.gear_for("rope") == ["basic_rope"] and game.gear_for("bait") == ["food"], "lists the basics")
	game.money = 5000
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)

	# Plain gear: the cage comes back.
	ranch.start_hunt("plains")
	await _frames(10)
	hunt = ranch.hunt
	var wild = hunt.wild()[0]
	_check(hunt.rope["drain"] == 3.3 and wild._sight_of("food") == 360.0, "plain rope and food")
	hunt.place_cage(hunt.camera.position)
	hunt.drop_food(hunt.camera.position)
	_check(hunt.cage.baited, "food baits the cage")
	hunt.shut_cage(wild)
	hunt.grab_cage()
	_check(hunt.cage == null, "a basic cage comes back to you")
	await _home(ranch)

	await _key(KEY_P)
	await _click(ranch.shop.tabs["Hunting"].get_global_rect().get_center())
	_check(ranch.shop._cards.get_child_count() == 7, "seven things for sale: %d" % ranch.shop._cards.get_child_count())
	await _shot("shop")
	for i in 6:
		await _click(ranch.shop._cards.get_child(0).get_global_rect().get_center())
		await _frames(2)
	await _click(ranch.shop._cards.get_child(0).get_global_rect().get_center())
	await _click(ranch.shop._cards.get_child(0).get_global_rect().get_center())
	_check(game.sleep_bait == 200 and game.money == 5000 - 300 * 3 - 600 - 600 - 200 - 1000, "sleep bait refills by 100: %d, %d" % [game.sleep_bait, game.money])
	_check(game.belt == {"rope": "silk_rope", "cage": "roomy_cage", "bait": "tasty_bait"}, "bought gear is on: %s" % [game.belt])
	game.belt["rope"] = "draining_rope"
	game.belt["cage"] = "strong_cage"
	await _key(KEY_P)

	await _key(KEY_H)
	await _frames(5)
	await _shot("globe")
	await _click(ranch.globe.belt_button.get_global_rect().get_center())
	var menu = ranch.belt_menu
	_check(menu.visible and not ranch.globe.visible and not ranch.hud.visible, "belt opens from the globe")
	_move(Vector2(640, 600))
	await _frames(3)
	await _shot("belt")
	await _click(menu.socket_at("rope"))
	_check(menu.opened == "rope" and game.gear_for("rope") == ["tough_rope", "draining_rope", "silk_rope"], "the list leaves out the basic rope")
	_move(menu.row_at(0).get_center())
	await _frames(3)
	await _shot("belt_rope")
	await _click(menu.row_at(0).get_center())
	_check(game.belt["rope"] == "tough_rope" and menu.opened == "", "equips the tough rope")
	await _click(menu.socket_at("bait"))
	_move(menu.row_at(1).get_center())
	await _frames(3)
	await _shot("belt_bait")
	await _key(KEY_ESCAPE)
	_check(menu.visible and menu.opened == "", "Esc closes the list")
	await _click(menu.socket_at("bait"))
	await _click(menu.row_at(1).get_center())
	_check(game.belt["bait"] == "sleep_bait", "equips sleep bait")
	await _key(KEY_ESCAPE)
	_check(not menu.visible and ranch.globe.visible and not ranch.hud.visible, "then goes back to the globe")
	await _key(KEY_ESCAPE)
	_check(not ranch.globe.visible and ranch.hud.visible, "and the ranch")

	ranch.start_hunt("plains")
	await _frames(10)
	hunt = ranch.hunt
	wild = hunt.wild()[0]
	_check(hunt.rope["drain"] == 4.0 and hunt.rope["reach"] == 560.0 and wild._sight_of("sleep_bait") == 180.0, "tough rope and sleep bait")
	for other in hunt.wild().duplicate():
		if other != wild:
			hunt._remove(other)
	hunt.place_cage(hunt.camera.position + Vector2(200, 0))
	wild.position = hunt.keep_clear(hunt.camera.position + Vector2(-100, 60))
	wild._rest()
	var before: int = game.sleep_bait
	hunt.drop_food(hunt.camera.position)
	_check(game.sleep_bait == before - 1, "one is used up")
	_check(not hunt.cage.baited and hunt.food.get_child_count() == 1, "sleep bait stays out of the cage")
	for i in 1800:
		if wild.asleep > 0.0:
			break
		await process_frame
	_check(wild.asleep > 9.0 and not wild.calm, "eats it and falls asleep")
	var at: Vector2 = wild.position
	await _frames(60)
	_check(wild.position == at, "lies still")
	await _shot("asleep")
	wild.rope_up()
	await _frames(30)
	_check(wild.position == at and wild.asleep > 0.0, "still asleep with the rope on")
	_move(hunt.on_screen(wild.middle()))
	await _frames(2)
	_button(true)
	await _frames(2)
	_check(hunt.target == wild, "takes hold")
	for i in 8:
		_move(hunt.on_screen(wild.middle() + Vector2(20 * (i + 1), 0)))
		await _frames(2)
	_check(hunt.target == wild and wild.asleep > 0.0, "the rope holds and it sleeps on")
	await _shot("asleep_roped")
	wild.hurt(wild.max_hp * 0.4)
	_check(wild.asleep > 0.0, "sleeps on at 60% HP")
	wild.hurt(wild.max_hp * 0.15)
	_check(wild.asleep == 0.0 and wild.state == 3, "wakes after half its HP and fights")
	hunt._release()
	await _frames(30)
	_check(wild.position != at, "runs again")
	game.sleep_bait = 0
	hunt.drop_food(hunt.camera.position)
	_check(game.sleep_bait == 0 and hunt.food.get_child_count() == 0, "none left, none dropped")
	# Left alone, it wakes by itself.
	wild.state = 0
	wild.asleep = 0.5
	await _frames(40)
	_check(wild.asleep == 0.0, "wakes up by itself")

	# The strong cage stays.
	hunt.cage.baited = true
	hunt.shut_cage(wild)
	hunt.grab_cage()
	_check(hunt.cage != null and not hunt.cage.is_full() and hunt.cage.baited, "a strong cage stays open and baited")
	await _home(ranch)
	game.equip("tasty_bait")
	game.equip("draining_rope")
	ranch.start_hunt("plains")
	await _frames(5)
	hunt = ranch.hunt
	_check(hunt.rope["drain"] == 6.0 and hunt.wild()[0]._sight_of("food") == 640.0 and hunt.bait_kind() == "food", "draining rope and tasty bait")
	# The belt during the hunt.
	var one = hunt.wild()[0]
	for other in hunt.wild().duplicate():
		if other != one:
			hunt._remove(other)
	one.position = hunt.keep_clear(hunt.camera.position + Vector2(-100, 60))
	one.rope_up()
	await _frames(3)
	_move(Vector2(640, 500))
	await _frames(2)
	await _shot("hunt_hud")
	await _click(hunt.belt_button.get_global_rect().get_center())
	var belt = hunt.belt_menu
	_check(belt.visible, "the belt opens on the hunt")
	var still: Vector2 = one.position
	await _frames(40)
	_check(one.position == still, "and the hunt waits")
	await _click(belt.socket_at("rope"))
	await _shot("hunt_belt")
	await _click(belt.row_at(0).get_center())
	await _click(belt.socket_at("bait"))
	await _click(belt.row_at(1).get_center())
	await _key(KEY_ESCAPE)
	_check(not belt.visible and ranch.hunt == hunt and not ranch.globe.visible, "Esc only closes the belt")
	_check(hunt.rope["drain"] == 4.0 and hunt.lasso.twist == hunt.rope["twist"] and hunt.bait_kind() == "sleep_bait", "the new rope and bait are in hand")
	await _frames(20)
	_check(one.position != still, "the hunt goes on")
	await _shot("hunt_after")
	_check(one._sight_of("food") == 640.0, "bait already out keeps its reach")
	one.state = 0
	one.calm = true
	one._rest()
	game.sleep_bait = 10
	hunt.drop_food(one.position + Vector2(60, 0))
	for i in 900:
		if one.asleep > 0.0:
			break
		await process_frame
	_check(one.asleep > 0.0, "a calm one takes sleep bait")
	game.belt["bait"] = "prime_lure"
	_check(game.hunt_luck() == 6.0, "the lure on the belt is luck")
	var rares := 0
	for i in 400:
		if HuntData.roll("caverns", 0, 6.0)["sprite"] == "glow":
			rares += 1
	_check(rares > 60, "and rare finds turn up far more")
	print("failures: ", failures)
	quit()

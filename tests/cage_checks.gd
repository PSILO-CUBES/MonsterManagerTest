extends "hunt_checks.gd"
# The cliffs, ramps and the bait cage, through real mouse and key events.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/cage_shots"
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
	await _visit(ranch)
	var t = hunt.terrain
	var feet := Vector2(0, 27)
	var middle := Vector2(2900, 1650)
	for other in hunt.wild():
		_still(other)
		other.position = hunt.keep_clear(Vector2(600, 3000))

	# --- Terrain ---
	var C := 96.0
	var mesa_top := Vector2(38.5 * C, 17.5 * C) - feet
	_check(t.level(Vector2i(38, 17)) == 1 and t.is_ramp(Vector2i(38, 19)), "the mesa is raised, with a ramp")
	_check(t.is_face(Vector2i(36, 18)) and not t.is_open(Vector2i(36, 18)) and t.is_open(Vector2i(36, 19)), "its cliff face blocks the way")
	var bumped: Vector2 = hunt.step(Vector2(36.5 * C, 19.5 * C) - feet, Vector2(36.5 * C, 17.0 * C) - feet)
	_check(bumped.y + 27.0 > 19.0 * C - 1.0 and bumped.y + 27.0 < 19.5 * C, "you cannot walk up a cliff (%.0f)" % (bumped.y + 27.0))
	var side: Vector2 = hunt.step(Vector2(34.5 * C, 17.5 * C) - feet, mesa_top)
	_check(side.x < 35.0 * C, "nor in from its side (%.0f)" % side.x)
	var ramped: Vector2 = hunt.step(Vector2(38.5 * C, 20.5 * C) - feet, Vector2(38.5 * C, 17.5 * C) - feet)
	_check(t.level(t.cell_at(ramped + feet)) == 1 and ramped.y + 27.0 < 18.0 * C, "the ramp takes you up")
	var way: PackedVector2Array = hunt.route(Vector2(34.5 * C, 17.5 * C) - feet, mesa_top)
	_check(Array(way).any(func(p: Vector2) -> bool: return t.is_ramp(t.cell_at(p + feet))), "the way round to the top goes by the ramp")
	_check(not t.is_open(Vector2i(11, 28)) and not t.is_open(Vector2i(43, 10)), "water and walls block")

	# A monster walks round and up.
	var climber = hunt.wild()[0]
	await _place(climber, Vector2(34.5 * C, 17.5 * C) - feet)
	climber._go_to(mesa_top, 0, 200.0)
	var frames := 0
	var bad := 0
	while climber.position.distance_to(mesa_top) > 8.0 and frames < 900:
		climber._walking = 0.0
		await _frames(1)
		frames += 1
		if not t.fits(climber.position + feet):
			bad += 1
	_check(climber.position.distance_to(mesa_top) < 8.0 and bad == 0, "a monster finds its way up there (%.1f s, %d bad frames)" % [frames / 60.0, bad])
	climber._rest()
	climber._wait = 1000.0
	climber.position = hunt.keep_clear(Vector2(600, 3000))

	# Dragged at a cliff it stays at the foot of it.
	var dragged = hunt.wild()[1]
	await _rope(dragged, Vector2(36.5 * C, 19.5 * C) - feet)
	await _grip(dragged)
	for i in 90:
		_move(_screen(dragged.middle() + Vector2(0, -290)))
		await _frames(1)
	_check(absf(dragged.position.x - 36.5 * C) < 40.0 and dragged.position.y + 27.0 > 19.0 * C - 1.0 and t.fits(dragged.position + feet), "a rope cannot pull it up a cliff (%.0f)" % (dragged.position.y + 27.0))
	await _let_go()
	dragged.break_free()
	dragged._rest()
	dragged._wait = 1000.0
	dragged.position = hunt.keep_clear(Vector2(600, 3000))

	# --- Cage ---
	var button: Vector2 = hunt.cage_button.position + hunt.cage_button.size / 2.0
	await _look(middle)
	await _click(button)
	_check(hunt._placing != null and hunt.cage == null, "the cage button puts it in your hand")
	await _key(KEY_ESCAPE)
	_check(hunt._placing == null and ranch.hunt == hunt, "Esc puts it back, and you stay")
	await _click(button)
	await _click(_screen(middle), MOUSE_BUTTON_RIGHT)
	_check(hunt._placing == null and hunt.food.get_child_count() == 0, "so does a right click, dropping no food")
	await _click(button)
	await _click(button)
	_check(hunt._placing == null, "and the button again")
	await _click(button)
	var spot: Vector2 = middle + Vector2(-250, -100)
	_move(_screen(spot))
	await _frames(2)
	_check(hunt._placing.position.distance_to(hunt.keep_clear(spot)) < 2.0, "it follows your hand")
	await _shot("1_placing")
	await _click(_screen(spot))
	_check(hunt.cage != null and hunt._placing == null and not hunt.cage.is_full() and not hunt._drawing, "a click sets it down")
	await _click(button)
	spot = middle + Vector2(150, 40)
	await _click(_screen(spot))
	var cages: int = hunt.world.get_children().filter(func(n) -> bool: return n.get_script() == hunt.cage.get_script()).size()
	_check(cages == 1 and hunt.cage.position.distance_to(hunt.keep_clear(spot)) < 2.0, "there is only ever one")
	await _shot("2_open")

	_check(not hunt.cage.baited, "a cage can be set down with no bait")
	var visitor = hunt.wild()[2]
	await _place(visitor, hunt.cage.position + Vector2(150, 0))
	visitor._wait = 0.0
	await _frames(200)
	_check(not hunt.cage.is_full() and visitor.position.distance_to(hunt.cage.position) > 40.0, "and it draws nobody")
	visitor.position = hunt.keep_clear(Vector2(600, 3000))
	visitor._rest()
	visitor._wait = 1000.0
	await _look(middle)
	var bait_at: Vector2 = hunt.bait_button.position + hunt.bait_button.size / 2.0
	await _click(bait_at)
	_check(hunt._placing != null and hunt._placing_kind == "bait" and hunt.cage != null, "the bait button puts bait in your hand")
	await _click(button)
	_check(hunt._placing_kind == "cage", "and the cage button swaps it for the cage")
	await _click(bait_at)
	await _click(bait_at)
	_check(hunt._placing == null, "the bait button again puts it back")
	await _click(bait_at)
	await _key(KEY_ESCAPE)
	_check(hunt._placing == null and ranch.hunt == hunt, "Esc does too")
	await _click(bait_at)
	await _click(_screen(hunt.cage.position + Vector2(400, 0)))
	_check(not hunt.cage.baited and hunt.food.get_child_count() == 1, "bait far from the cage stays on the ground")
	await _click(bait_at)
	await _click(_screen(hunt.cage.position + Vector2(60, 40)))
	_check(hunt.cage.baited and hunt.food.get_child_count() == 1, "bait next to it goes in")
	await _shot("2b_baited")
	var far_food: Node = hunt.food.get_child(0)
	hunt.food.remove_child(far_food)
	far_food.queue_free()
	# Moving a baited cage keeps its bait; bait lying where it goes is used.
	await _click(button)
	await _click(_screen(middle + Vector2(150, 140)))
	_check(hunt.cage.baited and hunt.food.get_child_count() == 0, "a moved cage keeps its bait")
	hunt.cage.baited = false
	hunt.drop_food(hunt.cage.position + Vector2(-300, 0))
	await _click(button)
	await _click(_screen(hunt.cage.position + Vector2(-300, 40)))
	_check(hunt.cage.baited and hunt.food.get_child_count() == 0, "a cage set down by bait uses it")
	await _look(hunt.cage.position)
	var calm = hunt.wild()[2]
	await _place(calm, hunt.cage.position + Vector2(150, 0))
	calm.calm = true
	calm._wait = 0.0
	await _frames(200)
	_check(not hunt.cage.is_full(), "a calm one is not interested")
	calm.calm = false
	calm.position = hunt.keep_clear(Vector2(600, 3000))
	calm._rest()
	calm._wait = 1000.0
	await _look(middle)
	var guest = hunt.wild()[3]
	await _place(guest, hunt.cage.position + Vector2(250, 60))
	guest._wait = 0.0
	var count: int = hunt.wild().size()
	await _look(hunt.cage.position)
	frames = 0
	while not hunt.cage.is_full() and frames < 900:
		await _frames(1)
		frames += 1
		if frames == 90:
			await _shot("3_coming")
	_check(hunt.cage.is_full() and hunt.wild().size() == count - 1, "another walks in and the door shuts (%.1f s)" % (frames / 60.0))
	if not hunt.cage.is_full():
		_end()
		return
	_check(hunt._message.text.contains("walked into your cage"), "with a message")
	await _frames(30)
	await _shot("4_full")
	await _click(button)
	_check(hunt._placing == null and hunt.cage.is_full(), "a full cage cannot be moved")
	var owned: int = game.monsters.size()
	while game.has_room():
		game.monsters.append(game.monsters[0])
	await _click(_screen(hunt.cage.middle()))
	_check(hunt.cage != null and hunt.cage.is_full(), "a full ranch cannot take it")
	game.monsters.resize(owned)
	_move(_screen(hunt.cage.middle()))
	await _frames(2)
	_check(hunt.cage.highlighted, "pointing at it outlines the monster")
	await _shot("5_pointing")
	_move(_screen(hunt.cage.middle()))
	await _frames(2)
	_button(true)
	await _frames(1)
	_button(false)
	await _frames(1)
	_check(hunt.cage == null and hunt.caught.size() == 1 and game.monsters.size() == owned + 1 and hunt._effects.get_child_count() == 1, "a click takes it into your bag, with the effect")
	await _frames(15)
	await _shot("6_taken")
	await _frames(80)
	await _click(button)
	await _click(_screen(middle))
	_check(hunt.cage != null and not hunt.cage.is_full(), "and the cage is yours to set down again")
	await _click(button)
	await _click(hunt.bag_button.position + hunt.bag_button.size / 2.0)
	_check(hunt.bag_menu.visible and hunt._placing == null, "opening the bag puts the cage back in hand")
	await _key(KEY_ESCAPE)
	hunt.release(hunt.caught[0])
	_check(hunt.caught.is_empty() and t.fits(hunt.wild().back().position + feet), "releasing it again works")
	await _key(KEY_ESCAPE)
	await _settled()
	_check(ranch.hunt == null, "home")
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

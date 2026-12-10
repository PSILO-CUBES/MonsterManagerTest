extends "bag_checks.gd"
# Clicking a monster lights it and keeps its card open with tabs; the Trip tab opens the expedition.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/select_shots"
	_run()


func _tab_at(ranch, id: String) -> Vector2:
	for entry in ranch.hud.card.tab_list():
		if entry["id"] == id:
			return ranch.hud.card.global_position + entry["rect"].get_center()
	return Vector2(-1.0, -1.0)


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	game.upgrades.append_array(["care_reader", "moves_reader"])
	var raised = load("res://scripts/ranch/raised_monster.gd")
	var mach = raised.create_grown({"name": "Mach", "sprite": "mach", "species": "mach", "stage": "challenger", "color": Color.GRAY})
	var keewee = raised.create_grown({"name": "Keewee", "sprite": "keewee", "species": "keewee", "stage": "rookie", "color": Color.GRAY})
	mach.position = Vector2(-200.0, 60.0)
	keewee.position = Vector2(250.0, 60.0)
	game.monsters.append(mach)
	game.monsters.append(keewee)
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	var critters: Array = ranch.critters.get_children().filter(func(c) -> bool: return c.monster == mach or c.monster == keewee)
	var mach_c = critters.filter(func(c) -> bool: return c.monster == mach)[0]
	var keewee_c = critters.filter(func(c) -> bool: return c.monster == keewee)[0]
	for c in [mach_c, keewee_c]:
		c._wait = 1000.0
		c._target = c.monster.position
	var at := func(c) -> Vector2: return ranch.get_viewport().get_canvas_transform() * (c.monster.position + Vector2(0.0, -15.0))
	await _frames(3)
	_check(not is_instance_valid(ranch.selected) and not ranch.hud.card.visible, "nothing selected at first")
	await _click(at.call(mach_c))
	await _frames(3)
	_check(ranch.selected == mach_c and mach_c.selected and ranch.hud.card.visible and ranch.hud.card.pinned, "a click selects it and opens its card")
	_move(Vector2(640.0, 650.0))
	await _frames(5)
	_check(ranch.hud.card.visible and ranch.selected == mach_c, "the card stays when the mouse goes away")
	_move(at.call(keewee_c))
	await _frames(5)
	_check(ranch.hud.card.visible and ranch.hud.card.title.begins_with("Mach"), "and when it is over another monster")
	var tabs: Array = ranch.hud.card.tab_list().map(func(t) -> String: return t["id"])
	_check(tabs == ["stats", "care", "kit", "trip"], "a challenger has the trip tab: %s" % [tabs])
	mach.stats["atk"] += 4
	mach.stats["speed"] += 2
	await _frames(3)
	await _shot("stats")
	_move(_tab_at(ranch, "care"))
	await _frames(4)
	_check(ranch.hud.card.hover_tab == "care", "a tab lights up under the mouse")
	await _click(_tab_at(ranch, "care"))
	await _frames(3)
	_check(ranch.selected == mach_c and ranch.hud.card.tab == "care" and ranch.hud.card.header == "Care", "the Care tab shows care")
	await _click(_tab_at(ranch, "kit"))
	await _frames(3)
	_check(ranch.hud.card.header == "Moves", "and Moves")
	await _shot("tabs")
	await _click(_tab_at(ranch, "trip"))
	await _frames(3)
	_check(ranch.expedition_screen.visible and ranch.expedition_screen.monster == mach, "Trip opens the expedition")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not ranch.expedition_screen.visible and ranch.selected == mach_c, "and back, still selected")
	await _click(at.call(keewee_c))
	await _frames(3)
	_check(ranch.selected == keewee_c and not mach_c.selected and ranch.hud.card.tab_list().size() == 3, "clicking another selects that one, with no trip tab")
	await _click(Vector2(640.0, 560.0))
	await _frames(3)
	_check(not is_instance_valid(ranch.selected) and not keewee_c.selected and not ranch.hud.card.visible, "clicking off clicks off")
	print("failures: ", failures)
	quit()

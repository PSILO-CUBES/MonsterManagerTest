extends SceneTree
# Turns the globe with real mouse events and looks at every place on it.

var failures := 0
var at := Vector2.ZERO
var down := false
var shots := ""


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/globe_shots"
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	var image := root.get_texture().get_image()
	image.save_png("%s/%s.png" % [shots, name])
	return image


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.device = 32
	event.position = to
	event.global_position = to
	event.relative = to - at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	at = to
	root.push_input(event, true)


func _button(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = 32
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	down = pressed
	root.push_input(event, true)


func _click(to: Vector2) -> void:
	_move(to)
	await _frames(2)
	_button(true)
	await _frames(2)
	_button(false)
	await _frames(2)


func _drag(from: Vector2, by: Vector2) -> void:
	_move(from)
	await _frames(1)
	_button(true)
	for i in range(1, 21):
		_move(from + by * i / 20.0)
		await _frames(1)
	_button(false)
	await _frames(2)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await _frames(2)


func _run() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(5)
	if ranch.build_mode:
		await _key(KEY_B)
	var started := Time.get_ticks_msec()
	await _key(KEY_H)
	print("globe opened in %d ms" % (Time.get_ticks_msec() - started))
	var globe = ranch.globe
	var menu: Script = globe.get_script()
	var nodes: Dictionary = load("res://data/hunt_data.gd").NODES
	var middle: Vector2 = menu.MIDDLE
	await _frames(5)
	await _shot("0_start")
	_check(globe.places.size() == 6, "six places")
	_check(globe.places["plains"].visible and not globe.places["plains"].disabled, "Plains faces you and is open")
	_check(nodes.keys().all(func(id) -> bool: return globe.places[id].disabled != nodes[id].has("wild")), "the rest are greyed out")

	# --- Dragging ---
	var before := Vector2(globe.turn, globe.tilt)
	var forest_before: Vector3 = globe.mark_of("forest")
	await _drag(middle + Vector2(150, 60), Vector2(-120, 0))
	_check(absf(angle_difference(before.x, globe.turn) - 120.0 / menu.REACH) < 0.001 and is_equal_approx(globe.tilt, before.y), "dragging left turns it")
	_check(globe.mark_of("forest").x < forest_before.x, "what faces you moves with the cursor")
	var plains_before: Vector3 = globe.mark_of("plains")
	await _drag(middle + Vector2(150, 60), Vector2(0, 90))
	_check(globe.mark_of("plains").y > plains_before.y, "dragging down tips it down")
	await _drag(Vector2(100, 100), Vector2(0, 2000))
	_check(is_equal_approx(globe.tilt, menu.MAX_TILT), "north stays up (off the globe drags too)")
	await _drag(Vector2(100, 600), Vector2(0, -3000))
	_check(is_equal_approx(globe.tilt, -menu.MAX_TILT), "and south stays down")

	# --- A drag that starts on a place's button does not pick it ---
	globe.turn = 0.0
	globe.tilt = 0.0
	globe.drag(Vector2.ZERO)
	await _frames(2)
	var button: Button = globe.places["plains"]
	await _drag(button.get_global_rect().get_center(), Vector2(30, 10))
	_check(ranch.hunt == null and globe.visible, "dragging from Plains only turns the globe")
	_check(absf(globe.turn + 30.0 / menu.REACH) < 0.001, "by as much as the cursor moved")

	# --- Every place can be brought round to the front ---
	var seen := {}
	var least := 6
	for turned in range(0, 360, 20):
		for tipped in [-60, -20, 20, 60]:
			globe.turn = deg_to_rad(turned - 180)
			globe.tilt = deg_to_rad(tipped)
			globe.drag(Vector2.ZERO)
			var showing := nodes.keys().filter(func(id) -> bool: return globe.places[id].visible)
			least = mini(least, showing.size())
	_check(least >= 1, "some place is in view from any side (fewest %d)" % least)
	var map: Image = menu.paint_map()
	for id: String in nodes:
		globe.turn = deg_to_rad(nodes[id]["at"].x)
		globe.tilt = deg_to_rad(nodes[id]["at"].y)
		globe.drag(Vector2.ZERO)
		await _frames(3)
		var mark: Vector3 = globe.mark_of(id)
		_check(globe.places[id].visible and Vector2(mark.x, mark.y).distance_to(middle) < 1.0, "%s comes to the front" % id)
		var overlap := false
		for other: String in nodes:
			if other != id and globe.places[other].visible and globe.places[other].get_global_rect().intersects(globe.places[id].get_global_rect()):
				overlap = true
		_check(not overlap, "no other button over it")
		var image := await _shot("place_" + id)
		if image == null:
			continue
		# The ground drawn round the pin is its biome's.
		var style: Dictionary = menu.BIOMES[nodes[id]["biome"]]
		var colours := [style["ground"], style["patch"], style["detail"]]
		var matching := 0
		var total := 0
		for dy in range(-48, -14, 3):
			for dx in range(-48, 49, 3):
				var pixel := image.get_pixel(int(mark.x) + dx, int(mark.y) + dy)
				total += 1
				if colours.any(func(c: Color) -> bool: return absf(c.r - pixel.r) + absf(c.g - pixel.g) + absf(c.b - pixel.b) < 0.04):
					matching += 1
		_check(matching > total * 0.85, "the globe shows %s ground there (%d of %d)" % [id, matching, total])

	# --- Closed places, closing, going ---
	await _click(globe.places["snow"].get_global_rect().get_center())
	_check(ranch.hunt == null and globe.visible, "a greyed out place goes nowhere")
	var facing := Vector2(globe.turn, globe.tilt)
	await _key(KEY_ESCAPE)
	await _key(KEY_H)
	_check(globe.visible and Vector2(globe.turn, globe.tilt) == facing, "it reopens as you left it")
	await _click(Vector2(640, 681))
	_check(not globe.visible, "Back closes it")
	await _key(KEY_H)
	globe.turn = 0.0
	globe.tilt = 0.0
	globe.drag(Vector2.ZERO)
	await _frames(2)
	await _click(globe.places["plains"].get_global_rect().get_center())
	var t0 := Time.get_ticks_msec()
	print("DBG busy ", root.get_node("Transition").busy)
	while Time.get_ticks_msec() - t0 < 30000:
		if ranch.hunt != null:
			break
		await _frames(1)
	print("DBG waited ms ", Time.get_ticks_msec() - t0)
	_check(ranch.hunt != null, "clicking Plains goes there")
	print("failures: %d" % failures)
	quit()

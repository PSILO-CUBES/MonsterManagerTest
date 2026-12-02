extends "bag_checks.gd"


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/pan_shots"
	DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _mouse_at(at: Vector2, button: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = at
	e.global_position = at
	e.button_mask = (1 << (button - 1)) if pressed else 0
	root.push_input(e, true)
	await _frames(2)


func _slide(at: Vector2, mask: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.button_mask = mask
	root.push_input(e, true)
	await _frames(2)


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	ranch.start_hunt("plains")
	await _frames(10)
	hunt = ranch.hunt
	var start: Vector2 = hunt.camera.position
	await _slide(Vector2(600, 400), 0)
	await _mouse_at(Vector2(600, 400), 3, true)
	var under: Vector2 = hunt.mouse_world()
	await _slide(Vector2(500, 350), 4)
	_check(hunt.camera.position.x > start.x + 50 and hunt.mouse_world().distance_to(under) < 3.0, "mouse 3 drags the ground along")
	await _mouse_at(Vector2(500, 350), 3, false)
	var now: Vector2 = hunt.camera.position
	await _slide(Vector2(700, 300), 0)
	_check(hunt.camera.position == now, "letting go stops it")
	var spot := Vector2(1200, 100)
	await _mouse_at(spot, 1, true)
	_check(hunt.camera.position.distance_to(hunt.panel.point_at(spot)) < 3.0 and not hunt._drawing, "a click on the minimap goes there")
	await _shot("map")
	await _slide(Vector2(1110, 80), 1)
	_check(hunt.camera.position.distance_to(hunt.panel.point_at(Vector2(1110, 80))) < 3.0, "holding it keeps following")
	await _mouse_at(Vector2(1110, 80), 1, false)
	now = hunt.camera.position
	await _slide(Vector2(1150, 60), 0)
	_check(hunt.camera.position == now, "until you let go")
	await _mouse_at(Vector2(1020, 12), 1, true)
	await _mouse_at(Vector2(1020, 12), 1, false)
	_check(hunt._view.x > 0 and hunt._view.y > 0 and hunt.camera.position.x >= 1280.0 / 2.0 / hunt.ZOOM - 1.0, "corners stay on the map")
	await _mouse_at(Vector2(1150, 60), 2, true)
	await _mouse_at(Vector2(1150, 60), 2, false)
	_check(hunt.food.get_child_count() == 0, "right click there drops no bait")
	await _mouse_at(Vector2(640, 400), 1, true)
	_check(hunt._drawing, "the rope still draws elsewhere")
	print("failures: ", failures)
	quit()

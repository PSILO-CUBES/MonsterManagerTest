extends "bag_checks.gd"
# The ranch wraps: what stands on it is always shown in the lap nearest the view.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/wrap_shots"
	DirAccess.make_dir_recursive_absolute(shots)
	_run()


## Whether everything shown is within half a lap of the camera.
func _all_near(ranch, pan: float) -> bool:
	var half: float = HexGrid.period() * 0.5
	var views: Array = ranch.map._rooms.get_children() + [ranch.map._platform]
	for view in views:
		if absf(ranch.map.middle_x(view.cells) + view.position.x - pan) > half + 1.0:
			return false
	for critter in ranch.critters.get_children():
		if absf(critter.monster.position.x - pan) > half + 1.0:
			return false
	for item in ranch.items.get_children():
		if absf(item.position.x - pan) > half + 1.0:
			return false
	return true


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	game.rank = 2
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	var lap: float = HexGrid.period()

	# The maths of the ring.
	var home := HexGrid.to_world(Vector2i(3, 1))
	_check(HexGrid.from_world(home + Vector2(lap, 0.0)) == Vector2i(3, 1) and HexGrid.from_world(home - Vector2(lap * 2.0, 0.0)) == Vector2i(3, 1),
			"a tile is the same tile a lap round")
	_check(HexGrid.clamp_to_ranch(home + Vector2(lap, 0.0)).is_equal_approx(home), "a spot on another lap is brought back")
	_check(HexGrid.nearest_copy(Vector2(2600.0, 5.0), Vector2(-2600.0, 0.0)).is_equal_approx(Vector2(2600.0 - lap, 5.0)), "the nearest copy of a point")

	# Food dropped, and a monster, near the join.
	ranch._place_item("food", Vector2(-2500.0, 200.0))
	var critter = ranch.critters.get_child(0)
	var dropped = ranch.items.get_child(0)
	for x in [0.0, 1200.0, 2300.0, 2700.0, -2700.0, -1500.0]:
		ranch._pan_x = x
		ranch._move_camera(0.0)
		await _frames(4)
		var pan: float = ranch._pan_x
		_check(_all_near(ranch, pan), "everything is within half a lap of the camera at %d" % int(x))
		_check(absf(dropped.position.x - pan) <= lap * 0.5 + 1.0 and absf(critter.monster.position.x - pan) <= lap * 0.5 + 1.0, "the food and a monster come round with it at %d" % int(x))

	# Zoomed right out, the view is held to what one lap can show.
	ranch._zoom_index = 0
	ranch.camera.zoom = Vector2.ONE * 0.05
	await _frames(3)
	var least: float = ranch.get_viewport_rect().size.x / (lap - 1460.0)
	_check(ranch.camera.zoom.x >= least - 0.001, "it cannot zoom out past one lap: %.3f" % ranch.camera.zoom.x)
	ranch._pan_x = 2450.0
	ranch._move_camera(0.0)
	await _frames(4)
	await _shot("zoomed_out_at_the_join")
	print("failures: ", failures)
	quit()

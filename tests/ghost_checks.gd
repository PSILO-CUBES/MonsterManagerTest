extends "bag_checks.gd"


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/ghost_shots"
	_run()


func _ghosts(arena) -> int:
	return arena.hud.get_children().filter(func(n) -> bool: return n.get_script() != null and n.get_script().resource_path.ends_with("controls_ghost.gd")).size()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	for wasd in [true, false]:
		game.wasd_controls = wasd
		change_scene_to_file("res://scenes/arena.tscn")
		await scene_changed
		var arena = current_scene
		for enemy in arena.enemies:
			enemy.brain = null
		await _frames(10)
		await _shot("wasd" if wasd else "moba")
		await _frames(150)
		_check(_ghosts(arena) == 1, "still there while you have not moved")
		if wasd:
			Input.action_press("move_up")
		else:
			# The wrong keys do not make it go away.
			Input.action_press("move_up")
			await _frames(60)
			_check(_ghosts(arena) == 1, "WASD in MOBA mode keeps it up")
			Input.action_release("move_up")
			arena._pointer = Vector2(800, 400)
			Input.action_press("move_order")
		await _frames(60)
		_check(_ghosts(arena) == 0, "gone once you move")
		Input.action_release("move_up")
		Input.action_release("move_order")
	print("failures: ", failures)
	quit()

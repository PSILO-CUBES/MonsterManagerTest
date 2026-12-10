extends "bag_checks.gd"
# Throwaway: every station by itself, for a look.

const IDS := ["post", "pool", "track", "clinic", "shrine", "garden", "spar", "log", "nest",
		"post2", "pool2", "track2", "clinic2", "shrine2", "garden2", "spar2", "log2", "nest2"]


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/looks_shots"
	DirAccess.make_dir_recursive_absolute(shots)
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	game.rank = 5
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	for id: String in IDS:
		game.stations.clear()
		game.stations[id] = Vector2i(6, 0)
		if not game.owned.has(id):
			game.owned.append(id)
		game.layout_changed.emit()
		var middle := 0.0
		for hex: Vector2i in game.station_cells(id):
			middle += HexGrid.to_world(hex).x
		ranch._pan_x = middle / game.station_cells(id).size()
		ranch._move_camera(0.0)
		await _frames(6)
		await _shot(id)
	print("failures: ", failures)
	quit()

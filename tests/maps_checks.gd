extends SceneTree
# Every place: its map is well formed, everywhere can get to a cave, and who walks
# there exists. Saves a picture of each map to maps_shots.

var failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	await process_frame
	var data = load("res://data/hunt_data.gd")
	var hunt = load("res://scripts/hunt/hunt.gd")
	var monsters = load("res://data/monster_data.gd").MONSTERS
	var terrain_script = load("res://scripts/hunt/terrain.gd")
	var out: String = (get_script() as Script).resource_path.get_base_dir() + "/maps_shots"
	DirAccess.make_dir_recursive_absolute(out)
	for id: String in data.NODES:
		var place: Dictionary = data.NODES[id]
		var terrain = terrain_script.new(place["ground"])
		var caves: Array[Vector2i] = []
		for y in terrain.size.y:
			for x in terrain.size.x:
				if terrain.thing(Vector2i(x, y)) == "C":
					caves.append(Vector2i(x, y + 1))
		# Stretches of open ground with no cave, leaving out small nooks.
		var lost := {}
		for y in terrain.size.y:
			for x in terrain.size.x:
				var cell := Vector2i(x, y)
				if terrain.is_open(cell) and not caves.any(func(c: Vector2i) -> bool:
						return terrain.reachable(terrain.middle_of(cell), terrain.middle_of(c))):
					var area: int = terrain._area[y * terrain.size.x + x]
					lost[area] = lost.get(area, []) + [cell]
		var big: Array = lost.values().filter(func(cells: Array) -> bool: return cells.size() > 6)
		_check(caves.size() >= 5 and big.is_empty(), "%s: %d caves, cut off: %s" % [id, caves.size(),
				big.map(func(cells: Array) -> String: return "%d at %s" % [cells.size(), cells[0]])])
		var known := true
		for stage: String in place["wild"]:
			for species: String in place["wild"][stage]:
				known = known and monsters.has(species) and ResourceLoader.exists("res://art/sprites/%s.png" % species)
		for species: String in place.get("rare", {}):
			known = known and monsters.has(data.entry_of(species, "baby")["species"])
		_check(known, "%s: its monsters exist" % id)
		var image: Image = hunt.paint_ground(id)
		var looks = load("res://data/theme_looks.gd")
		for y in terrain.size.y:
			for x in terrain.size.x:
				var letter: String = terrain.thing(Vector2i(x, y))
				var picture: String = "cave" if letter == "C" else hunt.PROPS.get(letter, "")
				if picture == "":
					continue
				picture = looks.prop(place["biome"], picture)
				var prop := Image.load_from_file("res://art/props/%s.png" % picture)
				prop.convert(Image.FORMAT_RGBA8)
				var foot := Vector2i((x + (1.0 if letter == "C" else 0.5)) * 32, (y + 1) * 32)
				image.blend_rect(prop, Rect2i(Vector2i.ZERO, prop.get_size()),
						foot - Vector2i(prop.get_width() / 2, prop.get_height()))
		image.save_png("%s/%s.png" % [out, id])
	var game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	for i in 20:
		await process_frame
	for id: String in data.NODES:
		ranch.start_hunt(id)
		for i in 600:
			await process_frame
		_check(ranch.hunt != null and ranch.hunt.wild().size() > 0, "%s opens with its monsters" % id)
		if ranch.hunt != null:
			ranch.hunt.leave()
		for i in 240:
			await process_frame
	print("failures: %d" % failures)
	quit()

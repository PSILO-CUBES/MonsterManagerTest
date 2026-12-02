extends SceneTree
# The octagon arena: walls hold on every side (walking, dodging, lunging), the
# view follows and stays within bounds, aiming works through the camera, and
# screenshots when windowed.

var failures := 0
var folder := ""
var windowed := false


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _shot(file: String) -> void:
	if not windowed:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + "/" + file)


func _run() -> void:
	folder = get_script().resource_path.get_base_dir()
	windowed = DisplayServer.get_name() != "headless"
	seed(3)
	await process_frame
	var floor_shape = load("res://scripts/arena_floor.gd")
	var rect_area := 1200.0 * 620.0
	var size: Vector2 = floor_shape.SIZE
	var area: float = size.x * size.y - 2.0 * floor_shape.CORNER ** 2
	print("floor is %.2f times the old one" % (area / rect_area))

	var raised = load("res://scripts/ranch/raised_monster.gd")
	var data = load("res://data/ranch_data.gd")
	var monster = raised.create_egg(data.STARTERS[0])
	monster.hatch()
	var arena = load("res://scenes/arena.tscn").instantiate()
	arena.challengers.assign([monster])
	arena.wild = ["gablino"]
	root.add_child(arena)
	var me = arena.team[0]
	var foe = arena.enemies[0]
	me.brain = null
	foe.brain = null
	await _frames(20)
	var camera: Camera2D = arena.camera
	_check(camera.is_current(), "the arena's camera is in use")
	var screen := root.get_visible_rect()
	for one in [me, foe]:
		_check(screen.has_point(one.get_global_transform_with_canvas().origin), "%s is on screen at the start" % one.display_name)
	await _shot("octagon_start.png")

	var view: Rect2 = floor_shape.bounds().grow_individual(arena.VIEW_PAST_SIDES, arena.VIEW_PAST_TOP, arena.VIEW_PAST_SIDES, arena.VIEW_PAST_BOTTOM)
	# Into each wall, walking then dodging, with the opponent far away.
	var middle: Vector2 = floor_shape.CENTER
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		me.position = middle
		foe.position = middle - way * 300.0
		me.stamina = me.max_stamina
		me.tired = false
		me.move_intent = way
		var worst := INF
		for frame in 60 * 8:
			await physics_frame
			if frame % 40 == 0:
				me.stamina = me.max_stamina
				me.tired = false
				me.try_dodge(way)
			worst = minf(worst, floor_shape.depth(me.position - middle))
		me.move_intent = Vector2.ZERO
		await _frames(60)
		var end: float = floor_shape.depth(me.position - middle)
		_check(worst > me.RADIUS - 3.0 and end < me.RADIUS + 12.0,
				"heading %d: stops at the wall (closest %.1f, ends %.1f)" % [i * 360 / 16, worst, end])
		var on_screen: Vector2 = me.get_global_transform_with_canvas().origin
		_check(screen.grow(-60.0).has_point(on_screen), "heading %d: stays in view at %s" % [i * 360 / 16, on_screen.round()])
		var half := screen.size / 2.0
		_check(view.grow(1.0).encloses(Rect2(camera.position - half, screen.size)), "heading %d: the view stays in bounds" % [i * 360 / 16])
		if i % 2 == 0:
			foe.position = me.position - way * 150.0
			await _frames(60)
			await _shot("octagon_wall_%02d.png" % i)

	# A lunging special does not go through a wall.
	me.position = middle + Vector2(850.0, 0.0)
	me.attack = load("res://data/monster_data.gd").ATTACKS["rush"].duplicate()
	me._start_attack("rush", true, Vector2.RIGHT)
	await _frames(60)
	_check(floor_shape.depth(me.position - middle) > me.RADIUS - 3.0, "a lunge stops at the wall")

	# The mouse aims through the moved camera. The cursor itself is left where it
	# is, so this compares what the aiming reads with where that cursor is drawn.
	me.position = middle + Vector2(-500.0, 250.0)
	foe.position = me.position + Vector2(100.0, 0.0)
	await _frames(90)
	var through: Vector2 = camera.position - screen.size / 2.0 + root.get_mouse_position()
	_check(me.get_global_mouse_position().distance_to(through) < 2.0, "aiming allows for the moved view")
	arena.free()
	await _frames(2)

	# The demo: all six start inside, and swapping moves the view.
	var demo = load("res://scenes/arena.tscn").instantiate()
	root.add_child(demo)
	await _frames(2)
	_check((demo.team + demo.enemies).all(func(m) -> bool: return floor_shape.depth(m.position - middle) > 20.0), "everyone starts inside")
	await _shot("octagon_demo.png")
	for one in demo.team + demo.enemies:
		one.brain = null
		one.move_intent = Vector2.ZERO
	demo.team[1].position = middle + Vector2(-600.0, -350.0)
	await _frames(60)
	var before: Vector2 = demo.camera.position
	demo.swap_to(1)
	for one in demo.team:
		one.brain = null
		one.move_intent = Vector2.ZERO
	await _frames(90)
	print("view %s -> %s, controlled %s at %s" % [before, demo.camera.position, demo.controlled.display_name, demo.controlled.position])
	_check(demo.camera.position.distance_to(before) > 200.0, "swapping moves the view to the other one")
	print("failures: %d" % failures)
	quit()

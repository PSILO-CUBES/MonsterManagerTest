extends SceneTree
# Plays the catching stage through real mouse and key events. Saves screenshots
# when there is a window. Pass "quick" after -- to skip the long wandering run.

var failures := 0
var at := Vector2.ZERO  # cursor, on screen
var down := false
var shots := ""
var game
var hunt

const FREE := 0
const HIDDEN := 1
const ROPED := 2
const TUGGING := 3
const KNOCKED := 4


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/hunt_shots"
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(shots)
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.device = 32
	event.position = to
	event.global_position = to
	event.relative = to - at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	at = to
	root.push_input(event, true)


func _button(pressed: bool, index := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.device = 32
	event.position = at
	event.global_position = at
	event.button_index = index
	event.pressed = pressed
	if index == MOUSE_BUTTON_LEFT:
		down = pressed
	root.push_input(event, true)


func _click(to: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	_move(to)
	await _frames(2)
	_button(true, index)
	await _frames(2)
	_button(false, index)
	await _frames(2)
	await _settled()


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await _frames(2)
	await _settled()


## Waits until any change of screen is over.
func _settled() -> void:
	while root.get_node("Transition").busy:
		await process_frame


## Holds a key down for a number of frames.
func _hold(code: Key, frames: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.device = 16
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			await _frames(frames)
	await _frames(2)


func _screen(world: Vector2) -> Vector2:
	return root.get_canvas_transform() * world


## Looks at a point of the map.
func _look(point: Vector2) -> void:
	hunt._view = point
	await _frames(2)


## Puts a monster somewhere, standing still, and looks at it.
func _place(monster, point: Vector2) -> void:
	monster.state = FREE
	monster.visible = true
	monster.modulate.a = 1.0
	monster.position = hunt.keep_clear(point)
	monster._rest()
	monster._wait = 1000.0
	await _look(monster.position)


## Holds the button and goes round a monster until the rope is on it.
func _circle(monster, radius := 100.0) -> bool:
	_move(_screen(monster.middle() + Vector2(radius, 0)))
	await _frames(2)
	_button(true)
	await _frames(1)
	var done := false
	for i in range(1, 80):
		_move(_screen(monster.middle() + Vector2.from_angle(TAU * i / 40.0) * radius))
		await _frames(1)
		if monster.state == ROPED:
			done = true
			break
	_button(false)
	await _frames(2)
	return done


## Puts a monster somewhere with the rope already on it.
func _rope(monster, point: Vector2) -> void:
	await _place(monster, point)
	monster.hp = monster.max_hp
	monster.rope_up()
	await _frames(1)


## Presses the button on a roped monster and keeps it down.
func _grip(monster) -> void:
	_move(_screen(monster.middle()))
	_button(true)
	await _frames(1)


func _let_go() -> void:
	_button(false)
	await _frames(1)


## Keeps the cursor a distance from the held monster for a while: on the side away
## from where it is heading, or towards it.
func _keep(monster, distance: float, seconds: float, shot := "", towards := false) -> float:
	var spent := 0.0
	# Out to there at an ordinary pace.
	var out: float = (hunt.mouse_world() - monster.middle()).length()
	var angle: float = (monster.position - monster._escape_point()).angle()
	if towards:
		angle += PI
	while spent < seconds and is_instance_valid(monster) and hunt.target == monster:
		spent += 1.0 / 60.0
		out = move_toward(out, distance, 600.0 / 60.0)
		_move(_screen(monster.middle() + Vector2.from_angle(angle) * out))
		await _frames(1)
	return spent


## A monster that does not run, to measure the rope with.
func _still(monster) -> void:
	monster.temper = monster.temper.duplicate()
	monster.temper["speed"] = 0.0


func _visit(ranch) -> void:
	await _key(KEY_H)
	await _click(ranch.globe.places["plains"].get_global_rect().get_center())
	hunt = ranch.hunt
	await _frames(5)
	for monster in hunt.wild():
		monster._wait = 1000.0


func _free_one():
	return hunt.wild().filter(func(m) -> bool: return m.state == FREE)[0]


func _run() -> void:
	# These count on easy baby Slimies; places have all sorts.
	(func() -> void: load("res://scripts/hunt/hunt.gd").only = "slimie").call_deferred()
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)
	await _key(KEY_H)
	var started := Time.get_ticks_msec()
	await _click(ranch.globe.places["plains"].get_global_rect().get_center())
	print("the plains opened in %d ms" % (Time.get_ticks_msec() - started))
	hunt = ranch.hunt
	_check(hunt != null, "clicking Plains goes there")
	if hunt == null:
		_end()
		return
	await _frames(10)
	_check(hunt.wild().size() == 10 and hunt.caves.size() == 7, "ten wild monsters and seven caves")
	_check(hunt.size == Vector2(5760, 3264) and hunt.camera.position.distance_to(hunt.size / 2.0) < 3.0, "you arrive in the middle of a big map")
	await _shot("1_arrive")

	# --- Looking around ---
	var from: Vector2 = hunt.camera.position
	await _hold(KEY_D, 30)
	var moved: float = hunt.camera.position.x - from.x
	_check(moved > 550.0 and moved < 750.0, "D moves the view right (%.0f in half a second)" % moved)
	await _hold(KEY_S, 20)
	_check(hunt.camera.position.y > from.y + 300.0, "S moves it down")
	await _hold(KEY_D, 400)
	await _hold(KEY_S, 400)
	_check(hunt.camera.position.distance_to(hunt.size - Vector2(960, 540)) < 3.0, "it stops at the bottom right of the map")
	await _shot("2_corner")
	await _hold(KEY_A, 400)
	await _hold(KEY_W, 400)
	_check(hunt.camera.position.distance_to(Vector2(960, 540)) < 3.0, "and at the top left")

	# --- Everyone wandering ---
	var stuck := 0
	var hid := {}
	var frames := 600 if "quick" in OS.get_cmdline_user_args() else 7200
	var before: int = hunt.wild().size()
	for i in frames:
		await process_frame
		for monster in hunt.wild():
			if monster.state == HIDDEN:
				hid[monster] = true
			elif monster.position.distance_to(hunt.keep_clear(monster.position, monster.goal == 2)) > 4.0:
				stuck += 1
	print("after %d s: %d hid in caves, %d ran off, %d left" % [frames / 60, hid.size(), before - hunt.wild().size(), hunt.wild().size()])
	_check(stuck == 0, "wandering monsters keep clear of obstacles (%d bad frames)" % stuck)

	# --- Fresh visit for the rest ---
	await _key(KEY_ESCAPE)
	await _frames(5)
	await _key(KEY_H)
	await _click(ranch.globe.places["plains"].get_global_rect().get_center())
	hunt = ranch.hunt
	await _frames(5)
	for monster in hunt.wild():
		monster._wait = 1000.0

	# --- Caves ---
	var cave: Dictionary = hunt.caves[1]
	var hider = hunt.wild()[0]
	await _place(hider, cave["front"] + Vector2(260, 150))
	hider._go_hide(cave, hider.WALK_SPEED)
	var seen_entering := false
	for i in 900:
		await process_frame
		if hider.state == HIDDEN and hider.modulate.a < 0.8 and hider.modulate.a > 0.3 and not seen_entering:
			seen_entering = true
			await _shot("3_going_in")
		if hider.state == HIDDEN and hider.modulate.a == 0.0:
			break
	_check(hider.state == HIDDEN and hider.modulate.a == 0.0, "it walks into the cave out of sight")
	_move(_screen(hider.middle() + Vector2(100, 0)))
	await _frames(1)
	_button(true)
	for i in range(1, 60):
		_move(_screen(hider.middle() + Vector2.from_angle(TAU * i / 40.0) * 100.0))
		await _frames(1)
	_button(false)
	await _frames(1)
	_check(hider.state == HIDDEN, "it cannot be roped in there")
	var out_after := 0
	for i in 1200:
		await process_frame
		out_after += 1
		if hider.state == FREE:
			break
	_check(hider.state == FREE and hider.modulate.a == 1.0, "it comes out again (%.0f s)" % (out_after / 60.0))

	# --- Running off ---
	var leaver = hunt.wild()[1]
	await _place(leaver, Vector2(200, 1400))
	var way_out: Variant = hunt.exit_near(leaver.position)
	_check(way_out != null and way_out.x < 0.0, "near the left edge the way out is left (%s from %s)" % [way_out, leaver.position.round()])
	_check(hunt.exit_near(hunt.size / 2.0) == null, "there is none from the middle")
	var count: int = hunt.wild().size()
	var decisions := 0
	for i in 7200:
		await process_frame
		if not is_instance_valid(leaver) or not leaver in hunt.wild():
			break
		if leaver.state == FREE and leaver.goal == 0 and leaver._wait > 0.0:
			# Not leaving yet: put it back near the edge and let it choose again.
			leaver.position = hunt.keep_clear(Vector2(200, 1400))
			leaver._wait = 0.01
			decisions += 1
		if leaver.goal == 2 and i % 10 == 0 and leaver.position.x < 100.0:
			await _shot("4_leaving")
	_check(hunt.wild().size() == count - 1, "one left near the edge runs off the map")
	print("it chose to leave after %d choices" % decisions)

	# --- Roping ---
	var middle := Vector2(2900, 1650)
	var first = hunt.wild()[0]
	await _place(first, middle)
	_check(await _circle(first), "circling a monster ropes it")
	_check(first.state == ROPED and hunt.target == null, "letting go leaves it roped")
	var spot: Vector2 = first.position
	var way: Vector2 = first._escape_point()
	var gap: float = spot.distance_to(way)
	await _frames(70)
	await _look(first.position)
	await _shot("5_roped_running")
	_check(first.state == ROPED and first.position.distance_to(spot) > 100.0, "left alone it runs about (%.0f in just over a second)" % first.position.distance_to(spot))
	_check(first.position.distance_to(way) < gap - 100.0, "towards its way out (%.0f to %.0f)" % [gap, first.position.distance_to(way)])

	# --- Hold to tug, let go to stop ---
	await _rope(first, middle)
	_still(first)
	await _grip(first)
	_check(first.state == TUGGING and hunt.target == first, "holding the button on it starts the tug of war")
	await _keep(first, 90.0, 2.0)
	_check(first.hp == first.max_hp and hunt.target == first, "too close wears nothing down")
	_check(hunt.lasso.sag > 40.0, "and the rope hangs loose (%.0f)" % hunt.lasso.sag)
	await _keep(first, 90.0, 0.2, "")
	await _shot("6_slack")
	await _keep(first, 370.0, 0.8)
	var worn: float = first.hp
	await _keep(first, 370.0, 1.0)
	_check(hunt.target == first and first.hp == worn, "nor does too far")
	_check(hunt.lasso.sag == 0.0 and hunt.lasso.strain > 0.5, "and the rope is tight and red (%.2f)" % hunt.lasso.strain)
	await _keep(first, 370.0, 0.2)
	await _shot("7_strained")
	await _keep(first, 240.0, 1.0)
	_check(hunt.lasso.sag == 0.0 and hunt.lasso.strain < 0.1, "at the right distance it is tight and plain")
	worn = first.hp
	await _keep(first, 240.0, 1.0)
	_check(absf((worn - first.hp) - 3.3) < 0.2, "and it loses 3.3 HP a second (%.1f)" % (worn - first.hp))
	worn = first.hp
	await _frames(15)
	_check(worn - first.hp > 0.15, "with a still hand too (%.1f)" % (worn - first.hp))
	await _let_go()
	worn = first.hp
	_check(first.state == ROPED and hunt.target == null and not hunt.lasso.holding, "letting go stops the tug of war and leaves it roped")
	await _frames(60)
	_check(first.hp == worn and worn < first.max_hp, "it keeps what it lost (%.0f left)" % worn)
	await _grip(first)
	await _keep(first, 240.0, 1.0)
	_check(hunt.target == first and first.hp < worn - 1.6, "taking hold again carries on")
	# Let go outside the window: all that arrives is motion without the button.
	down = false
	_move(at + Vector2(1, 0))
	await _frames(2)
	_check(hunt.target == null and first.state == ROPED, "a button let go elsewhere also stops it")
	await _grip(first)
	await _keep(first, 240.0, 20.0)
	_check(first.state == KNOCKED and hunt.target == null, "it gets knocked out")
	await _let_go()
	_check(first.state == KNOCKED, "and stays so when you let go")
	await _look(first.position)
	await _shot("8_knocked_out")
	var owned: int = game.monsters.size()
	await _click(_screen(first.middle()))
	_check(game.monsters.size() == owned + 1 and hunt.caught.size() == 1, "clicking it takes it along")
	var taken = game.monsters[-1]
	_check(taken.sprite == "slimie" and taken.stage == "baby" and taken.hp == 20 + taken.iv["hp"] * 12 / 15 and not taken.injured, "a healthy baby Slimie")

	# --- Fighting and dragging it ---
	var puller = hunt.wild()[0]
	await _rope(puller, middle)
	await _grip(puller)
	_check(puller.state == TUGGING, "holding a running one")
	await _keep(puller, 240.0, 0.8)
	way = puller._escape_point()
	gap = puller.position.distance_to(way)
	await _keep(puller, 240.0, 1.0)
	var gain: float = gap - puller.position.distance_to(way)
	_check(gain > 40.0 and gain < 120.0, "held back at the right distance it still gains on its way out (%.0f a second)" % gain)
	await _keep(puller, 390.0, 0.6)
	way = puller._escape_point()
	gap = puller.position.distance_to(way)
	await _keep(puller, 390.0, 1.0)
	_check(puller.position.distance_to(way) > gap + 40.0, "pulled hard it is dragged back (%.0f a second)" % (puller.position.distance_to(way) - gap))
	await _keep(puller, 240.0, 0.8, "")
	await _keep(puller, 240.0, 0.2)
	await _shot("9_tug")
	await _let_go()

	# --- How long from nothing to knocked out ---
	var timed = hunt.wild()[1]
	await _rope(timed, middle)
	await _grip(timed)
	var took: float = await _keep(timed, 240.0, 30.0)
	await _let_go()
	_check(timed.state == KNOCKED and took > 5.5 and took < 8.0, "pulling away from its way out, about six seconds (%.1f)" % took)
	await _click(_screen(timed.middle()))
	game.monsters.pop_back()
	hunt.caught.pop_back()

	# --- Getting away ---
	var diver = _free_one()
	var cave2: Dictionary = hunt.caves[1]
	await _rope(diver, cave2["front"] + Vector2(-340, 120))
	_check(diver._escape_cave == cave2, "by a cave, that is its way out")
	await _grip(diver)
	await _keep(diver, 240.0, 0.8)
	await _let_go()
	var spent := 0
	while diver.state == ROPED and spent < 900:
		await _frames(1)
		spent += 1
	_check(diver.state == HIDDEN and diver.hp < diver.max_hp, "it gets into the cave, rope off, lost HP stays lost (%.1f s later)" % (spent / 60.0))
	_check(hunt._message.text.contains("into a cave"), "with a message")
	await _frames(60)
	_check(diver.modulate.a == 0.0 and not diver.is_roped(), "and is out of sight")

	var dragged = _free_one()
	await _rope(dragged, cave2["front"] + Vector2(-300, 120))
	await _grip(dragged)
	await _keep(dragged, 240.0, 10.0, "", true)
	_check(dragged.state == HIDDEN and hunt.target == null and not hunt.lasso.holding, "it can get there while you hold it, if you pull that way")
	await _let_go()

	var runner = _free_one()
	await _rope(runner, Vector2(330, 2200))
	_check(runner._escape_cave.is_empty() and runner._escape_exit.x < 0.0, "by the edge, off the map is its way out")
	var count_before: int = hunt.wild().size()
	spent = 0
	while is_instance_valid(runner) and runner in hunt.wild() and spent < 900:
		if spent == 60:
			await _look(runner.position)
			await _shot("10_running_off")
		await _frames(1)
		spent += 1
	_check(hunt.wild().size() == count_before - 1 and hunt._message.text.contains("off the map"), "left alone it runs off the map, rope and all (%.1f s)" % (spent / 60.0))

	var yanker = _free_one()
	await _rope(yanker, Vector2(300, 2200))
	count_before = hunt.wild().size()
	await _grip(yanker)
	await _keep(yanker, 240.0, 10.0, "", true)
	_check(hunt.wild().size() == count_before - 1 and hunt.target == null and not hunt.lasso.holding, "and off it goes while held too")
	await _let_go()

	# --- Several roped, and breaking ---
	await _key(KEY_ESCAPE)
	await _frames(10)
	await _visit(ranch)
	var one = hunt.wild()[0]
	var two = hunt.wild()[1]
	await _place(two, middle + Vector2(0, 600))
	await _place(one, middle)
	_check(await _circle(one, 70.0), "rope on one")
	await _place(two, one.position + Vector2(320, 120))
	_check(await _circle(two, 70.0) and one.is_roped() and two.is_roped(), "two can be roped at once")
	await _look((one.position + two.position) / 2.0)
	await _grip(one)
	_check(hunt.target == one and two.state == ROPED, "you hold one, the other runs")
	await _keep(one, 240.0, 0.5)
	await _shot("11_two_roped")
	_move(_screen(one.middle() + Vector2(-480, 0)))
	await _frames(2)
	_check(hunt.target == null and one.state == FREE and one.hp < one.max_hp, "too far breaks the rope, lost HP stays lost")
	_check(one._speed == one.FLEE_SPEED, "and it flees")
	_check(two.state == ROPED, "the other stays roped")
	await _let_go()
	await _rope(two, middle)
	_still(two)
	await _grip(two)
	await _frames(30)
	for i in 40:
		if hunt.target == null:
			break
		_move(_screen(two.middle() + Vector2(250.0 if i % 8 < 4 else -250.0, 0)))
		await _frames(1)
	_check(hunt.target == null and two.state == FREE, "a hand too fast breaks the rope")
	await _let_go()

	# --- Moving the view does not break the rope ---
	await _rope(two, middle)
	_still(two)
	await _grip(two)
	await _keep(two, 240.0, 0.8)
	await _hold(KEY_D, 8)
	await _hold(KEY_A, 8)
	_check(hunt.target == two, "a short look to the side keeps the rope")
	await _let_go()
	two.state = FREE
	two._wait = 1000.0

	# --- Food ---
	var third = _free_one()
	await _place(third, middle + Vector2(-400, 100))
	# Nobody else near enough to get to the food first.
	for m in hunt.wild():
		if m != third and m.state == FREE and m.position.distance_to(third.position) < 600.0:
			m.position = hunt.keep_clear(m.position + Vector2(1600, 0))
	third._wait = 0.5
	await _click(_screen(third.position + Vector2(90, 10)), MOUSE_BUTTON_RIGHT)
	for i in 600:
		await process_frame
		if third.calm:
			break
	await _frames(5)
	_check(third.calm and hunt.food.get_child_count() == 0, "a monster eats the food and is calm")
	for i in 5:
		await _click(_screen(middle + Vector2(i * 90, 300)), MOUSE_BUTTON_RIGHT)
	_check(hunt.food.get_child_count() <= 3, "no more than three pieces lie about")
	await _rope(third, middle)
	spot = third.position
	await _frames(60)
	await _look(third.position)
	await _shot("12_calm_roped")
	var ran: float = third.position.distance_to(spot)
	_check(ran > 50.0 and ran < 90.0, "a calm one runs at half speed (%.0f in a second)" % ran)
	third.state = FREE
	third._wait = 1000.0

	# --- A harder temper, not used by any monster yet ---
	var wildcat = hunt.wild().filter(func(m) -> bool: return m.state == FREE and not m.calm)[0]
	await _rope(wildcat, middle)
	wildcat.temper = {"speed": 200.0, "turn": 5.0, "weave": 0.2, "weave_time": 1.0,
			"jink": 1.5, "jink_every": Vector2(0.3, 0.6),
			"dash": 2.0, "dash_time": 0.5, "dash_every": Vector2(0.8, 1.0)}
	wildcat.rope_up()
	var fastest := 0.0
	var turned := 0.0
	for i in 150:
		spot = wildcat.position
		var heading: Vector2 = wildcat._heading
		await _frames(1)
		if wildcat.state != ROPED:
			break
		fastest = maxf(fastest, wildcat.position.distance_to(spot) * 60.0)
		turned += absf(heading.angle_to(wildcat._heading))
	_check(fastest > 350.0 and fastest < 420.0 and turned > 1.5, "its dashes and turns work (top speed %.0f, turned %.1f)" % [fastest, turned])
	wildcat.temper = third.temper
	wildcat.state = FREE
	wildcat._wait = 1000.0

	# --- A monster at the bottom can be clicked above the button ---
	var low = _free_one()
	low.position = hunt.keep_clear(Vector2(9999, 9999))
	low.state = KNOCKED
	await _look(low.position)
	_check(_screen(low.middle()).y + 12.0 < 660.0, "the bottom of the map is clear of the button")
	owned = game.monsters.size()
	await _click(_screen(low.middle() + Vector2(0, 12)))
	_check(ranch.hunt == hunt and game.monsters.size() == owned + 1, "and it is grabbed")

	# --- Felled past the edge ---
	var edge = _free_one()
	edge.position = Vector2(-20, 2000)
	edge.state = KNOCKED
	await _frames(90)
	_check(edge in hunt.wild() and edge.position.x >= 59.0, "one knocked out past the edge is drawn back")

	# --- The cap ---
	var data: Dictionary = load("res://data/ranch_data.gd").STARTERS[0]
	var real: int = game.monsters.size()
	while game.monsters.size() < 6:
		game.monsters.append(load("res://scripts/ranch/raised_monster.gd").create_egg(data))
	var extra = _free_one()
	await _place(extra, middle)
	_check(not await _circle(extra), "a full ranch cannot rope more")
	extra.state = KNOCKED
	await _click(_screen(extra.middle()))
	_check(game.monsters.size() == 6 and extra in hunt.wild(), "nor take one")
	while game.monsters.size() > real:
		game.monsters.pop_back()

	# --- Home ---
	var brought: int = hunt.caught.size()
	await _key(KEY_ESCAPE)
	await _frames(20)
	_check(ranch.hunt == null and ranch.visible and ranch.hud.visible and ranch.camera.is_current(), "Esc returns to the ranch")
	_check(ranch.critters.get_child_count() == game.monsters.size(), "the catch walks the ranch (%d, %d caught this visit)" % [ranch.critters.get_child_count(), brought])
	var clock: float = game.ranch_seconds
	await _frames(30)
	_check(game.ranch_seconds > clock, "ranch time runs again")

	# --- Left to themselves, how long they take to get away ---
	await _visit(ranch)
	var who: Dictionary = hunt.wild()[0].entry
	var results := {}
	var ticks := [0]
	for i in 50:
		hunt._add_wild(who)
	var crowd: Array = hunt.wild().slice(10)
	for m in crowd:
		m.position = hunt.keep_clear(Vector2(randf(), randf()) * hunt.size)
		m.rope_up()
		m.ran_off.connect(func(x) -> void: results[x.get_instance_id()] = ["off", ticks[0]])
		m.slipped_away.connect(func(x) -> void: results[x.get_instance_id()] = ["cave", ticks[0]])
	var blocked := 0
	while results.size() < crowd.size() and ticks[0] < 2400:
		await process_frame
		ticks[0] += 1
		for m in hunt.wild():
			if m.state == ROPED and m.position.distance_to(hunt.keep_clear(m.position, m._escape_cave.is_empty())) > 4.0:
				blocked += 1
	var times := []
	var into := 0
	for r in results.values():
		times.append(r[1] / 60.0)
		if r[0] == "cave":
			into += 1
	times.sort()
	_check(results.size() == crowd.size(), "every one roped and left alone gets away (%d of %d)" % [results.size(), crowd.size()])
	if not times.is_empty():
		print("escapes: %d into caves, %d off the map; quickest %.1f s, middle %.1f s, slowest %.1f s" % [into, times.size() - into, times[0], times[times.size() / 2], times[-1]])
	_check(blocked == 0, "without crossing obstacles (%d bad frames)" % blocked)

	await _key(KEY_ESCAPE)
	await _frames(10)
	await _visit(ranch)
	_check(ranch.hunt != null and ranch.hunt.wild().size() == 10, "a new visit has ten again")
	await _click(Vector2(1129, 684))
	await _frames(10)
	_check(ranch.hunt == null and ranch.visible, "the Back button returns too")
	await _key(KEY_F)
	_check(ranch.battle_menu.visible, "battle menu still opens")
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

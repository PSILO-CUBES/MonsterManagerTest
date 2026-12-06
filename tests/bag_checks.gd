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
	shots = (get_script() as Script).resource_path.get_base_dir() + "/bag_shots"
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


## Knocks a monster out where it stands and grabs it with a click.
func _take(monster, spot: Vector2) -> void:
	_still(monster)
	_place(monster, spot)
	await _look(spot)
	monster.rope_up()
	monster.state = TUGGING
	monster.hurt(100000.0)
	await _frames(2)
	await _click(_screen(monster.middle()))


func _run() -> void:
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
	await _visit(ranch)
	var middle := Vector2(2900, 1650)
	var bag: Vector2 = hunt.bag_button.position + hunt.bag_button.size / 2.0
	var menu = hunt.bag_menu
	for other in hunt.wild().slice(2):
		other.position = hunt.keep_clear(other.position + Vector2(0, 2500))

	_check(hunt.bag_button.icon != null and hunt.bag_button.size == Vector2(90, 78), "the bag is on screen (%s)" % hunt.bag_button.size)
	await _click(bag)
	_check(menu.visible and menu.cards.get_child_count() == 0 and menu._empty.visible, "clicking it opens it, empty")
	await _click(bag)
	_check(not menu.visible, "clicking it again closes it")

	# Catching.
	var owned: int = game.monsters.size()
	var count: int = hunt.wild().size()
	var m = hunt.wild()[0]
	await _take(m, middle)
	_check(hunt.caught.size() == 1 and game.monsters.size() == owned + 1 and hunt.wild().size() == count - 1, "a grabbed monster is yours at once")
	_check(hunt._effects.get_child_count() == 1, "with a catching effect")
	var effect = hunt._effects.get_child(0)
	var landed := [0]
	effect.arrived.connect(func() -> void: landed[0] += 1)
	await _frames(8)
	_check(effect._picture.visible and effect._picture.scale.x < 1.0 and effect._radius > 0.0, "it shrinks into a ball")
	if shots != "":
		await _shot("1_morph")
	await _frames(22)
	var halfway: Vector2 = effect._ball
	_check(not effect._picture.visible and effect._sparks.size() > 5 and halfway.distance_to(bag) > 40.0, "the ball flies off, trailing sparks")
	if shots != "":
		await _shot("2_flight")
	await _frames(14)
	_check(effect._ball.distance_to(bag) < halfway.distance_to(bag), "towards the bag")
	await _frames(10)
	_check(landed[0] == 1 and not hunt.bag_button.scale.is_equal_approx(Vector2.ONE), "it lands once and the bag jumps (%.2f)" % hunt.bag_button.scale.x)
	if shots != "":
		await _shot("3_landed")
	await _frames(40)
	_check(hunt._effects.get_child_count() == 0 and hunt.bag_button.scale.is_equal_approx(Vector2.ONE), "then all is tidy again")

	# Panning during the first part does not leave the effect behind.
	var m2 = hunt.wild()[0]
	await _take(m2, middle)
	effect = hunt._effects.get_child(0)
	var spot: Vector2 = effect._from
	Input.action_press("move_right")
	await _frames(10)
	Input.action_release("move_right")
	_check(effect._picture.position.distance_to(hunt.on_screen(spot)) < 6.0, "the effect stays over the spot while you look around")
	await _frames(80)

	# The bag pauses the hunt.
	var walker = hunt.wild()[0]
	walker.state = FREE
	walker._go_to(walker.position + Vector2(600, 0), 0, 70.0)
	await _frames(5)
	await _click(bag)
	_check(menu.visible and menu.cards.get_child_count() == 2, "the bag lists both")
	if shots != "":
		await _frames(3)
		await _shot("4_bag")
	var at: Vector2 = walker.position
	var view: Vector2 = hunt.camera.position
	var food: int = hunt.food.get_child_count()
	Input.action_press("move_left")
	await _frames(30)
	Input.action_release("move_left")
	_check(walker.position == at and hunt.camera.position == view, "nothing moves while it is open")
	_move(Vector2(640, 600))
	for pressed in [true, false]:
		var right := InputEventMouseButton.new()
		right.device = 16
		right.button_index = MOUSE_BUTTON_RIGHT
		right.pressed = pressed
		right.position = Vector2(640, 600)
		root.push_input(right, true)
	await _click(Vector2(300, 600))
	_check(hunt.food.get_child_count() == food and not hunt._drawing, "clicks stay in the bag")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not menu.visible and ranch.hunt == hunt and not root.get_node("Transition").busy, "Esc closes the bag, not the hunt")
	await _frames(20)
	_check(walker.position != at, "and the hunt carries on")
	await _click(bag)
	await _click(menu.close_button.get_global_rect().get_center())
	_check(not menu.visible, "so does its Close button")

	# Releasing.
	await _look(middle)
	for other in hunt.wild():
		_still(other)
		other.position = hunt.keep_clear(Vector2(600, 600))
	await _click(bag)
	await _frames(3)
	var first = hunt.caught[0]
	var kept = hunt.caught[1]
	var button: Button = menu.cards.get_child(0).find_child("Release", true, false)
	count = hunt.wild().size()
	owned = game.monsters.size()
	await _click(button.get_global_rect().get_center())
	_check(hunt.caught == [kept] and game.monsters.size() == owned - 1 and not first in game.monsters, "Release gives up that one only")
	_check(not menu.visible and hunt.wild().size() == count + 1, "the bag closes and it is out")
	var free = hunt.wild().back()
	_check(free.state == KNOCKED and free.hp == 0.0 and free.entry["name"] == "Slimie", "lying knocked out")
	var off: Vector2 = free.position - hunt.camera.position
	_check(off.length() < 300.0, "in the middle of your view (%.0f, %.0f)" % [off.x, off.y])
	_check(hunt._count.text == "Room %d/32" % game.room_used(), "and the count goes down (%s)" % hunt._count.text)
	if shots != "":
		await _frames(5)
		await _shot("5_released")
	await _frames(60 * 9 - 10)
	_check(free.state == KNOCKED, "still down after 9 seconds")
	# Time in the bag does not count.
	await _click(bag)
	await _frames(180)
	await _click(bag)
	_check(free.state == KNOCKED, "the bag holds that clock too")
	await _frames(70)
	_check(free.state == FREE and free.hp > 0.0 and free.hp < free.max_hp and free._healing, "up at about 10 seconds, recovering (%.0f of %.0f)" % [free.hp, free.max_hp])
	var early: float = free.hp
	await _frames(90)
	_check(free.hp > early, "its HP climbs")
	if shots != "":
		await _look(free.position)
		await _frames(3)
		await _shot("6_regen")
	await _frames(240)
	_check(free.hp == free.max_hp and not free._healing, "to full")

	# Grabbing a released one before it wakes.
	await _look(middle)
	count = hunt.wild().size()
	owned = game.monsters.size()
	hunt.release(hunt.caught[0])
	free = hunt.wild().back()
	await _frames(3)
	await _click(_screen(free.middle()))
	_check(hunt.caught.size() == 1 and game.monsters.size() == owned and hunt.wild().size() == count, "it can be grabbed straight back")
	await _frames(60 * 11)
	_check(hunt._effects.get_child_count() == 0, "with nothing left behind")

	# Roped while recovering, it keeps what it has got back.
	hunt.release(hunt.caught[0])
	free = hunt.wild().back()
	free._wake = 0.01
	await _frames(60)
	var partial: float = free.hp
	free.rope_up()
	_still(free)
	free.state = ROPED
	await _frames(30)
	_check(partial > 0.0 and partial < free.max_hp and absf(free.hp - partial) < 0.01, "roped while recovering, it gets no more back (%.1f, %.1f)" % [partial, free.hp])
	free.state = TUGGING
	free.hurt(100000.0)
	await _frames(60 * 12)
	_check(free.state == KNOCKED and free.hp == 0.0, "knocked out by your rope it stays down")
	free.break_free()
	_still(free)
	_check(hunt.caught.is_empty(), "(bag empty)")

	# A full ranch: releasing makes room.
	game.monsters.assign(hunt.caught)
	while game.has_room():
		var one = hunt.wild()[0]
		await _take(one, middle)
	var spare = hunt.wild()[0]
	_still(spare)
	spare.state = KNOCKED
	_place(spare, middle)
	await _look(middle)
	hunt.grab(spare)
	_check(spare in hunt.wild(), "a full ranch takes no more")
	await _click(bag)
	await _frames(3)
	var most: int = menu.cards.get_child_count()
	var rects: Array = menu.cards.get_children().map(func(c) -> Rect2: return c.get_global_rect())
	_check(rects.all(func(r: Rect2) -> bool: return r.position.x >= 0.0 and r.end.x <= 1280.0), "all %d cards fit" % most)
	_check(not hunt._effects.visible, "no ball flies over the open bag")
	if shots != "":
		await _shot("7_full")
	await _click(menu.cards.get_child(most - 1).find_child("Release", true, false).get_global_rect().get_center())
	_check(game.has_room(), "releasing one makes room")

	# Home with what is left.
	var home: Array = hunt.caught.duplicate()
	await _key(KEY_ESCAPE)
	await _settled()
	_check(ranch.hunt == null and home.all(func(one) -> bool: return one in game.monsters), "the rest come home (%d)" % home.size())
	_end()


func _end() -> void:
	print("failures: %d" % failures)
	quit()

class_name Hunt
extends Node2D
## A hunting ground, looked around with the move keys. Draw a loop of rope round
## a wild monster; it runs for cover until you hold the button on it for a tug of
## war. Keep your hand the right distance away until it is knocked out, then grab
## it to take it home. Food calms them first. Or set down your baited cage and
## take whoever walks into it. What you catch goes in your bag, from where you can
## release it again.

signal return_requested(caught: Array[RaisedMonster])

const ClickSparks := preload("res://scripts/visuals/click_sparks.gd")
const CatchEffect := preload("res://scripts/hunt/catch_effect.gd")
const BagMenu := preload("res://scripts/hunt/bag_menu.gd")
const TerrainPainter := preload("res://scripts/hunt/terrain_painter.gd")
const Cage := preload("res://scripts/hunt/cage.gd")
const HuntPanel := preload("res://scripts/hunt/hunt_panel.gd")
## The picture in art/props for each letter of a map that stands for one, before the
## look of the place swaps some for its own.
const PROPS := {"T": "tree", "r": "boulder", "k": "rocks", "h": "bush", "s": "stump", "l": "logs",
		"p": "palm"}

## Screen pixels per world pixel, as on the ranch.
const ZOOM := 2.0 / 3.0
## World pixels the view moves each second.
const PAN_SPEED := 1300.0
## How far inside the map's sides, and its top and bottom, a monster stays unless
## it is leaving. The room above and below keeps it clear of the writing and the
## button on screen when the view is at the edge.
const MARGIN := Vector2(60.0, 180.0)
## A monster this close to the edge of the map may run off it.
const EDGE_ZONE := 420.0
## How far past the edge it heads.
const BEYOND := 150.0
## How far from a cave's foot the way in and the inside are.
const CAVE_FRONT := 66.0
const CAVE_INSIDE := -12.0
## How close to a monster a click acts on it. Roped ones are on the move.
const GRAB_RADIUS := 54.0
const ROPED_RADIUS := 72.0
const MAX_FOOD := 3
## How many apples and gems lie about, how often one more turns up, and how many
## of them are gems.
const PICKUPS := 8
## The least room between two of them, so that they lie spread over the map.
const PICKUPS_APART := 650.0
const PICKUP_EVERY := 20.0
const GEM_CHANCE := 0.07
## Of what is buried: a gem, credits, otherwise an apple.
const CREDITS_CHANCE := 0.33
const CREDITS_FOUND := 2
## Food this near an open cage goes into it as bait.
const BAIT_RADIUS := 130.0
## Seconds into a tug of war during which speed cannot break the rope.
const SETTLE_SECONDS := 0.35

## For tests: every wild monster is this species, "" for the place's own.
static var only := ""
## The ground painted for each place, kept for the next visit.
static var _grounds := {}

## A key of HuntData.NODES; set before adding the hunt to the tree.
var node_id := "plains"
## The one on your belt, an entry of HuntData.ROPES.
var rope: Dictionary
## The size of the whole map.
var size := Vector2.ZERO
## Its heights, what blocks the way and the ways round.
var terrain: Terrain
## The monsters taken during this visit.
var caught: Array[RaisedMonster] = []
## The monster in the tug of war, null if none.
var target: WildMonster
## The monster of yours that came along, if you picked one.
var companion: Companion
var _pickups: Array[Dictionary] = []
var _pickup_wait := PICKUP_EVERY

var lasso := Lasso.new()
## Holds everything that stands on the ground, nearer things in front.
var world := Node2D.new()
var food := Node2D.new()
var camera := Camera2D.new()
## Each cave: "front", where a monster goes to get in, and "inside".
var caves: Array[Dictionary] = []
var bag_button := Button.new()
var bag_menu := BagMenu.new()
## Picks up your one cage, to set it down somewhere.
var cage_button := Button.new()
## Lit while the rope is in your hand, which it is when no cage or bait is.
var rope_button := Button.new()
## The cage on the ground, null while you carry it.
var cage: Cage
## Puts bait down, to go in a cage that is near.
var bait_button := Button.new()
## Opens the tool belt, to change what hangs on it.
var belt_button := Button.new()
var belt_menu := BeltMenu.new()
## The map, and what is known of the monster you point at.
var panel := HuntPanel.new()
## The outline of the cage or bait under your hand while you choose a spot, else
## null; and which of the two it is, "cage" or "bait".
var _placing: Node2D
var _placing_kind := ""

## What stands on the ground, as for RanchArt.shadow().
var _props: Array[Dictionary] = []
## Points past the edge of the map that can be walked off to.
var _exits: Array[Vector2] = []
var _wild: Array[WildMonster] = []
## Which wild entry each caught monster was, to let it out again as.
var _caught_from := {}
## Holds the catching effects, over the rest of the screen.
var _effects := Node2D.new()
## Mouse 3 is dragging the ground, or the left button is down on the minimap.
var _dragging := false
var _on_minimap := false
## The button is down and a line is being drawn.
var _drawing := false
## Mouse position on screen, now and a frame ago.
var _mouse := Vector2.ZERO
var _last_mouse := Vector2.ZERO
## Where the view is, before rounding to whole screen pixels.
var _view := Vector2.ZERO
var _spot_timer := 0.0
## How fast your hand is moving, smoothed.
var _speed := 0.0
var _tug_time := 0.0
var _count := Label.new()
var _message := Label.new()
var _message_left := 0.0


## Paints a place's ground ahead of going there, while the loading bar runs.
static func prepare(id: String) -> void:
	if not _grounds.has(id):
		var image: Image = await Transition.await_warm("hunt:" + id, paint_ground.bind(id))
		if not _grounds.has(id):
			_grounds[id] = ImageTexture.create_from_image(image)


## Pre-paints unlocked hunting grounds one after another in the background.
static func warm_unlocked(preferred := "") -> void:
	var queue: Array[String] = []
	if preferred != "" and HuntData.open(HuntData.NODES[preferred], Game.effective_rank()) and not _grounds.has(preferred):
		queue.append(preferred)
	for id: String in HuntData.NODES:
		if id != preferred and HuntData.open(HuntData.NODES[id], Game.effective_rank()) and not _grounds.has(id):
			queue.append(id)
	_warm_next(queue)


static func _warm_next(queue: Array[String]) -> void:
	while not queue.is_empty() and _grounds.has(queue[0]):
		queue.remove_at(0)
	if queue.is_empty():
		return
	var id: String = queue[0]
	var rest := queue.slice(1)
	Transition.warm("hunt:" + id, paint_ground.bind(id), func(image: Image) -> void:
		if image != null and not _grounds.has(id):
			_grounds[id] = ImageTexture.create_from_image(image)
		_warm_next(rest))


## The ground of a place.
static func paint_ground(id: String) -> Image:
	var place: Dictionary = HuntData.NODES[id]
	var disk_key := "hunt_%s_%s_%s" % [id, place["biome"], str(place["ground"])]
	var cached := RoomPainter.cache_load(disk_key)
	if cached != null:
		return cached
	var shape := Terrain.new(place["ground"])
	var art := shape.size * TerrainPainter.SIDE
	var look := ThemeLooks.of(place["biome"])
	var image := TerrainPainter.paint(shape, RoomPainter.ground_image(art.x, art.y, look), look)
	RoomPainter.cache_save_async(disk_key, image)
	return image


func _ready() -> void:
	var place: Dictionary = HuntData.NODES[node_id]
	terrain = Terrain.new(place["ground"])
	size = Vector2(terrain.size * Terrain.CELL)
	_add_ground()
	world.y_sort_enabled = true
	add_child(world)
	_add_things()
	_find_exits()
	food.y_sort_enabled = true
	world.add_child(food)
	camera.zoom = Vector2.ONE * ZOOM
	add_child(camera)
	camera.make_current()
	_view = size / 2.0
	_pan(0.0)
	var challengers := 0
	for i in HuntData.WILD_COUNT:
		var who := HuntData.entry_of(only, "baby") if only != "" else HuntData.roll(node_id, challengers, Game.hunt_luck())
		challengers += int(who["stage"] == "challenger")
		_add_wild(who)
	_add_companion()
	for i in PICKUPS:
		_add_pickup()
	add_child(Weather.new(place["biome"]))
	add_child(Daylight.new())
	add_child(lasso)
	# Over everything standing, under the monsters' HP bars.
	lasso.z_index = 4
	_add_hud()
	_mouse = get_viewport().get_mouse_position()
	_last_mouse = _mouse
	print("[Hunt] %s: %d wild monsters" % [place["name"], _wild.size()])


func _process(delta: float) -> void:
	rope_button.set_pressed_no_signal(_placing_kind == "")
	if bag_menu.visible or belt_menu.visible:
		return
	_pan(delta)
	# Measured on screen, so that moving the view does not count.
	var moved := (_mouse - _last_mouse) / ZOOM
	_last_mouse = _mouse
	if target != null:
		_tug(mouse_world(), moved, delta)
	elif _drawing:
		var loop := lasso.extend(mouse_world(), rope["trail"])
		if not loop.is_empty():
			_catch(loop)
	if _placing != null:
		_placing.position = keep_clear(mouse_world())
	_update_hover()
	_pickup_wait -= delta
	if _pickup_wait <= 0.0:
		_pickup_wait = PICKUP_EVERY
		if _pickups.size() < PICKUPS:
			_add_pickup()
	_spot_timer -= delta
	if _spot_timer <= 0.0:
		_spot_timer = 0.25
		_note_seen()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""


## What the camera shows is what you have seen: the Monstropedia notes those.
func _note_seen() -> void:
	var half := get_viewport_rect().size / 2.0 / ZOOM
	var shown := Rect2(camera.position - half, half * 2.0)
	for monster: WildMonster in _wild:
		if is_instance_valid(monster) and shown.has_point(monster.position):
			Game.spot(monster.entry["sprite"])


func mouse_world() -> Vector2:
	# Worked out from the camera, which may have moved this very frame.
	return camera.position + (_mouse - get_viewport_rect().size / 2.0) / ZOOM


## Where a point of the world shows on screen.
func on_screen(point: Vector2) -> Vector2:
	return (point - camera.position) * ZOOM + get_viewport_rect().size / 2.0


## The wild monsters still here.
func wild() -> Array[WildMonster]:
	return _wild


## The nearest point to a wanted one where a monster can stand. One that is
## leaving may go past the edge of the map.
func keep_clear(point: Vector2, leaving := false) -> Vector2:
	if not leaving:
		point = point.clamp(MARGIN, size - MARGIN)
	var feet := Vector2(0.0, RanchArt.FEET)
	return terrain.nearest_open(point + feet) - feet


## Where a monster's walk from one point towards another ends, sliding along
## cliffs, walls and whatever else is in the way.
func step(from: Vector2, to: Vector2, leaving := false) -> Vector2:
	if not leaving:
		to = to.clamp(MARGIN, size - MARGIN)
	var feet := Vector2(0.0, RanchArt.FEET)
	return terrain.move(from + feet, to + feet) - feet


## The points a monster walks through to get from one place to another.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var feet := Vector2(0.0, RanchArt.FEET)
	# Nowhere to go from one island to another.
	if not terrain.reachable(from + feet, to + feet):
		return PackedVector2Array([from])
	var way := terrain.route(from + feet, to + feet)
	for i in way.size():
		way[i] -= feet
	return way


## Whether a monster can walk straight from one point to another.
func clear_walk(from: Vector2, to: Vector2) -> bool:
	var feet := Vector2(0.0, RanchArt.FEET)
	return terrain.clear_line(from + feet, to + feet)


## How far it is on foot from one point to another.
func way_length(from: Vector2, to: Vector2) -> float:
	var length := 0.0
	var last := from
	for point in route(from, to):
		length += last.distance_to(point)
		last = point
	return length


## The cave with the shortest way to it of those within reach of a point, or {} if
## there is none.
func cave_near(point: Vector2, reach: float) -> Dictionary:
	var near := caves.filter(func(cave: Dictionary) -> bool:
		return point.distance_to(cave["front"]) < reach and terrain.reachable(
				point + Vector2(0.0, RanchArt.FEET), cave["front"] + Vector2(0.0, RanchArt.FEET)))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return point.distance_squared_to(a["front"]) < point.distance_squared_to(b["front"]))
	var nearest := {}
	var best := INF
	# The three nearest as the crow flies are enough to look at.
	for cave: Dictionary in near.slice(0, 3):
		var length := way_length(point, cave["front"])
		if length < best:
			best = length
			nearest = cave
	return nearest


## Where a monster at a point would head to run off the map. Null if no way off
## is near.
func exit_near(point: Vector2) -> Variant:
	if _exits.is_empty() or edge_distance(point) >= EDGE_ZONE:
		return null
	var exit := exit_from(point)
	return exit if way_length(point, exit) < EDGE_ZONE * 2.5 else null


## The way off the map that is the shortest walk, however far that is.
func exit_from(point: Vector2) -> Vector2:
	# With no way off, a cave it is.
	if _exits.is_empty():
		var cave := cave_near(point, INF)
		return point if cave.is_empty() else cave["front"]
	var near := _exits.duplicate()
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return point.distance_squared_to(a) < point.distance_squared_to(b))
	var nearest: Vector2 = near[0]
	var best := INF
	var tried: Array[Vector2] = []
	# A few of the near ones, well apart: the nearest may be up a cliff.
	for exit: Vector2 in near:
		if tried.any(func(other: Vector2) -> bool: return other.distance_to(exit) < 500.0):
			continue
		tried.append(exit)
		var length := way_length(point, exit)
		if length < best:
			best = length
			nearest = exit
		if tried.size() == 4:
			break
	return nearest


func edge_distance(point: Vector2) -> float:
	return minf(minf(point.x, size.x - point.x), minf(point.y, size.y - point.y))


# --- View -------------------------------------------------------------------

## Moves the view with the move keys, no further than the edges of the map.
func _pan(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var half := get_viewport_rect().size / 2.0 / ZOOM
	_view = (_view + direction * PAN_SPEED * delta).clamp(half, size - half)
	# Whole screen pixels only, or the pixel art shimmers while scrolling.
	camera.position = (_view * ZOOM).round() / ZOOM
	camera.force_update_scroll()


# --- Input ------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var went: Vector2 = event.position - _mouse
		_mouse = event.position
		# Let go, perhaps outside the window.
		_dragging = _dragging and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE
		_on_minimap = _on_minimap and event.button_mask & MOUSE_BUTTON_MASK_LEFT
		if _on_minimap:
			_view = panel.point_at(_mouse)
		elif _dragging:
			_view -= went / ZOOM
			# The ground comes along, so your hand has not moved over it.
			_last_mouse = _mouse
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		_release()
	# Let go outside the window.
	elif event is InputEventMouseMotion and not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_release()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Or the ranch gets this Esc too, and clears its welcome message.
		get_viewport().set_input_as_handled()
		if belt_menu.visible:
			belt_menu.back()
		elif bag_menu.visible:
			close_bag()
		elif _placing != null:
			_stop_placing()
		else:
			leave()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = true
		elif panel.over_map(event.position):
			if event.button_index == MOUSE_BUTTON_LEFT:
				_on_minimap = true
				_view = panel.point_at(event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_press()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if _placing != null:
				_stop_placing()
			else:
				drop_food(mouse_world())


## Pressing on a knocked out monster or a full cage grabs it, and on a roped one
## takes hold of the rope. Anywhere else it starts drawing a line. With the cage
## in your hand it sets that down.
func _press() -> void:
	var point := mouse_world()
	if _placing != null:
		if _placing_kind == "cage":
			place_cage(point)
		else:
			place_bait(point)
		return
	if Input.is_key_pressed(KEY_SHIFT) and companion != null:
		if not _mark_at(point):
			order_companion(point)
		return
	var down := _monster_at(point, WildMonster.State.KNOCKED_OUT)
	var roped := _monster_at(point, WildMonster.State.ROPED, ROPED_RADIUS)
	if _full_cage_at(point):
		grab_cage()
	elif down != null:
		grab(down)
	elif target != null:
		return
	elif roped != null:
		_start_tug(roped, point)
	elif not Game.has_room():
		say(_full_message())
	else:
		_drawing = true
		lasso.start(point)


## Letting go of the button drops the line you are drawing, or ends the tug of
## war. A monster stays roped.
func _release() -> void:
	if target != null:
		target.stop_tug()
		target = null
		lasso.clear()
	elif _drawing:
		_drawing = false
		lasso.clear()


## Back to the ranch.
func leave() -> void:
	return_requested.emit(caught)


# --- Catching ---------------------------------------------------------------

## Ropes the monster inside the loop, the most central if several are.
func _catch(loop: PackedVector2Array) -> void:
	var centre := Vector2.ZERO
	for point in loop:
		centre += point / loop.size()
	var inside: WildMonster = null
	for monster in _wild:
		if monster.state == WildMonster.State.FREE \
				and Geometry2D.is_point_in_polygon(monster.middle(), loop) \
				and (inside == null or monster.middle().distance_squared_to(centre) \
						< inside.middle().distance_squared_to(centre)):
			inside = monster
	if inside == null:
		return
	inside.rope_up()
	_drawing = false
	lasso.clear()
	say("Roped %s! Hold the button on it to tug." % inside.entry["name"])
	print("[Hunt] roped %s" % inside.entry["name"])


func _start_tug(monster: WildMonster, hand: Vector2) -> void:
	target = monster
	_speed = 0.0
	_tug_time = 0.0
	target.start_tug(rope, hand)
	_show_rope(hand, 0.0)
	print("[Hunt] tug of war with %s" % target.entry["name"])


## One frame of the tug of war. `moved` is the way your hand went.
func _tug(hand: Vector2, moved: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	_speed = lerpf(_speed, moved.length() / delta, 1.0 - exp(-delta * 14.0))
	_tug_time += delta
	target.hand = hand
	var out := hand.distance_to(target.middle())
	var settled := _tug_time > SETTLE_SECONDS
	if out > rope["reach"]:
		_snap("too far")
		return
	if settled and _speed > rope["speed"]:
		_snap("too fast")
		return
	if is_yank(moved, hand - target.middle(), delta):
		target.yank(moved)
	if in_range(out) and target.hurt(float(rope["drain"]) * delta):
		say("%s is knocked out! Click it to take it along." % target.entry["name"])
		print("[Hunt] %s knocked out after %.1f s" % [target.entry["name"], _tug_time])
		target = null
		lasso.clear()
		return
	# The rope reddens past the right distance, and as the hand nears too fast.
	var strain := 0.0
	if out > rope["far"]:
		strain = lerpf(0.35, 1.0, inverse_lerp(rope["far"], rope["reach"], out))
	if settled:
		strain = maxf(strain, inverse_lerp(0.5, 1.0, _speed / float(rope["speed"])))
	_show_rope(hand, strain)


## Whether this far from the monster wears it down.
func in_range(distance: float) -> bool:
	return distance >= rope["near"] and distance <= rope["far"]


## Whether your hand moving this way in one frame yanks the monster: the rope is
## taut, the movement is sharp, and it is not back towards the monster. `from_it`
## goes from the monster to your hand.
func is_yank(moved: Vector2, from_it: Vector2, delta: float) -> bool:
	return from_it.length() >= rope["near"] and moved.length() / delta > HuntData.YANK_SPEED \
			and moved.dot(from_it.normalized()) > -0.25 * moved.length()


## Draws the rope: hanging loose when your hand is too close to do anything, tight
## otherwise.
func _show_rope(hand: Vector2, strain: float) -> void:
	var slack := clampf(1.0 - hand.distance_to(target.middle()) / float(rope["near"]), 0.0, 1.0)
	var sag := 0.0 if slack == 0.0 else lerpf(24.0, 80.0, slack)
	lasso.hold(target.rope_point(), hand, sag, strain)


func _snap(why: String) -> void:
	say("Snap! The rope broke: %s." % why)
	print("[Hunt] rope broke, %s" % why)
	target.break_free()
	target = null
	lasso.clear()


## Takes a knocked out monster with you, if there is room for it.
func grab(monster: WildMonster) -> void:
	if not Game.has_room(monster.entry["stage"]):
		say(_full_message())
		return
	_into_bag(monster.entry, monster.creature, monster.position, monster.middle())
	_remove(monster)


## Takes the monster out of the cage with you, if there is room for it. The cage
## is yours to set down again; a strong one stays there, open and still baited.
func grab_cage() -> void:
	if not Game.has_room(cage.entry["stage"]):
		say(_full_message())
		return
	_into_bag(cage.entry, cage.creature, cage.position, cage.middle())
	if HuntData.GEAR[Game.belt["cage"]].get("keeps", false):
		cage.reopen()
	else:
		_remove_cage()


## Adds a monster to yours, and shows it going into the bag.
func _into_bag(who: Dictionary, creature: Node2D, at: Vector2, middle: Vector2) -> void:
	var taken := RaisedMonster.create_grown(who)
	Game.monsters.append(taken)
	Game.remember(taken.sprite)
	Game.note_catch(taken.sprite, taken.stage)
	caught.append(taken)
	_caught_from[taken] = who
	var effect := CatchEffect.new()
	effect.setup(creature, at, middle, self, bag_button.position + bag_button.size / 2.0)
	effect.arrived.connect(_bounce_bag)
	_effects.add_child(effect)
	say("You caught %s!" % taken.display_name())
	_show_count()
	print("[Hunt] took %s (%d/%d)" % [taken.display_name(), Game.room_used(),
			RanchData.ROOM])


# --- Cage -------------------------------------------------------------------

## Takes the cage in hand, or puts it back. A full one has to be emptied first.
func toggle_cage() -> void:
	if _placing_kind == "cage":
		_stop_placing()
	elif cage != null and cage.is_full():
		_stop_placing()
		say("Take the monster out of your cage first.")
	else:
		_start_placing("cage", Cage.new(), "Click the ground to set the cage down.")


## Takes a piece of bait in hand, or puts it back.
func toggle_bait() -> void:
	if _placing_kind == "bait":
		_stop_placing()
	else:
		var ghost := RanchItem.new()
		ghost.kind = bait_kind()
		ghost.look = bait_look()
		_start_placing("bait", ghost, "Click the ground to put bait down."
				+ (" Next to a cage, it goes in." if bait_kind() == "food" else ""))


func _start_placing(kind: String, ghost: Node2D, hint: String) -> void:
	_release()
	_stop_placing()
	_placing = ghost
	_placing_kind = kind
	_placing.modulate.a = 0.6
	_placing.position = keep_clear(mouse_world())
	world.add_child(_placing)
	say(hint)


## Sets the cage down, moving it if it already stood somewhere. Bait it held goes
## with it, and bait lying near the new spot goes in.
func place_cage(point: Vector2) -> void:
	_stop_placing()
	var baited := false
	var look := "food"
	if cage != null:
		if cage.is_full():
			return
		baited = cage.baited
		look = cage.bait_look
		_remove_cage()
	cage = Cage.new()
	cage.position = keep_clear(point)
	cage.bait_look = look
	cage.baited = baited
	world.add_child(cage)
	if not _bait_cage():
		if bait_kind() != "food":
			say("Sleep Bait does not go in cages.")
		else:
			say("Put bait next to the cage to draw monsters in." if not baited else "Bait held.")


## Puts a piece of bait down, which goes in a cage that is near.
func place_bait(point: Vector2) -> void:
	_stop_placing()
	drop_food(point)


## If an open cage with no bait has food lying near it, the food goes in. True if
## it did.
func _bait_cage() -> bool:
	var trap := open_cage()
	if trap == null or trap.baited:
		return false
	for item: RanchItem in food.get_children():
		if item.kind == "food" and item.position.distance_to(trap.position) < BAIT_RADIUS:
			food.remove_child(item)
			item.queue_free()
			trap.bait_look = item.look if item.look != "" else "food"
			trap.baited = true
			say("The cage is baited. A monster that finds it will walk in.")
			return true
	return false


## The cage if a monster could walk into it, else null.
func open_cage() -> Cage:
	return cage if cage != null and not cage.is_full() else null


## A monster has eaten at the bait: the door drops on it.
func shut_cage(monster: WildMonster) -> void:
	if open_cage() == null:
		return
	cage.shut(monster.entry)
	_remove(monster)
	say("%s walked into your cage!" % monster.entry["name"])
	print("[Hunt] %s walked into the cage" % monster.entry["name"])


func _full_cage_at(point: Vector2) -> bool:
	return cage != null and cage.is_full() and cage.middle().distance_to(point) < ROPED_RADIUS


func _stop_placing() -> void:
	if _placing != null:
		world.remove_child(_placing)
		_placing.queue_free()
		_placing = null
	_placing_kind = ""


func _remove_cage() -> void:
	world.remove_child(cage)
	cage.queue_free()
	cage = null


# --- Bag --------------------------------------------------------------------

## Shows what you have caught. The hunt waits until it is closed.
func open_bag() -> void:
	_release()
	_stop_placing()
	var all: Array[RaisedMonster] = caught.duplicate()
	for monster in Game.monsters:
		if monster.hatched and not monster in caught:
			all.append(monster)
	bag_menu.show_monsters(all, caught)
	bag_menu.visible = true
	# One still on its way in would fly across the cards.
	_effects.visible = false
	world.process_mode = Node.PROCESS_MODE_DISABLED
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func close_bag() -> void:
	bag_menu.visible = false
	_effects.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_last_mouse = _mouse


func toggle_bag() -> void:
	if bag_menu.visible:
		close_bag()
	else:
		open_bag()


## Shows the tool belt. The hunt waits until it is closed.
func open_belt() -> void:
	_release()
	_stop_placing()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	belt_menu.open()


func _on_belt_closed() -> void:
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_last_mouse = _mouse
	_use_belt()


## Takes in hand what hangs on the belt.
func _use_belt() -> void:
	rope = HuntData.ROPES[HuntData.GEAR[Game.belt["rope"]]["rope"]]
	lasso.twist = rope["twist"]
	bait_button.icon = RanchArt.icon("items/" + bait_look(), RanchTheme.PIXEL)
	bait_button.queue_redraw()
	belt_button.queue_redraw()
	rope_button.queue_redraw()


## Lets a monster out of the bag, knocked out, where you are looking. One from your
## ranch goes too, and its place on the ranch is free again.
func release(monster: RaisedMonster) -> void:
	if not monster in Game.monsters:
		return
	var who: Dictionary = _caught_from.get(monster, _wild_entry(monster))
	_caught_from.erase(monster)
	caught.erase(monster)
	Game.monsters.erase(monster)
	_new_wild(who, _drop_spot()).lie_down()
	close_bag()
	say("You released %s." % monster.display_name())
	_show_count()
	print("[Hunt] released %s (%d/%d)" % [monster.display_name(), Game.room_used(),
			RanchData.ROOM])


## A ranch monster as a wild one, to let it out as.
func _wild_entry(monster: RaisedMonster) -> Dictionary:
	return {"name": monster.display_name(), "sprite": monster.sprite, "color": monster.tint,
			"species": monster.species_id, "stage": monster.stage, "temper": "easy",
			"iv": monster.iv}


## Open ground at or near the middle of the view, not on top of another monster.
func _drop_spot() -> Vector2:
	var spot := keep_clear(camera.position)
	for attempt in 30:
		if _wild.all(func(other: WildMonster) -> bool: return other.position.distance_to(spot) > 100.0):
			break
		spot = keep_clear(camera.position
				+ Vector2.from_angle(randf() * TAU) * randf_range(100.0, 260.0))
	return spot


## The bag jumps as something goes into it.
func _bounce_bag() -> void:
	bag_button.scale = Vector2.ONE * 1.35
	bag_button.create_tween().tween_property(bag_button, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_ran_off(monster: WildMonster) -> void:
	print("[Hunt] %s ran off the map" % monster.entry["name"])
	if monster.is_roped():
		say("%s got away off the map!" % monster.entry["name"])
		_lose_hold(monster)
	_remove(monster)


func _on_slipped_away(monster: WildMonster) -> void:
	print("[Hunt] %s got away into a cave" % monster.entry["name"])
	say("%s got away into a cave!" % monster.entry["name"])
	_lose_hold(monster)


## Ends the tug of war if it was with this monster.
func _lose_hold(monster: WildMonster) -> void:
	if target == monster:
		target = null
		lasso.clear()


func _remove(monster: WildMonster) -> void:
	_wild.erase(monster)
	world.remove_child(monster)
	monster.queue_free()


## What kind of RanchItem the bait on your belt is.
func bait_kind() -> String:
	return "sleep_bait" if Game.belt["bait"] == "sleep_bait" else "food"


## The name of its picture, which is its own for each bait.
func bait_look() -> String:
	return HuntData.GEAR[Game.belt["bait"]]["icon"].trim_prefix("items/")


## Puts down the bait on your belt.
func drop_food(point: Vector2) -> void:
	if bait_kind() == "sleep_bait":
		if Game.sleep_bait <= 0:
			say("You have no Sleep Bait left.")
			return
		Game.sleep_bait -= 1
		bait_button.queue_redraw()
	if food.get_child_count() >= MAX_FOOD:
		var oldest := food.get_child(0)
		food.remove_child(oldest)
		oldest.queue_free()
	var item := RanchItem.new()
	item.kind = bait_kind()
	item.look = bait_look()
	item.position = keep_clear(point)
	food.add_child(item)
	_bait_cage()


## The nearest monster in a state within reach of a click, or null.
func _monster_at(point: Vector2, state: WildMonster.State,
		reach := GRAB_RADIUS) -> WildMonster:
	var nearest: WildMonster = null
	var best := reach
	for monster in _wild:
		var distance := monster.middle().distance_to(point)
		if monster.state == state and distance < best:
			best = distance
			nearest = monster
	return nearest


## The monster in plain sight under the cursor, or the one you are holding.
func pointed_at() -> WildMonster:
	if target != null:
		return target
	var nearest: WildMonster = null
	var best := ROPED_RADIUS
	for monster in _wild:
		var distance := monster.middle().distance_to(mouse_world())
		if monster.state != WildMonster.State.HIDDEN and distance < best:
			best = distance
			nearest = monster
	return nearest


func _update_hover() -> void:
	var under: WildMonster = null
	if not _drawing:
		under = _monster_at(mouse_world(), WildMonster.State.KNOCKED_OUT)
		if under == null and target == null:
			under = _monster_at(mouse_world(), WildMonster.State.ROPED, ROPED_RADIUS)
	var over_cage := not _drawing and _placing == null and _full_cage_at(mouse_world())
	if over_cage or _placing != null:
		under = null
	for monster in _wild:
		if monster.highlighted != (monster == under):
			monster.highlighted = monster == under
	if cage != null and cage.highlighted != over_cage:
		cage.highlighted = over_cage
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if under != null or over_cage \
			else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	# The cursor shape outlives the scene.
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# --- Setting up -------------------------------------------------------------

## The painted ground and its flowers, then the shadows of what stands there.
# --- The companion -----------------------------------------------------------

func _add_companion() -> void:
	var who := Game.companion
	if who == null or not who in Game.monsters or not who.hatched:
		return
	companion = Companion.new()
	companion.setup(who, self)
	world.add_child(companion)


## Shift-click on open ground: the companion walks there, with the same sparks as a
## move order in a battle. It goes back to its own ways once it is there.
func order_companion(point: Vector2) -> void:
	var spot := keep_clear(point)
	if not can_reach(companion.position, spot):
		say("%s cannot get there." % companion.monster.display_name())
		return
	var sparks := ClickSparks.new()
	sparks.position = spot
	# The battle's sparks are drawn for its zoom.
	sparks.scale = Vector2.ONE / ZOOM
	world.add_child(sparks)
	companion.order = spot


## Shift-click: the monster there is the one the companion helps against. False if
## there is none.
func _mark_at(point: Vector2) -> bool:
	var best: WildMonster = null
	var nearest := GRAB_RADIUS
	for monster: WildMonster in _wild:
		if not is_instance_valid(monster) or monster.state in [WildMonster.State.KNOCKED_OUT, WildMonster.State.HIDDEN]:
			continue
		var distance := monster.middle().distance_to(point)
		if distance < nearest:
			nearest = distance
			best = monster
	if best == null:
		return false
	companion.mark = best
	say("%s will help against %s." % [companion.monster.display_name(), best.entry["name"]])
	return true


## The companion's help does what the rope does.
func hurt_wild(monster: WildMonster, amount: float) -> void:
	if monster.hurt(amount):
		say("%s is knocked out! Click it to take it along." % monster.entry["name"])
		if target == monster:
			target = null
			lasso.clear()


## Where the things to fetch lie, for the map.
func loot_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for pickup in _pickups:
		spots.append(pickup["node"].position)
	return spots


## Something to fetch, a little way off. A pickup is an apple, or rarely a gem.
func _add_pickup() -> void:
	var area := Rect2(Vector2.ZERO, size).grow(-EDGE_ZONE - 260.0)
	var spot := Vector2.INF
	# Bare, open ground that the companion can walk to, away from trees and caves.
	for attempt in 800:
		var point := area.position + Vector2(randf(), randf()) * area.size
		var cell := terrain.cell_at(point)
		if _bare(cell) and can_reach(camera.position, point) and _pickups.all(
				func(other: Dictionary) -> bool: return other["node"].position.distance_to(point) > PICKUPS_APART):
			spot = point
			break
	if spot == Vector2.INF:
		return
	# What is buried there is only known once it is dug out.
	var roll := randf()
	var loot := "gem" if roll < GEM_CHANCE else ("credits" if roll < GEM_CHANCE + CREDITS_CHANCE else "apple")
	var thing := Sparkle.new()
	thing.position = spot
	world.add_child(thing)
	_pickups.append({"node": thing, "loot": loot})


## Whether a cell and the ones around it have nothing standing on them.
func _bare(cell: Vector2i) -> bool:
	# Well back from cliffs and water.
	for y in range(-2, 3):
		for x in range(-2, 3):
			if not terrain.is_open(cell + Vector2i(x, y)):
				return false
	for y in range(-1, 2):
		for x in range(-1, 2):
			var around := cell + Vector2i(x, y)
			var letter := terrain.thing(around)
			if PROPS.has(letter) or letter == "C":
				return false
	return true


## Whether there is a way on foot from one point to another.
func can_reach(from: Vector2, to: Vector2) -> bool:
	var feet := Vector2(0.0, RanchArt.FEET)
	return terrain.reachable(from + feet, to + feet)


## The nearest pickup within reach of a point, as seen from where it stands.
func pickup_near(point: Vector2, reach: float, from: Vector2) -> Variant:
	var best: Variant = null
	var nearest := INF
	for pickup: Dictionary in _pickups:
		var at: Vector2 = pickup["node"].position
		if at.distance_to(point) <= reach and at.distance_to(from) < nearest and can_reach(from, at):
			nearest = at.distance_to(from)
			best = pickup
	return best


## The companion brings one home: food for the ranch, or a gem.
## Returns what it was, for the companion to show.
func collect(pickup: Dictionary, who: RaisedMonster) -> String:
	_pickups.erase(pickup)
	pickup["node"].queue_free()
	var loot: String = pickup.get("loot", "apple")
	match loot:
		"gem":
			Game.gems += 1
			Game.save_collection()
			say("%s dug up a gem!" % who.display_name())
		"credits":
			Game.money += CREDITS_FOUND
			say("%s dug up %d credits." % [who.display_name(), CREDITS_FOUND])
		_:
			Game.stock["food"] += 1
			say("%s dug up an apple." % who.display_name())
	return loot


func _add_ground() -> void:
	# Added on its own, the place has not been prepared.
	if not _grounds.has(node_id):
		_grounds[node_id] = ImageTexture.create_from_image(paint_ground(node_id))
	var ground := Sprite2D.new()
	ground.texture = _grounds[node_id]
	ground.centered = false
	ground.scale = Vector2.ONE * RanchArt.PX
	ground.material = Wind.ground_material(HuntData.NODES[node_id]["biome"])
	add_child(ground)
	_add_flowers()
	var shadows := Node2D.new()
	shadows.draw.connect(func() -> void:
		for thing in _props:
			RanchArt.shadow(shadows, thing))
	add_child(shadows)


## The same flowers in the same spots every visit.
func _add_flowers() -> void:
	var picture := ThemeLooks.prop(HuntData.NODES[node_id]["biome"], "flowers")
	var flower := Vector2i(RanchArt.texture("props/" + picture).get_size())
	for spot in TerrainPainter.flower_spots(terrain, flower,
			HuntData.NODES[node_id]["flowers"], node_id.hash()):
		# From its top left to the point it stands on, as RanchArt.corner_of() has it.
		var foot := spot + Vector2i(flower.x / 2, flower.y - 3)
		add_child(RanchArt.flat_sprite(picture, Vector2(foot * RanchArt.PX)))


## Stands up the trees, rocks and caves the map has.
func _add_things() -> void:
	for y in terrain.size.y:
		for x in terrain.size.x:
			var cell := Vector2i(x, y)
			var letter := terrain.thing(cell)
			if PROPS.has(letter):
				# A little off the middle of its cell, so rows do not show.
				var off := Vector2(posmod(hash(cell), 25) - 12, posmod(hash(cell * 7), 19) + 6)
				_add_prop(PROPS[letter], terrain.middle_of(cell) + off)
			elif letter == "C":
				_add_cave(Vector2(x + 1, y + 1) * Terrain.CELL - Vector2(0.0, 8.0))


func _add_prop(picture: String, at: Vector2, behind := 0.0) -> void:
	picture = ThemeLooks.prop(HuntData.NODES[node_id]["biome"], picture)
	var thing := RanchArt.standing(picture, at)
	thing["behind"] += behind
	_props.append(thing)
	var sprite := RanchArt.standing_sprite(thing)
	Wind.stir(sprite, picture)
	world.add_child(sprite)


func _add_cave(at: Vector2) -> void:
	# Sorted a little further back, so a monster going in shows in its mouth.
	_add_prop("cave", at, 30.0)
	var feet := Vector2(0.0, RanchArt.FEET)
	caves.append({"front": at + Vector2(0.0, CAVE_FRONT) - feet,
			"inside": at + Vector2(0.0, CAVE_INSIDE) - feet})


func _find_exits() -> void:
	var feet := Vector2(0.0, RanchArt.FEET)
	for cell in terrain.border_cells():
		var out := Vector2.ZERO
		if cell.x == 0 or cell.x == terrain.size.x - 1:
			out.x = -1.0 if cell.x == 0 else 1.0
		else:
			out.y = -1.0 if cell.y == 0 else 1.0
		_exits.append(terrain.middle_of(cell) + out * (BEYOND + Terrain.CELL / 2.0) - feet)


## Puts one more wild monster somewhere open, away from the edges and the others.
## The first two are where you arrive.
func _add_wild(who: Dictionary) -> void:
	var area := Rect2(Vector2.ZERO, size).grow(-EDGE_ZONE - 80.0)
	if _wild.size() < 2:
		area = Rect2(camera.position, Vector2.ZERO).grow_individual(700.0, 320.0, 700.0, 320.0)
	var spot := Vector2.ZERO
	for attempt in 40:
		spot = keep_clear(area.position + Vector2(randf(), randf()) * area.size)
		if _wild.all(func(other: WildMonster) -> bool: return other.position.distance_to(spot) > 420.0):
			break
	if who["species"] in HuntData.BY_WATER:
		spot = _by_water(spot)
	_new_wild(who, spot)


## Open ground beside some water, or `otherwise` where there is none.
func _by_water(otherwise: Vector2) -> Vector2:
	var wet: Array[Vector2i] = []
	for y in terrain.size.y:
		for x in terrain.size.x:
			if terrain.thing(Vector2i(x, y)) == "~":
				wet.append(Vector2i(x, y))
	return otherwise if wet.is_empty() else keep_clear(terrain.middle_of(wet.pick_random()))


func _new_wild(who: Dictionary, spot: Vector2) -> WildMonster:
	if not who.has("iv"):
		# Its own from the start, so that they can be analyzed before it is caught.
		who = who.duplicate()
		who["iv"] = RaisedMonster.roll_iv()
		who["color"] = SpriteData.roll_color(who["sprite"], who["color"])
	var monster := WildMonster.new()
	monster.setup(who, spot, self, food)
	monster.ran_off.connect(_on_ran_off)
	monster.slipped_away.connect(_on_slipped_away)
	world.add_child(monster)
	_wild.append(monster)
	return monster


func _add_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := Control.new()
	screen.theme = RanchTheme.create()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)

	var help := Label.new()
	help.text = "WASD, mouse 3: look   Circle a monster, then hold it   Right click: bait   Shift-click: send companion, or mark a monster"
	_add_label(screen, help, 6.0, RanchArt.SMALL, Color.WHITE)
	_add_label(screen, _message, 30.0, RanchArt.BIG, RanchArt.GOLD)

	var back := Button.new()
	back.text = "Back to ranch (Esc)"
	back.position = Vector2(994.0, 660.0)
	back.size = Vector2(270.0, 48.0)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(leave)
	screen.add_child(back)

	panel.hunt = self
	screen.add_child(panel)

	bag_menu.release_chosen.connect(release)
	bag_menu.close_chosen.connect(close_bag)
	screen.add_child(bag_menu)

	# Over the open bag, so that it closes it too.
	bag_button.icon = RanchArt.icon("items/bag", RanchTheme.PIXEL)
	bag_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_button.position = Vector2(16.0, 630.0)
	bag_button.size = Vector2(90.0, 78.0)
	bag_button.pivot_offset = bag_button.size / 2.0
	bag_button.focus_mode = Control.FOCUS_NONE
	bag_button.pressed.connect(toggle_bag)
	screen.add_child(bag_button)

	rope_button.toggle_mode = true
	rope_button.button_pressed = true
	rope_button.position = Vector2(116.0, 630.0)
	rope_button.size = Vector2(90.0, 78.0)
	rope_button.focus_mode = Control.FOCUS_NONE
	# Pressing it puts away whatever else you hold.
	rope_button.pressed.connect(func() -> void:
		_stop_placing()
		rope_button.set_pressed_no_signal(true))
	rope_button.draw.connect(func() -> void:
		GearIcon.paint(rope_button, Game.belt["rope"], Vector2(45.0, 37.0), 2))
	screen.add_child(rope_button)

	cage_button.icon = RanchArt.icon("items/cage", RanchTheme.PIXEL)
	cage_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cage_button.position = Vector2(216.0, 630.0)
	cage_button.size = Vector2(90.0, 78.0)
	cage_button.focus_mode = Control.FOCUS_NONE
	cage_button.pressed.connect(toggle_cage)
	screen.add_child(cage_button)
	bait_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bait_button.position = Vector2(316.0, 630.0)
	bait_button.size = Vector2(90.0, 78.0)
	bait_button.focus_mode = Control.FOCUS_NONE
	bait_button.pressed.connect(toggle_bait)
	bait_button.draw.connect(func() -> void:
		if bait_kind() == "sleep_bait":
			RanchArt.text(bait_button, str(Game.sleep_bait), Vector2(64.0, 66.0), RanchArt.SMALL, Color.WHITE, RanchArt.INK))
	screen.add_child(bait_button)
	belt_button.position = Vector2(416.0, 630.0)
	belt_button.size = Vector2(90.0, 78.0)
	belt_button.focus_mode = Control.FOCUS_NONE
	belt_button.pressed.connect(open_belt)
	# The belt itself, with its buckle.
	belt_button.draw.connect(func() -> void:
		belt_button.draw_rect(Rect2(6.0, 27.0, 78.0, 21.0), RanchArt.WOOD_DARK)
		for x in range(9, 81, 12):
			belt_button.draw_rect(Rect2(x, 30.0, 6.0, 3.0), RanchArt.CREAM)
			belt_button.draw_rect(Rect2(x, 42.0, 6.0, 3.0), RanchArt.CREAM)
		belt_button.draw_rect(Rect2(33.0, 21.0, 24.0, 33.0), RanchArt.GOLD)
		belt_button.draw_rect(Rect2(39.0, 27.0, 12.0, 21.0), RanchArt.WOOD_DARK)
		belt_button.draw_rect(Rect2(39.0, 36.0, 15.0, 3.0), RanchArt.GOLD))
	screen.add_child(belt_button)
	belt_menu.closed.connect(_on_belt_closed)
	add_child(belt_menu)
	_use_belt()
	# Under the open bag, which covers them.
	screen.move_child(rope_button, bag_menu.get_index())
	screen.move_child(cage_button, bag_menu.get_index())
	screen.move_child(bait_button, bag_menu.get_index())
	screen.move_child(belt_button, bag_menu.get_index())

	_add_label(screen, _count, 668.0, RanchArt.BIG, Color.WHITE)
	_count.position.x = 520.0
	_count.size.x = 300.0
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_show_count()
	screen.add_child(_effects)


func _add_label(screen: Control, label: Label, top: float, print_size: int, color: Color) -> void:
	label.position = Vector2(0.0, top)
	label.size = Vector2(1280.0, 30.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", print_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", RanchArt.INK)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	screen.add_child(label)


## A message that shows for a few seconds.
func say(text: String) -> void:
	_message.text = text
	_message_left = 3.0


func _show_count() -> void:
	_count.text = "Room %d/%d" % [Game.room_used(), RanchData.ROOM]
	# Red when evolving took you over.
	_count.modulate = Color("ff8080") if Game.room_used() > RanchData.ROOM else Color.WHITE


func _full_message() -> String:
	return "Not enough room (%d/%d). Release a monster first." % [Game.room_used(), RanchData.ROOM]

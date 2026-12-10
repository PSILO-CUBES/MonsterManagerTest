extends Node2D
## The ranch seen from above. Your cursor is your hand: carry monsters, drop
## food and medicine, sweep up, and (in build mode) rearrange stations.

const BeachBall := preload("res://scripts/ranch/beach_ball.gd")

const CRITTER_SCENE := preload("res://scenes/critter.tscn")
const ARENA_SCENE := preload("res://scenes/arena.tscn")
const DebugMenu := preload("res://scripts/ranch/debug_menu.gd")
const FinalBreak := preload("res://scripts/ranch/final_break.gd")
const PAN_SPEED := 900.0
## While dragging, the view scrolls when the cursor is this close to a side.
const EDGE_SCROLL := 60.0
## Background that may show beyond either end of the ranch when scrolled there.
const END_MARGIN := 40.0
## Screen pixels the ranch sits above the middle, to clear the bottom bar,
## which is much taller while building.
const BUILD_LIFT := 78.0
const PLAY_LIFT := 36.0
## The wheel steps through these. Each one shows every art pixel as a whole
## number of screen pixels (1 or 2), so the pixel art stays crisp.
const ZOOMS: Array[float] = [1.0 / 3.0, 2.0 / 3.0]
## Moving the mouse further than this while holding turns a click into a carry.
const DRAG_DISTANCE := 8.0
const GRAB_RADIUS := 54.0
## How close to something a click with the broom has to be.
const SWEEP_RADIUS := 48.0
## Hold a monster this many seconds before moving and you pet it; move sooner
## and you pick it up.
const PET_HOLD := 0.3
## How close to it your hand has to be while stroking.
const PET_RADIUS := 72.0

var build_mode := false
## "", "food", "medicine" or "broom": what a click on the ranch does, instead of
## picking up a monster.
var tool := ""
## The critter the mouse button went down on. It is only carried or petted once
## the mouse moves.
var held: RanchCritter
## Your hand is stroking the held critter instead of carrying it.
var petting := false
## Seconds the button has been down on it without moving.
var _held_for := 0.0
## The station being dragged in build mode, "" if none.
var held_station := ""
## A station picked up with a click instead of a drag: it follows the cursor
## until the next click puts it down.
var _station_sticky := false
## The tile of that station it was picked up by (null if taken from the tray).
var _grab: Variant = null
## What is highlighted because a click would act on it: an item under the broom,
## or a monster or egg under your hand. Null if none.
var _hovered: RanchItem
var _hovered_critter: RanchCritter
## The monster you clicked: kept lit, its card kept open with tabs, until you click off it.
var selected: RanchCritter
## The legend that R has asked about once.
var _confirming: RanchCritter

## The zoom chosen with the wheel, as a position in ZOOMS. Building shows one
## step further out, to fit the ranch above the tray.
var _zoom_index := ZOOMS.size() - 1
## Where the view is across the ranch, before rounding to whole screen pixels.
var _pan_x := 0.0
## How far the view has gone in all, for the sky, which does not wrap.
var _sky_x := 0.0
var _press_at := Vector2.ZERO
## Mouse position on screen.
var _mouse := Vector2.ZERO
## The battle being fought, null while you are on the ranch.
var battle: Arena
## The hunting ground you are on, null while you are on the ranch.
var hunt: Hunt
var globe := GlobeMenu.new()
## You have paid for a trip and are about to leave.
var _setting_off := false
var monstropedia := Monstropedia.new()
var calendar := CalendarScreen.new()
## The expedition a monster goes on, opened over one with E.
var expedition_screen := ExpeditionScreen.new()
## The new day's window, and the last day it was shown for.
var day_screen := DayScreen.new()
var seen_day := 0
## What the free battle under way pays if you win it.
var _free_reward := 0
## What the last free battle cost to enter.
var last_fee := 0
var shop := ShopScreen.new()
var achievement_screen := AchievementScreen.new()
var options_screen := OptionsScreen.new()
var module_menu := ModuleMenu.new()
## Opened from the globe, and goes back to it.
var belt_menu := BeltMenu.new()
## The full-screen menus, and the input action that opens and closes each, "" if none.
var _menus := {}
## The module menu was opened from the globe, and goes back to it.
var _from_globe := false
## The challenge battle being fought, if it is one.
var _challenge := {}
var debug_menu := DebugMenu.new()
var final_break := FinalBreak.new()
## Everyone who started the championship, for the breaks between its fights.
var _final_team: Array[RaisedMonster] = []
var _weather: Weather
## The beach ball toy, null until you buy it.
var beach_ball: BeachBall
## The scene that is playing for a monster that evolved or was reincarnated, and
## the ones waiting behind it.
var evolution: EvolutionScene
var _changes: Array[Dictionary] = []

@onready var map: Node2D = $Map
@onready var overlay: Node2D = $Overlay
@onready var world: Node2D = $World
@onready var items: Node2D = $World/Items
@onready var critters: Node2D = $World/Critters
@onready var popups: Node2D = $Popups
@onready var camera: Camera2D = $Camera
@onready var hud: CanvasLayer = $HUD
@onready var sky: Node2D = $Sky/Clouds
@onready var battle_menu: BattleMenu = $BattleMenu


func _ready() -> void:
	print("[Ranch] ready")
	Game.layout_changed.connect(_refresh_hud)
	Game.layout_changed.connect(_sync_ball)
	_sync_ball.call_deferred()
	Game.achieved.connect(_on_achieved)
	hud.build_pressed.connect(toggle_build)
	hud.item_pressed.connect(select_tool)
	hud.station_grabbed.connect(grab_station)
	_add_menus()
	battle_menu.battle_chosen.connect(func(fighters: Array[RaisedMonster], wild: Array) -> void:
		go_to_battle(fighters, wild))
	battle_menu.challenge_chosen.connect(func(fighters: Array[RaisedMonster], challenge: Dictionary) -> void:
		go_to_battle(fighters, challenge["team"], challenge))
	globe.node_chosen.connect(go_to_hunt)
	globe.modules_pressed.connect(open_modules)
	globe.belt_pressed.connect(open_belt)
	belt_menu.closed.connect(globe.open)
	module_menu.visibility_changed.connect(_on_module_menu_toggled)
	shop.skin_chosen.connect(wear_island)
	hud.skip_day_pressed.connect(skip_day)
	debug_menu.spawn_chosen.connect(spawn_monster)
	debug_menu.island_chosen.connect(change_island)
	debug_menu.build_session_requested.connect(start_build_session)
	add_child(debug_menu)
	_weather = Weather.new(Game.island_theme)
	add_child(_weather)
	add_child(Daylight.new())
	for monster in Game.monsters:
		_add_critter(monster)
	_move_camera(0.0)
	# A ranch with nothing on it opens ready for building.
	build_mode = Game.stations.is_empty()
	_apply_build_mode()


## Every full-screen menu: what opens it, and the input action that does too.
func _add_menus() -> void:
	_add_menu(battle_menu, hud.battle_pressed, "battle_menu")
	_add_menu(globe, hud.hunt_pressed, "hunt_menu")
	_add_menu(monstropedia, hud.monstropedia_pressed, "monstropedia")
	_add_menu(calendar, hud.calendar_pressed, "calendar")
	_add_menu(shop, hud.shop_pressed, "shop")
	_add_menu(achievement_screen, hud.achievements_pressed)
	_add_menu(options_screen, hud.options_pressed)
	_add_menu(module_menu, hud.modules_pressed)
	_add_menu(belt_menu)
	_add_menu(day_screen)
	_add_menu(expedition_screen)
	_add_menu(final_break)
	seen_day = Game.day()


func _add_menu(menu: MenuScreen, opener := Signal(), key := "") -> void:
	_menus[menu] = key
	if not opener.is_null():
		opener.connect(open_menu.bind(menu))
	# A menu takes the whole screen.
	menu.visibility_changed.connect(func() -> void: hud.visible = not menu.visible)
	if menu.get_parent() == null:
		add_child(menu)


func _process(delta: float) -> void:
	# The beach ball hangs where it is while a menu is up or you are building.
	if beach_ball != null:
		var paused := _menu_open() or build_mode
		beach_ball.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if _menu_open():
		# Time stands still while you choose.
		_update_hover()
		_update_card()
		return
	_pan(delta)
	if RanchData.WRAP_AROUND:
		# Everything is shown in the lap of the ring that is nearest the view.
		# Zoomed out too far, the view would show a thing on both sides of the join at once.
		var widest := HexGrid.period() - 1460.0
		var least := get_viewport_rect().size.x / widest
		if camera.zoom.x < least:
			camera.zoom = Vector2.ONE * least
			_move_camera(0.0)
		map.wrap_objects(_pan_x)
		for critter: RanchCritter in critters.get_children():
			var lap := HexGrid.period()
			var by := lap * roundf((_pan_x - critter.monster.position.x) / lap)
			if by != 0.0:
				critter.shift(by)
		for item: RanchItem in items.get_children():
			item.position.x += HexGrid.period() * roundf((_pan_x - item.position.x) / HexGrid.period())
	if held != null and held.carried:
		held.monster.position = mouse_world() + Vector2(0.0, 15.0)
	elif held != null and not petting:
		_held_for += delta
	if not build_mode:
		var passed := delta * Game.time_speed
		Game.ranch_seconds += passed
		for item: RanchItem in items.get_children():
			item.step(passed)
		for critter: RanchCritter in critters.get_children():
			critter.step(passed)
		_announce_day()
	_run_ball()
	_update_overlay()
	_update_hover()
	_update_card()


# --- The beach ball ---------------------------------------------------------

## Puts the beach ball on the ranch once you own it, or takes it away.
func _sync_ball() -> void:
	var owned := Game.upgrades.has("beach_ball")
	if owned and beach_ball == null:
		beach_ball = BeachBall.new()
		beach_ball.landed.connect(_on_ball_landed)
		beach_ball.bopped.connect(_on_ball_bopped)
		world.add_child(beach_ball)
	elif not owned and beach_ball != null:
		beach_ball.queue_free()
		beach_ball = null
		_send_helpers()


## Every frame: it shows in the lap nearest the view, and the monsters free to
## play run to it.
func _run_ball() -> void:
	if beach_ball == null:
		return
	if RanchData.WRAP_AROUND:
		beach_ball.position.x += HexGrid.period() * roundf((_pan_x - beach_ball.position.x) / HexGrid.period())
	_send_helpers()


func _send_helpers() -> void:
	var playing := beach_ball != null and beach_ball.playing
	for critter: RanchCritter in critters.get_children():
		critter.ball = beach_ball if playing else null


func _on_ball_bopped(count: int) -> void:
	if count >= 100:
		Game.achieve("ball_100")


func _on_ball_landed(count: int) -> void:
	var best: int = Game.progress.get("ball_best", 0)
	if count > best:
		Game.progress["ball_best"] = count
		Game.save_collection()
	hud.say("The beach ball touched down after %d. Best: %d" % [count, maxi(count, best)])


func mouse_world() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * _mouse


## A menu that takes the whole screen is open, or a monster is changing form.
func _menu_open() -> bool:
	return _current_menu() != null or evolution != null


func _current_menu() -> MenuScreen:
	for menu: MenuScreen in _menus:
		if menu.visible:
			return menu
	return null


# --- Input ------------------------------------------------------------------

## Runs before the HUD, so a drag can end anywhere, including over a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
	# A station carried after a click goes down where the next click is. A right
	# click puts it away in the tray; Escape lets go of it where it was.
	if _station_sticky:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			Game.store_station(held_station)
			_let_go_station()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel"):
			_let_go_station()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and not hud.is_over_bar(event.position):
			_drop_station()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed \
			and not _menu_open() and _press_card(event.position):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE and not _menu_open():
			_move_camera(-event.relative.x / camera.zoom.x)
		_move_hand()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		_release()


## A click on the selected monster's card: a tab, the expedition, or just the panel.
func _press_card(point: Vector2) -> bool:
	if not is_instance_valid(selected):
		return false
	match hud.card.press_at(point):
		"trip":
			_try_expedition()
			return true
		"tab", "card":
			return true
	return false


## Lights a monster you clicked and keeps its card open; null clicks off.
func select(critter: RanchCritter) -> void:
	if selected == critter:
		return
	if is_instance_valid(selected):
		selected.selected = false
		selected.highlighted = selected == _hovered_critter
	selected = critter
	hud.card.tab = "stats"
	if critter != null:
		critter.selected = true
		critter.highlighted = true


## The mouse moved while it may be holding a monster.
func _move_hand() -> void:
	if held == null or held.carried:
		return
	if not petting and _mouse.distance_to(_press_at) > DRAG_DISTANCE:
		# Eggs can only be carried.
		if held.monster.hatched and _held_for >= PET_HOLD:
			petting = true
			print("[Hand] petting %s" % held.monster.display_name())
		else:
			held.pick_up()
	if petting and mouse_world().distance_to(held.monster.position + Vector2(0.0, -15.0)) < PET_RADIUS:
		held.pet()


## Takes your hand off the monster it is on, without dropping it anywhere.
func _let_go() -> void:
	if held != null:
		held.pressed = false
	held = null
	petting = false


## Only gets what the HUD did not use.
func _unhandled_input(event: InputEvent) -> void:
	if evolution != null:
		return
	var current := _current_menu()
	if current != null:
		if event.is_action_pressed("ui_cancel"):
			current.back()
		elif _menus[current] != "" and event.is_action_pressed(_menus[current]):
			current.close()
		return
	for menu: MenuScreen in _menus:
		if _menus[menu] != "" and event.is_action_pressed(_menus[menu]):
			open_menu(menu)
			return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		_try_expedition()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_try_reincarnate()
		return
	# The debug menu and the restart key are only for playing from the editor.
	if Game.dev and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F1:
		debug_menu.visible = not debug_menu.visible
	elif Game.dev and event.is_action_pressed("debug_restart"):
		Game.new_ranch()
		get_tree().reload_current_scene()
	elif event.is_action_pressed("build_mode"):
		toggle_build()
	elif event.is_action_pressed("item_food"):
		select_tool("food")
	elif event.is_action_pressed("item_medicine"):
		select_tool("medicine")
	elif event.is_action_pressed("item_broom"):
		select_tool("broom")
	elif event.is_action_pressed("ui_cancel"):
		debug_menu.visible = false
		select(null)
		select_tool("")
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_press()
			MOUSE_BUTTON_RIGHT:
				select_tool("")
				# In build mode a right click on a station puts it away.
				if build_mode and held_station == "":
					Game.store_station(Game.station_at(HexGrid.from_world(mouse_world())))
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(-1)


func _press() -> void:
	_press_at = _mouse
	var point := mouse_world()
	if beach_ball != null and not build_mode and tool == "" and beach_ball.is_under(point):
		beach_ball.tap(point)
	elif build_mode:
		var hex := HexGrid.from_world(point)
		held_station = Game.station_at(hex)
		if held_station != "":
			_grab = HexGrid.wrap_hex(hex - Game.stations[held_station])
	elif tool == "broom":
		sweep(point)
	elif tool != "":
		drop_item(tool, point)
	else:
		_let_go()
		held = _critter_at(point)
		_held_for = 0.0
		# A click on nothing clicks off.
		if held == null:
			select(null)
		if held != null:
			held.pressed = true


## E over a hatched monster: the expedition it can go on, or why it cannot yet.
func _try_expedition() -> void:
	var critter := selected if is_instance_valid(selected) else _hovered_critter
	if not is_instance_valid(critter) or not critter.monster.hatched:
		return
	if not critter.monster.can_expedition():
		hud.say("%s goes on one trip for each tier, from challenger." % critter.monster.nickname)
		return
	expedition_screen.monster = critter.monster
	open_menu(expedition_screen)


## R over a legend that is ready: asks, then reincarnates it on the second press.
func _try_reincarnate() -> void:
	var critter := _hovered_critter
	if not is_instance_valid(critter) or not critter.monster.can_reincarnate():
		_confirming = null
		return
	if _confirming != critter:
		_confirming = critter
		hud.say("Press R again to reincarnate %s. It starts over as a baby with stronger IVs." % critter.monster.nickname)
		return
	_confirming = null
	critter.reincarnate()


func _release() -> void:
	if held_station != "":
		# A click without dragging keeps it in hand; the next click puts it down.
		if not _station_sticky and _mouse.distance_to(_press_at) < DRAG_DISTANCE:
			_station_sticky = true
			return
		_drop_station()
	elif held != null:
		_drop_critter()


# --- Camera -----------------------------------------------------------------

func _pan(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	var dragging := held_station != "" or (held != null and held.carried)
	if dragging and not hud.is_over_bar(_mouse):
		if _mouse.x < EDGE_SCROLL:
			direction = -1.0
		elif _mouse.x > get_viewport_rect().size.x - EDGE_SCROLL:
			direction = 1.0
	_move_camera(direction * PAN_SPEED * delta / camera.zoom.x)


## The view only scrolls sideways, and no further than the ends of the ranch.
func _move_camera(by: float) -> void:
	var half_view := get_viewport_rect().size.x * 0.5 / camera.zoom.x
	var lift := BUILD_LIFT if build_mode else PLAY_LIFT
	if RanchData.WRAP_AROUND:
		# Round and round: the pan stays within one lap, the sky just keeps going.
		_pan_x = wrapf(_pan_x + by, -HexGrid.period() * 0.5, HexGrid.period() * 0.5)
		_sky_x += by
	else:
		var low := HexGrid.left_edge() - RanchMap.SHORE - END_MARGIN + half_view
		var high := HexGrid.right_edge() + RanchMap.SHORE + END_MARGIN - half_view
		if low > high:
			low = (low + high) * 0.5
			high = low
		_pan_x = clampf(_pan_x + by, low, high)
		_sky_x = _pan_x
	# Whole screen pixels only, or the pixel art shimmers while scrolling.
	var screen := Vector2(_pan_x * camera.zoom.x, lift).round()
	camera.position = screen / camera.zoom.x
	sky.scroll = roundf(_sky_x * camera.zoom.x)


## Steps the zoom in (positive) or out (negative).
func _zoom(steps: int) -> void:
	_zoom_index = clampi(_zoom_index + steps, 0, ZOOMS.size() - 1)
	_apply_zoom()


func _apply_zoom() -> void:
	var index := maxi(0, _zoom_index - 1) if build_mode else _zoom_index
	camera.zoom = Vector2.ONE * ZOOMS[index]
	_move_camera(0.0)


# --- Monsters and items -----------------------------------------------------

func _add_critter(monster: RaisedMonster) -> void:
	var critter: RanchCritter = CRITTER_SCENE.instantiate()
	critter.setup(monster, items)
	critter.said.connect(_on_critter_said)
	critter.changed_form.connect(_on_critter_changed_form)
	critters.add_child(critter)


## For testing, from the debug menu: one more hatched monster, near the middle of
## the view. `entry` is one of DebugMenu.SPAWNS.
func spawn_monster(entry: Dictionary) -> void:
	var who := entry.duplicate()
	who["color"] = SpriteData.roll_color(entry["sprite"], entry["color"])
	var monster := RaisedMonster.create_grown(who)
	if entry.get("trained", false):
		monster.stats = RanchData.trained_stats(entry["species"], entry["stage"], 1.0)
		monster.stage_stats = monster.stats.duplicate()
		monster.hp = monster.stats["hp"]
	Game.monsters.append(monster)
	_arrive(monster)
	print("[Debug] spawned %s" % monster.display_name())


## Dresses the island in another skin, a key of ThemeData.SKINS, behind the loading
## bar.
func change_island(theme_id: String) -> void:
	if build_mode or battle != null or hunt != null:
		return
	var steps: Array[Callable] = [RanchMap.prepare.bind(theme_id)]
	Transition.change(show_island.bind(theme_id), steps)


func show_island(theme_id: String) -> void:
	Game.island_theme = theme_id
	map.dress()
	_weather.queue_free()
	_weather = Weather.new(theme_id)
	add_child(_weather)
	print("[Ranch] island skin: %s" % theme_id)


## Puts on a skin you own, picked in the shop, and remembers it.
func wear_island(theme_id: String) -> void:
	var steps: Array[Callable] = [RanchMap.prepare.bind(theme_id)]
	Transition.change(func() -> void:
		shop.close()
		show_island(theme_id)
		Game.save_collection(), steps)


func _on_achieved(id: String) -> void:
	var what: Dictionary = AchievementData.ACHIEVEMENTS[id]
	hud.say("Achievement: %s! +%d gems" % [what["name"], what["gems"]])


## Shows a new monster on open ground near the middle of the view.
func _arrive(monster: RaisedMonster) -> void:
	var scatter := Vector2.from_angle(randf() * TAU) * randf_range(30.0, 150.0)
	var point := HexGrid.clamp_to_ranch(Vector2(_pan_x, 0.0) + scatter)
	if Game.station_at(HexGrid.from_world(point)) != "":
		point = _open_spot(point)
	monster.position = point
	_add_critter(monster)


func _critter_at(point: Vector2) -> RanchCritter:
	var nearest: RanchCritter = null
	var best := GRAB_RADIUS
	for critter: RanchCritter in critters.get_children():
		# The body sits a little above the point it stands on.
		var distance := (critter.monster.position + Vector2(0.0, -15.0)).distance_to(point)
		if distance < best:
			best = distance
			nearest = critter
	return nearest


func _drop_critter() -> void:
	var critter := held
	var was_petted := petting
	_let_go()
	if was_petted:
		return
	if not critter.carried:
		# A click without dragging.
		if not critter.monster.hatched and not build_mode:
			critter.tap_egg()
		elif critter.monster.hatched and not build_mode:
			select(critter)
		return

	var point := HexGrid.clamp_to_ranch(mouse_world())
	var hex := HexGrid.from_world(point)
	var station_id := Game.station_at(hex)
	if station_id != "" and critter.monster.hatched:
		var reason := Game.refusal(critter.monster, station_id)
		if reason == "":
			# Keep it clear of the wall.
			var center := HexGrid.to_world(hex)
			var spot := center + (point - center).limit_length(RanchData.HEX_RADIUS * 0.55)
			critter.enter_station(station_id, spot)
			return
		hud.say(reason)
		point = _open_spot(point)
	critter.put_down(point)


## The middle of the closest tile that has no station on it.
func _open_spot(near: Vector2) -> Vector2:
	var spot := Vector2.ZERO
	var best := INF
	for hex in HexGrid.all_hexes():
		var center := HexGrid.to_world(hex)
		var distance := center.distance_to(near)
		if distance < best and Game.station_at(hex) == "":
			best = distance
			spot = center
	return spot


## Gives the item to the monster under the cursor, or leaves it on the ground.
## Food given to a monster is put down beside it, and it starts eating.
func drop_item(kind: String, point: Vector2) -> void:
	if Game.stock[kind] <= 0:
		hud.say("No %s left. Buy more in the shop (P)" % kind)
		return
	var critter := _critter_at(point)
	if critter != null and critter.monster.hatched:
		if kind == "medicine":
			if not critter.take_medicine():
				hud.say("%s isn't hurt" % critter.monster.display_name())
			else:
				Game.use_supply(kind)
			return
		if not critter.monster.wants(kind):
			hud.say("%s isn't hungry" % critter.monster.display_name())
			return
		if critter.meal == null:
			var beside := Vector2(RanchCritter.EATING_SPOT.x, -RanchCritter.EATING_SPOT.y)
			if point.x < critter.monster.position.x:
				beside.x = -beside.x
			Game.use_supply(kind)
			critter.eat(_place_item(kind, critter.monster.position + beside))
			return
	# Nobody takes it straight away, so it lands on the ground.
	Game.use_supply(kind)
	_place_item(kind, point)


func _place_item(kind: String, point: Vector2) -> RanchItem:
	# Too many good things lying about: the oldest goes.
	var good: Array[RanchItem] = []
	for other: RanchItem in items.get_children():
		if not other.is_mess():
			good.append(other)
	if good.size() >= RanchData.MAX_ITEMS:
		items.remove_child(good[0])
		good[0].queue_free()
	var item := RanchItem.new()
	item.kind = kind
	item.position = HexGrid.clamp_to_ranch(point)
	items.add_child(item)
	print("[Item] dropped %s at %s" % [kind, item.position.round()])
	return item


## What the broom would pick up at a point: the nearest thing on the ground
## within reach, or null.
func _item_at(point: Vector2) -> RanchItem:
	var nearest: RanchItem = null
	var best := SWEEP_RADIUS
	for item: RanchItem in items.get_children():
		# Its picture sits around its position.
		var distance := item.position.distance_to(point)
		if distance < best:
			best = distance
			nearest = item
	return nearest


## Picks up whatever is on the ground at a point, good or bad.
func sweep(point: Vector2) -> void:
	var nearest := _item_at(point)
	if nearest == null:
		return
	print("[Broom] swept up %s at %s" % [nearest.picture(), nearest.position.round()])
	world.add_child(SweepEffect.at(nearest))
	items.remove_child(nearest)
	nearest.queue_free()


func select_tool(kind: String) -> void:
	if build_mode:
		return
	# Choosing the same item again puts it away.
	tool = "" if kind == tool else kind
	hud.clear_message()
	_refresh_hud()


func _on_critter_said(critter: RanchCritter, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", RanchArt.font())
	label.add_theme_font_size_override("font_size", RanchArt.BIG)
	label.add_theme_color_override("font_shadow_color", RanchArt.INK)
	label.add_theme_constant_override("shadow_offset_x", RanchArt.PX)
	label.add_theme_constant_override("shadow_offset_y", RanchArt.PX)
	var bad := text in ["Failed!", "Low HP!"] or text.begins_with("-")
	label.add_theme_color_override("font_color", Color("ff8a7a") if bad else Color("e4ff9a"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stack messages that arrive together.
	var stacked := 0
	for other: Label in popups.get_children():
		if other.get_meta("owner") == critter and other.modulate.a > 0.8:
			stacked += 1
	label.set_meta("owner", critter)
	label.position = RanchArt.snap(critter.monster.position + Vector2(
			-RanchArt.text_width(text, RanchArt.BIG) / 2.0, -111.0 - stacked * 30.0))
	popups.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 34.0, 1.1)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


# --- Changing form ----------------------------------------------------------

func _on_critter_changed_form(critter: RanchCritter, what: String, old_sprite: String) -> void:
	_changes.append({"critter": critter, "what": what, "old": old_sprite})
	if evolution == null:
		_show_next_change()


## Everything stops while the monster changes, as in Digimon World Championship.
func _show_next_change() -> void:
	if _changes.is_empty():
		return
	var change: Dictionary = _changes.pop_front()
	var critter: RanchCritter = change["critter"]
	if not is_instance_valid(critter):
		_show_next_change()
		return
	_empty_hands()
	hud.visible = false
	evolution = EvolutionScene.new()
	add_child(evolution)
	var title := "EVOLUTION" if change["what"].begins_with("Evolved") else "REINCARNATION"
	if change["old"] == "":
		title = "HATCHING"
	evolution.finished.connect(_end_change)
	evolution.covered.connect(critter.finish_change)
	evolution.play(change["old"], critter.monster.sprite, title, change["what"],
			critter.get_global_transform_with_canvas().origin, critter.monster.baby_tint,
			critter.egg_spots)


func _end_change() -> void:
	evolution = null
	hud.visible = not _menu_open()
	_show_next_change()


# --- Battles ----------------------------------------------------------------

## Puts down whatever you are holding, before a menu takes the screen.
func _empty_hands() -> void:
	if held != null and held.carried:
		held.put_down(HexGrid.clamp_to_ranch(held.monster.position))
	_let_go()
	tool = ""
	debug_menu.visible = false
	hud.clear_message()
	_refresh_hud()


## Loads the battle behind the loading bar, then starts it.
func go_to_battle(fighters: Array[RaisedMonster], wild: Array, challenge := {}) -> void:
	var steps: Array[Callable] = [Arena.prepare.bind(Game.arena_theme)]
	Transition.change(start_battle.bind(fighters, wild, challenge), steps)


## Leaves the ranch as it is, out of sight and stopped, while the battle runs.
func start_battle(fighters: Array[RaisedMonster], wild: Array, challenge := {}) -> void:
	if battle != null or hunt != null or fighters.is_empty() \
			or fighters.any(func(m: RaisedMonster) -> bool: return m.battle_refusal() != ""):
		return
	# Both free battles and challenges cost an entry fee, kept whether you win or not.
	var free := challenge.is_empty()
	var fee: int = RanchData.entry_fee(wild) if free else ChallengeData.fee(challenge)
	if Game.money < fee:
		return
	if challenge.get("final", -1) == 0:
		_final_team = fighters.duplicate()
	battle_menu.close()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_show_ranch(false)
	battle = ARENA_SCENE.instantiate()
	battle.theme_id = Game.arena_theme
	battle.challengers = fighters
	battle.wild = wild
	_challenge = challenge
	_free_reward = 0
	last_fee = fee
	Game.money -= fee
	battle.money_before = Game.money
	if free:
		_free_reward = RanchData.free_reward(wild)
		battle.reward = _free_reward
		battle.wild_training = RanchData.free_training(Game.effective_rank())
	if not challenge.is_empty():
		battle.wild_training = ChallengeData.training_of(challenge, Game.effective_rank())
		battle.reward = ChallengeData.reward(challenge)
		_prepare_rewards(challenge)
		var final: int = challenge.get("final", -1)
		if final >= 0 and final + 1 < ChallengeData.FINALS.size():
			battle.next_text = "Continue"
	battle.return_requested.connect(func(won: bool) -> void:
		Transition.change(_finish_battle.bind(won)))
	get_tree().root.add_child(battle)


## The balance test from the debug menu: the fights in RanchData.TEST_FIGHTS one after the
## other, each set up for you. No fee and no reward; each result is added to
## build_tests.txt in the user folder.
var _test_index := -1


func start_build_session() -> void:
	if battle != null or hunt != null:
		return
	debug_menu.visible = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_show_ranch(false)
	_test_index = 0
	_next_test_fight()


func _next_test_fight() -> void:
	if _test_index < 0 or _test_index >= RanchData.TEST_FIGHTS.size():
		_test_index = -1
		_show_ranch(true)
		return
	var fight: Array = RanchData.TEST_FIGHTS[_test_index]
	var species: String = fight[0]
	var you: String = fight[1]
	var foe: String = fight[2]
	var fighter := RaisedMonster.create_grown({"name": "You: " + you,
			"sprite": species, "species": species, "stage": "challenger", "color": Color.GRAY})
	fighter.stats = RanchData.test_stats(species, you)
	fighter.stage_stats = fighter.stats.duplicate()
	fighter.hp = fighter.stats["hp"]
	battle = ARENA_SCENE.instantiate()
	battle.theme_id = Game.arena_theme
	battle.challengers = [fighter]
	battle.wild = [species]
	battle.wild_override = [RanchData.test_stats(species, foe)]
	battle.wild_labels = ["Foe: " + foe]
	var started := Time.get_ticks_msec()
	print("[Test] fight %d of %d: %s, you %s against %s" % [_test_index + 1, RanchData.TEST_FIGHTS.size(), species, you, foe])
	battle.return_requested.connect(func(won: bool) -> void:
		var record := FileAccess.open("user://build_tests.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://build_tests.txt") else FileAccess.WRITE)
		if record != null:
			record.seek_end()
			record.store_line("%s | you: %s | foe: %s | %s | %d s" % [species, you, foe, "WON" if won else "LOST", (Time.get_ticks_msec() - started) / 1000])
		Transition.change(func() -> void:
			battle.queue_free()
			battle = null
			_test_index += 1
			_next_test_fight()))
	get_tree().root.add_child(battle)


## Tells the battle what a win would give, so its summary can show it before it is paid.
func _prepare_rewards(challenge: Dictionary) -> void:
	var rank := Game.effective_rank()
	battle.medals_before = Game.medals.keys()
	battle.medals_needed = ChallengeData.TITLE_MEDALS[rank] if rank < ChallengeData.TITLE_MEDALS.size() \
			else ChallengeData.MASTER_MEDALS
	if challenge.has("medal") and not Game.medals.has(challenge["id"]):
		battle.medal_id = challenge["id"]
		battle.medal_name = challenge["medal"]
	if challenge.get("final", -1) == ChallengeData.FINALS.size() - 1:
		battle.champion = true
		battle.rank_up_lines.assign(["You won all %d championship fights." % ChallengeData.FINALS.size(),
				"You have finished the game!", "Your ranch carries on."])
		return
	if not challenge.get("qualify", false):
		return
	var next := rank + 1
	battle.rank_up_to = next
	var fights: Array[String] = []
	for fight: Dictionary in ChallengeData.CHALLENGES:
		if fight.get("rank", 0) == next:
			fights.append(fight["name"])
	var places: Array[String] = []
	for place: Dictionary in HuntData.NODES.values():
		if place.get("rank", 0) == next:
			places.append(place["name"])
	var for_buying: Array[String] = []
	for table: Dictionary in [HuntData.GEAR, ModuleData.MODULES, RanchData.UPGRADES]:
		for thing: Dictionary in table.values():
			if thing.get("rank", 0) == next:
				for_buying.append(thing["name"])
	for station: String in RanchData.STATION_RANKS:
		if RanchData.STATION_RANKS[station] == next:
			for_buying.append(RanchData.STATIONS[station]["name"])
	var free_teams := RanchData.FREE_BATTLE_TEAMS.filter(func(team: Array) -> bool: return RanchData.team_rank(team) == next)
	battle.rank_up_lines.clear()
	if not free_teams.is_empty():
		battle.rank_up_lines.append("Free battles: %d new teams" % free_teams.size())
	for entry: Array in [["Fights", fights], ["Hunting places", places], ["Shop", for_buying]]:
		if not entry[1].is_empty():
			battle.rank_up_lines.append("%s: %s" % [entry[0], ", ".join(entry[1])])
	if battle.rank_up_lines.is_empty():
		battle.rank_up_lines.append("Harder fights ahead")
	var columns := RanchData.GROWTH_RANKS.count(next)
	if columns > 0:
		battle.rank_up_lines.append("Ranch: %d new cells" % (columns * RanchData.ROWS))
	if next >= ChallengeData.QUALIFIERS.size():
		battle.rank_up_lines.append("The Championship is open")
	elif Game.medals.size() >= ChallengeData.TITLE_MEDALS[next]:
		battle.rank_up_lines.append("You have the medals to qualify again")
	else:
		battle.rank_up_lines.append("Next qualification: %d medals" % ChallengeData.TITLE_MEDALS[next])


func _finish_battle(won: bool) -> void:
	# The summary in the arena has already told the result, so nothing is said here.
	if won:
		Game.count("wins")
	if won and not _challenge.is_empty():
		Game.win_challenge(_challenge)
	if won and _free_reward > 0:
		Game.money += _free_reward
	_free_reward = 0
	# In the championship those still standing get a break, then the next fight.
	var final: int = _challenge.get("final", -1)
	var standing: Array[RaisedMonster] = []
	standing.assign(battle.challengers.filter(func(m: RaisedMonster) -> bool: return m.battle_refusal() == ""))
	_challenge = {}
	battle.queue_free()
	battle = null
	if won and final >= 0 and final + 1 < ChallengeData.FINALS.size() and not standing.is_empty():
		var after: Dictionary = ChallengeData.FINALS[final + 1]
		_break_before(after, standing)
		return
	_show_ranch(true)


## Heals the ones still standing and shows the break, whose button starts `after`.
func _break_before(after: Dictionary, standing: Array[RaisedMonster]) -> void:
	var team := _final_team if not _final_team.is_empty() else standing
	var from: Array[float] = []
	for monster in team:
		from.append(monster.hp_ratio())
	for monster in standing:
		monster.hp = monster.stats["hp"]
	_show_ranch(false)
	for old: Dictionary in final_break.fight_pressed.get_connections():
		final_break.fight_pressed.disconnect(old["callable"])
	final_break.fight_pressed.connect(func() -> void:
		Transition.change(func() -> void:
			final_break.close()
			start_battle(standing, after["team"], after)), CONNECT_ONE_SHOT)
	final_break.show_break(after, team, from)

# --- Evolutions -------------------------------------------------------------

## Jumps to the start of the next day. Monsters live through the time skipped.
func skip_day() -> void:
	if build_mode or battle != null or hunt != null:
		return
	var skipped := Game.day_time_left() + 0.01
	Game.ranch_seconds += skipped
	for monster in Game.monsters:
		if monster.hatched:
			monster.pass_time(skipped)
		else:
			monster.brooded += skipped
	_announce_day()


## The night: the monsters sleep, the clinic cures, training leaves them worn out, and
## the food left out goes bad.
func _overnight() -> void:
	for critter: RanchCritter in critters.get_children():
		if critter.monster.hatched:
			critter.monster.pass_night()
			critter.sleep(8.0)
	for item: RanchItem in items.get_children():
		item.step(RanchData.FOOD_SPOILS_AFTER)


## Shows the new day's window when the day has changed and the ranch is in front.
func _announce_day() -> void:
	var today := Game.day()
	if today == seen_day or build_mode or battle != null or hunt != null or _menu_open():
		return
	var before := seen_day
	seen_day = today
	_overnight()
	day_screen.from_day = before
	day_screen.to_day = today
	open_menu(day_screen)


func open_menu(menu: MenuScreen) -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	menu.open()
	if menu == battle_menu or menu == calendar:
		Arena.warm(Game.arena_theme)
	_update_hover()


func open_modules() -> void:
	_from_globe = true
	globe.close()
	open_menu(module_menu)


func _on_module_menu_toggled() -> void:
	if not module_menu.visible and _from_globe:
		_from_globe = false
		globe.open()


func open_belt() -> void:
	globe.close()
	belt_menu.open()


# --- Catching ---------------------------------------------------------------

## Loads the place behind the loading bar, then goes there.
func go_to_hunt(node_id: String) -> void:
	if not HuntData.open(HuntData.NODES[node_id], Game.effective_rank()):
		return
	var fee := HuntData.fee(node_id)
	if _setting_off or Game.money < fee:
		return
	Game.money -= fee
	if globe.visible:
		_setting_off = true
		await globe.spend(fee)
		_setting_off = false
	var steps: Array[Callable] = [Hunt.prepare.bind(node_id)]
	Transition.change(start_hunt.bind(node_id), steps)


## The ranch waits, as it does during a battle, while you are out catching.
func start_hunt(node_id: String) -> void:
	if battle != null or hunt != null:
		return
	globe.close()
	Game.note_place(node_id)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_show_ranch(false)
	hunt = Hunt.new()
	hunt.node_id = node_id
	hunt.return_requested.connect(func(caught: Array[RaisedMonster]) -> void:
		Transition.change(_finish_hunt.bind(caught)))
	get_tree().root.add_child(hunt)


func _finish_hunt(caught: Array[RaisedMonster]) -> void:
	hunt.queue_free()
	hunt = null
	_show_ranch(true)
	# Ones let go during the hunt are not here any more.
	for critter: RanchCritter in critters.get_children():
		if not critter.monster in Game.monsters:
			critters.remove_child(critter)
			critter.queue_free()
	for monster in caught:
		_arrive(monster)
	if caught.size() == 1:
		hud.say("%s came home with you" % caught[0].display_name())
	elif caught.size() > 1:
		hud.say("%d new monsters came home with you" % caught.size())


func _show_ranch(shown: bool) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
	visible = shown
	# Layers do not hide with their parent.
	hud.visible = shown
	$Sky.visible = shown
	camera.enabled = shown
	if shown:
		camera.make_current()


# --- Building ---------------------------------------------------------------

func toggle_build() -> void:
	if held != null and held.carried:
		held.put_down(HexGrid.clamp_to_ranch(held.monster.position))
	_let_go()
	held_station = ""
	build_mode = not build_mode
	print("[Build] %s" % ("on" if build_mode else "off"))
	_apply_build_mode()


## Starts dragging a station out of the tray.
func grab_station(station_id: String) -> void:
	if build_mode:
		_let_go_station()
		held_station = station_id
		_grab = null
		_press_at = _mouse


## Lets go of a carried station without moving it: a placed one stays put.
func _let_go_station() -> void:
	held_station = ""
	_station_sticky = false


func _drop_station() -> void:
	var station_id := held_station
	held_station = ""
	_station_sticky = false
	if hud.is_over_bar(_mouse):
		Game.store_station(station_id)
		return
	var anchor: Variant = Game.snap_anchor(station_id, mouse_world(), _grab)
	if anchor == null:
		# Off the ranch: put it away.
		Game.store_station(station_id)
		return
	if not Game.place_station(station_id, anchor):
		hud.say(Game.placement_problem(station_id, anchor))


func _apply_build_mode() -> void:
	tool = ""
	if beach_ball != null:
		beach_ball.stop()
	_send_helpers()
	_let_go_station()
	map.show_grid = build_mode
	_apply_zoom()
	# Fade monsters so the stations are easy to see and drag.
	critters.modulate.a = 0.35 if build_mode else 1.0
	hud.clear_message()
	_refresh_hud()


# --- Screen -----------------------------------------------------------------

func _refresh_hud() -> void:
	hud.refresh(build_mode, tool)


## The dragged station and the outline of where things would land.
func _update_overlay() -> void:
	var point := mouse_world()
	var over_bar: bool = hud.is_over_bar(_mouse)
	map.lifted_station = held_station
	overlay.ghost_station = held_station
	overlay.ghost_point = point
	overlay.ghost_cells = []
	overlay.highlight_cells = []
	var plate_station := ""

	if held_station != "":
		var anchor: Variant = null if over_bar else Game.snap_anchor(held_station, point, _grab)
		if anchor != null:
			overlay.ghost_cells = Game.cells_at(held_station, anchor)
			overlay.highlight_cells = overlay.ghost_cells
			overlay.highlight_ok = Game.can_place(held_station, anchor)
	elif held != null and held.carried and held.monster.hatched and not over_bar:
		var station_id := Game.station_at(HexGrid.from_world(point))
		if station_id != "":
			overlay.highlight_cells = Game.station_cells(station_id)
			overlay.highlight_ok = Game.refusal(held.monster, station_id) == ""
			plate_station = station_id
	map.plate_station = plate_station
	overlay.lap_shift = 0.0
	if RanchData.WRAP_AROUND and not overlay.highlight_cells.is_empty():
		var lap := HexGrid.period()
		overlay.lap_shift = lap * roundf((point.x - RanchMap.middle_x(overlay.highlight_cells)) / lap)
	overlay.refresh()


## Shows what a click would act on: a highlight around it and a pointing hand for
## a cursor.
func _update_hover() -> void:
	var item: RanchItem = null
	# Whatever you hold stays highlighted.
	var critter: RanchCritter = held
	if held == null and not build_mode and not _menu_open() and not hud.is_over_bar(_mouse):
		if tool == "broom":
			item = _item_at(mouse_world())
		else:
			critter = _critter_at(mouse_world())
			# Food and medicine pass over eggs, and food over a mouth already full.
			if critter != null and tool != "" and (not critter.monster.hatched \
					or (tool == "food" and critter.meal != null)):
				critter = null

	if is_instance_valid(_hovered) and _hovered != item:
		_hovered.highlighted = false
	_hovered = item
	if item != null:
		item.highlighted = true
	if is_instance_valid(_hovered_critter) and _hovered_critter != critter:
		_hovered_critter.highlighted = false
	_hovered_critter = critter
	if critter != null:
		critter.highlighted = true
	# The one you clicked stays lit.
	if is_instance_valid(selected):
		selected.highlighted = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND \
			if item != null or critter != null or hud.card.hover_tab != "" else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	# The cursor shape outlives the scene.
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _update_card() -> void:
	hud.card.hover_at(Vector2(-1000.0, -1000.0) if _menu_open() else _mouse)
	if _menu_open():
		hud.hide_card()
		return
	hud.cursor_x = _mouse.x
	if hud.is_over_bar(_mouse) and held_station == "":
		var hovered := get_viewport().gui_get_hovered_control() as StationButton
		if hovered != null:
			hud.show_station(hovered.station_id)
		else:
			hud.hide_card()
		return

	var point := mouse_world()
	var station_id := Game.station_at(HexGrid.from_world(point))
	if held_station != "":
		hud.show_station(held_station)
	elif held != null and (held.carried or petting):
		# Stays up even when a stroke strays off the monster.
		if held.monster.hatched:
			hud.show_monster(held.monster, station_id if held.carried else held.monster.station_id)
		else:
			hud.hide_card()
	elif is_instance_valid(selected) and not build_mode:
		# The monster you clicked keeps its card, with the tabs, wherever the mouse goes.
		hud.show_monster(selected.monster, selected.monster.station_id, true)
	else:
		var critter: RanchCritter = null if build_mode else _critter_at(point)
		if critter != null and critter.monster.hatched:
			hud.show_monster(critter.monster, critter.monster.station_id)
		elif station_id != "" and build_mode:
			hud.show_station(station_id)
		else:
			hud.hide_card()

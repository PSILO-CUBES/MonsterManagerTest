extends Node2D
## The ranch seen from above. Your cursor is your hand: carry monsters, drop
## food and medicine, sweep up, and (in build mode) rearrange stations.

const CRITTER_SCENE := preload("res://scenes/critter.tscn")
const ARENA_SCENE := preload("res://scenes/arena.tscn")
const DebugMenu := preload("res://scripts/ranch/debug_menu.gd")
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
## The tile of that station it was picked up by (null if taken from the tray).
var _grab: Variant = null
## What is highlighted because a click would act on it: an item under the broom,
## or a monster or egg under your hand. Null if none.
var _hovered: RanchItem
var _hovered_critter: RanchCritter

## The zoom chosen with the wheel, as a position in ZOOMS. Building shows one
## step further out, to fit the ranch above the tray.
var _zoom_index := ZOOMS.size() - 1
## Where the view is across the ranch, before rounding to whole screen pixels.
var _pan_x := 0.0
var _press_at := Vector2.ZERO
## Mouse position on screen.
var _mouse := Vector2.ZERO
## The battle being fought, null while you are on the ranch.
var battle: Arena
## The hunting ground you are on, null while you are on the ranch.
var hunt: Hunt
var globe := GlobeMenu.new()
var monstropedia := Monstropedia.new()
var calendar := CalendarScreen.new()
var shop := ShopScreen.new()
var achievement_screen := AchievementScreen.new()
var module_menu := ModuleMenu.new()
## Opened from the globe, and goes back to it.
var belt_menu := BeltMenu.new()
## The module menu was opened from the globe, and goes back to it.
var _from_globe := false
## The challenge battle being fought, if it is one.
var _challenge := {}
var debug_menu := DebugMenu.new()
var _weather: Weather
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
	Game.achieved.connect(_on_achieved)
	hud.build_pressed.connect(toggle_build)
	hud.item_pressed.connect(select_tool)
	hud.station_grabbed.connect(grab_station)
	hud.battle_pressed.connect(open_battle_menu)
	battle_menu.battle_chosen.connect(func(fighters: Array[RaisedMonster], wild: Array) -> void:
		go_to_battle(fighters, wild))
	battle_menu.challenge_chosen.connect(func(fighters: Array[RaisedMonster], challenge: Dictionary) -> void:
		go_to_battle(fighters, challenge["team"], challenge))
	# The menu takes the whole screen.
	battle_menu.visibility_changed.connect(func() -> void: hud.visible = not battle_menu.visible)
	hud.hunt_pressed.connect(open_globe)
	globe.node_chosen.connect(go_to_hunt)
	globe.visibility_changed.connect(func() -> void: hud.visible = not globe.visible)
	add_child(globe)
	hud.monstropedia_pressed.connect(open_monstropedia)
	monstropedia.visibility_changed.connect(func() -> void: hud.visible = not monstropedia.visible)
	add_child(monstropedia)
	hud.calendar_pressed.connect(open_calendar)
	hud.skip_day_pressed.connect(skip_day)
	calendar.visibility_changed.connect(func() -> void: hud.visible = not calendar.visible)
	add_child(calendar)
	hud.shop_pressed.connect(open_shop)
	shop.visibility_changed.connect(func() -> void: hud.visible = not shop.visible)
	shop.skin_chosen.connect(wear_island)
	add_child(shop)
	hud.achievements_pressed.connect(open_achievements)
	achievement_screen.visibility_changed.connect(func() -> void: hud.visible = not achievement_screen.visible)
	add_child(achievement_screen)
	hud.modules_pressed.connect(open_modules)
	globe.modules_pressed.connect(open_modules)
	module_menu.visibility_changed.connect(_on_module_menu_toggled)
	add_child(module_menu)
	globe.belt_pressed.connect(open_belt)
	belt_menu.closed.connect(globe.open)
	add_child(belt_menu)
	debug_menu.spawn_chosen.connect(spawn_monster)
	debug_menu.island_chosen.connect(change_island)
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


func _process(delta: float) -> void:
	if _menu_open():
		# Time stands still while you choose.
		_update_hover()
		_update_card()
		return
	_pan(delta)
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
	_update_overlay()
	_update_hover()
	_update_card()


func mouse_world() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * _mouse


## A menu that takes the whole screen is open, or a monster is changing form.
func _menu_open() -> bool:
	return battle_menu.visible or globe.visible or monstropedia.visible or calendar.visible or shop.visible \
			or module_menu.visible or belt_menu.visible or achievement_screen.visible \
			or evolution != null


# --- Input ------------------------------------------------------------------

## Runs before the HUD, so a drag can end anywhere, including over a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE and not _menu_open():
			_move_camera(-event.relative.x / camera.zoom.x)
		_move_hand()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		_release()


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
	if battle_menu.visible:
		if event.is_action_pressed("ui_cancel"):
			battle_menu.back()
		elif event.is_action_pressed("battle_menu"):
			battle_menu.close()
		return
	if globe.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("hunt_menu"):
			globe.close()
		return
	if monstropedia.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("monstropedia"):
			monstropedia.close()
		return
	if module_menu.visible:
		if event.is_action_pressed("ui_cancel"):
			module_menu.close()
		return
	if belt_menu.visible:
		if event.is_action_pressed("ui_cancel"):
			belt_menu.back()
		return
	if shop.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("shop"):
			shop.close()
		return
	if achievement_screen.visible:
		if event.is_action_pressed("ui_cancel"):
			achievement_screen.close()
		return
	if calendar.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("calendar"):
			calendar.close()
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F1:
		debug_menu.visible = not debug_menu.visible
	elif event.is_action_pressed("battle_menu"):
		open_battle_menu()
	elif event.is_action_pressed("hunt_menu"):
		open_globe()
	elif event.is_action_pressed("monstropedia"):
		open_monstropedia()
	elif event.is_action_pressed("calendar"):
		open_calendar()
	elif event.is_action_pressed("shop"):
		open_shop()
	elif event.is_action_pressed("debug_restart"):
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
		select_tool("")
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_press()
			MOUSE_BUTTON_RIGHT:
				select_tool("")
			MOUSE_BUTTON_WHEEL_UP:
				_zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(-1)


func _press() -> void:
	_press_at = _mouse
	var point := mouse_world()
	if build_mode:
		var hex := HexGrid.from_world(point)
		held_station = Game.station_at(hex)
		if held_station != "":
			_grab = hex - Game.stations[held_station]
	elif tool == "broom":
		sweep(point)
	elif tool != "":
		drop_item(tool, point)
	else:
		_let_go()
		held = _critter_at(point)
		_held_for = 0.0
		if held != null:
			held.pressed = true


func _release() -> void:
	if held_station != "":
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
	var limit := maxf(0.0, HexGrid.half_width() + RanchMap.SHORE + END_MARGIN - half_view)
	var lift := BUILD_LIFT if build_mode else PLAY_LIFT
	_pan_x = clampf(_pan_x + by, -limit, limit)
	# Whole screen pixels only, or the pixel art shimmers while scrolling.
	var screen := Vector2(_pan_x * camera.zoom.x, lift).round()
	camera.position = screen / camera.zoom.x
	sky.scroll = screen.x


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
	evolution.finished.connect(_end_change)
	evolution.play(change["old"], critter.monster.sprite, title, change["what"],
			critter.get_global_transform_with_canvas().origin, critter.monster.baby_tint)


func _end_change() -> void:
	evolution = null
	hud.visible = not (battle_menu.visible or globe.visible or monstropedia.visible or calendar.visible)
	_show_next_change()


# --- Battles ----------------------------------------------------------------

func open_battle_menu() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	battle_menu.open()
	_update_hover()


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
	battle_menu.close()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_show_ranch(false)
	battle = ARENA_SCENE.instantiate()
	battle.theme_id = Game.arena_theme
	battle.challengers = fighters
	battle.wild = wild
	_challenge = challenge
	if not challenge.is_empty():
		battle.wild_strength = ChallengeData.strength_of(challenge, Game.rank)
	battle.return_requested.connect(func(won: bool) -> void:
		Transition.change(_finish_battle.bind(won)))
	get_tree().root.add_child(battle)


func _finish_battle(won: bool) -> void:
	var fighters := battle.challengers
	var hurt := fighters.filter(func(m: RaisedMonster) -> bool: return m.injured)
	var who := fighters[0].display_name() if fighters.size() == 1 else "Your team"
	var message := "%s won!" % who
	if not won:
		message = "%s lost and is hurt" % who
	elif hurt.size() == 1:
		message = "%s won, but %s is hurt" % [who, hurt[0].display_name()]
	elif hurt.size() > 1:
		message = "%s won, but %d are hurt" % [who, hurt.size()]
	if won and not _challenge.is_empty():
		message += ". " + Game.win_challenge(_challenge)
	_challenge = {}
	battle.queue_free()
	battle = null
	_show_ranch(true)
	hud.say(message)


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
	hud.say("Day %d" % Game.day())


func open_shop() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	shop.open()
	_update_hover()


func open_achievements() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	achievement_screen.open()
	_update_hover()


func open_modules() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	_from_globe = globe.visible
	globe.close()
	module_menu.open()
	_update_hover()


func _on_module_menu_toggled() -> void:
	hud.visible = not module_menu.visible
	if not module_menu.visible and _from_globe:
		_from_globe = false
		globe.open()


func open_belt() -> void:
	globe.close()
	belt_menu.open()
	hud.visible = false


func open_calendar() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	calendar.open()
	_update_hover()


func open_monstropedia() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	monstropedia.open()
	_update_hover()


# --- Catching ---------------------------------------------------------------

func open_globe() -> void:
	if build_mode or battle != null or hunt != null:
		return
	_empty_hands()
	globe.open()
	_update_hover()


## Loads the place behind the loading bar, then goes there.
func go_to_hunt(node_id: String) -> void:
	var steps: Array[Callable] = [Hunt.prepare.bind(node_id)]
	Transition.change(start_hunt.bind(node_id), steps)


## The ranch waits, as it does during a battle, while you are out catching.
func start_hunt(node_id: String) -> void:
	if battle != null or hunt != null:
		return
	globe.close()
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
		held_station = station_id
		_grab = null


func _drop_station() -> void:
	var station_id := held_station
	held_station = ""
	if hud.is_over_bar(_mouse):
		Game.store_station(station_id)
		return
	var anchor: Variant = Game.snap_anchor(station_id, mouse_world(), _grab)
	if anchor == null:
		return
	if not Game.place_station(station_id, anchor):
		hud.say(Game.placement_problem(station_id, anchor))


func _apply_build_mode() -> void:
	tool = ""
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

	if held_station != "":
		var anchor: Variant = null if over_bar else Game.snap_anchor(held_station, point, _grab)
		if anchor != null:
			overlay.ghost_cells = Game.cells_at(held_station, anchor)
			overlay.highlight_cells = overlay.ghost_cells
			overlay.highlight_ok = Game.placement_problem(held_station, anchor) == ""
	elif held != null and held.carried and held.monster.hatched and not over_bar:
		var station_id := Game.station_at(HexGrid.from_world(point))
		if station_id != "":
			overlay.highlight_cells = Game.station_cells(station_id)
			overlay.highlight_ok = Game.refusal(held.monster, station_id) == ""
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
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND \
			if item != null or critter != null else Input.CURSOR_ARROW)


func _exit_tree() -> void:
	# The cursor shape outlives the scene.
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _update_card() -> void:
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
	else:
		var critter: RanchCritter = null if build_mode else _critter_at(point)
		if critter != null and critter.monster.hatched:
			hud.show_monster(critter.monster, critter.monster.station_id)
		elif station_id != "" and build_mode:
			hud.show_station(station_id)
		else:
			hud.hide_card()

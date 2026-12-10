class_name RanchCritter
extends Node2D
## One monster (or its egg) on the ranch. All of its numbers live in
## `monster`; this node moves it around and shows its condition.

## Something worth showing above its head, such as "+1 ATK".
signal said(critter: RanchCritter, text: String)
## It evolved or was reincarnated: what happened, and the sheet it looked like before.
signal changed_form(critter: RanchCritter, what: String, old_sprite: String)

const WALK_SPEED := 80.0
const SPEED_PER_STAT := 5.0
const MAX_SPEED := 200.0
## How close it has to get to an item to take it.
const REACH := 24.0
## Where it stands to eat: this far to one side of the food and a little behind
## it, so the food is in front.
const EATING_SPOT := Vector2(48.0, -15.0)
## How high it hangs while you carry it.
const CARRY_LIFT := 30.0
## Seconds, shortest and longest, a monster plays before it loses interest in the
## ball, and how long that lasts.
const KEEN := Vector2(15.0, 30.0)
const BORED := Vector2(10.0, 20.0)
## Seconds it stays happy after the last stroke.
const HAPPY_SECONDS := 0.6
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const Hearts := preload("res://scripts/ranch/hearts.gd")
const Dust := preload("res://scripts/ranch/dust.gd")
const Burst := preload("res://scripts/ranch/burst.gd")
const HP_BAR := Vector2(66.0, 9.0)
## Squares in the ring that fills while it trains or rests.
const RING_DOTS := 20

var monster: RaisedMonster
## The node holding dropped items.
var items: Node2D
var carried := false
## Your hand is on it, so it stays where it is.
var pressed := false
## The food it is eating, null if none.
var meal: RanchItem
## The beach ball, while a game with it is on and this one can join in.
var ball: Node2D
## Seconds of play it has in it, and of being bored with the ball once those are up.
var _keen := randf_range(KEEN.x, KEEN.y)
var _bored := 0.0
## Outlined, to show that a click would act on it.
var highlighted := false:
	set(value):
		highlighted = value
		creature.highlighted = value
		egg.highlighted = value

## Clicked on and kept lit, with a ring on the ground, until you click off it.
var selected := false

## Seconds into the current bite.
var _bite_timer := 0.0
var _target := Vector2.ZERO
var _wait := 1.0
## What it is doing while it waits: "" (standing), "hop" (bouncing about), "look"
## (glancing around), "nap", or "visit" (on its way to a friend).
var _mood := ""
## How fast it moves compared with a walk; a dash is faster.
var _pace := 1.0
## Seconds until its next hop or glance.
var _fidget_in := 0.0
## The monster it is visiting, if any.
var _friend: RanchCritter
var _hop := 0.0
var _time := 0.0
## Where it was last frame, to tell whether it is walking and which way.
var _last := Vector2.ZERO
var _moving_for := 0.0
var _facing_left := false
## Bars, tags and thoughts, kept in front of whatever stands on the ranch.
var _status := Node2D.new()
## Seconds of happiness left from being petted.
var _happy := 0.0
var _hearts := Hearts.new()
var _dust := Dust.new()
var _burst := Burst.new()
## Where the last hop and stride were, to see when it lands.
var _last_hop := 0.0
var _last_stride_cycle := 0

@onready var body: Node2D = $Body
@onready var creature: Node2D = $Body/Creature
@onready var egg: Node2D = $Body/Egg


## Call before adding the node to the scene.
func setup(raised: RaisedMonster, item_layer: Node2D) -> void:
	monster = raised
	items = item_layer


func _ready() -> void:
	position = RanchArt.snap(monster.position)
	_last = monster.position
	_target = monster.position
	_status.z_index = 5
	_status.draw.connect(_draw_status)
	add_child(_status)
	_hearts.z_index = 5
	add_child(_hearts)
	# Dust is kept in world coordinates, so it stays where it was kicked up.
	_dust.top_level = true
	add_child(_dust)
	_burst.z_index = 6
	add_child(_burst)
	refresh()
	if monster.hatched:
		Game.remember(monster.sprite)


## Whether it has hatched or evolved but the scene for it has not got to the flash yet.
var _changing := false
## The spots of the egg it came out of, for the hatching scene.
var egg_spots := Color.WHITE


func refresh() -> void:
	if _changing and monster.hatched:
		return
	creature.visible = monster.hatched
	egg.visible = not monster.hatched
	if monster.hatched:
		creature.show_monster(monster)
	else:
		egg.tint = monster.color()
		egg.progress = monster.hatch_progress()


## The new form comes in, behind the flash of its scene.
func finish_change() -> void:
	_changing = false
	refresh()


func hatch() -> void:
	egg_spots = monster.color()
	# The egg stays until the scene for it is under way.
	_changing = true
	monster.hatch()
	Game.remember(monster.sprite)
	Game.achieve("hatch_egg")
	changed_form.emit(self, "Hatched %s" % monster.display_name(), "")


## A click on the egg: it gets a little closer, and hatches once it is ready.
func tap_egg() -> void:
	monster.taps += 1
	if monster.hatch_progress() >= 1.0:
		hatch()
		return
	egg.progress = monster.hatch_progress()
	egg.shake()


# --- Your hand --------------------------------------------------------------

func pick_up() -> void:
	carried = true
	_calm_down()
	meal = null
	_happy = 0.0
	monster.leave_station()
	print("[Hand] picked up %s" % monster.display_name())


## The ranch wraps: moves this monster, and where it is going, round the ring.
func shift(by: float) -> void:
	monster.position.x += by
	_target.x += by
	_last.x += by
	position.x += by


func put_down(point: Vector2) -> void:
	carried = false
	_calm_down()
	monster.position = point
	_target = point
	_wait = 1.0
	print("[Hand] put down %s at %s" % [monster.display_name(), point.round()])


## Goes into a placed station, standing where it was dropped, or just beside
## whoever is already there.
func enter_station(station_id: String, spot: Vector2) -> void:
	carried = false
	_calm_down()
	meal = null
	var free := Game.free_spot(station_id, spot, monster)
	monster.enter_station(station_id, Game.stations[station_id], free)
	_target = free
	_wait = 0.8


## One stroke of your hand. It enjoys it; nothing else changes.
func pet() -> void:
	monster.petted += get_process_delta_time()
	_happy = HAPPY_SECONDS


## Takes medicine if it wants it. Returns true if it did.
func take_medicine() -> bool:
	if not monster.use_item("medicine"):
		return false
	_hop = 1.0
	return true


## Reincarnates a legend you chose to, with the scene for it.
func reincarnate() -> void:
	var was := monster.sprite
	var result := monster.reincarnate_now()
	if result == "":
		return
	_changing = true
	_target = monster.position
	Game.count("reborn")
	changed_form.emit(self, result, was)


## Lies down for a while, as after a night.
func sleep(seconds: float) -> void:
	_calm_down()
	_mood = "nap"
	_wait = seconds
	_target = monster.position


## Starts on a piece of food lying beside it, one bite at a time.
func eat(food: RanchItem) -> void:
	meal = food
	_bite_timer = 0.0


# --- Simulation -------------------------------------------------------------

## Advances this monster's life. The ranch stops calling it in build mode.
func step(delta: float) -> void:
	if not monster.hatched:
		monster.brooded += delta
		egg.progress = monster.hatch_progress()
		# Not in your hand or under it: it waits until you let go.
		if egg.progress >= 1.0 and not carried and not pressed:
			hatch()
		return
	_mind_the_ball(get_process_delta_time(), not monster.in_station() and _will_play())
	monster.pass_time(delta)
	var was := monster.sprite
	var grown := monster.grow_up()
	if grown != "":
		# It keeps its old look until the scene for it is under way.
		_changing = true
		_target = monster.position
		Game.count("evolved" if grown.begins_with("Evolved") else "reborn")
		if grown.begins_with("Evolved"):
			Game.remember(monster.sprite, was)
		# The ranch shows the scene for it.
		changed_form.emit(self, grown, was)
	if carried:
		return
	if monster.digest(delta):
		_leave_dropping()
	# Under your hand it stays put.
	if pressed:
		return
	# Eating comes first: training and resting wait until it is done.
	if _still_eating():
		_chew(delta)
		return
	if not monster.in_station():
		if _will_play():
			_play_ball(delta)
			return
		_roam(delta)
		return

	var happened := monster.use_station(delta)
	for text in happened:
		said.emit(self, text)
	if not happened.is_empty():
		_hop = 1.0
	if not monster.in_station():
		_target = monster.position
		_wait = 0.6
	elif not RanchData.STATIONS[monster.station_id].has("rest"):
		if _ball_in_my_cage():
			_play_ball(delta)
		else:
			_exercise(delta)


## Needs come before the ball: nothing hurt or hungry plays, nor leaves food or
## medicine it wants lying there. Those in a cage stay in it.
func _will_play() -> bool:
	return ball != null and _bored <= 0.0 and not monster.injured and monster.hp_ratio() >= 0.99 \
			and not monster.is_hungry() and _nearest_wanted_item() == null


## One that is training can help without stopping, if the ball is coming down in
## its own cage. Training wears HP down, so only a monster low on it holds back.
func _ball_in_my_cage() -> bool:
	return ball != null and not monster.injured and not monster.is_low_hp() and not monster.is_hungry() \
			and Game.station_at(HexGrid.from_world(ball.position)) == monster.station_id


## It tires of the ball after playing a while, and is keen again after a break. In
## real seconds, whatever the speed of the clock.
func _mind_the_ball(seconds: float, playing: bool) -> void:
	if _bored > 0.0:
		_bored -= seconds
		if _bored <= 0.0:
			_keen = randf_range(KEEN.x, KEEN.y)
	elif playing:
		_keen -= seconds
		if _keen <= 0.0:
			_bored = randf_range(BORED.x, BORED.y)
	else:
		# A rest from it brings the interest back too.
		_keen = minf(_keen + seconds, KEEN.y)


## Runs under the beach ball and bops it back up when it comes down.
func _play_ball(delta: float) -> void:
	_calm_down()
	_pace = 1.8
	_walk(ball.position, delta)
	_target = monster.position
	_pace = 1.0
	if ball.help(self, HexGrid.nearest_copy(monster.position, ball.position)):
		_hop = 1.0


## Whether the food is still there, still good and still wanted. Forgets it if
## not.
func _still_eating() -> bool:
	if meal == null:
		return false
	if is_instance_valid(meal) and meal.get_parent() == items and not meal.spoiled \
			and monster.wants("food"):
		return true
	meal = null
	_wait = 0.8
	_target = monster.position
	return false


func _chew(delta: float) -> void:
	_bite_timer += delta
	if _bite_timer < RanchData.BITE_SECONDS:
		return
	_bite_timer = 0.0
	monster.use_item("food")
	_hop = 1.0
	if meal.bite():
		items.remove_child(meal)
		meal.queue_free()


## Leaves a heap of data on the ground behind it.
func _leave_dropping() -> void:
	var waiting := 0
	for item: RanchItem in items.get_children():
		if item.kind == "data":
			waiting += 1
	if waiting >= RanchData.MAX_DROPPINGS:
		return
	var dropping := RanchItem.new()
	dropping.kind = "data"
	var behind := 1.0 if _facing_left else -1.0
	dropping.position = HexGrid.clamp_to_ranch(monster.position + Vector2(behind * 48.0, 6.0))
	items.add_child(dropping)
	print("[Dropping] %s left data at %s" % [monster.display_name(), dropping.position.round()])


## Moves around inside the room while training. Resting monsters lie still.
func _exercise(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
	elif _walk(_target, delta):
		_wait = randf_range(0.4, 1.4)
		var cells := Game.station_cells(monster.station_id)
		var here := HexGrid.from_world(monster.position)
		var choice := _spot_near(cells, here)
		# Head somewhere nobody else is standing, if that is not across the room.
		var clear := Game.free_spot(monster.station_id, choice, monster)
		_target = clear if HexGrid.distance(here, HexGrid.from_world(clear)) <= 1 else choice


## A random spot on this tile or one next to it, out of the allowed tiles.
func _spot_near(allowed: Array[Vector2i], here: Vector2i) -> Vector2:
	var nearby: Array[Vector2i] = []
	for hex in allowed:
		if HexGrid.distance(here, hex) <= 1:
			nearby.append(hex)
	var choices := nearby if not nearby.is_empty() else allowed
	if choices.is_empty():
		return monster.position
	var offset := Vector2.from_angle(randf() * TAU) * randf() * RanchData.HEX_RADIUS * 0.45
	offset.y *= RanchData.TILT
	return HexGrid.to_world(choices.pick_random()) + offset


func _roam(delta: float) -> void:
	monster.restore_hp(RanchData.IDLE_HP_PER_SECOND * delta)

	var item := _nearest_wanted_item()
	if item != null:
		_calm_down()
		var spot := item.position
		if item.kind == "food":
			var side := -1.0 if monster.position.x < item.position.x else 1.0
			spot = HexGrid.clamp_to_ranch(spot + Vector2(side * EATING_SPOT.x, EATING_SPOT.y))
		# Food is eaten from beside it; medicine can be taken from close by.
		if _walk(spot, delta) or (item.kind != "food" and monster.position.distance_to(spot) < REACH):
			if item.kind == "food":
				eat(item)
			elif take_medicine():
				items.remove_child(item)
				item.queue_free()
			_target = monster.position
		return

	if _wait > 0.0:
		_wait -= delta
		_fidget(delta)
	elif _walk(_target, delta):
		_pace = 1.0
		if _mood == "visit":
			# It got there: it bounces about next to its friend for a while.
			_mood = "hop"
			_wait = randf_range(2.0, 4.0)
			_target = monster.position
		else:
			_choose_idle()


## How lively, sociable and lazy it is, compared with its own average stat, so
## the species and the training decide what it likes to do.
func _traits() -> Dictionary:
	# HP and MP are left out: they are naturally bigger numbers.
	var norm := {}
	var total := 0.0
	for stat: String in ["atk", "def", "int", "wis", "speed"]:
		norm[stat] = float(monster.stats[stat])
		total += norm[stat]
	var mean := maxf(total / 5.0, 0.01)
	var lively: float = clampf(norm["speed"] / mean, 0.3, 2.0)
	return {
		"lively": lively,
		"social": clampf((norm["int"] + norm["wis"]) / 2.0 / mean, 0.3, 2.0),
		"lazy": maxf(0.0, 1.3 - lively),
	}


## Picks what to do next while idle: walk somewhere, glance around, bounce on the
## spot, dash, nap, or go and see a friend. Lively ones bounce and dash, slow ones
## nap, clever ones visit.
func _choose_idle() -> void:
	_calm_down()
	var traits := _traits()
	var friends := _friends()
	var options := {"walk": 3.0, "look": 1.0}
	if not monster.is_hungry():
		options["hop"] = traits["lively"]
		options["dash"] = traits["lively"] * traits["lively"] * 0.6
		options["nap"] = traits["lazy"] * 1.2 + (1.5 if monster.is_low_hp() else 0.0)
		options["visit"] = traits["social"] if not friends.is_empty() else 0.0
	var total := 0.0
	for weight: float in options.values():
		total += weight
	var roll := randf() * total
	var act := "walk"
	for key: String in options:
		roll -= options[key]
		if roll <= 0.0:
			act = key
			break
	# Lively ones stop for less time between things.
	var pause := 1.0 / clampf(traits["lively"], 0.5, 1.5)
	_target = monster.position
	match act:
		"walk":
			_wait = randf_range(1.0, 3.0) * pause
			_target = _pick_target()
		"look":
			_mood = "look"
			_wait = randf_range(1.5, 3.5)
			_target = _pick_target()
		"hop":
			_mood = "hop"
			_wait = randf_range(1.2, 2.5)
		"dash":
			_pace = 2.2
			_wait = 0.2
			_target = _pick_target()
		"nap":
			_mood = "nap"
			_wait = randf_range(4.0, 7.0)
		"visit":
			_friend = friends.pick_random()
			var side := -1.0 if monster.position.x < _friend.monster.position.x else 1.0
			_target = HexGrid.clamp_to_ranch(_friend.monster.position + Vector2(side * 56.0, 6.0))
			_mood = "visit"
			_wait = 0.3
	_fidget_in = 0.3


## Hops or glances now and then while it waits.
func _fidget(delta: float) -> void:
	_fidget_in -= delta
	if _fidget_in > 0.0:
		return
	match _mood:
		"hop":
			_hop = 1.0
			_fidget_in = randf_range(0.45, 0.8)
		"look":
			_facing_left = not _facing_left
			_fidget_in = randf_range(0.8, 1.4)


## Back to just standing and walking: something else came up.
func _calm_down() -> void:
	_mood = ""
	_pace = 1.0
	_friend = null


## The other monsters on the ranch that are out and about.
func _friends() -> Array[RanchCritter]:
	var result: Array[RanchCritter] = []
	for other in get_parent().get_children():
		if other is RanchCritter and other != self and other.monster.hatched \
				and not other.carried and not other.monster.in_station():
			result.append(other)
	return result


## Steps towards a point. Returns true once it is there.
func _walk(to: Vector2, delta: float) -> bool:
	var speed := minf(WALK_SPEED + monster.stats["speed"] * SPEED_PER_STAT, MAX_SPEED)
	if monster.injured:
		speed *= 0.4
	elif monster.is_low_hp():
		speed *= 0.65
	to = HexGrid.nearest_copy(to, monster.position)
	monster.position = monster.position.move_toward(to, speed * _pace * delta)
	return monster.position.is_equal_approx(to)


## A random spot on open ground (no station), preferably close by.
func _pick_target() -> Vector2:
	var open: Array[Vector2i] = []
	for hex in HexGrid.all_hexes():
		if Game.station_at(hex) == "":
			open.append(hex)
	return _spot_near(open, HexGrid.from_world(monster.position))


func _nearest_wanted_item() -> RanchItem:
	var nearest: RanchItem = null
	var best := INF
	for item: RanchItem in items.get_children():
		if item.spoiled or not monster.wants(item.kind):
			continue
		var distance := monster.position.distance_squared_to(item.position)
		if distance < best:
			best = distance
			nearest = item
	return nearest


# --- Looks ------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_hop = move_toward(_hop, 0.0, delta * 3.0)
	_watch_movement(delta)
	position = RanchArt.snap(monster.position)
	z_index = 10 if carried else 0

	var lift := CARRY_LIFT if carried else 0.0
	# Dangles from side to side while you hold it.
	var swing := signf(sin(_time * 14.0)) * RanchArt.PX if carried else 0.0
	_happy = maxf(0.0, _happy - delta)
	# It bounces along as it goes, faster for quick ones.
	var stride := 0.0
	if _moving_for > 0.0 and monster.hatched and not carried and not monster.in_station() \
			and not monster.injured and not monster.is_low_hp():
		var phase: float = _time * (9.0 + monster.stats["speed"] * 0.25) * _pace
		stride = absf(sin(phase)) * 7.0
		# Every second step lands in a puff.
		var cycle := floori(phase / PI)
		if cycle != _last_stride_cycle and cycle % 2 == 0:
			_dust.puff(global_position + Vector2(0.0, 27.0))
		_last_stride_cycle = cycle
	# Landing from a hop kicks up dust too.
	if _last_hop > 0.0 and _hop == 0.0 and not carried:
		_dust.puff(global_position + Vector2(0.0, 27.0))
	_last_hop = _hop
	# Little bounces while it is happy.
	var bounce := absf(sin(_time * 11.0)) * 9.0 if _happy > 0.0 else 0.0
	body.position = RanchArt.snap(Vector2(swing, -sin(_hop * PI) * 18.0 - bounce - stride - lift))
	creature.set_pose(_pose(), _facing_left)
	_hearts.emitting = _happy > 0.0
	if _hearts.emitting:
		_hearts.head = Vector2(0.0, creature.head_height())
	queue_redraw()
	_status.queue_redraw()


func _watch_movement(delta: float) -> void:
	var step_taken := monster.position - _last
	_last = monster.position
	_moving_for -= delta
	if step_taken.length() > 0.05:
		_moving_for = 0.12
		# Judged by the heading, not the length: slow ones and fast screens
		# take very short steps. Straight up or down keeps the old facing.
		if absf(step_taken.x) > step_taken.length() * 0.1:
			_facing_left = step_taken.x < 0.0
	# While eating it looks at its food.
	if meal != null and is_instance_valid(meal):
		_facing_left = meal.position.x < monster.position.x
	# While it bounces beside a friend it looks at it.
	var standing := step_taken.length() <= 0.05
	if standing and _mood == "hop" and _friend != null and is_instance_valid(_friend):
		_facing_left = _friend.monster.position.x < monster.position.x


## Which animation fits what it is doing and how it feels.
func _pose() -> String:
	if carried:
		return "walk"
	if _happy > 0.0:
		return "happy"
	var moving := _moving_for > 0.0
	if monster.injured:
		return "walk" if moving else "hurt"
	if moving:
		return "walk"
	if meal != null:
		return "idle"
	if _mood == "nap":
		return "tired"
	if monster.in_station():
		return "hurt" if _resting() else "train"
	if monster.is_low_hp() or monster.is_hungry():
		return "tired"
	return "idle"


func _resting() -> bool:
	return monster.in_station() and RanchData.STATIONS[monster.station_id].has("rest")


func _draw() -> void:
	var ground := Vector2(0.0, 27.0)
	if selected:
		var ring := PackedVector2Array()
		for i in 33:
			var angle := TAU * i / 32.0
			ring.append(RanchArt.snap(ground + Vector2(cos(angle) * 66.0, sin(angle) * 27.0)))
		draw_colored_polygon(ring, Color("fbf236", 0.22 + 0.12 * sin(_time * 5.0)))
		draw_polyline(ring, Color(RanchArt.INK, 0.9), 9.0)
		draw_polyline(ring, Color("fbf236"), 5.0)
	if RanchData.theme_of(monster.station_id) == "pool":
		# Ripples spreading out instead of a shadow.
		var ripple := RanchArt.texture("props/ripple%d" % (int(_time * 3.0) % 3))
		var span := ripple.get_size() * RanchArt.PX
		draw_texture_rect(ripple, Rect2(RanchArt.snap(ground - span / 2.0), span), false)
	else:
		var shadow := MonsterShade.shadow_for(monster.sprite)
		var span := shadow.get_size() * RanchArt.PX
		draw_texture_rect(shadow, Rect2(RanchArt.snap(ground - span / 2.0), span), false)
	# A ring on the ground fills as the repetition or the rest goes on.
	if monster.in_station():
		var done := clampf(monster.station_progress(), 0.0, 1.0) * RING_DOTS
		for i in RING_DOTS:
			var angle := TAU * i / RING_DOTS - PI / 2.0
			var spot := RanchArt.snap(ground + Vector2(cos(angle) * 51.0, sin(angle) * 21.0))
			var fill := RanchArt.GOLD if i < done else Color(RanchArt.INK, 0.35)
			draw_rect(Rect2(spot - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), fill)


func _draw_status() -> void:
	if not monster.hatched:
		return
	if _resting() or _mood == "nap":
		# A little z drifting up.
		var rise := fmod(_time * 0.6, 1.0)
		RanchArt.text(_status, "z", Vector2(54.0 + rise * 15.0, -36.0 - rise * 33.0), RanchArt.BIG,
				Color(1.0, 1.0, 1.0, 1.0 - rise), Color(RanchArt.INK, 0.6 * (1.0 - rise)))
		if _resting():
			# Over its head, to watch it fill back up.
			_draw_hp_bar(RanchArt.snap(body.position + Vector2(0.0, creature.head_height() - 18.0)).y)
	elif monster.in_station():
		_draw_hp_bar()

	# A warning: this training can no longer raise the stat.
	if monster.training_capped():
		_tag("AT LIMIT", 78.0, RanchArt.GOLD, RanchArt.INK)
	if monster.injured:
		_tag("HURT", 57.0, RanchArt.ACCENT, Color.WHITE)
	if monster.is_hungry():
		_think_of_food()


## The HP it has left, under its feet while it trains.
func _draw_hp_bar(top := 57.0) -> void:
	var area := Rect2(-HP_BAR.x / 2.0, top, HP_BAR.x, HP_BAR.y)
	_status.draw_rect(area.grow(RanchArt.PX), RanchArt.WOOD_DARK)
	_status.draw_rect(area, Color("c4a888"))
	var length := snappedf(area.size.x * monster.hp_ratio(), float(RanchArt.PX))
	if length > 0.0:
		_status.draw_rect(Rect2(area.position, Vector2(length, area.size.y)), Color("4fa83a"))


## A thought bubble with food in it, floating over its head.
func _think_of_food() -> void:
	# It moves with the head as the monster hops or hangs from your hand.
	var head: float = creature.head_height()
	var at := RanchArt.snap(body.position + Vector2(0.0, head))
	# Above the health bar, when that is up there.
	if _resting():
		at.y -= 24.0
	# Two puffs leading up to the bubble.
	RanchArt.panel(_status, Rect2(at + Vector2(0.0, -18.0), Vector2(15.0, 15.0)), Color.WHITE, RanchArt.WOOD)
	RanchArt.panel(_status, Rect2(at + Vector2(9.0, -39.0), Vector2(18.0, 18.0)), Color.WHITE, RanchArt.WOOD)
	var food := RanchArt.texture("items/food")
	var size := food.get_size() * RanchArt.PX
	var bubble := Rect2(at + Vector2(6.0, -51.0 - size.y), size + Vector2(12.0, 9.0))
	RanchArt.panel(_status, bubble, Color.WHITE, RanchArt.WOOD)
	_status.draw_texture_rect(food, Rect2(RanchArt.snap(bubble.get_center() - size / 2.0), size), false)


## A one-line label on a small card.
func _tag(what: String, y: float, fill: Color, ink: Color) -> void:
	var note := RanchArt.note_size(self)
	var large := note == RanchArt.BIG
	var width := RanchArt.text_width(what, note) + 18.0
	RanchArt.panel(_status, Rect2(-width / 2.0, y, width, 33.0 if large else 27.0), fill, RanchArt.WOOD)
	RanchArt.text(_status, what, Vector2(0.0, y + (27.0 if large else 21.0)), note, ink)

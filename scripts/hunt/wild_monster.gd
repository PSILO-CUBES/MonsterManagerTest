class_name WildMonster
extends Node2D
## One monster on a hunting ground. Free, it wanders, eats food that calms it,
## hides in caves and may run off the edge of the map. Roped, it runs for the
## nearest cave or edge, fighting the rope while you hold it, and once knocked out
## it lies still. One you release from your bag lies there only for a while, then
## gets up and recovers.

## It went over the edge of the map.
signal ran_off(monster: WildMonster)
## It got into a cave with your rope on it, and shook it off.
signal slipped_away(monster: WildMonster)

enum State { FREE, HIDDEN, ROPED, TUGGING, KNOCKED_OUT }
## What a free monster is walking to: just somewhere, a cave, or off the map.
enum Goal { WANDER, HIDE, LEAVE }

const WALK_SPEED := 70.0
## On its way off the map.
const LEAVE_SPEED := 130.0
## Startled, just after getting off the rope.
const FLEE_SPEED := 220.0
## The share of its speed on the rope that is left once it is calm.
const CALM_STRUGGLE := 0.5
## Seconds a released monster lies knocked out before it gets up, and then takes
## to get all its HP back.
const DOWN_SECONDS := 10.0
const REGEN_SECONDS := 5.0
## A yank dies away over about this long.
const YANK_SECONDS := 0.12
const DUST := Color("eec39a")
const DUST_SECONDS := 0.35
## This near its way out it stops swinging about and makes straight for it.
const LAST_STRETCH := 160.0
## How near the front of a cave gets it in, with the rope on.
const CAVE_ARRIVE := 30.0
const BITE_SECONDS := 0.5
## Each time it picks where to go next: how likely it is to hide in a cave it is
## near, and to leave if it is near the edge.
const HIDE_CHANCE := 0.12
const LEAVE_CHANCE := 0.25
## How near a cave has to be for it to wander in, and to flee to.
const CAVE_SIGHT := 700.0
const CAVE_FLEE := 900.0
## Seconds it stays in a cave, and takes to go in or come out.
const HIDE_SECONDS := Vector2(8.0, 16.0)
const DUCK_SECONDS := 0.4
const CreatureScene := preload("res://scenes/creature_view.tscn")
const Hearts := preload("res://scripts/ranch/hearts.gd")
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const HP_BAR := Vector2(72.0, 9.0)

## Who it is, an entry of HuntData.NODES[...]["wild"].
var entry: Dictionary
## How it fights the rope, an entry of HuntData.TEMPERS.
var temper: Dictionary
var state := State.FREE
var goal := Goal.WANDER
var max_hp := 0.0
var hp := 0.0
var calm := false
## Seconds it will still sleep from sleep bait, and the HP at which the rope wakes it.
var asleep := 0.0
var _wake_hp := 0.0
## Where your hand is during the tug of war.
var hand := Vector2.ZERO
var rope: Dictionary
## Outlined, to show that a click would act on it.
var highlighted := false:
	set(value):
		highlighted = value
		creature.highlighted = value

var creature: Node2D = CreatureScene.instantiate()

var _ground: Hunt
## The node holding dropped food.
var _food_layer: Node2D
var _food: RanchItem
var _bite_timer := 0.0
## Seconds it has been eating the bait in a cage.
var _bait_time := 0.0
var _target := Vector2.ZERO
var _speed := WALK_SPEED
var _wait := 0.0
## Seconds it has been walking to the same target.
var _walking := 0.0
## The points left on its way, where that leads, and seconds until it looks for
## the way again.
var _path := PackedVector2Array()
var _path_to := Vector2.INF
var _path_left := 0.0
## The cave it is going to or in: the spot in front of it and the one inside.
var _cave: Dictionary
var _hidden_for := 0.0
var _hidden_total := 0.0
## On the rope: the way it is running, and where to, either a cave (as in
## Hunt.caves) or a point past the edge of the map.
var _heading := Vector2.RIGHT
var _escape_cave: Dictionary
var _escape_exit := Vector2.ZERO
## Seconds until its next sudden turn and its next dash, the turn it is making,
## and seconds left of the dash.
var _jink_wait := 0.0
var _jink := 0.0
var _dash_wait := 0.0
var _dashing := 0.0
## The speed a yank has sent it off at, dying away.
var _yank := Vector2.ZERO
## Seconds until it gets up, 0 for one that stays down until you take it.
var _wake := 0.0
## Up again, and getting its HP back.
var _healing := false
## Dust kicked up by yanks: where on the ground, how fast it drifts, how old.
var _dust: Array[Dictionary] = []
var _dust_wait := 0.0
var _facing_left := false
var _time := 0.0
var _hearts := Hearts.new()
## The loop of rope round it: the half behind it and the half in front.
var _noose_behind := Node2D.new()
var _noose := Node2D.new()
var _status := Node2D.new()


func setup(who: Dictionary, at: Vector2, ground: Hunt, food_layer: Node2D) -> void:
	entry = who
	temper = HuntData.TEMPERS[who["temper"]]
	position = at
	_ground = ground
	_food_layer = food_layer
	max_hp = MonsterData.MONSTERS[who["species"]]["stats"]["hp"]
	hp = max_hp
	_target = at
	_wait = randf_range(0.2, 2.0)
	_facing_left = randf() < 0.5


func _ready() -> void:
	_noose_behind.draw.connect(_draw_noose.bind(_noose_behind, false))
	add_child(_noose_behind)
	add_child(creature)
	creature.show_sprite(entry["sprite"], entry["color"])
	_noose.draw.connect(_draw_noose.bind(_noose, true))
	add_child(_noose)
	_hearts.z_index = 5
	add_child(_hearts)
	_status.z_index = 5
	_status.draw.connect(_draw_status)
	add_child(_status)


## The middle of its body, which a loop of rope has to go round.
func middle() -> Vector2:
	return position + Vector2(0.0, (creature.head_height() + RanchArt.FEET) / 2.0)


## Where the rope sits on it: round its foot, so its eyes stay in sight.
func rope_point() -> Vector2:
	return position + Vector2(0.0, RanchArt.FEET - 9.0)


## A loop has gone round it: it makes a run for it.
func rope_up() -> void:
	# The HP it has got back so far is all it has on the rope.
	_healing = false
	state = State.ROPED
	goal = Goal.WANDER
	_food = null
	_wake_hp = hp * (1.0 - HuntData.SLEEP_SHARE)
	_jink = 0.0
	_jink_wait = _between(temper["jink_every"])
	_dash_wait = _between(temper["dash_every"])
	_dashing = 0.0
	_yank = Vector2.ZERO
	_pick_escape()
	_heading = (_waypoint(_escape_point(), 0.0) - position).normalized()


## Your hand takes hold of the rope.
func start_tug(with_rope: Dictionary, at: Vector2) -> void:
	state = State.TUGGING
	rope = with_rope
	hand = at


## Your hand lets go. The rope stays on, and it runs for whichever way out is
## nearest now.
func stop_tug() -> void:
	state = State.ROPED
	_pick_escape()


## How many times less than a baby it moves when pulled.
func heft() -> float:
	return HuntData.HEFT[entry["stage"]]


## Your hand jerked the rope this far: it lurches the same way, less the heavier
## it is, and never faster than its limit.
func yank(moved: Vector2) -> void:
	_yank = (_yank + moved * float(rope["yank"]) / heft() / YANK_SECONDS) \
			.limit_length(HuntData.YANK_LIMIT / heft())


## How hard it is being yanked just now: 0 not at all, 1 as hard as can be.
func jerk() -> float:
	return clampf(_yank.length() / HuntData.YANK_LIMIT, 0.0, 1.0)


## Whether your rope is on it.
func is_roped() -> bool:
	return state == State.ROPED or state == State.TUGGING


## Where it is running to on the rope.
func _escape_point() -> Vector2:
	return _escape_exit if _escape_cave.is_empty() else _escape_cave["front"]


## Whichever is the shorter walk: to a cave, or off the map.
func _pick_escape() -> void:
	_escape_cave = _ground.cave_near(position, INF)
	_escape_exit = _ground.exit_from(position)
	if not _escape_cave.is_empty() and _ground.way_length(position, _escape_cave["front"]) \
			> _ground.way_length(position, _escape_exit):
		_escape_cave = {}


static func _between(range_of: Vector2) -> float:
	return randf_range(range_of.x, range_of.y)


## The rope broke: it runs for cover, off the map, or just away. The HP it lost
## stays lost.
func break_free() -> void:
	state = State.FREE
	asleep = 0.0
	_yank = Vector2.ZERO
	var away := (position - hand).normalized().rotated(randf_range(-0.6, 0.6))
	var cave: Dictionary = _ground.cave_near(position, CAVE_FLEE)
	var exit: Variant = _ground.exit_near(position)
	if not cave.is_empty():
		_go_hide(cave, FLEE_SPEED)
	elif exit != null:
		_go_to(exit, Goal.LEAVE, FLEE_SPEED)
	else:
		_go_to(_ground.keep_clear(position + away * 400.0), Goal.WANDER, FLEE_SPEED)


## Takes damage on the rope. True once that knocks it out.
func hurt(amount: float) -> bool:
	hp = maxf(0.0, hp - amount)
	if hp <= _wake_hp:
		asleep = 0.0
	if hp > 0.0:
		return false
	state = State.KNOCKED_OUT
	_yank = Vector2.ZERO
	return true


## Dazed for a while by a companion; damage does not wake it.
func stun(seconds: float) -> void:
	asleep = maxf(asleep, seconds)
	_wake_hp = 0.0


## Calmed by a companion, as if it had eaten.
func soothe() -> void:
	calm = true


## Let out of your bag: knocked out, until it comes round.
func lie_down() -> void:
	state = State.KNOCKED_OUT
	hp = 0.0
	_wake = DOWN_SECONDS


func _get_up() -> void:
	state = State.FREE
	_healing = true
	_rest()
	print("[Hunt] %s got back up" % entry["name"])


## Sets it walking to a cave to hide in it.
func _go_hide(cave: Dictionary, speed: float) -> void:
	_cave = cave
	_go_to(cave["front"], Goal.HIDE, speed)


func _go_to(target: Vector2, why: Goal, speed: float) -> void:
	_target = target
	goal = why
	_speed = speed
	_wait = 0.0
	_walking = 0.0


func _process(delta: float) -> void:
	_time += delta
	# Held on the rope, only losing HP wakes it.
	if state != State.TUGGING:
		asleep = maxf(0.0, asleep - delta)
	var before := position
	var pose := "idle"
	match state:
		State.FREE:
			pose = _roam(delta)
		State.HIDDEN:
			pose = "walk"
			_lie_low(delta)
		State.ROPED, State.TUGGING:
			pose = "walk" if asleep <= 0.0 else "tired"
			_struggle(delta)
		State.KNOCKED_OUT:
			# One felled on its way off the map is drawn back to where you can
			# reach it.
			position = position.move_toward(_ground.keep_clear(position), FLEE_SPEED * delta)
			pose = "hurt"
			if _wake > 0.0:
				_wake -= delta
				if _wake <= 0.0:
					_get_up()
	if _healing:
		hp = minf(max_hp, hp + max_hp / REGEN_SECONDS * delta)
		_healing = hp < max_hp
	var moved := position.x - before.x
	# Yanked, it is dragged along without turning round.
	if absf(moved) > 0.2 and jerk() < 0.2:
		_facing_left = moved < 0.0
	creature.set_pose("hurt" if jerk() > 0.25 else pose, _facing_left)
	_show_pull()
	_drift_dust(delta)
	_hearts.head = Vector2(0.0, creature.head_height())
	if state != State.FREE:
		_hearts.emitting = false
	queue_redraw()
	_noose_behind.queue_redraw()
	_noose.queue_redraw()
	_status.queue_redraw()


## Jerks against the rope while you hold it. A yank tips it over its feet and
## stretches it the way it is being pulled.
func _show_pull() -> void:
	var much := jerk()
	var way := _yank.normalized()
	var lean := way.x * much * 0.45
	var along := (absf(way.x) - absf(way.y)) * much * 0.35
	var stretch := Vector2(1.0 + along, 1.0 - along)
	var feet := Vector2(0.0, RanchArt.FEET)
	creature.rotation = lean
	creature.scale = stretch
	creature.position = feet - (feet * stretch).rotated(lean)
	if state == State.TUGGING and asleep <= 0.0:
		creature.position.x += signf(sin(_time * 30.0)) * RanchArt.PX


## Kicks up dust behind it while it is yanked, and lets older dust settle.
func _drift_dust(delta: float) -> void:
	for puff in _dust:
		puff["age"] += delta
		puff["at"] += puff["drift"] * delta
	_dust = _dust.filter(func(puff: Dictionary) -> bool: return puff["age"] < DUST_SECONDS)
	_dust_wait -= delta
	if jerk() < 0.2 or _dust_wait > 0.0:
		return
	_dust_wait = 0.03
	var back := -_yank.normalized()
	for i in 2:
		_dust.append({"at": position + Vector2(randf_range(-18.0, 18.0), RanchArt.FEET + randf_range(-6.0, 3.0)),
				"drift": back * randf_range(30.0, 110.0) + Vector2(0.0, randf_range(-50.0, -10.0)),
				"age": 0.0})


## Wanders, runs about or goes to eat. Returns the pose that fits.
func _roam(delta: float) -> String:
	_hearts.emitting = false
	if asleep > 0.0:
		return "tired"
	# Bait and food only draw one that has nowhere else to be.
	if goal == Goal.WANDER and _speed < FLEE_SPEED:
		var pose := _take_bait(delta)
		if pose == "":
			pose = _feed(delta)
		if pose != "":
			return pose

	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_choose_next()
		return "idle"
	_walking += delta
	var arrived := _walk(_target, delta)
	match goal:
		Goal.LEAVE:
			if not Rect2(Vector2.ZERO, _ground.size).grow(60.0).has_point(position):
				ran_off.emit(self)
		Goal.HIDE:
			if arrived:
				_duck_in()
			elif _walking > 12.0:
				# It cannot get there.
				_rest()
		Goal.WANDER:
			if arrived or _walking > 5.0:
				_rest()
	return "walk"


func _rest() -> void:
	goal = Goal.WANDER
	_speed = WALK_SPEED
	_wait = randf_range(0.8, 2.6)


## Somewhere to go: usually near by, sometimes into a cave or off the map.
func _choose_next() -> void:
	var cave: Dictionary = _ground.cave_near(position, CAVE_SIGHT)
	var exit: Variant = _ground.exit_near(position)
	if not cave.is_empty() and randf() < HIDE_CHANCE:
		_go_hide(cave, WALK_SPEED)
	elif exit != null and randf() < LEAVE_CHANCE:
		_go_to(exit, Goal.LEAVE, LEAVE_SPEED)
	else:
		_go_to(_ground.keep_clear(position + Vector2.from_angle(randf() * TAU)
				* randf_range(90.0, 300.0)), Goal.WANDER, WALK_SPEED)


## Walks into a cage it can see the bait in, and eats until the door drops.
## Returns the pose that fits, or "" if no cage draws it.
func _take_bait(delta: float) -> String:
	var cage := _ground.open_cage()
	if cage == null or not cage.baited or calm or position.distance_to(cage.position) > _sight_of("food") * float(HuntData.GEAR[Game.belt["cage"]].get("sight", 1.0)):
		_bait_time = 0.0
		return ""
	if position.distance_to(cage.position) > 6.0:
		_walk(cage.position, delta)
		return "walk"
	_hearts.emitting = true
	_bait_time += delta
	if _bait_time >= cage.EAT_SECONDS / float(HuntData.GEAR[Game.belt["cage"]].get("quick", 1.0)):
		_ground.shut_cage(self)
	return "happy"


## Goes to food it can see and eats it. Returns the pose that fits, or "" if
## there is nothing to eat.
func _feed(delta: float) -> String:
	if _food == null or not _is_there(_food):
		_food = _nearest_food()
		_bite_timer = 0.0
	if _food == null:
		return ""
	var side := -1.0 if position.x < _food.position.x else 1.0
	var spot := _ground.keep_clear(_food.position + Vector2(side * 30.0, -9.0))
	if position.distance_to(spot) > 6.0:
		_walk(spot, delta)
		return "walk"
	_facing_left = _food.position.x < position.x
	_hearts.emitting = true
	_bite_timer += delta
	if _bite_timer >= BITE_SECONDS:
		_bite_timer = 0.0
		var sleepy := _food.kind == "sleep_bait"
		if _food.bite():
			_food_layer.remove_child(_food)
			_food.queue_free()
			_food = null
			_rest()
			if sleepy:
				asleep = HuntData.SLEEP_SECONDS
			else:
				calm = true
			print("[Hunt] %s ate and is %s" % [entry["name"], "asleep" if sleepy else "calm"])
	return "happy"


func _duck_in() -> void:
	state = State.HIDDEN
	_hidden_total = randf_range(HIDE_SECONDS.x, HIDE_SECONDS.y) + DUCK_SECONDS * 2.0
	_hidden_for = 0.0
	print("[Hunt] %s hid in a cave" % entry["name"])


## Goes into the cave, stays out of sight and comes out again.
func _lie_low(delta: float) -> void:
	_hidden_for += delta
	# 0 in front of the cave, 1 inside it.
	var inside := clampf(minf(_hidden_for, _hidden_total - _hidden_for) / DUCK_SECONDS, 0.0, 1.0)
	position = _cave["front"].lerp(_cave["inside"], inside)
	modulate.a = 1.0 - inside
	if _hidden_for < _hidden_total:
		return
	position = _cave["front"]
	modulate.a = 1.0
	state = State.FREE
	goal = Goal.WANDER
	_speed = WALK_SPEED
	_go_to(_ground.keep_clear(position + Vector2(randf_range(-200.0, 200.0),
			randf_range(100.0, 250.0))), Goal.WANDER, WALK_SPEED)


## Runs for its way out, as its temper has it, while the rope, if you hold it,
## drags it towards your hand.
func _struggle(delta: float) -> void:
	var to := _escape_point()
	var next := _waypoint(to, delta)
	var far_off := position.distance_to(to) > LAST_STRETCH

	_jink_wait -= delta
	if temper["jink_every"] != Vector2.ZERO and _jink_wait <= 0.0:
		_jink_wait = _between(temper["jink_every"])
		_jink = randf_range(-1.0, 1.0) * float(temper["jink"])
	# A sudden turn wears off again.
	_jink = move_toward(_jink, 0.0, delta * 1.5)
	_dashing -= delta
	_dash_wait -= delta
	if temper["dash_every"] != Vector2.ZERO and _dash_wait <= 0.0:
		_dash_wait = _between(temper["dash_every"])
		_dashing = temper["dash_time"]

	var wanted := (next - position).normalized()
	# It only swings about where there is room, not on the turn of a path.
	var open := far_off and position.distance_to(next) > Terrain.CELL
	if open:
		wanted = wanted.rotated(sin(_time * TAU / float(temper["weave_time"]))
				* float(temper["weave"]) + _jink)
	# Close to the way out, or at a corner, it turns more sharply.
	var sharp := not far_off or absf(_heading.angle_to(wanted)) > 1.0
	var turn: float = float(temper["turn"]) * (3.0 if sharp else 1.0)
	_heading = _heading.rotated(clampf(_heading.angle_to(wanted), -turn * delta, turn * delta))

	var speed: float = temper["speed"]
	if _dashing > 0.0:
		speed *= float(temper["dash"])
	if calm:
		speed *= CALM_STRUGGLE
	if asleep > 0.0:
		speed = 0.0
	var run := _heading * speed * delta
	var pull := Vector2.ZERO
	if state == State.TUGGING:
		var to_hand := hand - middle()
		var past := maxf(0.0, to_hand.length() - float(rope["near"]))
		pull = to_hand.normalized() * past * float(rope["drag"]) / heft() * delta
	var leaving := _escape_cave.is_empty()
	# Barely moved on its own: it has run into something, so it turns straight to
	# the way it wants.
	if _ground.step(position, position + run, leaving).distance_to(position) < run.length() * 0.6:
		_heading = (next - position).normalized()
	# Yanked off its feet, it cannot run as well.
	position = _ground.step(position, position + run * (1.0 - jerk()) + pull + _yank * delta,
			leaving)
	_yank *= exp(-delta / YANK_SECONDS)
	if asleep > 0.0:
		return

	if leaving:
		if not Rect2(Vector2.ZERO, _ground.size).grow(60.0).has_point(position):
			ran_off.emit(self)
	elif position.distance_to(to) < CAVE_ARRIVE:
		slipped_away.emit(self)
		_cave = _escape_cave
		_yank = Vector2.ZERO
		_duck_in()


## Steps towards the target, round whatever is in the way. True once it is there.
func _walk(to: Vector2, delta: float) -> bool:
	var next := _waypoint(to, delta)
	position = _ground.step(position, position + (next - position).limit_length(_speed * delta),
			goal == Goal.LEAVE)
	return position.distance_to(to) < 6.0


## The point to make for just now, on the way to somewhere.
func _waypoint(to: Vector2, delta: float) -> Vector2:
	_path_left -= delta
	if _path_left <= 0.0 or _path_to.distance_squared_to(to) > 1.0:
		_path = _ground.route(position, to)
		_path_to = to
		_path_left = 0.8
	# Cuts across to the furthest of the coming points it can walk straight to.
	while _path.size() > 1 and (position.distance_to(_path[0]) < 8.0
			or _ground.clear_walk(position, _path[1])):
		_path.remove_at(0)
	return _path[0]


func _is_there(food: RanchItem) -> bool:
	return is_instance_valid(food) and food.get_parent() == _food_layer


## How far away it notices a kind of bait. All your food is tasty once you have that.
static func _sight_of(kind: String) -> float:
	if kind == "food" and Game.gear.has("tasty_bait"):
		kind = "tasty_bait"
	return HuntData.GEAR[kind]["sight"]


## Food it can see. One that is calm already only cares for sleep bait.
func _nearest_food() -> RanchItem:
	var nearest: RanchItem = null
	var best := INF
	for food: RanchItem in _food_layer.get_children():
		var distance := position.distance_to(food.position)
		if calm and food.kind == "food":
			continue
		if distance < best and distance < _sight_of(food.kind):
			best = distance
			nearest = food
	return nearest


func _draw() -> void:
	var shadow := MonsterShade.shadow_for(entry["sprite"])
	# Smaller than the picture's own size: these are small monsters on open ground.
	var span := (shadow.get_size() * 0.6).round() * RanchArt.PX
	draw_texture_rect(shadow, Rect2(RanchArt.snap(Vector2(0.0, RanchArt.FEET) - span / 2.0), span), false)
	for puff in _dust:
		var fresh: float = 1.0 - puff["age"] / DUST_SECONDS
		var side := float(RanchArt.PX) * (3.0 if fresh > 0.5 else 2.0)
		var at := RanchArt.snap(puff["at"] - position)
		draw_rect(Rect2(at, Vector2(side, side)), Color(DUST, fresh))


func _draw_noose(canvas: Node2D, near: bool) -> void:
	if is_roped():
		Lasso.draw_rope(canvas, Lasso.noose(rope_point() - position, near), 0.0, _ground.rope["twist"])


func _draw_status() -> void:
	var head: float = creature.head_height()
	if state == State.TUGGING or hp < max_hp and state != State.KNOCKED_OUT:
		var area := Rect2(-HP_BAR.x / 2.0, head - 24.0, HP_BAR.x, HP_BAR.y)
		_status.draw_rect(area.grow(RanchArt.PX), RanchArt.WOOD_DARK)
		_status.draw_rect(area, Color("c4a888"))
		var length := snappedf(area.size.x * hp / max_hp, float(RanchArt.PX))
		if length > 0.0:
			_status.draw_rect(Rect2(area.position, Vector2(length, area.size.y)), Color("4fa83a"))
		head -= 27.0
	if asleep > 0.0 and state != State.HIDDEN:
		# The z's rise beside it, as they do on the ranch.
		for i in 2:
			var rise := fmod(_time * 0.6 + i * 0.5, 1.0)
			RanchArt.text(_status, "z", Vector2(48.0 + rise * 15.0, -rise * 33.0), RanchArt.BIG,
					Color(1.0, 1.0, 1.0, 1.0 - rise), Color(RanchArt.INK, 1.0 - rise))
	var y := head - 33.0
	if state == State.ROPED:
		y -= _tag("HOLD", y, RanchArt.PAPER)
	elif state == State.KNOCKED_OUT:
		_tag("GRAB", y, RanchArt.GOLD)
		return
	if calm and state != State.HIDDEN:
		_tag("CALM", y, Color("e4ff9a"))


## A one-line label on a small card. Returns the room it takes.
func _tag(what: String, y: float, fill: Color) -> float:
	var width := RanchArt.text_width(what, RanchArt.BIG) + 18.0
	RanchArt.panel(_status, Rect2(-width / 2.0, y, width, 33.0), fill, RanchArt.WOOD)
	RanchArt.text(_status, what, Vector2(0.0, y + 27.0), RanchArt.BIG, RanchArt.INK)
	return 39.0

class_name Companion
extends Node2D
## One of your monsters out hunting with you. It stays about the middle of the screen
## and fetches apples (and, rarely, a gem) that lie about the place. Shift-click a wild
## monster to mark it: once you are in a tug of war with it, the companion helps, by what
## it is best at: ATK, INT and SPEED weaken it, HP and DEF daze it, MP and WIS tame it.

const CreatureScene := preload("res://scenes/creature_view.tscn")
const WALK := 160.0
## The farthest from the middle of the screen it goes for a pickup, and how far it
## strays before it comes back.
const FETCH_REACH := 520.0
const STRAY := 760.0
## Further than this from the middle and it is called back to you, with a flash of light.
const RECALL_AT := 1250.0
const RECALL_SECONDS := 0.6
const RecallPuff := preload("res://scripts/hunt/recall_puff.gd")
## Seconds between the helps, and the first one after it gets to its target.
const HELP_EVERY := 3.5
const HELP_FIRST := 1.0
const OFFENSE: Array[String] = ["atk", "int", "speed"]
const GUARD: Array[String] = ["hp", "def"]
## The share of helps of each kind: weaken, daze, tame.
const MIX := {"offense": [0.65, 0.35, 0.0], "guard": [0.3, 0.7, 0.0], "wise": [0.0, 0.35, 0.65]}
## Fatigue: each help takes this share of its strength, it comes back this much a second
## while it is not helping, and it can help again once it has this much.
const TIRING := 0.34
const RECOVER := 0.04
const HELP_NEEDS := 0.34
## Seconds it holds its attack pose after a help.
const ACT_SECONDS := 0.6
## Seconds it digs for what is buried, and what it says it found.
const DIG_SECONDS := 1.6
const FOUND := {"apple": ["Apple!", Color("e8423a")], "credits": ["+5 credits", Color("fbf236")],
		"gem": ["Gem!", Color("5fcde4")]}
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const WORDS := ["Strike!", "Daze!", "Soothe"]
const COLORS := [Color("d95763"), Color("fbf236"), Color("99e550")]

var monster: RaisedMonster
## The wild monster you marked.
var mark: WildMonster

var _hunt: Hunt
var _creature: Node2D = CreatureScene.instantiate()
var _goal: Variant = null
var _path := PackedVector2Array()
var _path_to := Vector2.INF
var _left := false
var _wait := 0.0
var _help_in := HELP_FIRST
## What it has left, 0 to 1.
var energy := 1.0
var _act_left := 0.0
var _dig_left := -1.0
## Where you told it to go, until it is there.
var order: Variant = null
var _recall_left := -1.0
var _recall_to := Vector2.ZERO
var _idle_spot := Vector2.ZERO
var _idle_wait := 0.0


func setup(who: RaisedMonster, ground: Hunt) -> void:
	monster = who
	_hunt = ground
	position = ground.keep_clear(ground.camera.position + Vector2(-80.0, 60.0))


func _ready() -> void:
	add_child(_creature)
	_creature.show_monster(monster)


## "offense", "guard" or "wise", by what its best stat is.
func style() -> String:
	return HuntData.help_style(monster.stats)


## How much its best stat is worth.
func power() -> float:
	var best := 0
	for stat: String in MonsterData.STAT_NAMES:
		best = maxi(best, monster.stats[stat])
	return float(best)


func _process(delta: float) -> void:
	if _hunt.bag_menu.visible or _hunt.belt_menu.visible:
		return
	if mark != null and (not is_instance_valid(mark) or mark.state == WildMonster.State.KNOCKED_OUT
			or mark.state == WildMonster.State.HIDDEN or mark not in _hunt.wild()):
		mark = null
	var pose := "idle"
	if _recall_left > 0.0:
		_recall(delta)
		_creature.set_pose("idle", _left)
		queue_redraw()
		return
	_act_left = maxf(0.0, _act_left - delta)
	# Whatever you are catching is who it helps against, marked or not.
	if _hunt.target != null:
		mark = _hunt.target
		_dig_left = -1.0
		order = null
		pose = _assist(delta)
	else:
		_help_in = HELP_FIRST
		pose = _roam(delta)
	if _hunt.target == null or _act_left <= 0.0:
		energy = minf(1.0, energy + RECOVER * delta * (0.4 if _hunt.target != null else 1.0))
	_creature.set_pose(pose, _left)
	queue_redraw()


## Goes up to the marked monster, and helps it every so often.
func _assist(delta: float) -> String:
	var away := (position - mark.position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	var spot := _hunt.keep_clear(mark.position + away * 130.0)
	if position.distance_to(spot) > 20.0 and _hunt.can_reach(position, spot):
		if _walk_to(spot, delta, WALK * 1.4):
			return "walk"
	_left = mark.position.x < position.x
	if _act_left > 0.0:
		return "train"
	if energy < HELP_NEEDS:
		return "tired"
	_help_in -= delta
	if _help_in <= 0.0:
		_help_in = HELP_EVERY
		energy = maxf(0.0, energy - TIRING)
		_act_left = ACT_SECONDS
		_help()
		return "train"
	return "idle"


func _help() -> void:
	var share: Array = MIX[style()]
	var roll := randf()
	var kind := 0
	while kind < 2 and roll > share[kind]:
		roll -= share[kind]
		kind += 1
	# A kind with no share is never picked.
	while share[kind] <= 0.0:
		kind = (kind + 1) % 3
	var strength := power()
	match kind:
		0:
			_hunt.hurt_wild(mark, mark.max_hp * minf(0.3, 0.04 + 0.004 * strength))
		1:
			mark.stun(minf(4.0, 1.2 + 0.06 * strength))
		2:
			mark.soothe()
	_pop(WORDS[kind], COLORS[kind])


## Called back to you: it fades out where it is, and in beside you.
func _start_recall() -> void:
	_recall_left = RECALL_SECONDS
	_recall_to = _hunt.keep_clear(_hunt.camera.position + Vector2(randf_range(-120.0, 120.0), randf_range(40.0, 140.0)))
	_goal = null
	_dig_left = -1.0
	_puff(position)


func _recall(delta: float) -> void:
	var half := RECALL_SECONDS / 2.0
	var before := _recall_left
	_recall_left -= delta
	if before > half and _recall_left <= half:
		position = _recall_to
		_path = PackedVector2Array()
		_path_to = Vector2.INF
		_puff(position)
	_creature.modulate.a = 1.0 if _recall_left <= 0.0 else clampf(absf(_recall_left - half) / half, 0.0, 1.0)
	if _recall_left <= 0.0:
		_recall_left = -1.0


func _puff(at: Vector2) -> void:
	var puff := RecallPuff.new()
	puff.position = at
	_hunt.world.add_child(puff)


func _roam(delta: float) -> String:
	var home := _hunt.camera.position
	var distance := position.distance_to(home)
	if distance > RECALL_AT:
		order = null
		_start_recall()
		return "idle"
	if order != null:
		_goal = null
		_dig_left = -1.0
		if position.distance_to(order) < 14.0 or not _walk_to(order, delta, WALK * 1.3):
			_idle_spot = position
			_idle_wait = 3.0
			order = null
		return "walk"
	if distance > STRAY:
		_goal = null
		if not _walk_to(_hunt.keep_clear(home), delta, WALK * 1.6):
			_start_recall()
		return "walk"
	if _goal == null:
		_goal = _hunt.pickup_near(home, FETCH_REACH, position)
	if _goal != null:
		if not is_instance_valid(_goal["node"]):
			_goal = null
			return "idle"
		var at: Vector2 = _goal["node"].position
		if position.distance_to(at) < 26.0:
			# It digs for a moment, then holds up what it found.
			if _dig_left < 0.0:
				_dig_left = DIG_SECONDS
			_dig_left -= delta
			if _dig_left <= 0.0:
				_dig_left = -1.0
				var loot := _hunt.collect(_goal, monster)
				_float(FOUND[loot][0], FOUND[loot][1], position + Vector2(-40.0, -190.0))
				_goal = null
				_idle_wait = 1.0
			return "train"
		if not _walk_to(at, delta, WALK):
			_goal = null
		return "walk"
	# Nothing to fetch: it loiters near the middle.
	_idle_wait -= delta
	if _idle_wait <= 0.0:
		_idle_wait = randf_range(1.5, 4.0)
		_idle_spot = _hunt.keep_clear(home + Vector2(randf_range(-170.0, 170.0), randf_range(-100.0, 140.0)))
	if position.distance_to(_idle_spot) > 12.0:
		if not _walk_to(_idle_spot, delta, WALK * 0.6):
			_idle_spot = position
		return "walk"
	return "idle"


## One frame of walking round whatever is in the way. False if there is no way.
func _walk_to(point: Vector2, delta: float, speed: float) -> bool:
	if _path_to.distance_to(point) > 40.0:
		_path_to = point
		_path = _hunt.route(position, point)
	while not _path.is_empty() and position.distance_to(_path[0]) < 8.0:
		_path.remove_at(0)
	if _path.is_empty():
		return position.distance_to(point) < 30.0
	var next: Vector2 = _path[0]
	var step := minf(speed * delta, position.distance_to(next))
	position = _hunt.step(position, position + (next - position).normalized() * step)
	if absf(next.x - position.x) > 2.0:
		_left = next.x < position.x
	return true


## A word that rises over the monster it helps.
func _pop(text: String, color: Color) -> void:
	_float(text, color, mark.position + Vector2(-50.0, -190.0))


## A word that rises from a point and fades.
func _float(text: String, color: Color, at: Vector2) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", RanchArt.BIG)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", RanchArt.INK)
	label.add_theme_constant_override("outline_size", 6)
	label.position = at
	label.z_index = 20
	_hunt.world.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 60.0, 0.9)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.9)
	tween.tween_callback(label.queue_free)


## A ring at the feet of the monster it is to help against.
func _draw() -> void:
	var shadow := MonsterShade.shadow_for(monster.sprite)
	var span := (shadow.get_size() * 0.6).round() * RanchArt.PX
	draw_texture_rect(shadow, Rect2(RanchArt.snap(Vector2(0.0, RanchArt.FEET) - span / 2.0), span), false)
	# The fatigue bar, over its head, once it has spent something.
	if energy < 1.0:
		var bar := Rect2(-36.0, _creature.head_height() - 30.0, 72.0, 9.0)
		draw_rect(bar.grow(3.0), RanchArt.INK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * energy, bar.size.y)),
				Color("99e550") if energy >= HELP_NEEDS else Color("d95763"))
	if mark == null:
		return
	var at := to_local(mark.position)
	draw_arc(at, 46.0, 0.0, TAU, 32, Color("fbf236"), 5.0)
	draw_arc(at, 54.0, 0.0, TAU, 32, Color(RanchArt.INK, 0.5), 3.0)

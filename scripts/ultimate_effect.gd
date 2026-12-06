extends Node2D
## The ultimates that go on for a while: Earthshaker's waves ("quake"), Whiteout
## ("blizzard"), Alignment's orbs ("orbit"), Thousand Needles ("flurry"), Constrict, Nine
## Lives ("lives"), Scripture and Thousand Palms ("palms").

const CREATURE_SCENE := preload("res://scenes/creature_view.tscn")

var arena: Arena
var caster: Monster
var attack := {}

var _age := 0.0
var _wait := 0.0
var _done := 0
var _last: Monster


func _physics_process(delta: float) -> void:
	if arena.battle_over or not is_instance_valid(caster) or caster.is_down():
		queue_free()
		return
	_age += delta
	_wait -= delta
	queue_redraw()
	match attack["ult"]:
		"quake":
			position = caster.position
			if _wait <= 0.0:
				_wait = attack["every"]
				_wave()
				_done += 1
				if _done >= int(attack["waves"]):
					queue_free()
		"blizzard":
			_blow()
			if _age >= attack["lasts"]:
				queue_free()
		"orbit":
			position = caster.position
			if _age >= attack["after"]:
				_fire()
				queue_free()
		"constrict":
			_squeeze()
		"lives":
			if _done == 0:
				_done = 1
				_cast_thrice()
			if _age >= 0.8:
				queue_free()
		"scripture":
			if _wait <= 0.0:
				_wait = attack["every"]
				_read()
			if _age >= attack["lasts"]:
				queue_free()
		"palms":
			position = caster.position
			if _wait <= 0.0:
				_wait = attack["every"]
				_palm()
				_done += 1
				if _done >= int(attack["hits"]):
					queue_free()
		"flurry":
			if _wait <= 0.0:
				_wait = attack["every"]
				_stab()
				_done += 1
				if _done >= int(attack["hits"]):
					queue_free()


func _within(target: Monster) -> bool:
	return not target.is_down() and position.distance_to(target.position) <= attack["range"] + arena.hit_pad(target)


## Hurts the opponents round the caster and drags them in.
func _wave() -> void:
	arena._show_burst(position, attack["range"], Color("d8a850"), 0.45)
	for target in arena.opponents_of(caster):
		if _within(target) and arena.land_hit(caster, attack, target):
			var to := position - target.position
			var distance := minf(90.0, to.length() - Monster.RADIUS * 2.0)
			if distance > 0.0:
				target.knock_back(to, distance, attack["stagger"], 0.0, true)


## Opponents inside walk slower all the time; every tick hurts them and heals its side.
func _blow() -> void:
	for target in arena.opponents_of(caster):
		if _within(target):
			target.set_pace(attack["slow"])
	if _wait > 0.0:
		return
	_wait = attack["every"]
	var tick := attack.duplicate()
	tick["special"] = false
	for target in arena.opponents_of(caster):
		if _within(target):
			target.drain(MonsterData.damage_for(caster.stats["wis"], tick["damage"], target.stats["wis"]), caster)
	for friend in arena.allies_of(caster):
		if not friend.is_down() and position.distance_to(friend.position) <= attack["range"]:
			friend.heal(MonsterData.heal_for(caster.stats["wis"], attack["heal"]), caster)


## Every orb flies at once, shared out among the opponents standing.
func _fire() -> void:
	var targets := arena.opponents_of(caster).filter(func(m: Monster) -> bool: return not m.is_down())
	if targets.is_empty():
		return
	var count: int = attack["orbs"]
	for i in count:
		var orb: Dictionary = MonsterData.ATTACKS["alignment_orb"].duplicate()
		orb["id"] = "alignment_orb"
		orb["special"] = true
		var at := position + Vector2.from_angle(TAU * i / count + _age * 4.0) * 50.0
		var way: Vector2 = at.direction_to(targets[i % targets.size()].position)
		arena.fire_shot(caster, orb, way, at)


## To the next opponent, hitting it; the caster cannot be hurt meanwhile.
func _stab() -> void:
	var targets := arena.opponents_of(caster).filter(func(m: Monster) -> bool: return not m.is_down())
	if targets.is_empty():
		return
	var target: Monster = targets[(targets.find(_last) + 1) % targets.size()]
	_last = target
	var side := caster.position.direction_to(target.position)
	var spot := target.position + side * Monster.RADIUS * 2.0
	if ArenaFloor.depth(spot - ArenaFloor.CENTER) < Monster.RADIUS:
		spot = target.position - side * Monster.RADIUS * 2.0
	arena._show_burst(caster.position, 24.0, Color("80d0ff"), 0.2)
	caster.position = spot
	caster.make_untouchable(float(attack["every"]) + 0.1)
	target.take_hit_window()
	arena.land_hit(caster, attack, target)


## Holds the nearest opponent for as long as the user holds still, hurting it.
func _squeeze() -> void:
	if _last == null:
		var near := arena.nearest_opponent(caster)
		if near == null or caster.position.distance_to(near.position) > attack["range"] + arena.hit_pad(near):
			queue_free()
			return
		_last = near
		_wait = attack["every"]
	var left: float = attack["strike"] - _age
	if _last.is_down() or left <= 0.0:
		# Let go early if there is nothing left to hold.
		if caster.state == Monster.State.STRIKE:
			caster.state_time = 0.0
		queue_free()
		return
	position = _last.position
	_last.stagger_for(left)
	if _wait <= 0.0:
		_wait = attack["every"]
		_last.drain(MonsterData.damage_for(caster.stats["atk"], attack["damage"], _last.stats["def"]), caster)


## The user and two copies beside it each cast its ability once. An ability that only
## works on its user (a buff, a haste, an aura) is cast by the user alone.
func _cast_thrice() -> void:
	var own := caster.special_attack()
	if own.is_empty() or own.has("random"):
		return
	var cast := own.duplicate()
	cast["id"] = caster.data["special"]
	cast["special"] = true
	var target := arena.nearest_opponent(caster)
	var at := target.position if target != null else caster.position + caster.facing * 100.0
	var home := caster.position
	var side := home.direction_to(at).orthogonal() * float(attack["apart"])
	var spots: Array[Vector2] = [home]
	if not (cast.has("buff") or cast.has("haste") or cast.has("aura") or cast.has("bide")):
		spots.append_array([home + side, home - side])
	for spot in spots:
		caster.position = spot
		caster.landing = at
		arena._on_struck(caster, cast, spot.direction_to(at))
		if spot != home and caster.art_sprite != "":
			var ghost = CREATURE_SCENE.instantiate()
			ghost.scale = Vector2.ONE * Monster.ART_SCALE
			ghost.position = spot - position
			ghost.modulate = Color(1.0, 1.0, 1.0, 0.5)
			add_child(ghost)
			ghost.show_sprite(caster.art_sprite, Color.TRANSPARENT)
	caster.position = home


## A share of full HP and MP to the side. The reader gets no MP.
func _read() -> void:
	var share: float = attack["every"] / attack["lasts"]
	for friend in arena.allies_of(caster):
		if friend.is_down():
			continue
		friend.heal(friend.max_hp * share, caster)
		if friend != caster:
			friend.gain_mp(friend.max_mp * share)


func _palm() -> void:
	arena._show_burst(position + caster.aim * randf_range(50.0, attack["range"])
			+ caster.aim.orthogonal() * randf_range(-40.0, 40.0), 28.0, Color("ffe090"), 0.2)
	for target in arena.opponents_of(caster):
		if not target.is_down() and AttackShape.contains(attack, position, caster.aim, target.position,
				arena.hit_pad(target)):
			target.take_hit_window()
			arena.land_hit(caster, attack, target)


func _draw() -> void:
	match attack["ult"]:
		"constrict":
			for i in 3:
				draw_arc(Vector2(0.0, i * 9.0 - 9.0), Monster.RADIUS + 6.0, 0.0, TAU, 24, Color("1ca893"), 5.0)
		"scripture":
			draw_arc(Vector2.ZERO, 40.0 + fmod(_age, 1.0) * 60.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.5, 0.7), 4.0)
		"blizzard":
			draw_circle(Vector2.ZERO, attack["range"], Color(0.7, 0.85, 1.0, 0.18))
			for i in 60:
				var spin := i * 2.4 + _age * (1.0 + i % 3)
				draw_circle(Vector2.from_angle(spin) * attack["range"] * sqrt((i + 0.5) / 60.0), 3.0, Color.WHITE)
		"orbit":
			var count: int = attack["orbs"]
			for i in count:
				draw_circle(Vector2.from_angle(TAU * i / count + _age * 4.0) * 50.0, 9.0, Color("b090ff"))

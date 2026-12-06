extends SceneTree
# The veterans: kits carried through a whole history, their passives and ultimates.

var failures := 0
var arena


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


func _clear() -> void:
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.controlled = null
	arena.battle_over = false


func _spawn(id: String, team: int, at: Vector2):
	var one = arena._spawn_monster(id, team, at, 1.0)
	one.show_art(id if team == 0 else "gablino")
	(arena.team if team == 0 else arena.enemies).append(one)
	return one


func _foe(at: Vector2):
	var one = _spawn("gablino", 1, at)
	one.data["passives"] = []
	one.brain = null
	one.max_hp = 5000.0
	one.hp = 5000.0
	return one


func _run() -> void:
	await process_frame
	var data = load("res://data/monster_data.gd")
	var middle: Vector2 = load("res://scripts/arena_floor.gd").CENTER
	var ox: Dictionary = data.kit_for("gold_ox", "bird_knight", ["helmer"])
	_check(ox["special"] == "bide_2" and ox["passives"] == ["bodyguard"] and ox["ultimate"] == "earthshaker",
			"a Gold Ox keeps the Helmer's bide: %s" % ox)
	var twin: Dictionary = data.kit_for("twin_dog", "fire_dog", ["loko"])
	_check(twin["attack"] == "water_bite" and twin["special"] == "double_kick_2" and twin["ultimate"] == "",
			"Twin Dog: its own attack and the Loko's kicks: %s" % twin)

	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _frames(2)

	for id: String in ["sand_bear", "gold_ox", "bell_warden", "veil_spirit", "snow_fox", "orrery", "needle_wyrm"]:
		_clear()
		var one = _spawn(id, 0, middle + Vector2(-100, 0))
		var friend = _spawn("keewee", 0, middle + Vector2(-100, 80))
		var foe = _foe(middle + Vector2(100, 0))
		one.brain = null
		friend.brain = null
		friend.hp = friend.max_hp * 0.5
		one.mp = 40.0
		var used: bool = one.try_ultimate(Vector2(200, 0))
		await _frames(80)
		match id:
			"veil_spirit":
				friend.drain(9999.0)
				_check(used and not friend.is_down() and friend.hp >= 1.0, "Veil keeps a teammate up")
			"bell_warden":
				_check(used and foe.hp < foe.max_hp and friend.shield > 0.0, "Toll hurts and shields")
			"gold_ox":
				var before: float = one.hp
				one.drain(10.0)
				await _frames(60)
				_check(used and foe.hp < foe.max_hp and is_equal_approx(before - 10.0 * 0.3, before - 3.0)
						and foe.position.x < middle.x + 100.0, "Earthshaker hurts and pulls: %s" % (foe.position - middle))
			_:
				await _frames(60)
				_check(used and foe.hp < foe.max_hp, "%s's ultimate hurts: %.0f" % [id, foe.max_hp - foe.hp])

	_clear()
	var dog = _spawn("twin_dog", 0, middle)
	var prey = _foe(middle + Vector2(60, 0))
	var seen := []
	for i in 3:
		dog.state = 0
		dog.stamina = dog.max_stamina
		dog._attack_cooldown = 0.0
		dog.hp = dog.max_hp * 0.5
		dog.try_attack(Vector2.RIGHT)
		seen.append(dog.attack["id"])
		await _frames(30)
		if i == 0:
			_check(dog.hp > dog.max_hp * 0.5, "the bite heals")
		if i == 1:
			_check(prey.is_burning(), "the breath burns")
	_check(seen == ["water_bite", "fire_breath", "water_bite"], "the heads alternate: %s" % [seen])

	_clear()
	var ferret = _spawn("ferret", 0, middle)
	var first = _foe(middle + Vector2(60, 0))
	var second = _foe(middle + Vector2(160, 0))
	var hit: Dictionary = data.ATTACKS["swipe"].duplicate()
	hit["special"] = false
	for i in 4:
		arena.land_hit(ferret, hit, first)
	_check(second.hp < second.max_hp, "Static jumps on the fourth hit")

	_clear()
	var thing = _spawn("yaldabaoth", 0, middle)
	var calm = _foe(middle + Vector2(60, 0))
	arena.land_hit(thing, hit, calm)
	var plain: float = calm.max_hp - calm.hp
	calm.hp = calm.max_hp
	calm.stagger_for(1.0)
	arena.land_hit(thing, hit, calm)
	_check(is_equal_approx(calm.max_hp - calm.hp, plain * 1.3), "Dread: more on the staggered")

	_clear()
	var sleeper = _spawn("sleeping_guardian", 0, middle)
	var hurt = _spawn("keewee", 0, middle + Vector2(60, 0))
	sleeper.brain = null
	hurt.brain = null
	_foe(middle + Vector2(600, 0))
	hurt.hp = 1.0
	await _frames(120)
	_check(hurt.hp <= 1.0, "Deep Roots waits")
	await _frames(240)
	_check(hurt.hp > 1.5, "then heals: %.1f" % hurt.hp)

	_clear()
	var bird = _spawn("birdman", 0, middle)
	bird.data["passives"] = ["bodyguard", "burden"]
	var ward = _spawn("keewee", 0, middle + Vector2(60, 0))
	var puncher = _foe(middle + Vector2(120, 0))
	bird.hp = bird.max_hp * 0.5
	var had: float = bird.hp
	arena.land_hit(puncher, hit, ward)
	var share: float = data.damage_for(puncher.stats["atk"], hit["damage"], ward.stats["def"]) * 0.3
	_check(is_equal_approx(had - bird.hp, share * 0.5), "Burden gives back half of what it takes for another")

	bird.data["passives"] = ["tidecall", "burden"]
	bird.hp = bird.max_hp * 0.5
	had = bird.hp
	ward.hp = 1.0
	arena.send_tide(bird, ward)
	await _frames(40)
	var waved: float = data.heal_for(bird.stats["wis"], data.TIDE_HEAL)
	_check(is_equal_approx(bird.hp - had, waved * 0.5), "and half of what its tide heals: %.2f" % (bird.hp - had))

	for id: String in ["phoenix", "jackal_beast", "falcon_god", "leaf_guardian", "spirit_fox"]:
		_check(data.kit_for(id)["passives"].size() >= 1 and data.kit_for(id)["ultimate"] != "", "%s: %s" % [id, data.kit_for(id)])
	for id: String in ["serpent", "temple_cat", "baboon", "spirit_monk"]:
		_clear()
		var one = _spawn(id, 0, middle)
		var mate = _spawn("keewee", 0, middle + Vector2(0, 90))
		var foe = _foe(middle + Vector2(90, 0))
		one.brain = null
		mate.brain = null
		mate.hp = 1.0
		one.mp = 40.0
		var used: bool = one.try_ultimate(Vector2(90, 0))
		await _frames(200)
		if id == "baboon":
			_check(used and mate.hp > mate.max_hp * 0.5, "Scripture heals: %.0f" % mate.hp)
		else:
			_check(used and foe.hp < foe.max_hp, "%s's ultimate hurts: %.0f" % [id, foe.max_hp - foe.hp])

	_clear()
	var bird2 = _spawn("phoenix", 0, middle)
	var near = _foe(middle + Vector2(90, 0))
	bird2.drain(99999.0)
	_check(not bird2.is_down() and near.hp < near.max_hp and near.is_burning(), "Rebirth gets up in a flare")

	_clear()
	var judge = _spawn("jackal_beast", 0, middle)
	var low = _foe(middle + Vector2(60, 0))
	arena.land_hit(judge, hit, low)
	var usual: float = low.max_hp - low.hp
	low.hp = 1000.0
	arena.land_hit(judge, hit, low)
	_check(is_equal_approx(1000.0 - low.hp, usual * 2.0), "Judgement doubles on the weak")

	_clear()
	var leaf = _spawn("leaf_guardian", 0, middle)
	leaf.brain = null
	_foe(middle + Vector2(600, 0))
	await _frames(120)
	_check(leaf.ice > 0.0, "the ice grows")

	_clear()
	var fox = _spawn("spirit_fox", 0, middle)
	var biter = _foe(middle + Vector2(60, 0))
	for i in 60:
		fox.hp = fox.max_hp
		fox._invulnerable = 0.0
		arena.land_hit(biter, hit, fox)
	_check(biter.hp < biter.max_hp, "Mirror Plating blasts back")

	_clear()
	var hawk = _spawn("falcon_god", 0, middle)
	var mark = _foe(middle + Vector2(60, 0))
	arena.land_hit(hawk, hit, mark)
	var sun: float = mark.max_hp - mark.hp
	hawk.age = data.SKY_TIME + 1.0
	hawk.hp = 1.0
	mark.hp = mark.max_hp
	arena.land_hit(hawk, hit, mark)
	_check(mark.max_hp - mark.hp < sun and hawk.hp > 1.0, "sun hits harder, moon drinks")

	print("failures: %d" % failures)
	quit()

extends SceneTree
# Kits inherited from an earlier form, and Bird Knight's Bodyguard.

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


func _spawn(id: String, team: int, at: Vector2, sprite: String):
	var one = arena._spawn_monster(id, team, at, 1.0)
	one.show_art(sprite)
	# Hits are harder now; keep test monsters alive so they only check what they test.
	one.max_hp = maxf(one.max_hp, 500.0)
	one.hp = one.max_hp
	(arena.team if team == 0 else arena.enemies).append(one)
	return one


func _run() -> void:
	await process_frame
	var data = load("res://data/monster_data.gd")
	var floor_shape = load("res://scripts/arena_floor.gd")
	var raised = load("res://scripts/ranch/raised_monster.gd")
	var ranch_data = load("res://data/ranch_data.gd")

	for case in [["keewee", "vine_2"], ["helmer", "bide_2"], ["steeli", "iron_guard_2"]]:
		var one = raised.create_grown({"name": case[0].capitalize(), "sprite": case[0],
				"species": case[0], "stage": "rookie", "color": Color.GRAY})
		one.stats["hp"] += 100
		one.lived = one.stage_since + ranch_data.STAGE_DAYS["rookie"] * ranch_data.DAY_SECONDS
		one.grow_up()
		var kit: Dictionary = data.kit_for(one.species_id, one.grew_from)
		_check(one.species_id == "bird_knight" and kit["special"] == case[1]
				and kit["attack"] == data.MONSTERS[case[0]]["attack"] and "bodyguard" in kit["passives"],
				"from %s it keeps its attack, a better %s and Bodyguard: %s" % [case[0], case[1], kit])
	_check(data.kit_for("bird_knight")["special"] == "vine_2", "with no past it is a Keewee's")
	_check(data.kit_for("bird_knight", "gablino")["passives"] == ["thorns_2", "bodyguard"], "a passive past gives two passives")

	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _frames(2)
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.controlled = null
	var middle: Vector2 = floor_shape.CENTER
	var knight = _spawn("bird_knight", 0, middle, "bird_knight")
	var friend = _spawn("keewee", 0, middle + Vector2(80, 0), "keewee")
	var foe = _spawn("gablino", 1, middle + Vector2(160, 0), "gablino")
	var hit: Dictionary = data.ATTACKS["swipe"].duplicate()
	hit["special"] = false
	var full: float = data.damage_for(foe.stats["atk"], hit["damage"], friend.stats["def"])
	arena.land_hit(foe, hit, friend)
	_check(is_equal_approx(friend.max_hp - friend.hp, full * 0.7) and is_equal_approx(knight.max_hp - knight.hp, full * 0.3),
			"the knight takes 30% of a near teammate's hit")
	knight.position = middle + Vector2(-600, 0)
	var before: float = knight.hp
	friend.hp = friend.max_hp
	friend._invulnerable = 0.0
	arena.land_hit(foe, hit, friend)
	_check(is_equal_approx(friend.max_hp - friend.hp, full) and knight.hp == before, "not from far away")
	knight.gain_mp(20.0)
	_check(knight.try_special(Vector2.RIGHT) and knight.attack["id"] == "vine_2", "and its ability is the better vine")
	_check(not knight.try_ultimate(Vector2.RIGHT), "it has no ultimate yet")
	for case in [["loko", "double_kick_2"], ["teddy", "rush_2"], ["croc", "big_bite_2"], ["embereen", "fire_rush_2"]]:
		var kit: Dictionary = data.kit_for("fire_dog", case[0])
		_check(kit["special"] == case[1] and data.ATTACKS.has(case[1]) and "kindling" in kit["passives"],
				"a Fire Dog from %s has %s and Kindling" % case)
	var dog = _spawn("fire_dog", 0, middle + Vector2(0, 0), "fire_dog")
	var prey = _spawn("gablino", 1, middle + Vector2(60, 0), "gablino")
	prey.data["passives"] = []
	var plain: float = data.damage_for(dog.stats["atk"], hit["damage"], prey.stats["def"])
	prey.ignite(1.0, 5.0, 1.0)
	arena.land_hit(dog, hit, prey)
	_check(is_equal_approx(prey.max_hp - prey.hp, plain * 1.25), "a burning target takes a quarter more")
	var lit := 0
	for i in 400:
		var other = prey
		other.hp = other.max_hp
		other._burn_left = 0.0
		arena._after_hit(dog, hit, other, 1.0)
		lit += int(other.is_burning())
	_check(lit > 60 and lit < 140, "about one basic hit in four sets alight: %d of 400" % lit)
	for case in [["sealeon", "bubble_field_2"], ["maaph", "haste_trail_2"], ["shroomie", "spore_shower_2"], ["luna", "moonlight_2"]]:
		var kit: Dictionary = data.kit_for("seraph", case[0])
		_check(kit["special"] == case[1] and data.ATTACKS.has(case[1]) and "radiance" in kit["passives"],
				"a Seraph from %s has %s and Radiance" % case)
	_check(data.kit_for("seraph", "meggstic")["passives"] == ["second_life_2", "radiance"], "from Meggstic, two passives")
	var angel = _spawn("seraph", 0, middle + Vector2(-300, -200), "seraph")
	var near_one = _spawn("keewee", 0, middle + Vector2(-220, -200), "keewee")
	var far_one = _spawn("keewee", 0, middle + Vector2(300, -200), "keewee")
	angel.mp = 0.0
	near_one.mp = 0.0
	far_one.mp = 0.0
	arena.battle_over = false
	await _frames(60)
	_check(near_one.mp > 0.8 and near_one.mp < 1.3 and far_one.mp == 0.0 and angel.mp == 0.0,
			"Radiance feeds a near teammate about 1 MP a second: %.2f" % near_one.mp)
	for case in [["croc", "big_bite_2"], ["loko", "double_kick_2"], ["keewee", "vine_2"], ["jadkin", "surge_2"], ["lopper", "body_slam_2"]]:
		var kit: Dictionary = data.kit_for("drillop", case[0])
		_check(kit["special"] == case[1] and data.ATTACKS.has(case[1]) and kit["passives"] == ["heavy_hits"],
				"a Drillop from %s has %s and heavy hits" % case)
	var driller = _spawn("drillop", 0, middle + Vector2(-300, 200), "drillop")
	var victim = _spawn("gablino", 1, middle + Vector2(-240, 200), "gablino")
	victim.data["passives"] = []
	var staggered := 0
	for i in 400:
		victim.hp = victim.max_hp
		victim.state = 0
		arena._after_hit(driller, hit, victim, 1.0)
		staggered += int(victim.state == 5)
	_check(staggered > 60 and staggered < 140, "about one hit in four staggers: %d of 400" % staggered)
	for case in [["maaph", "haste_trail_2"], ["brainy", "mind_wave_2"], ["sealeon", "bubble_field_2"], ["shroomie", "spore_shower_2"]]:
		var kit: Dictionary = data.kit_for("ice_mage", case[0])
		_check(kit["special"] == case[1] and data.ATTACKS.has(case[1]) and kit["passives"] == ["frostbite"],
				"an Ice Mage from %s has %s and Frostbite" % case)
	var mage = _spawn("ice_mage", 0, middle + Vector2(-500, -150), "ice_mage")
	var cold = _spawn("gablino", 1, middle + Vector2(500, -150), "gablino")
	cold.data["passives"] = []
	arena._after_hit(mage, hit, cold, 1.0)
	_check(cold.is_chilled() and not cold.is_frozen(), "the first hit slows")
	for i in 3:
		arena._after_hit(mage, hit, cold, 1.0)
	_check(not cold.is_frozen(), "four do not freeze")
	arena._after_hit(mage, hit, cold, 1.0)
	_check(cold.is_frozen() and cold.state == 5, "the fifth does")
	await _frames(80)
	_check(cold.is_frozen(), "still frozen after 1.3 s")
	await _frames(15)
	_check(not cold.is_frozen() and cold.state == 0, "and free after 1.5 s")
	for i in 5:
		cold.chill()
	cold.hp = cold.max_hp
	cold.receive_hit(10.0, false)
	_check(is_equal_approx(cold.max_hp - cold.hp, 15.0) and not cold.is_frozen() and cold.state == 0,
			"damage breaks the ice and counts half as much again")
	for case in [["sealeon", "bubble_field_2"], ["luna", "moonlight_2"]]:
		var kit: Dictionary = data.kit_for("mermaid", case[0])
		_check(kit["special"] == case[1] and kit["passives"] == ["tidecall"], "a Mermaid from %s has %s and Tidecall" % case)
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	var maid = _spawn("mermaid", 0, middle + Vector2(-400, 0), "mermaid")
	var hurt = _spawn("keewee", 0, middle + Vector2(0, 0), "keewee")
	var between = _spawn("gablino", 1, middle + Vector2(-200, 0), "gablino")
	hurt.hp = 10.0
	arena.battle_over = false
	arena.battle_over = false
	arena.send_tide(maid, hurt)
	await _frames(90)
	var healed: float = data.heal_for(maid.stats["wis"], data.TIDE_HEAL)
	_check(is_equal_approx(hurt.hp, 10.0 + healed), "the wave heals the teammate: %.1f" % (hurt.hp - 10.0))
	_check(between.position.distance_to(middle + Vector2(-200, 0)) > 40.0 and between.hp == between.max_hp,
			"and pushes an enemy in the way without damage")
	for case in [["embereen", "fire_rush_2"], ["maaph", "haste_trail_2"], ["jadkin", "surge_2"]]:
		var kit: Dictionary = data.kit_for("fire_cannonier", case[0])
		_check(kit["attack"] == "charge_cannon" and kit["special"] == case[1],
				"a Cannonier from %s has the cannon and %s" % case)
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var gun = _spawn("fire_cannonier", 0, middle + Vector2(-300, 0), "fire_cannonier")
	_spawn("gablino", 1, middle + Vector2(400, -200), "gablino")
	gun.is_player_controlled = true
	gun.try_attack(Vector2.RIGHT)
	await _frames(6)
	gun.let_go = true
	await _frames(12)
	_check(gun.attack["width"] < 30.0 and not gun.attack.has("ignites") and not gun.is_charging(),
			"let go at once it is a small shot that does not burn: %.0f" % gun.attack["width"])
	await _frames(90)
	gun.stamina = gun.max_stamina
	gun.try_attack(Vector2.RIGHT)
	await _frames(60)
	_check(gun.is_charging() and gun.attack["width"] > 60.0 and gun.attack.has("ignites"),
			"held, it keeps charging, wider and burning: %.0f" % gun.attack["width"])
	await _frames(45)
	_check(not gun.is_charging() and is_equal_approx(gun.attack["width"], 90.0)
			and is_equal_approx(gun.attack["damage"], 2.8), "and fires by itself at full")
	_check(data.kit_for("holy_snake", "luna")["special"] == "moonlight_2", "a Holy Snake has Luna's moonlight, improved")
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	var snake = _spawn("holy_snake", 0, middle, "holy_snake")
	var ward = _spawn("keewee", 0, middle + Vector2(90, 0), "keewee")
	var biter = _spawn("gablino", 1, middle + Vector2(150, 0), "gablino")
	var bare: float = data.damage_for(biter.stats["atk"], hit["damage"], ward.stats["def"])
	arena.land_hit(biter, hit, ward)
	_check(is_equal_approx(ward.max_hp - ward.hp, bare * 0.8), "near it a teammate takes a fifth less")
	snake.position = middle + Vector2(-500, 0)
	ward.hp = ward.max_hp
	ward._invulnerable = 0.0
	arena.land_hit(biter, hit, ward)
	_check(is_equal_approx(ward.max_hp - ward.hp, bare), "and not away from it")
	_check(data.kit_for("mach", "teddy")["special"] == "rush_2", "a Mach has Teddy's rush, improved")
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var racer = _spawn("mach", 0, middle, "mach")
	var helper = _spawn("keewee", 0, middle + Vector2(0, 80), "keewee")
	var first = _spawn("gablino", 1, middle + Vector2(60, 0), "gablino")
	var second = _spawn("gablino", 1, middle + Vector2(300, 0), "gablino")
	first.data["passives"] = []
	second.data["passives"] = []
	arena.land_hit(racer, hit, first)
	first._invulnerable = 0.0
	first.hp = 0.5
	arena.land_hit(helper, hit, first)
	_check(first.is_down() and racer.takedowns == 1, "a takedown it helped with counts")
	var usual: float = data.damage_for(racer.stats["atk"], hit["damage"], second.stats["def"])
	arena.land_hit(racer, hit, second)
	_check(is_equal_approx(second.max_hp - second.hp, usual * 1.25), "and its damage is a quarter more")
	for case in [["sob", "tears_2"], ["helmer", "bide_2"], ["brainy", "mind_wave_2"], ["shellter", "spike_mine_2"]]:
		var kit: Dictionary = data.kit_for("brainoscope", case[0])
		_check(kit["special"] == case[1] and data.ATTACKS.has(case[1]) and kit["passives"] == ["mirror"],
				"a Brainoscope from %s has %s and Mirror" % case)
	var back := 0
	var shot_script = load("res://scripts/shot.gd")
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var mirror = _spawn("brainoscope", 0, middle, "brainoscope")
	var gunner = _spawn("brainy", 1, middle + Vector2(350, 0), "brainy")
	for i in 20:
		mirror.hp = mirror.max_hp
		mirror._invulnerable = 0.0
		gunner.hp = gunner.max_hp
		var shot = shot_script.new()
		shot.arena = arena
		shot.attacker = gunner
		shot.attack = data.ATTACKS["mind_shot"].duplicate()
		shot.attack["special"] = false
		shot.direction = Vector2.LEFT
		shot.position = middle + Vector2(100, 0)
		arena.units.add_child(shot)
		await _frames(12)
		if is_instance_valid(shot) and shot.attacker == mirror:
			back += 1
			_check(shot.direction.x > 0.9 and shot.attack["speed"] == 1400.0, "sent back at twice the speed")
			await _frames(30)
			_check(gunner.hp < gunner.max_hp, "and it hits who shot it")
		if is_instance_valid(shot):
			shot.queue_free()
		await _frames(30)
	_check(back > 3 and back < 17, "about half the shots go back: %d of 20" % back)
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var seer = _spawn("prophecy", 0, middle, "prophecy")
	_spawn("gablino", 1, middle + Vector2(300, 0), "gablino")
	var came_up := {}
	for id: String in data.random_abilities():
		_check(data.ATTACKS.has(id) and id != "foretell", "%s can come up" % id)
	for i in 60:
		seer.mp = seer.max_mp
		seer.state = 0
		seer._special_cooldown = 0.0
		seer._end_boost()
		if seer.try_special(Vector2(200, 0)):
			came_up[seer.attack["id"]] = true
	_check(came_up.size() > 8 and not came_up.has("foretell"), "Foretell casts all sorts: %d" % came_up.size())
	for id: String in data.random_abilities():
		seer.state = 0
		seer._end_boost()
		seer._start_attack(id, true, Vector2(200, 0))
		await _frames(200)
		seer.hp = seer.max_hp
		for each in arena.enemies:
			each.hp = each.max_hp
	_check(seer.state == 0, "and it can carry every one of them out")
	var sad: Dictionary = data.kit_for("mourner", "sob")
	_check(sad["attack"] == "wail_slam" and sad["special"] == "tears_2" and sad["passives"] == ["grief"], "Mourner: slam, better tears, Grief")
	var big: Dictionary = data.kit_for("snoobb", "chubby")
	_check(big["attack"] == "slam" and big["special"] == "body_impact" and big["passives"] == ["mitosis_2"], "Snoobb: slam, body impact, better mitosis")
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var weeper = _spawn("mourner", 0, middle, "mourner")
	var punch = _spawn("gablino", 1, middle + Vector2(60, 0), "gablino")
	punch.data["passives"] = []
	var calm: float = data.damage_for(weeper.stats["atk"], hit["damage"], punch.stats["def"])
	weeper.hp = weeper.max_hp * 0.5
	arena.land_hit(weeper, hit, punch)
	_check(is_equal_approx(punch.max_hp - punch.hp, calm * 1.3), "at half HP it hits 30% harder")
	for one in arena.units.get_children():
		one.free()
	arena.team.clear()
	arena.enemies.clear()
	var snoobb = _spawn("snoobb", 0, middle + Vector2(-200, 0), "snoobb")
	var under = _spawn("gablino", 1, middle + Vector2(60, 0), "gablino")
	under.data["passives"] = []
	under.max_hp = 400.0
	under.hp = 400.0
	snoobb.mp = snoobb.max_mp
	_check(snoobb.try_special(Vector2(220, 0)), "Snoobb jumps")
	await _frames(80)
	_check(under.hp < under.max_hp and under.position.x > middle.x + 120.0 and under.state == 5, "and flattens and throws who is there: %s hp %.1f/%.1f state %s snoobb %s" % [under.position - middle, under.hp, under.max_hp, under.state, snoobb.state])
	var brute: Dictionary = data.kit_for("crasher", "gablino")
	_check(brute["attack"] == "bite" and brute["special"] == "rampage" and brute["passives"] == ["thorns_2"], "Crasher: bite, Rampage, better thorns")
	var thing: Dictionary = data.kit_for("abomination", "skopt")
	_check(thing["attack"] == "mind_shot" and thing["special"] == "fright", "Abomination: mind shot and Fright")
	for one in arena.units.get_children():
		one.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.battle_over = false
	var crasher = _spawn("crasher", 0, middle + Vector2(-400, 0), "crasher")
	var wall_of = _spawn("gablino", 1, middle + Vector2(200, 0), "gablino")
	wall_of.data["passives"] = []
	crasher.mp = crasher.max_mp
	crasher.try_special(Vector2.RIGHT)
	await _frames(55)
	_check(crasher.is_rampaging() and wall_of.hp == wall_of.max_hp, "it charges, hitting nobody ahead of time")
	crasher.receive_hit(1.0, true)
	_check(crasher.is_rampaging(), "and a hit does not stop it")
	await _frames(60)
	_check(not crasher.is_rampaging() and wall_of.hp < wall_of.max_hp and wall_of.position.x > middle.x + 240.0,
			"until it runs into one, who is thrown")
	wall_of.position = middle + Vector2(200, 400)
	crasher.position = middle
	crasher.state = 0
	crasher.mp = crasher.max_mp
	crasher._special_cooldown = 0.0
	crasher.try_special(Vector2.LEFT)
	await _frames(200)
	_check(not crasher.is_rampaging(), "or into the wall")
	var horror = _spawn("abomination", 0, middle + Vector2(0, -80), "abomination")
	var scared = _spawn("gablino", 1, middle + Vector2(80, -80), "gablino")
	scared.data["passives"] = []
	horror.mp = horror.max_mp
	horror.try_special(Vector2.RIGHT)
	await _frames(30)
	var from: float = scared.position.distance_to(horror.position)
	_check(scared.is_feared() and not scared.try_attack(Vector2.LEFT), "Fright leaves it unable to act")
	await _frames(60)
	_check(scared.is_feared() and scared.position.distance_to(horror.position) > from + 30.0, "running away, a second later")
	await _frames(70)
	_check(not scared.is_feared() and scared.state == 0, "and over after two")
	print("failures: %d" % failures)
	quit()

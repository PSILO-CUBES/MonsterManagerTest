extends SceneTree
# Who has which ability, Lopper's body slam (where it lands, who it hits, how long
# they stagger and how long until the next one), projectiles, and the AI round them.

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


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var folder: String = get_script().resource_path.get_base_dir() + "/ability_shots"
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, name])


func _spawn(id: String, team: int, at: Vector2, sprite: String):
	var one = arena._spawn_monster(id, team, at, 1.0)
	one.show_art(sprite)
	(arena.team if team == 0 else arena.enemies).append(one)
	return one


func _run() -> void:
	await process_frame
	var data = load("res://data/monster_data.gd")
	var floor_shape = load("res://scripts/arena_floor.gd")
	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _frames(2)
	for one in arena.team + arena.enemies:
		one.free()
	arena.team.clear()
	arena.enemies.clear()
	arena.controlled = null
	var middle: Vector2 = floor_shape.CENTER

	var zygot = _spawn("pip", 0, middle + Vector2(-500, 0), "zygot")
	zygot.gain_mp(1000.0)
	_check(zygot.mp == 0.0 and not zygot.try_special(Vector2.RIGHT), "Zygot has no ability")
	_check(zygot.special_problem() == "no ability", "and it says so")
	var ember = _spawn("embereen", 0, middle + Vector2(-500, 200), "embereen")
	ember.gain_mp(1000.0)
	_check(ember.try_special(Vector2.RIGHT) and ember.attack["id"] == "fire_rush", "Embereen lights up")
	await _frames(30)
	_check(ember.is_hasted() and ember.state == 0, "and is hasted, free to move")

	var lopper = _spawn("lopper", 0, middle, "lopper")
	var near = _spawn("gablino", 1, middle + Vector2(200, 40), "gablino")
	var far = _spawn("gablino", 1, middle + Vector2(200, 250), "gablino")
	_check(lopper.special_problem() == "not charged", "the slam needs MP")
	lopper.gain_mp(1000.0)
	_check(lopper.try_special(Vector2(200, 0)), "Lopper jumps")
	await _frames(24)
	_check(lopper.is_leaping() and lopper.visual.position.y < -40.0 and near.hp == near.max_hp, "halfway it is in the air and has hit nobody")
	await _shot("slam")
	lopper.receive_hit(1.0, false)
	_check(lopper.is_leaping() and lopper.hp < lopper.max_hp, "a hit in the air hurts it but does not stop it")
	await _frames(27)
	_check(lopper.position.distance_to(middle + Vector2(200, 0)) < 40.0 and lopper.visual.position == lopper.jolt_offset(), "it lands where it aimed: %s" % (lopper.position - middle))
	var expected: float = data.damage_for(7, data.ATTACKS["body_slam"]["damage"], 8)
	_check(is_equal_approx(near.max_hp - near.hp, expected), "who is there is hit with ATK against DEF: %.0f" % (near.max_hp - near.hp))
	_check(near.state == 5 and absf(near.state_length - 0.5) < 0.01, "and staggers half a second")
	_check(far.hp == far.max_hp and far.state == 0, "who is further off is not")
	await _frames(60)
	_check(near.state == 0, "the stagger ends")
	lopper.mp = lopper.max_mp
	_check(lopper.mp >= lopper.special_cost() and not lopper.try_special(Vector2.RIGHT) and lopper.special_problem().ends_with(" s"), "MP left, but it has to wait: " + lopper.special_problem())
	await _frames(60 * 11)
	_check(not lopper.special_ready(), "still waiting after 13 s")
	await _frames(60 * 3)
	_check(lopper.special_ready(), "ready after 15 s")

	lopper.position = middle + Vector2(850, 0)
	await _frames(2)
	lopper.try_special(Vector2(1000, 0))
	_check(floor_shape.depth(lopper.landing - middle) >= lopper.RADIUS, "it does not land outside the floor")
	await _frames(55)
	_check(lopper.position.distance_to(lopper.landing) < 5.0, "it lands where the shadow was")
	lopper._special_cooldown = 0.0
	lopper.mp = lopper.max_mp
	lopper.position = middle + Vector2(-400, -300)
	await _frames(60)
	var start: Vector2 = lopper.position
	lopper.try_special(Vector2(1000, 0))
	_check(absf(lopper.landing.distance_to(start) - 260.0) < 1.0, "it jumps 260 px at most")
	await _dash(middle)
	await _moon(data, middle)
	await _tears(data, middle)
	await _mine(data, middle)
	await _surge(middle)
	await _flash(data, middle)
	await _bide(middle)
	await _bite(data, middle)
	await _kicks(data, middle)
	await _guard(data, middle)
	await _trail_and_life(middle)
	await _babies(data, middle)
	_slash_shape(data)
	await _claws(data, middle)
	await _slimies(data, middle)
	await _shots_fly(data, middle)
	await _fire(data, middle)
	await _vine(data, middle)
	await _field(data, middle)
	await _ai(middle)
	print("failures: %d" % failures)
	quit()


func _clear() -> void:
	for bubble in _bubbles():
		bubble.free()
	for one in arena.team + arena.enemies:
		one.free()
	arena.team.clear()
	arena.enemies.clear()
	arena.shots.clear()


func _shots_fly(data, middle: Vector2) -> void:
	_check(data.damage_for(5, 1.0, 6) < data.damage_for(5, 1.0, 5), "one point of DEF counts")
	_clear()
	var sealeon = _spawn("sealeon", 0, middle, "sealeon")
	var near = _spawn("gablino", 1, middle + Vector2(250, 0), "gablino")
	var behind = _spawn("gablino", 1, middle + Vector2(330, 0), "gablino")
	_check(sealeon.try_attack(Vector2.RIGHT), "Sealeon attacks")
	await _frames(25)
	_check(arena.shots.size() == 1 and near.hp == near.max_hp, "its bubble is in the air")
	await _shot("bubble")
	await _frames(35)
	var expected: float = data.damage_for(8, 1.0, 2)
	_check(is_equal_approx(near.max_hp - near.hp, expected), "it hits with INT against WIS: %.0f" % (near.max_hp - near.hp))
	_check(behind.hp == behind.max_hp and arena.shots.is_empty(), "only the first one it touches")
	_check(absf(sealeon.mp - sealeon.max_mp * data.MP_SHARE_PER_HIT) < 0.01, "a hit gives MP")
	await _frames(30)
	sealeon._attack_cooldown = 0.0
	_check(sealeon.try_attack(Vector2.LEFT) and not sealeon.try_attack(Vector2.LEFT), "it shoots again")
	await _frames(35)
	_check(sealeon.state == 0 and not sealeon.try_attack(Vector2.LEFT), "but has to wait before the next")
	await _frames(60)
	_check(arena.shots.is_empty(), "a miss is gone at the end of its range")

	# Dodged: it flies on through, and does not hit as the dodge ends.
	_clear()
	var brainy = _spawn("brainy", 1, middle, "brainy")
	var dodger = _spawn("pip", 0, middle + Vector2(300, 0), "zygot")
	brainy.try_attack(Vector2.RIGHT)
	await _frames(30)
	_check(arena.shots.is_empty() and brainy.state == 1, "Braindy winds up first")
	while arena.shots.is_empty() or arena.shots[0].position.distance_to(dodger.position) > 40.0:
		await _frames(1)
	dodger._invulnerable = 0.1
	await _frames(60)
	_check(dodger.hp == dodger.max_hp, "a dodged shot does nothing")
	await _frames(60)
	brainy._attack_cooldown = 0.0
	brainy.try_attack(Vector2.RIGHT)
	await _frames(80)
	_check(dodger.hp < dodger.max_hp, "one that is not dodged does")

	_clear()
	var tidlet = _spawn("tidlet", 0, middle + Vector2(860, 0), "tidlet")
	_spawn("gablino", 1, middle, "gablino")
	_check(tidlet.special_problem() == "no ability" and tidlet.try_attack(Vector2.RIGHT), "Tidlet has a bubble and no ability")
	await _frames(16)
	_check(arena.shots.size() == 1, "it is in the air")
	await _frames(12)
	_check(arena.shots.is_empty(), "and stops at the wall")

	_clear()
	var shellter = _spawn("shellter", 0, middle + Vector2(-400, 0), "shellter")
	var far = _spawn("gablino", 1, middle + Vector2(300, 0), "gablino")
	shellter.try_attack(Vector2.RIGHT)
	await _frames(30)
	_check(shellter.art.pose == "train", "Shellter aims")
	await _frames(28)
	await _shot("snipe")
	await _frames(40)
	expected = data.damage_for(10, 2.7, 2)
	_check(is_equal_approx(far.max_hp - far.hp, expected), "and hits from 700 px away: %.0f" % (far.max_hp - far.hp))
	var skopt = _spawn("skopt", 0, middle + Vector2(-400, 200), "skopt")
	skopt.mp = skopt.max_mp
	await _frames(30)
	skopt.try_special(Vector2.RIGHT)
	await _frames(5)
	_check(skopt.art.pose == "cast", "its special has a pose of its own")
	await _shot("cast")
	sealeon = _spawn("sealeon", 0, middle, "sealeon")
	sealeon.mp = sealeon.max_mp
	sealeon.try_special(Vector2.RIGHT)
	await _frames(5)
	_check(sealeon.art.pose == "train", "one without it keeps the usual")


func _slimies(data, middle: Vector2) -> void:
	_clear()
	var lopper = _spawn("lopper", 0, middle, "lopper")
	var gablino = _spawn("gablino", 1, middle + Vector2(50, 0), "gablino")
	arena.land_hit(lopper, lopper.basic_attack().merged({"special": false}), gablino)
	var dealt: float = gablino.max_hp - gablino.hp
	_check(is_equal_approx(lopper.max_hp - lopper.hp, dealt * data.THORNS_SHARE), "Gablino's thorns send a quarter back")
	var before: float = lopper.hp
	arena.land_hit(lopper, data.ATTACKS["mind_shot"].merged({"special": false}), gablino)
	_check(lopper.hp == before, "but not for a shot")

	# The summary's numbers: who dealt, who took, who healed.
	_clear()
	var thrower = _spawn("lopper", 0, middle, "lopper")
	var target = _spawn("gablino", 1, middle + Vector2(50, 0), "gablino")
	var friend = _spawn("gablino", 0, middle + Vector2(0, 80), "gablino")
	var hp_then: float = target.hp
	arena.land_hit(thrower, thrower.basic_attack().merged({"special": false}), target)
	_check(is_equal_approx(thrower.dealt, hp_then - target.hp) and thrower.dealt > 0.0, "a hit counts as damage dealt: %.1f" % thrower.dealt)
	_check(target.tanked > 0.0, "and as damage taken by the one it hit")
	friend.hp = friend.max_hp - 10.0
	friend.heal(4.0, thrower)
	_check(is_equal_approx(thrower.healed, 4.0) and friend.healed == 0.0, "a heal is credited to whoever gave it")
	friend.heal(100.0, thrower)
	_check(is_equal_approx(thrower.healed, 10.0), "only what was really healed counts")
	friend.hp = 1.0
	friend.heal(3.0)
	_check(is_equal_approx(friend.healed, 3.0), "healing itself counts for itself")

	_clear()
	var chubby = _spawn("chubby", 1, middle, "chubby")
	lopper = _spawn("lopper", 0, middle + Vector2(-300, 0), "lopper")
	chubby.max_hp = 100000.0
	chubby.hp = 50000.0
	var heals := 0
	for i in 500:
		chubby.hp = 50000.0
		before = chubby.hp
		arena.land_hit(lopper, data.ATTACKS["mind_shot"].merged({"special": false}), chubby)
		heals += int(chubby.hp > before)
	_check(heals > 85 and heals < 165, "Chubby heals on about one hit in four: %d of 500" % heals)

	_clear()
	var shroomie = _spawn("shroomie", 0, middle, "shroomie")
	var one = _spawn("brainy", 1, middle + Vector2(250, 0), "brainy")
	var two = _spawn("brainy", 1, middle + Vector2(310, 0), "brainy")
	shroomie.gain_mp(1000.0)
	shroomie.try_special(Vector2(250, 0))
	await _frames(50)
	_check(one.hp == one.max_hp, "the spore shower is slow to land")
	await _frames(30)
	await _shot("spores")
	_check(one.hp < one.max_hp and two.hp < two.max_hp and not one.spore.is_empty(), "then hits all there and leaves spores")
	var two_before: float = two.hp
	arena.land_hit(shroomie, shroomie.basic_attack().merged({"special": false}), one)
	_check(one.spore.is_empty() and two.hp < two_before, "a hit bursts the spore on both")
	_check(two.spore.is_empty(), "and the burst of one sets off the next without new spores")

	_clear()
	var brainy = _spawn("brainy", 0, middle + Vector2(-300, 0), "brainy")
	var first = _spawn("lopper", 1, brainy.position + Vector2(65, -85), "lopper")
	var second = _spawn("lopper", 1, brainy.position + Vector2(195, 85), "lopper")
	var aside = _spawn("lopper", 1, brainy.position + Vector2(65, 110), "lopper")
	brainy.gain_mp(1000.0)
	brainy.try_special(Vector2.RIGHT)
	await _frames(150)
	var wave: float = data.damage_for(10, data.ATTACKS["mind_wave"]["damage"], 7)
	_check(is_equal_approx(first.max_hp - first.hp, wave) and is_equal_approx(second.max_hp - second.hp, wave), "Braindy's wave weaves through two, once each")
	_check(aside.hp == aside.max_hp and arena.shots.is_empty(), "misses who it swings away from, and is gone")

	_clear()
	shroomie = _spawn("shroomie", 1, middle, "shroomie")
	var prey = _spawn("pip", 0, middle + Vector2(200, 0), "zygot")
	prey.max_hp = 100000.0
	prey.hp = 100000.0
	shroomie.mp = shroomie.max_mp
	shroomie.brain = load("res://scripts/brains/enemy_brain.gd").new(arena)
	await _frames(60 * 4)
	_check(shroomie.mp < shroomie.max_mp or prey.hp < prey.max_hp, "a wild one uses its special")


func _claws(data, middle: Vector2) -> void:
	for stays in [true, false]:
		_clear()
		var teddy = _spawn("teddy", 0, middle, "teddy")
		var foe = _spawn("brainy", 1, middle + Vector2(55, 0), "brainy")
		teddy.try_attack(Vector2.RIGHT)
		await _frames(12)
		var quick: float = data.damage_for(9, data.ATTACKS["claw"]["damage"], 6)
		_check(is_equal_approx(foe.max_hp - foe.hp, quick), "Teddy's first claw lands fast: %.1f" % (foe.max_hp - foe.hp))
		if not stays:
			foe.position = middle + Vector2(200, 0)
		await _frames(40)
		var both: float = quick + (data.damage_for(9, data.ATTACKS["claw_second"]["damage"], 6) if stays else 0.0)
		_check(is_equal_approx(foe.max_hp - foe.hp, both), ("the second follows and hits harder" if stays else "and can be got away from") + ": %.1f" % (foe.max_hp - foe.hp))
		if stays:
			_check(is_equal_approx(teddy.mp, teddy.max_mp * data.MP_SHARE_PER_HIT), "both together give the MP of one hit")


func _slash_shape(data) -> void:
	var shapes = load("res://scripts/attack_shape.gd")
	var first: Dictionary = data.ATTACKS["claw"]
	var tip: Vector2 = Vector2.RIGHT * first["offset"] + Vector2.RIGHT.rotated(deg_to_rad(first["angle"])) * 30.0
	var across := Vector2(tip.x, -tip.y)
	_check(shapes.contains(first, Vector2.ZERO, Vector2.RIGHT, tip, 0.0) and not shapes.contains(first, Vector2.ZERO, Vector2.RIGHT, across, 0.0), "a claw is a slanted strip")
	var second: Dictionary = data.ATTACKS["claw_second"]
	_check(shapes.contains(second, Vector2.ZERO, Vector2.RIGHT, across, 0.0), "the second slants the other way")


func _moon(data, middle: Vector2) -> void:
	_clear()
	var luna = _spawn("luna", 0, middle, "luna")
	var friend = _spawn("pip", 0, middle + Vector2(-180, 0), "zygot")
	var foe = _spawn("brainy", 1, middle + Vector2(180, 0), "brainy")
	var far = _spawn("brainy", 1, middle + Vector2(400, 0), "brainy")
	luna.hp = 10.0
	friend.hp = 5.0
	foe.hp = 20.0
	luna.gain_mp(1000.0)
	luna.try_special(Vector2.RIGHT)
	await _frames(70)
	await _shot("moonlight")
	var heal: float = data.heal_for(10, data.ATTACKS["moonlight"]["heal"])
	_check(is_equal_approx(friend.hp, 5.0 + heal) and is_equal_approx(luna.hp, 10.0 + heal), "moonlight heals Luna and a teammate: %.1f" % heal)
	_check(is_equal_approx(20.0 - foe.hp, data.damage_for(10, data.ATTACKS["moonlight"]["damage"], 7)) and far.hp == far.max_hp, "and hurts who is in it, with WIS")


func _tears(data, middle: Vector2) -> void:
	_clear()
	var sob = _spawn("sob", 0, middle, "sob")
	var foe = _spawn("brainy", 1, middle + Vector2(300, 0), "brainy")
	sob.gain_mp(1000.0)
	sob.try_special(Vector2.RIGHT)
	await _frames(40)
	_check(foe.hp == foe.max_hp, "Sob's tears miss who is far")
	sob.position = middle + Vector2(220, 0)
	await _frames(60)
	await _shot("tears")
	_check(foe.hp < foe.max_hp and foe.state == 0, "follow it and hurt without staggering")
	await _frames(150)
	var after: float = foe.hp
	await _frames(60)
	_check(foe.hp == after, "and stop")


func _mine(data, middle: Vector2) -> void:
	_clear()
	var shellter = _spawn("shellter", 0, middle, "shellter")
	var one = _spawn("brainy", 1, middle + Vector2(300, 0), "brainy")
	var two = _spawn("brainy", 1, middle + Vector2(300, 60), "brainy")
	shellter.gain_mp(1000.0)
	shellter.try_special(Vector2.RIGHT)
	await _frames(60)
	shellter.position = middle + Vector2(-200, 0)
	shellter.try_special(Vector2.RIGHT)
	await _frames(90)
	_check(_bubbles().size() == 1, "Shellter keeps one mine out")
	await _shot("mine")
	var at: Vector2 = _bubbles()[0].position
	two.position = at + Vector2(80, 0)
	one.position = at
	await _frames(2)
	var hit: float = data.damage_for(10, data.ATTACKS["spike_mine"]["damage"], 7)
	_check(is_equal_approx(one.max_hp - one.hp, hit) and is_equal_approx(two.max_hp - two.hp, hit), "it goes off when touched, on all near: %.1f" % hit)
	_check(_bubbles().is_empty() or _bubbles().all(func(n) -> bool: return not "caster" in n), "and is gone")


func _surge(middle: Vector2) -> void:
	_clear()
	var jadkin = _spawn("jadkin", 0, middle, "jadkin")
	var walk: float = jadkin.move_speed
	jadkin.gain_mp(1000.0)
	jadkin.try_special(Vector2.RIGHT)
	await _frames(40)
	_check(is_equal_approx(jadkin.stats["atk"], 8 * 1.4) and jadkin.move_speed > walk, "Jadkin powers up: ATK %.1f, %.0f px/s" % [jadkin.stats["atk"], jadkin.move_speed])
	_check(not jadkin.try_special(Vector2.RIGHT) and jadkin.special_problem() == "active", "and not twice at once")
	await _frames(60 * 6)
	_check(is_equal_approx(jadkin.stats["atk"], 8.0) and is_equal_approx(jadkin.move_speed, walk), "then it wears off")


func _flash(data, middle: Vector2) -> void:
	_clear()
	var skopt = _spawn("skopt", 0, middle, "skopt")
	var foe = _spawn("brainy", 1, middle + Vector2(0, 80), "brainy")
	skopt.gain_mp(1000.0)
	skopt.try_special(Vector2.RIGHT)
	await _frames(24)
	_check(foe.is_knocked(), "Skopt's light burst staggers")
	await _frames(40)
	var hit: float = data.damage_for(9, data.ATTACKS["light_burst"]["damage"], 7)
	_check(is_equal_approx(foe.max_hp - foe.hp, hit) and foe.position.y - middle.y > 160.0, "hurts with INT and throws back: %.0f px" % (foe.position.y - middle.y))


func _bide(middle: Vector2) -> void:
	_clear()
	var helmer = _spawn("helmer", 0, middle, "helmer")
	var foe = _spawn("brainy", 1, middle + Vector2(90, 0), "brainy")
	helmer.gain_mp(1000.0)
	helmer.try_special(Vector2.RIGHT)
	await _frames(20)
	helmer.receive_hit(5.0, true)
	helmer.knock_back(Vector2.LEFT, 50.0, 0.5)
	await _frames(40)
	helmer.drain(3.0)
	_check(helmer.is_biding() and is_equal_approx(helmer.stored, 8.0), "Helmer bides, unshaken, storing what it takes")
	_check(is_equal_approx(helmer.hp, helmer.max_hp - 8.0 * 0.65), "and heals some of it: %.1f" % helmer.hp)
	await _shot("bide")
	await _frames(90)
	_check(is_equal_approx(foe.max_hp - foe.hp, 20.0), "and gives back two and a half times: %.1f" % (foe.max_hp - foe.hp))
	helmer.mp = helmer.max_mp
	await _frames(60)
	helmer.try_special(Vector2.RIGHT)
	await _frames(10)
	helmer.drain(20.0)
	_check(is_equal_approx(helmer.stored, helmer.max_hp * 0.35), "up to a cap")


func _bite(data, middle: Vector2) -> void:
	_clear()
	var croc = _spawn("croc", 0, middle, "croc")
	var foe = _spawn("brainy", 1, middle + Vector2(130, 0), "brainy")
	croc.hp = 20.0
	croc.gain_mp(1000.0)
	croc.try_special(Vector2.RIGHT)
	var walked := 0
	while croc.state == 1:
		croc.move_intent = Vector2.RIGHT if croc.position.x < middle.x + 70.0 else Vector2.ZERO
		if walked == 10:
			croc.receive_hit(1.0, false)
		walked += 1
		await _frames(1)
	await _frames(10)
	var hit: float = data.damage_for(10, data.ATTACKS["big_bite"]["damage"], 6)
	_check(walked >= 58 and croc.position.x > middle.x + 60.0, "Croc walks its bite in, unshaken: %d frames, %.0f px" % [walked, croc.position.x - middle.x])
	_check(is_equal_approx(foe.max_hp - foe.hp, hit) and is_equal_approx(croc.hp, 19.0 + hit * 0.3), "bites hard and heals some: %.1f" % hit)


func _kicks(data, middle: Vector2) -> void:
	_clear()
	var loko = _spawn("loko", 0, middle, "loko")
	var foe = _spawn("brainy", 1, middle + Vector2(55, 0), "brainy")
	loko.gain_mp(1000.0)
	loko.try_special(Vector2.RIGHT)
	await _frames(100)
	var first: float = data.damage_for(10, data.ATTACKS["double_kick"]["damage"], 6)
	var second: float = data.damage_for(10, data.ATTACKS["second_kick"]["damage"], 6)
	_check(is_equal_approx(foe.max_hp - foe.hp, first + second), "Loko lands two kicks, %.1f then %.1f" % [first, second])
	_check(loko.position.x < foe.position.x and loko.position.x - middle.x > 60.0 and foe.position.x - middle.x > 160.0, "stepping in (%.0f) and driving it back (%.0f)" % [loko.position.x - middle.x, foe.position.x - middle.x - 55.0])


func _guard(data, middle: Vector2) -> void:
	_clear()
	var steeli = _spawn("steeli", 0, middle, "steeli")
	var foe = _spawn("lopper", 1, middle + Vector2(50, 0), "lopper")
	steeli.gain_mp(1000.0)
	steeli.try_special(Vector2.RIGHT)
	await _frames(60)
	await _shot("guard")
	_check(is_equal_approx(steeli.stats["def"], 16.0) and steeli.is_thorny() and foe.hp == foe.max_hp, "Steeli guards: more DEF and thorns, no damage of its own")
	var before: float = foe.hp
	arena.land_hit(foe, data.ATTACKS["swipe"].merged({"special": false}), steeli)
	_check(foe.hp < before, "a melee hit pricks")
	await _frames(60 * 5)
	_check(is_equal_approx(steeli.stats["def"], 10.0) and not steeli.is_thorny(), "and it wears off")


func _trail_and_life(middle: Vector2) -> void:
	_clear()
	var maaph = _spawn("maaph", 0, middle, "maaph")
	var friend = _spawn("pip", 0, middle + Vector2(0, 300), "zygot")
	var foe = _spawn("brainy", 1, middle + Vector2(0, -300), "brainy")
	maaph.gain_mp(1000.0)
	maaph.try_special(Vector2.RIGHT)
	await _frames(40)
	friend.position = middle
	foe.position = middle
	await _frames(2)
	await _shot("haste_trail")
	_check(is_equal_approx(friend._walk_scale(), 1.3) and is_equal_approx(foe._walk_scale(), 0.65) and is_equal_approx(maaph._walk_scale(), 1.5), "Maaph's trail speeds its side and slows the other")
	_check(foe.hp == foe.max_hp, "without burning")
	friend.position = middle + Vector2(0, 300)
	await _frames(10)
	_check(friend._walk_scale() == 1.0, "only while on it")

	_clear()
	var egg = _spawn("meggstic", 0, middle, "meggstic")
	_spawn("brainy", 1, middle + Vector2(300, 0), "brainy")
	egg.drain(100.0)
	_check(not egg.is_down() and is_equal_approx(egg.hp, egg.max_hp * 0.5) and not arena.battle_over, "Meggstic comes back at half")
	egg.drain(100.0)
	_check(not egg.is_down() and not egg.receive_hit(100.0, true), "safe while it gets up")
	await _frames(70)
	_check(egg.state == 0, "then it can act")
	_spawn("pip", 0, middle + Vector2(-300, 0), "zygot")
	egg.drain(100.0)
	_check(egg.is_down(), "but only once")


func _babies(data, middle: Vector2) -> void:
	_clear()
	var zygot = _spawn("pip", 0, middle, "zygot")
	var foe = _spawn("brainy", 1, middle + Vector2(65, 0), "brainy")
	zygot.try_attack(Vector2.RIGHT)
	await _frames(75)
	_check(foe.hp < foe.max_hp and zygot.position.x < middle.x and zygot.state == 0, "Zygot taps and hops back: %.0f px" % (zygot.position.x - middle.x))

	_clear()
	var puff = _spawn("shroomie", 0, middle, "shroomie")
	foe = _spawn("brainy", 1, middle + Vector2(90, 0), "brainy")
	foe.add_spore({"caster": puff, "attack": data.ATTACKS["spore_shower"]}, 8.0)
	puff.try_attack(Vector2.RIGHT)
	await _frames(25)
	await _shot("cloud")
	_check(foe.hp < foe.max_hp and foe.spore.is_empty() and puff.mp > 0.0, "a spore cloud hits, bursts spores and gives MP")
	var early: float = foe.hp
	await _frames(100)
	_check(foe.hp < early, "and keeps draining")


func _dash(middle: Vector2) -> void:
	for gap in [60.0, 150.0]:
		for last in [false, true]:
			_clear()
			arena.battle_over = false
			var lopper = _spawn("lopper", 0, middle, "lopper")
			var foe = _spawn("gablino", 1, middle + Vector2(gap, 0), "gablino")
			if last:
				foe.hp = 1.0
			else:
				_spawn("gablino", 1, middle + Vector2(0, 400), "gablino")
			foe.position.y += 15.0
			var stood: Vector2 = foe.position
			var reeled := 0
			lopper.try_attack(Vector2.RIGHT)
			var jolted := false
			for i in 100:
				await _frames(1)
				jolted = jolted or foe.jolt_offset() != Vector2.ZERO
				reeled += int(foe.is_knocked())
			var went: float = lopper.position.x - middle.x
			_check(went > 200.0, "a dash at %d px%s goes all the way: %.0f" % [gap, " that wins" if last else "", went])
			_check(jolted or last, "and knocks who it hits")
			if not last:
				var moved: Vector2 = foe.position - stood
				_check(absf(moved.x - 50.0) < 6.0 and absf(moved.y) < 2.0, "back along the dash, not aside: %s" % moved)
				_check(reeled >= 28 and reeled <= 32, "reeling half a second: %d frames" % reeled)
				foe.knock_back(Vector2.RIGHT, 50.0, 0.5)
				await _frames(2)
				_check(not foe.is_knocked(), "and not again right away")
			_check(lopper.visual.position == Vector2.ZERO, "the picture settles")
	arena.battle_over = false


func _fire(data, middle: Vector2) -> void:
	_clear()
	var ember = _spawn("embereen", 0, middle, "embereen")
	var foe = _spawn("gablino", 1, middle + Vector2(0, 300), "gablino")
	var friend = _spawn("pip", 0, middle + Vector2(0, -300), "zygot")
	ember.gain_mp(1000.0)
	ember.try_special(Vector2.RIGHT)
	await _frames(15)
	# Walk a square round, the trail following.
	for side in [Vector2(120, 0), Vector2(0, 120), Vector2(-120, 0)]:
		var goal: Vector2 = ember.position + side
		while ember.position.distance_to(goal) > 8.0:
			ember.move_intent = side.normalized()
			await _frames(1)
	ember.move_intent = Vector2.ZERO
	_check(foe.hp == foe.max_hp and not foe.is_burning(), "who is off the trail is fine")
	foe.position = middle + Vector2(120, 60)
	friend.position = middle + Vector2(60, 0)
	await _frames(2)
	_check(foe.is_burning() and not friend.is_burning(), "an enemy on a turn of the trail burns, a teammate does not")
	await _shot("fire_trail")
	foe.position = middle + Vector2(0, 300)
	await _frames(60 * 4)
	var tick: float = data.damage_for(10, data.ATTACKS["fire_rush"]["dot"], 2)
	_check(not foe.is_burning() and is_equal_approx(foe.max_hp - foe.hp, 6 * tick), "six times with INT against WIS: %.1f" % (foe.max_hp - foe.hp))
	await _frames(60 * 3)
	foe.position = middle + Vector2(120, 60)
	await _frames(2)
	_check(not foe.is_burning() and not ember.is_hasted(), "the fire and the haste run out")


func _vine(data, middle: Vector2) -> void:
	_clear()
	var keewee = _spawn("keewee", 0, middle, "keewee")
	var near = _spawn("gablino", 1, middle + Vector2(260, 0), "gablino")
	var behind = _spawn("gablino", 1, middle + Vector2(320, 0), "gablino")
	keewee.gain_mp(1000.0)
	keewee.hp = 20.0
	_check(keewee.try_special(Vector2.RIGHT) and keewee.attack["id"] == "vine", "Keewee throws its vine")
	await _frames(25)
	_check(keewee.state == 1 and arena.shots.is_empty(), "it winds up first")
	await _frames(18)
	await _shot("vine")
	while near.hp == near.max_hp and not arena.shots.is_empty():
		await _frames(1)
	var damage: float = data.damage_for(7, data.ATTACKS["vine"]["damage"], 2)
	_check(is_equal_approx(near.max_hp - near.hp, damage), "it hits with WIS against WIS: %.1f" % damage)
	_check(is_equal_approx(keewee.hp, 20.0 + damage), "and heals Keewee as much")
	var from: float = near.position.distance_to(keewee.position)
	await _frames(60)
	await _shot("vine_drag")
	var pulled: float = from - near.position.distance_to(keewee.position)
	_check(pulled > 30.0 and pulled < 100.0, "who it hit is pulled in slowly: %.0f px in a second" % pulled)
	await _frames(90)
	var tick: float = data.damage_for(7, data.ATTACKS["vine"]["dot"], 2)
	_check(is_equal_approx(near.max_hp - near.hp, damage + 4 * tick), "and drained four times: %.1f" % (near.max_hp - near.hp))
	_check(is_equal_approx(keewee.hp, 20.0 + damage + 4 * tick), "which heals Keewee")
	_check(behind.hp == behind.max_hp and behind.position.x > middle.x + 300.0, "only the first one")
	_check(arena.units.get_children().all(func(n) -> bool: return n is CharacterBody2D), "the vine is gone")

	_clear()
	keewee = _spawn("keewee", 0, middle, "keewee")
	near = _spawn("gablino", 1, middle + Vector2(200, 90), "gablino")
	keewee.gain_mp(1000.0)
	keewee.hp = 20.0
	keewee.try_special(Vector2.RIGHT)
	await _frames(90)
	_check(near.hp == near.max_hp and keewee.hp == 20.0 and arena.shots.is_empty(), "a miss does nothing")
	# Someone left standing, so the battle goes on.
	_spawn("gablino", 1, middle + Vector2(0, 400), "gablino")
	near.position = middle + Vector2(100, 0)
	near.hp = 0.2
	await _frames(60)
	keewee.gain_mp(1000.0)
	keewee.try_special(Vector2.RIGHT)
	await _frames(60)
	_check(near.is_down() and is_equal_approx(keewee.hp, 20.2) and arena.units.get_children().all(func(n) -> bool: return n is CharacterBody2D), "one it knocks out is let go, and heals what it took")


func _bubbles() -> Array:
	return arena.units.get_children().filter(func(n) -> bool: return not n is CharacterBody2D and not n.is_queued_for_deletion())


func _field(data, middle: Vector2) -> void:
	_clear()
	var sealeon = _spawn("sealeon", 0, middle, "sealeon")
	var friend = _spawn("pip", 0, middle + Vector2(0, 400), "zygot")
	var foe = _spawn("gablino", 1, middle + Vector2(0, -400), "gablino")
	sealeon.gain_mp(1000.0)
	_check(sealeon.try_special(Vector2(200, 0)) and sealeon.attack["id"] == "bubble_field", "Sealeon throws a bubble field")
	await _frames(35)
	var bubbles := _bubbles()
	var spot := middle + Vector2(200, 0)
	_check(bubbles.size() == 8 and bubbles.all(func(b) -> bool: return b.position.distance_to(spot) <= 110.0 * data.ABILITY_SIZE["rookie"] + 0.1), "8 bubbles round the spot")
	await _shot("field")
	friend.position = bubbles[0].position
	await _frames(2)
	_check(_bubbles().size() == 8, "they leave a healthy teammate alone")
	friend.hp = 10.0
	await _frames(2)
	_check(_bubbles().size() < 8 and is_equal_approx(friend.hp, 10.0 + data.heal_for(10, data.ATTACKS["bubble_field"]["heal"]) * (8 - _bubbles().size())), "and heal a hurt one: %.0f" % (friend.hp - 10.0))
	friend.position = middle + Vector2(0, 400)
	var count := _bubbles().size()
	foe.position = _bubbles()[-1].position
	await _frames(2)
	_check(_bubbles().size() < count and is_equal_approx(foe.max_hp - foe.hp, data.damage_for(8, 1.0, 2) * (count - _bubbles().size())) and foe.state == 0, "an enemy is damaged, not staggered: %.0f" % (foe.max_hp - foe.hp))
	foe.position = middle + Vector2(0, -400)
	count = _bubbles().size()
	sealeon.hp = 15.0
	sealeon.position = _bubbles()[0].position
	await _frames(2)
	_check(_bubbles().size() < count and sealeon.hp > 15.0, "the caster is healed too")
	sealeon.position = middle
	await _frames(60 * 6)
	_check(not _bubbles().is_empty(), "the rest are still there after 6 s")
	await _frames(120)
	_check(_bubbles().is_empty(), "and gone after 8")

	sealeon.position = middle + Vector2(840, 0)
	sealeon.gain_mp(1000.0)
	sealeon.try_special(Vector2(300, 0))
	await _frames(35)
	var floor_shape = load("res://scripts/arena_floor.gd")
	_check(not _bubbles().is_empty() and _bubbles().all(func(b) -> bool: return floor_shape.depth(b.position - middle) > 0.0), "none lie outside the floor")

	for hurt in [true, false]:
		_clear()
		sealeon = _spawn("sealeon", 0, middle, "sealeon")
		friend = _spawn("pip", 0, middle + Vector2(-200, 0), "zygot")
		foe = _spawn("gablino", 1, middle + Vector2(230, 0), "gablino")
		if hurt:
			friend.hp = 6.0
		sealeon.gain_mp(1000.0)
		sealeon.brain = load("res://scripts/brains/ally_brain.gd").new(arena)
		var wait := 0
		while sealeon.mp >= 10.0 and wait < 300:
			wait += 1
			await _frames(1)
		_check(sealeon.landing.distance_to(friend.position if hurt else foe.position) < 30.0, "an AI Sealeon puts it on " + ("a hurt teammate" if hurt else "the enemy"))


func _ai(middle: Vector2) -> void:
	for id in ["sealeon", "brainy", "shellter"]:
		for side in 2:
			_clear()
			var shooter = _spawn(id, side, middle, id)
			var other = _spawn("pip", 1 - side, middle + Vector2(60, 0), "zygot")
			other.max_hp = 100000.0
			other.hp = 100000.0
			shooter.brain = load("res://scripts/brains/%s_brain.gd" % ["ally", "enemy"][side]).new(arena)
			await _frames(60 * 8)
			var gap: float = shooter.position.distance_to(other.position)
			_check(gap > shooter.basic_attack()["range"] * 0.4, "%s as %s keeps its distance: %.0f px" % [id, ["ally", "enemy"][side], gap])
			_check(other.hp < other.max_hp, "and shoots")

	_clear()
	var foe = _spawn("brainy", 1, middle, "brainy")
	var ally = _spawn("embereen", 0, middle + Vector2(500, 0), "embereen")
	ally.traits["bond"] = 15.0
	ally.brain = load("res://scripts/brains/ally_brain.gd").new(arena)
	foe.try_attack(Vector2.RIGHT)
	await _frames(100)
	_check(ally.hp == ally.max_hp, "an ally gets out of the way of a shot")
	_clear()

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
	zygot.gain_mp(10.0)
	_check(zygot.mp == 0.0 and not zygot.try_special(Vector2.RIGHT), "Zygot has no ability")
	_check(zygot.special_problem() == "no ability", "and it says so")
	var ember = _spawn("embereen", 0, middle + Vector2(-500, 200), "embereen")
	ember.gain_mp(10.0)
	var from: Vector2 = ember.position
	_check(ember.try_special(Vector2.RIGHT) and ember.attack["id"] == "rush", "Embereen dashes")
	await _frames(40)
	_check(ember.position.x - from.x > 180.0, "and covers %.0f px" % (ember.position.x - from.x))

	var lopper = _spawn("lopper", 0, middle, "lopper")
	var near = _spawn("gablino", 1, middle + Vector2(200, 40), "gablino")
	var far = _spawn("gablino", 1, middle + Vector2(200, 250), "gablino")
	_check(lopper.special_problem() == "not charged", "the slam needs MP")
	lopper.gain_mp(20.0)
	_check(lopper.try_special(Vector2(200, 0)), "Lopper jumps")
	await _frames(24)
	_check(lopper.is_leaping() and lopper.visual.position.y < -40.0 and near.hp == near.max_hp, "halfway it is in the air and has hit nobody")
	await _shot("slam")
	lopper.receive_hit(1.0, false)
	_check(lopper.is_leaping() and lopper.hp < lopper.max_hp, "a hit in the air hurts it but does not stop it")
	await _frames(27)
	_check(lopper.position.distance_to(middle + Vector2(200, 0)) < 40.0 and lopper.visual.position.y == 0.0, "it lands where it aimed: %s" % (lopper.position - middle))
	var expected: float = data.damage_for(7, data.ATTACKS["body_slam"]["damage"], 8)
	_check(is_equal_approx(near.max_hp - near.hp, expected), "who is there is hit with ATK against DEF: %.0f" % (near.max_hp - near.hp))
	_check(near.state == 5 and absf(near.state_length - 0.5) < 0.01, "and staggers half a second")
	_check(far.hp == far.max_hp and far.state == 0, "who is further off is not")
	await _frames(60)
	_check(near.state == 0, "the stagger ends")
	_check(lopper.mp >= 10.0 and not lopper.try_special(Vector2.RIGHT) and lopper.special_problem().ends_with(" s"), "MP left, but it has to wait: " + lopper.special_problem())
	await _frames(60 * 26)
	_check(not lopper.special_ready(), "still waiting after 28 s")
	await _frames(60 * 3)
	_check(lopper.special_ready(), "ready after 30 s")

	lopper.position = middle + Vector2(850, 0)
	await _frames(2)
	lopper.try_special(Vector2(1000, 0))
	_check(floor_shape.depth(lopper.landing - middle) >= lopper.RADIUS, "it does not land outside the floor")
	await _frames(55)
	_check(lopper.position.distance_to(lopper.landing) < 5.0, "it lands where the shadow was")
	lopper._special_cooldown = 0.0
	lopper.mp = 10.0
	lopper.position = middle + Vector2(-400, -300)
	await _frames(60)
	from = lopper.position
	lopper.try_special(Vector2(1000, 0))
	_check(absf(lopper.landing.distance_to(from) - 260.0) < 1.0, "it jumps 260 px at most")
	await _shots_fly(data, middle)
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
	_check(absf(sealeon.mp - data.MP_PER_HIT) < 0.01, "a hit gives MP")
	await _frames(30)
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
	_check(arena.shots.is_empty() and brainy.state == 1, "Brainy winds up first")
	while arena.shots.is_empty() or arena.shots[0].position.distance_to(dodger.position) > 40.0:
		await _frames(1)
	dodger._invulnerable = 0.1
	await _frames(60)
	_check(dodger.hp == dodger.max_hp, "a dodged shot does nothing")
	await _frames(60)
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
	shellter.mp = 10.0
	await _frames(30)
	shellter.try_special(Vector2.RIGHT)
	await _frames(5)
	_check(shellter.art.pose == "cast", "its special has a pose of its own")
	await _shot("cast")
	sealeon = _spawn("sealeon", 0, middle, "sealeon")
	sealeon.mp = 10.0
	sealeon.try_special(Vector2.RIGHT)
	await _frames(5)
	_check(sealeon.art.pose == "train", "one without it keeps the usual")


func _vine(data, middle: Vector2) -> void:
	_clear()
	var keewee = _spawn("keewee", 0, middle, "keewee")
	var near = _spawn("gablino", 1, middle + Vector2(260, 0), "gablino")
	var behind = _spawn("gablino", 1, middle + Vector2(320, 0), "gablino")
	keewee.gain_mp(10.0)
	keewee.hp = 20.0
	_check(keewee.try_special(Vector2.RIGHT) and keewee.attack["id"] == "vine", "Keewee throws its vine")
	await _frames(25)
	_check(keewee.state == 1 and arena.shots.is_empty(), "it winds up first")
	await _frames(18)
	await _shot("vine")
	while near.hp == near.max_hp and not arena.shots.is_empty():
		await _frames(1)
	var damage: float = data.damage_for(8, 1.5, 8)
	_check(is_equal_approx(near.max_hp - near.hp, damage), "it hits with ATK against DEF: %.0f" % damage)
	_check(is_equal_approx(keewee.hp, 20.0 + damage), "and heals Keewee as much")
	_check(near.is_dragged() and arena.shots.is_empty(), "who it hit is dragged")
	await _frames(12)
	await _shot("vine_drag")
	await _frames(20)
	_check(absf(near.position.distance_to(keewee.position) - 46.0) < 6.0 and near.state == 0, "up to Keewee: %.0f px" % near.position.distance_to(keewee.position))
	_check(behind.hp == behind.max_hp and behind.position.x > middle.x + 300.0, "only the first one")
	_check(arena.units.get_children().all(func(n) -> bool: return n is CharacterBody2D), "the vine is gone")

	_clear()
	keewee = _spawn("keewee", 0, middle, "keewee")
	near = _spawn("gablino", 1, middle + Vector2(200, 90), "gablino")
	keewee.gain_mp(10.0)
	keewee.hp = 20.0
	keewee.try_special(Vector2.RIGHT)
	await _frames(90)
	_check(near.hp == near.max_hp and keewee.hp == 20.0 and arena.shots.is_empty(), "a miss does nothing")
	# Someone left standing, so the battle goes on.
	_spawn("gablino", 1, middle + Vector2(0, 400), "gablino")
	near.position = middle + Vector2(100, 0)
	near.hp = 1.0
	keewee.gain_mp(10.0)
	keewee.try_special(Vector2.RIGHT)
	await _frames(60)
	_check(near.is_down() and is_equal_approx(keewee.hp, 21.0), "one it knocks out is not dragged, and heals what it took")


func _bubbles() -> Array:
	return arena.units.get_children().filter(func(n) -> bool: return not n is CharacterBody2D and not n.is_queued_for_deletion())


func _field(data, middle: Vector2) -> void:
	_clear()
	var sealeon = _spawn("sealeon", 0, middle, "sealeon")
	var friend = _spawn("pip", 0, middle + Vector2(0, 400), "zygot")
	var foe = _spawn("gablino", 1, middle + Vector2(0, -400), "gablino")
	sealeon.gain_mp(10.0)
	_check(sealeon.try_special(Vector2(200, 0)) and sealeon.attack["id"] == "bubble_field", "Sealeon throws a bubble field")
	await _frames(35)
	var bubbles := _bubbles()
	var spot := middle + Vector2(200, 0)
	_check(bubbles.size() == 8 and bubbles.all(func(b) -> bool: return b.position.distance_to(spot) <= 110.0), "8 bubbles round the spot")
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
	sealeon.gain_mp(10.0)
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
		sealeon.gain_mp(10.0)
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

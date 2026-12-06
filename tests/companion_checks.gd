extends SceneTree
# The hunting companion: picked on the globe, fetches apples and gems, helps in a tug.

var failures := 0
var game


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	(func() -> void: load("res://scripts/hunt/hunt.gd").only = "slimie").call_deferred()
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	var kid = game.monsters[0]
	kid.hatch()
	# Picking one on the globe.
	ranch.globe.open()
	ranch.globe.companion_button.pressed.emit()
	_check(ranch.globe.companion_picker.visible, "the button at the top right opens the picker")
	ranch.globe.choose_companion(kid)
	_check(game.companion == kid and not ranch.globe.companion_picker.visible, "clicking a monster picks it")
	_check(ranch.globe.companion_tip(kid).contains("Helps by"), "its tooltip shows name, stats and help")
	ranch.globe.choose_companion(null)
	_check(game.companion == null, "and None clears it")
	ranch.globe.choose_companion(kid)
	ranch.globe.close()

	# Style by best stat.
	var styles := {}
	for stat: String in MonsterData.STAT_NAMES:
		var fake := RaisedMonster.new()
		for other: String in MonsterData.STAT_NAMES:
			fake.stats[other] = 1
		fake.stats[stat] = 9
		var buddy = load("res://scripts/hunt/companion.gd").new()
		buddy.monster = fake
		styles[stat] = buddy.style()
	_check(styles == {"hp": "guard", "mp": "wise", "atk": "offense", "def": "guard", "int": "offense", "wis": "wise", "speed": "offense"},
			"best stat sets its style: %s" % str(styles))

	# Out hunting.
	ranch.start_hunt("plains")
	await _frames(10)
	var hunt = ranch.hunt
	_check(hunt != null and hunt.companion != null and hunt.companion.monster == kid, "it comes along")
	print("pickups: ", hunt._pickups.size())
	_check(hunt._pickups.size() >= 5, "apples and gems lie about")
	var pet = hunt.companion
	# Only the ones put there for it.
	for spare: Dictionary in hunt._pickups:
		spare["node"].queue_free()
	hunt._pickups.clear()
	var apples: int = game.stock["food"]
	var gems: int = game.gems
	# It fetches what is near the middle.
	var apple := {"node": Node2D.new(), "loot": "apple"}
	hunt.world.add_child(apple["node"])
	apple["node"].position = hunt.camera.position + Vector2(150.0, 0.0)
	hunt._pickups.append(apple)
	for i in 600:
		await process_frame
		if game.stock["food"] > apples:
			break
	_check(game.stock["food"] == apples + 1, "it brings an apple to the food")
	var gem := {"node": Node2D.new(), "loot": "gem"}
	hunt.world.add_child(gem["node"])
	gem["node"].position = hunt.camera.position + Vector2(-150.0, 0.0)
	hunt._pickups.append(gem)
	for i in 600:
		await process_frame
		if game.gems > gems:
			break
	_check(game.gems == gems + 1, "and a gem")
	var cash: int = game.money
	var coins := {"node": Node2D.new(), "loot": "credits"}
	hunt.world.add_child(coins["node"])
	coins["node"].position = hunt.camera.position + Vector2(0.0, 150.0)
	hunt._pickups.append(coins)
	for i in 600:
		await process_frame
		if game.money > cash:
			break
	_check(game.money == cash + 2, "or 2 credits")

	# Shift-click on open ground sends it there.
	var there: Vector2 = hunt.keep_clear(pet.position + Vector2(260.0, 40.0))
	hunt.order_companion(there)
	_check(pet.order != null, "an order is taken")
	for i in 400:
		await process_frame
		if pet.order == null:
			break
	_check(pet.order == null and pet.position.distance_to(there) < 120.0, "and it walks there")
	# Left far behind, it is called back with a flash of light, not moved at once.
	pet.position = hunt.keep_clear(hunt.camera.position + Vector2(1900.0, 0.0))
	var puffs := 0
	for i in 90:
		await process_frame
		for child in hunt.world.get_children():
			if child.get_script() == pet.RecallPuff:
				puffs += 1
				break
		if pet.position.distance_to(hunt.camera.position) < 400.0:
			break
	_check(puffs > 0 and pet.position.distance_to(hunt.camera.position) < 400.0, "left far behind it is called back with an effect")
	await _frames(40)

	# Helping against a marked monster, each way.
	var wild = hunt.wild()[0]
	wild.position = hunt.camera.position + Vector2(200.0, 0.0)
	pet.mark = null
	wild.state = 3
	wild.rope = HuntData.ROPES["basic"]
	hunt.target = wild
	wild.set_process(false)
	hunt.set_process(false)
	for i in 900:
		await process_frame
		if wild.hp < wild.max_hp or wild.calm or wild.asleep > 0.0:
			break
	_check(pet.mark == wild and (wild.hp < wild.max_hp or wild.calm or wild.asleep > 0.0), "it helps with whatever you are catching, marked or not")
	_check(pet.energy < 1.0, "helping tires it: %.2f" % pet.energy)
	var hp: float = wild.hp
	hunt.hurt_wild(wild, wild.max_hp * 0.1)
	_check(wild.hp < hp, "weakening takes HP")
	wild.stun(2.0)
	_check(wild.asleep >= 2.0, "dazing stops it")
	wild.soothe()
	_check(wild.calm, "taming calms it")
	hunt.hurt_wild(wild, 9999.0)
	_check(hunt.target == null and wild.state == 4, "knocking it out ends the tug")
	print("failures: ", failures)
	quit(failures)

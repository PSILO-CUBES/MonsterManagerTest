extends "bag_checks.gd"
# Flies over messes, the AT LIMIT warning, and the hatch / evolve / reincarnate show.


func _initialize() -> void:
	shots = (get_script() as Script).resource_path.get_base_dir() + "/fx_shots"
	_run()


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	await _frames(20)
	if ranch.build_mode:
		await _key(KEY_B)

	# The limit warning.
	var m := RaisedMonster.create_egg({"name": "Z", "sprite": "zygot", "color": Color("9badb7")})
	m.hatch()
	m.enter_station("post", Vector2i.ZERO, Vector2.ZERO)
	_check(not m.training_capped(), "fresh: no warning")
	var limits := RanchData.stat_range("atk", m.stage_stats["atk"], m.stage)
	m.stats["atk"] = limits.y
	_check(m.training_capped(), "atk at its cap: the post warns")
	var said := m.train_rep("post", 1.0, 0.5)
	_check("At its limit!" in said, "the rep says so: %s" % [said])
	m.stats["atk"] = limits.y - 5
	_check(not m.training_capped(), "below the cap: no warning")

	# Flies over a dropping and spoiled food.
	var critter = ranch.critters.get_child(0)
	var drop := RanchItem.new()
	drop.kind = "data"
	drop.position = Vector2(100.0, 60.0)
	ranch.items.add_child(drop)
	var food := RanchItem.new()
	food.kind = "food"
	food.position = Vector2(180.0, 60.0)
	ranch.items.add_child(food)
	await _frames(60)
	_check(drop.is_processing() and drop.is_mess(), "a dropping keeps animating its flies")
	_check(not food.is_processing(), "good food stands still")
	food.spoiled = true
	food.set_process(true)
	await _frames(10)
	_check(food.is_processing(), "spoiled food gets flies")

	# Hatching.
	var egg = ranch.critters.get_child(0)
	egg.monster.taps = RanchData.EGG_TAPS - 1
	egg.tap_egg()
	_check(egg.monster.hatched and egg.creature.glow > 0.5, "hatching starts in a white flash")
	await _frames(60)
	_check(egg.creature.glow == 0.0, "the flash fades")

	# Evolving: everything stops for the scene, then goes on.
	var c = egg
	c.monster.stage_since = c.monster.lived - 100.0 * RanchData.DAY_SECONDS
	c.monster.lived = c.monster.stage_since + 5.0 * RanchData.DAY_SECONDS
	var before_sprite: String = c.monster.sprite
	var clock: float = game.ranch_seconds
	c.step(0.1)
	_check(ranch.evolution != null and ranch.hud.visible == false, "the scene starts and the HUD goes away")
	await _frames(200)
	_check(ranch.evolution != null and game.ranch_seconds == clock, "time stands still during it")
	await _frames(200)
	_check(ranch.evolution == null and ranch.hud.visible, "it ends and the ranch carries on")
	_check(c.monster.sprite != before_sprite and c.creature._sheet == SpriteData.SHEETS[c.monster.sprite], "the new form is there")
	print("failures: ", failures)
	quit()

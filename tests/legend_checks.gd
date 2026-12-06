extends SceneTree
# A legend is reincarnated at the player's word, after a wait.

var failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.new_ranch()
	var raised = load("res://scripts/ranch/raised_monster.gd")
	var rd = load("res://data/ranch_data.gd")
	var one = raised.create_grown({"name": "Serpent", "sprite": "serpent", "species": "serpent", "stage": "legend", "color": Color.GRAY})
	_check(one.stage == "legend" and not one.can_reincarnate() and one.reincarnate_now() == "", "a new legend cannot yet")
	one.lived = one.stage_since + (rd.LEGEND_WAIT_DAYS - 1) * rd.DAY_SECONDS
	_check(not one.can_reincarnate(), "not a day early")
	one.lived = one.stage_since + rd.LEGEND_WAIT_DAYS * rd.DAY_SECONDS
	_check(one.can_reincarnate(), "after the wait it can")
	for stat in one.iv:
		one.iv[stat] = 7
	one.life_trained = {"atk": 5.0, "def": 3.0, "speed": 1.0}
	var said: String = one.reincarnate_now()
	_check(said != "" and one.stage == "baby" and not one.can_reincarnate(), "it starts over as a baby: %s" % said)
	_check(one.iv["atk"] == 10 and one.iv["def"] == 9 and one.iv["speed"] == 8 and one.iv["hp"] == 8, "+3, +2 and +1 on the rest: %s" % [one.iv])
	print("failures: ", failures)
	quit()

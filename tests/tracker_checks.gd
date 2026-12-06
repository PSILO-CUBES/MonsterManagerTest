extends SceneTree
# The live damage tracker in a battle.
var failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _run() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.new_ranch()
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	for i in 20:
		await process_frame
	var kid = game.monsters[0]
	kid.hatch()
	var fighters: Array[RaisedMonster] = [kid]
	ranch.start_battle(fighters, ["gablino", "shroomie"])
	for i in 30:
		await process_frame
	var battle = ranch.battle
	var tracker = battle.hud.tracker
	_check(tracker.visible and tracker.get_parent() == battle.hud, "a tracker is on the battle screen")
	var rows: float = tracker.size.y
	_check(tracker.mouse_filter == Control.MOUSE_FILTER_IGNORE, "and clicks pass through it")
	battle.team[0].dealt = 40.0
	for i in 4:
		await process_frame
	_check(rows == tracker.size.y and rows > 100.0, "it has a row for each of the three fighters")
	_check(tracker.position.x + tracker.size.x <= 1280.0 and tracker.position.y + tracker.size.y <= 720.0, "and fits on the screen")
	print("failures: ", failures)
	quit(failures)

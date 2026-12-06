extends SceneTree
# Formula-only duels: a one-stat legend against a spread one with the same training.

var failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


## Seconds to win, as simple as it gets: each hit is damage_for, one hit per second scaled by speed.
func _duel(a: Dictionary, b: Dictionary) -> int:
	var hp_a: float = a["hp"]
	var hp_b: float = b["hp"]
	var t := 0.0
	var next_a := 0.0
	var next_b := 0.0
	var rate_a: float = MonsterData.recovery_scale_for(a["speed"])
	var rate_b: float = MonsterData.recovery_scale_for(b["speed"])
	while hp_a > 0.0 and hp_b > 0.0 and t < 600.0:
		if next_a <= next_b:
			t = next_a
			hp_b -= MonsterData.damage_for(a["atk"], 6.0, b["def"])
			next_a += rate_a
		else:
			t = next_b
			hp_a -= MonsterData.damage_for(b["atk"], 6.0, a["def"])
			next_b += rate_b
	return 1 if hp_b <= 0.0 and hp_a > 0.0 else (-1 if hp_a <= 0.0 and hp_b > 0.0 else 0)


func _build(base: Dictionary, points: Dictionary) -> Dictionary:
	var result := base.duplicate()
	for stat: String in points:
		result[stat] += points[stat] * RanchData.POTENTIAL_SCALE.get(stat, 1.0)
	return result


func _run() -> void:
	await process_frame
	var base := {"hp": 90, "atk": 30, "def": 30, "speed": 30}
	var total := 65.0 * 3.0
	# One stat takes its whole room; the rest of the three-stat total goes to the others.
	var lopsided := _build(base, {"atk": 65, "hp": 65, "speed": 65})
	var spread := _build(base, {"atk": 28, "def": 28, "hp": 28, "speed": 28})
	var glass := _build(base, {"atk": 65, "def": 0, "hp": 0, "speed": 0})
	var wall := _build(base, {"atk": 0, "def": 65, "hp": 65, "speed": 65})
	for entry in [["lopsided (3 stats full)", lopsided], ["spread", spread], ["one stat only", glass], ["defensive", wall]]:
		print(entry[0], ": ", entry[1])
	var result := _duel(glass, spread)
	print("one stat vs spread: ", result)
	_check(result <= 0, "a one-stat monster does not beat a spread one")
	result = _duel(spread, wall)
	print("spread vs defensive: ", result)
	result = _duel(lopsided, spread)
	print("three full stats vs spread: ", result)
	_sweep(base)
	print("failures: ", failures)
	quit(failures)


## Random builds that all spend the same 195 points (three stats' worth, 65 a stat at most),
## each against all the others: win rates, and the outliers at both ends.
func _sweep(base: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var names := ["hp", "atk", "def", "speed"]
	var builds: Array = []
	for i in 60:
		var left := 195.0
		var points := {"hp": 0.0, "atk": 0.0, "def": 0.0, "speed": 0.0}
		while left > 0.5:
			var stat: String = names[rng.randi() % 4]
			var step := minf(minf(left, 5.0), 65.0 - points[stat])
			if step <= 0.0:
				if points.values().all(func(v: float) -> bool: return v >= 65.0):
					break
				continue
			points[stat] += step
			left -= step
		builds.append({"points": points, "stats": _build(base, points), "wins": 0})
	for a in builds:
		for b in builds:
			if a != b and _duel(a["stats"], b["stats"]) > 0:
				a["wins"] += 1
	builds.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["wins"] > y["wins"])
	print("best:")
	for i in 4:
		print("  ", builds[i]["wins"], "/59  ", builds[i]["points"])
	print("worst:")
	for i in 4:
		var b: Dictionary = builds[builds.size() - 1 - i]
		print("  ", b["wins"], "/59  ", b["points"])

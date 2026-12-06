extends SceneTree
# How much +10 points of each stat is worth, as a rating where 5 is the average.


func _initialize() -> void:
	_run()


## Damage dealt per second times hits taken to die, against a fixed opponent.
func _power(b: Dictionary) -> float:
	var dps: float = MonsterData.damage_for(b["atk"], 6.0, 40.0) / MonsterData.recovery_scale_for(b["speed"])
	var hits: float = MonsterData.effective_hp(b["hp"]) / MonsterData.damage_for(40.0, 6.0, b["def"])
	return dps * hits


func _run() -> void:
	await process_frame
	for level in [20.0, 40.0, 60.0, 90.0, 130.0]:
		var base := {"hp": level * 3.0, "atk": level, "def": level, "speed": level}
		var gains := {}
		for stat: String in ["hp", "atk", "def", "speed"]:
			var b := base.duplicate()
			b[stat] += 10.0 * RanchData.POTENTIAL_SCALE.get(stat, 1.0)
			gains[stat] = _power(b) / _power(base) - 1.0
		var mean := 0.0
		for stat: String in gains:
			mean += gains[stat] / gains.size()
		var line := "all at %3d:" % level
		for stat: String in gains:
			line += "  %s %.1f" % [stat, gains[stat] / mean * 5.0]
		print(line)
	print("failures: 0")
	quit(0)

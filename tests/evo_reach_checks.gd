extends SceneTree
# Every baby and rookie branch with stat conditions can be reached by some monster: one raised
# from a baby with a good wild IV (7, or what the branch asks for), and `pick` gives that branch
# and not an earlier one. Prints which ones a caught (untrained) rookie could reach too.

var failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL " + what)
		failures += 1
	else:
		print("PASS " + what)


func _run() -> void:
	await process_frame
	root.get_node("Game").new_ranch()
	for pair: Array in [[EvolutionData.TREES, "baby"], [EvolutionData.ROOKIE_TREES, "rookie"], [EvolutionData.CHALLENGER_TREES, "challenger"], [EvolutionData.VETERAN_TREES, "master"]]:
		var trees: Dictionary = pair[0]
		var stage: String = pair[1]
		for key: String in trees:
			for branch: Dictionary in trees[key]["into"]:
				if branch.has("min"):
					_branch(trees[key], branch, stage)
	print("failures: %d" % failures)
	quit()


func _branch(tree: Dictionary, branch: Dictionary, stage: String) -> void:
	var species: String = tree["species"]
	var base: Dictionary = MonsterData.MONSTERS[species]["stats"]
	var iv := {}
	for stat: String in MonsterData.STAT_NAMES:
		iv[stat] = 7
	for stat: String in branch.get("min_iv", {}):
		iv[stat] = branch["min_iv"][stat]
	var up_now: int = RanchData.POTENTIAL[stage]["up"]
	var up_before := 0
	var stages: Array = RanchData.STAGES.slice(0, RanchData.STAGES.find(stage) + 1)
	for each: String in stages.slice(0, stages.size() - 1):
		up_before += RanchData.POTENTIAL[each]["up"]
	var need_total := 0.0
	var worst := 0.0
	var stats := {}
	var label: String = "%s -> %s" % [tree["name"], branch["name"]]
	for stat: String in MonsterData.STAT_NAMES:
		stats[stat] = base[stat] + RanchData.iv_bonus(stat, iv[stat], stage)
	for stat: String in branch["min"]:
		var scale: float = RanchData.POTENTIAL_SCALE.get(stat, 1.0)
		var reps: float = maxf(0.0, (branch["min"][stat] - stats[stat]) / scale)
		need_total += reps
		worst = maxf(worst, reps)
		stats[stat] = maxi(stats[stat], branch["min"][stat])
	var total := 0.0
	for each: String in stages:
		total += RanchData.total_room(each)
	var raised: bool = worst <= up_now + up_before and need_total <= total
	# Caught from the wild: no baby training, and an average wild IV (3) unless it asks for one.
	var caught_worst := 0.0
	var caught_total := 0.0
	for stat: String in branch["min"]:
		var scale: float = RanchData.POTENTIAL_SCALE.get(stat, 1.0)
		var have: int = base[stat] + RanchData.iv_bonus(stat, iv[stat] if branch.get("min_iv", {}).has(stat) else 3, stage)
		var reps: float = maxf(0.0, (branch["min"][stat] - have) / scale)
		caught_total += reps
		caught_worst = maxf(caught_worst, reps)
	var caught: bool = caught_worst <= up_now and caught_total <= RanchData.total_room(stage) and not (branch.has("min_iv") and stage != "") and not _gated(branch)
	_check(raised, "%s: reachable raised (worst stat %.1f of %d, total %.1f of %.0f)" % [label, worst, up_now + up_before, need_total, total])
	print("  caught from the wild: %s" % ("yes" if caught else "no"))
	var monster := RaisedMonster.new()
	monster.stats = stats
	monster.stage_stats = base.duplicate()
	monster.iv = iv
	monster.battles = branch.get("battles", 0 if branch.has("max_battles") else 1)
	monster.petted = branch.get("petted", 0.0)
	var picked: Dictionary = EvolutionData.pick(tree.get("sheet", _sheet(tree)), monster)
	_check(picked.get("sprite", "") == branch["sprite"], "%s: picked, not an earlier branch (got %s)" % [label, picked.get("name", "nothing")])


func _gated(branch: Dictionary) -> bool:
	for stat: String in branch.get("min_iv", {}):
		if branch["min_iv"][stat] > RanchData.IV_START_MAX:
			return true
	return false


func _sheet(tree: Dictionary) -> String:
	return tree["species"]

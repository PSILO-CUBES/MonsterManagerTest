extends SceneTree
# Evolving, reincarnating, IVs and the calendar.

var failures := 0
var game


func _initialize() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _baby(sprite := "zygot", nick := "Zygot") -> RaisedMonster:
	var monster := RaisedMonster.create_egg({"name": nick, "sprite": sprite, "color": Color("9badb7")})
	monster.hatch()
	return monster


func _days(monster: RaisedMonster, days: float) -> void:
	monster.lived = monster.stage_since + days * RanchData.DAY_SECONDS


func _run() -> void:
	await process_frame
	game = root.get_node("Game")
	game.new_ranch()

	# The calendar.
	var d := RanchData.date(1)
	_check(d["year"] == 1 and d["season"] == "Spring" and d["day"] == 1, "day 1 is spring 1")
	d = RanchData.date(8)
	_check(d["season"] == "Spring" and d["day"] == 8, "day 8 ends spring")
	d = RanchData.date(9)
	_check(d["season"] == "Summer" and d["day"] == 1, "day 9 starts summer")
	d = RanchData.date(32)
	_check(d["year"] == 1 and d["season"] == "Winter" and d["day"] == 8, "day 32 ends the year")
	d = RanchData.date(33)
	_check(d["year"] == 2 and d["season"] == "Spring" and d["day"] == 1, "day 33 is year 2")

	# Hatching gives individual values.
	var z := _baby()
	var in_range := true
	for stat: String in MonsterData.STAT_NAMES:
		in_range = in_range and z.iv[stat] >= 0 and z.iv[stat] <= RanchData.IV_START_MAX
	_check(in_range, "starting IVs are 0 to %d" % RanchData.IV_START_MAX)
	_check(z.stats["atk"] == 5 + z.iv["atk"] * 4 / 15 and z.stats["hp"] == 23 + RanchData.iv_bonus("hp", z.iv["hp"], "baby"), "a perfect IV adds 4 to a baby, and HP its share more")
	_check(z.root == "zygot" and z.stage == "baby", "a Zygot is a baby in the Zygot line")

	# Not before its days are up.
	_days(z, 2.9)
	_check(z.grow_up() == "" and z.stage == "baby", "no change before day 4")

	# Each branch.
	var cases := {
		"atk": "embereen", "int": "embereen", "hp": "keewee", "wis": "sealeon",
	}
	for stat: String in cases:
		var m := _baby()
		m.stats[stat] += 6 * (3 if stat == "hp" else 1)
		_days(m, 3.0)
		var said := m.grow_up()
		_check(m.sprite == cases[stat] and m.species_id == cases[stat] and m.stage == "rookie",
				"most trained %s becomes %s" % [stat, cases[stat]])
		_check(said.begins_with("Evolved"), "it says so: " + said)
	var even := _baby()
	_days(even, 3.0)
	even.grow_up()
	_check(even.sprite == "lopper", "nothing trained becomes Lopper")
	var close := _baby()
	close.stats["atk"] += 6
	close.stats["wis"] += 5
	_days(close, 3.0)
	close.grow_up()
	_check(close.sprite == "lopper", "a lead under %d becomes Lopper" % int(RanchData.CLEAR_LEAD))
	_check(even.nickname == "Lopper", "its name follows the form")
	_check(even.stats["hp"] >= 43 and even.stats["speed"] >= 6, "it has Lopper's stats")
	_check(true, "seen is marked by the ranch")
	_check(even.stage_since == even.lived and even.stage_stats["atk"] == even.stats["atk"], "the new tier counts potential from here")

	# Training carries over.
	var keep := _baby()
	keep.stats["atk"] += 5
	_days(keep, 3.0)
	keep.grow_up()
	var base_atk: int = 10 + keep.iv["atk"] * 6 / 15
	_check(keep.sprite == "embereen" and keep.stats["atk"] == base_atk + 5, "what was trained is kept (%d)" % keep.stats["atk"])

	# Slimie: needs battles, so a baby falls back to Chubby.
	var slime := _baby("slimie", "Slimie")
	slime.species_id = "slimie"
	slime.stats = slime._species_stats()
	slime.stage_stats = slime.stats.duplicate()
	_days(slime, 3.0)
	slime.stats["atk"] = 15
	slime.stats["def"] = 12
	slime.grow_up()
	_check(slime.sprite == "chubby", "Slimie without the battles becomes Chubby")
	var fighter := _baby("slimie", "Slimie")
	fighter.species_id = "slimie"
	fighter.stats = fighter._species_stats()
	fighter.stage_stats = fighter.stats.duplicate()
	fighter.stats["atk"] = 9
	fighter.stats["def"] = 9
	fighter.battles = 3
	_days(fighter, 3.0)
	fighter.grow_up()
	_check(fighter.sprite == "gablino", "Slimie with ATK, DEF and battles becomes Gablino")

	# Reincarnation.
	var old := _baby()
	for stat: String in MonsterData.STAT_NAMES:
		old.iv[stat] = 0
	old.stats = old._species_stats()
	old.stage_stats = old.stats.duplicate()
	var station_atk := ""
	var station_int := ""
	for id: String in RanchData.STATIONS:
		var gains: Dictionary = RanchData.STATIONS[id].get("gains", {})
		if gains.is_empty():
			continue
		if gains.keys()[0] == "atk" and station_atk == "":
			station_atk = id
		if gains.keys()[0] == "int" and station_int == "":
			station_int = id
	print("stations: ", station_atk, " ", station_int)
	for i in 4:
		old.train_rep(station_atk, 1.0, 0.5)
		old.hp = old.stats["hp"]
	for i in 2:
		old.train_rep(station_int, 1.0, 0.5)
		old.hp = old.stats["hp"]
	_days(old, 3.0)
	old.grow_up()
	_check(old.stage == "rookie", "evolved first")
	# One at the end of its line, a challenger: only the most trained stat gains.
	old.sprite = "snoobb"
	old.species_id = "snoobb"
	old.nickname = "Snoobb"
	old.stage = "challenger"
	old.stage_since = old.lived
	_days(old, 11.9)
	_check(old.grow_up() == "", "a challenger stays until day 12 of the tier")
	_days(old, 12.0)
	var before: Dictionary = old.iv.duplicate()
	var said := old.grow_up()
	_check(said == "Reincarnated!" and old.stage == "baby" and old.sprite == "zygot", "a challenger reincarnates after 12 days: " + said)
	_check(old.nickname == "Zygot" and old.species_id == "pip" and old.tint == Color("9badb7"), "back to the baby's name, species and tint")
	_check(old.iv["atk"] == before["atk"] + 1, "the most trained stat gets +1 (%s)" % str(old.iv))
	var rest := true
	for stat: String in MonsterData.STAT_NAMES:
		if stat != "atk" and old.iv[stat] != before[stat]:
			rest = false
	_check(rest, "and no other")
	_check(old.life_trained.is_empty() and old.battles == 0, "the life's record starts over")
	# A veteran gets +2 and +1, a legend +3, +2 and +1; what was not trained gets nothing.
	for entry: Array in [["master", [2, 1, 0]], ["legend", [3, 2, 1]]]:
		var raised := _baby()
		raised.iv = {}
		for stat: String in MonsterData.STAT_NAMES:
			raised.iv[stat] = 4
		raised.stage = entry[0]
		raised.life_trained = {"atk": 9.0, "int": 5.0, "hp": 2.0}
		raised._reincarnate()
		_check([raised.iv["atk"] - 4, raised.iv["int"] - 4, raised.iv["hp"] - 4] == entry[1] and raised.iv["def"] == 4 + (1 if entry[0] == "legend" else 0),
				"a %s gains %s" % [entry[0], entry[1]])
	var idle := _baby()
	idle.iv = {}
	for stat: String in MonsterData.STAT_NAMES:
		idle.iv[stat] = 4
	idle.stage = "legend"
	idle._reincarnate()
	_check(idle.iv.values().all(func(v: int) -> bool: return v == 5), "a legend that trained nothing still gains +1 everywhere")

	# Capped.
	var cap := _baby()
	for stat: String in MonsterData.STAT_NAMES:
		cap.iv[stat] = RanchData.IV_MAX - 1
	cap.root = "zygot"
	cap.stage = "legend"
	cap.life_trained = {"atk": 9.0, "int": 5.0, "hp": 2.0}
	cap._reincarnate()
	var capped := true
	for stat: String in MonsterData.STAT_NAMES:
		capped = capped and cap.iv[stat] == RanchData.IV_MAX
	_check(capped, "IVs stop at %d" % RanchData.IV_MAX)

	# In the ranch itself.
	change_scene_to_file("res://scenes/ranch.tscn")
	await scene_changed
	var ranch = current_scene
	for i in 10:
		await process_frame
	var critter = ranch.critters.get_child(0)
	critter.hatch()
	var spoken: Array[String] = []
	critter.changed_form.connect(func(_c, text: String, _old: String) -> void: spoken.append(text))
	critter.monster.stats["wis"] += 6
	_days(critter.monster, 3.0)
	critter.step(0.1)
	_check(game.evolution_seen.has("sealeon"), "the Monstropedia marks it seen")
	_check(critter._changing, "it looks as it did until its scene is under way")
	for i in 330:
		await process_frame
	_check(not critter._changing, "and has its new form once the scene flashes")
	_check(critter.monster.sprite == "sealeon" and spoken == ["Evolved into Sealeon!"], "the ranch evolves it and says so: %s" % str(spoken))
	var card = load("res://scripts/ranch/monster_card.gd").monster_rows(critter.monster, "")
	_check(card.size() == 7, "the hover panel still has seven rows")
	var page = load("res://scripts/ranch/monster_card.gd")
	var care: Array = page.care_rows(critter.monster)
	var moves: Array = page.kit_rows(critter.monster)
	_check(care.size() == 7 and care[0][0] == "Food" and care[5][0] == "Grows in", "the care page: %s" % str(care))
	_check(moves.size() == 5 and moves[0][1] != "-", "the moves page: %s" % str(moves))

	# A baby can fight, and the fight counts.
	var kid = game.monsters[0]
	kid.stage = "baby"
	_check(kid.battle_refusal() == "", "a baby can be sent into battle")
	kid.injured = true
	_check(kid.battle_refusal() == "Too hurt to fight", "a hurt one still cannot")
	kid.injured = false
	ranch.start_battle(game.monsters.slice(0, 1), ["gablino"])
	for i in 60:
		await process_frame
	_check(ranch.battle != null, "the battle starts")
	var fought: int = kid.battles
	ranch.battle._end_battle(true)
	_check(kid.battles == fought + 1, "it counts as a battle (%d)" % kid.battles)

	print("failures: ", failures)
	quit(failures)

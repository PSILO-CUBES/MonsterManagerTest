class_name RaisedMonster
extends RefCounted
## One monster on your ranch, from egg onward: stats, condition and station.
## Its stats use the same keys as combat: hand combat_stats() to
## Monster.setup() for a fight.

var species_id := ""
var nickname := ""
## Which sheet in SpriteData it looks like.
var sprite := ""
var tint := Color.WHITE
var stats := {}
## Its evolution stage, one of the keys of RanchData.POTENTIAL.
var stage := "baby"
## Its stats when it reached that stage. Potential is counted from these.
var stage_stats := {}
## What `lived` was when it reached that stage.
var stage_since := 0.0
## The baby sheet its line starts from, and how that baby is tinted: what it goes back
## to when it is reincarnated. "" if it is in no evolution tree.
var root := ""
var baby_tint := Color.WHITE
## Its individual values, 0 to RanchData.IV_MAX for each stat (see iv_bonus() there), kept through reincarnations.
var iv := {}
## How far training has raised each stat this life, counted as repetitions (HP and MP
## moves are scaled down to match), for the reincarnation bonus.
var life_trained := {}
## Battles fought this life.
var battles := 0
## The tiers it has been on an expedition at this life, one trip each.
var expeditions: Array[String] = []

var hatched := false
## Clicks an egg has had so far, out of RanchData.EGG_TAPS.
var taps := 0
## Seconds it has been petted this life.
var petted := 0.0
## The species it last evolved from, "" if it has not: its kit may come from it.
var grew_from := ""
## What that grew from in turn, oldest first, for the kit it carries.
var older_forms: Array[String] = []
## Seconds spent as an egg.
var brooded := 0.0
## Seconds lived since hatching.
var lived := 0.0

## HP it has left; stats["hp"] is the most it can have.
var hp := 0.0
var fullness := 100.0
var injured := false
## Seconds until it leaves its next dropping.
var dropping_in := 0.0

## Where it is on the ranch.
var position := Vector2.ZERO
## "" while it is not inside a station.
var station_id := ""
var station_anchor := Vector2i.ZERO
## Seconds into the current repetition, or into being healed.
var station_timer := 0.0
var heal_timer := 0.0


## What is kept of a monster when the game is saved: every variable of it above.
const SAVED: Array[String] = ["species_id", "nickname", "sprite", "tint", "stats", "stage", "stage_stats",
		"stage_since", "root", "baby_tint", "iv", "life_trained", "battles", "hatched", "taps", "petted", "grew_from",
		"older_forms", "brooded", "lived", "hp", "fullness", "injured", "dropping_in", "position",
		"station_id", "station_anchor", "station_timer", "heal_timer", "expeditions"]


func to_save() -> Dictionary:
	var saved := {}
	for name: String in SAVED:
		var value: Variant = get(name)
		saved[name] = value.duplicate() if value is Array or value is Dictionary else value
	return saved


## A monster from to_save(). What an older save did not have keeps its start value.
static func from_save(saved: Dictionary) -> RaisedMonster:
	var monster := RaisedMonster.new()
	for name: String in SAVED:
		if not saved.has(name):
			continue
		var value: Variant = saved[name]
		var now: Variant = monster.get(name)
		if now is Array:
			now.assign(value)
		elif now is Dictionary:
			now.assign(value)
		else:
			monster.set(name, value)
	return monster


static func create_egg(entry: Dictionary) -> RaisedMonster:
	var monster := RaisedMonster.new()
	monster.species_id = RanchData.EGG_SPECIES
	monster.nickname = entry["name"]
	monster.sprite = entry["sprite"]
	monster.tint = entry["color"]
	monster.root = EvolutionData.root_of(monster.sprite)
	# A baby keeps its own tint; a grown one goes back to its baby species' tint.
	if monster.root == monster.sprite:
		monster.baby_tint = monster.tint
	elif monster.root != "":
		monster.baby_tint = SpriteData.roll_color(monster.root,
				MonsterData.MONSTERS[EvolutionData.TREES[monster.root]["species"]]["color"])
	return monster


## A monster that is already out of its egg, such as one caught in the wild.
## `entry` has what create_egg() takes, plus "species" and "stage", and "iv" if its
## individual values are already known.
static func create_grown(entry: Dictionary) -> RaisedMonster:
	var monster := create_egg(entry)
	monster.species_id = entry["species"]
	monster.iv = entry.get("iv", {}).duplicate()
	# Before it hatches, as its individual values count for more at later stages.
	monster.stage = entry["stage"]
	monster.hatch()
	return monster


## How close an egg is to hatching, 0 to 1.
func hatch_progress() -> float:
	return 1.0 if hatched else minf(1.0,
			float(taps) / RanchData.EGG_TAPS + brooded / RanchData.EGG_SECONDS)


func hatch() -> void:
	if hatched:
		return
	hatched = true
	if iv.is_empty():
		iv = roll_iv()
	stats = _species_stats()
	stage_stats = stats.duplicate()
	hp = stats["hp"]
	dropping_in = _next_dropping()
	print("[Hatch] %s | stats %s" % [nickname, stats])


## Individual values to be born with.
static func roll_iv() -> Dictionary:
	var rolled := {}
	for stat: String in MonsterData.STAT_NAMES:
		rolled[stat] = randi_range(0, RanchData.IV_START_MAX)
	return rolled


func display_name() -> String:
	return nickname


func color() -> Color:
	return tint


# --- Condition --------------------------------------------------------------

## The share of its HP it has left, 0..1.
func hp_ratio() -> float:
	return hp / stats["hp"] if hatched else 1.0


func is_low_hp() -> bool:
	return hp_ratio() <= RanchData.LOW_HP


func is_hungry() -> bool:
	return fullness < RanchData.HUNGRY_FULLNESS


## Chance (0..1) that the next repetition at this training station fails.
func fail_chance(training_id: String) -> float:
	var chance: float = RanchData.STATIONS[training_id]["risk"]
	var percent_low := maxf(0.0, RanchData.LOW_HP - hp_ratio()) * 100.0
	chance += percent_low * RanchData.FAIL_PER_LOW_PERCENT
	if is_hungry():
		chance += RanchData.HUNGRY_FAIL_BONUS
	return minf(chance, 1.0)


func restore_hp(amount: float) -> void:
	hp = minf(stats["hp"], hp + amount)


func pass_time(delta: float) -> void:
	fullness = maxf(0.0, fullness - RanchData.HUNGER_PER_SECOND * delta)
	lived += delta


## What a night does. The clinic cures it, a night at a training station leaves it
## worn out, and anywhere else it sleeps and wakes with all its HP.
func pass_night() -> void:
	var station: Dictionary = RanchData.STATIONS.get(station_id, {})
	if station.has("heal"):
		injured = false
		hp = stats["hp"]
	elif in_station() and not station.has("rest"):
		hp = maxf(1.0, stats["hp"] * RanchData.NIGHT_TRAINING_HP)
	else:
		hp = stats["hp"]
	leave_station()


## Whole days it has spent at its stage, on the ranch's day clock.
func days_in_stage() -> int:
	return int((lived - stage_since) / RanchData.DAY_SECONDS)


## Its species' stats with its individual values added.
func _species_stats() -> Dictionary:
	var result: Dictionary = MonsterData.MONSTERS[species_id]["stats"].duplicate()
	for stat: String in result:
		result[stat] += RanchData.iv_bonus(stat, iv.get(stat, 0), stage)
	return result


## How far training has taken each stat from where it was at this stage, counted in
## repetitions so that HP and MP compare with the others.
func trained_gains() -> Dictionary:
	var gains := {}
	for stat: String in MonsterData.STAT_NAMES:
		gains[stat] = float(stats[stat] - stage_stats[stat]) / RanchData.POTENTIAL_SCALE.get(stat, 1.0)
	return gains


# --- Evolving and reincarnating ----------------------------------------------

## Grows it into its next form, or reincarnates it, once its days at this tier are
## up. Returns what happened for the screen, or "" if nothing did.
func grow_up() -> String:
	if not hatched or root == "":
		return ""
	var days: int = RanchData.STAGE_DAYS.get(stage, -1)
	if days < 0 or days_in_stage() < days:
		return ""
	if EvolutionData.grows(sprite):
		# A legend takes stats no wild monster can reach: a veteran whose training and IVs
		# fall short starts over instead, and tries again with the better IVs.
		if stage == "master" and not _fit_for_legend():
			return _reincarnate()
		# Neglected: it met no branch's conditions, so it starts over.
		var grown := _evolve()
		return grown if grown != "" else _reincarnate()
	return _reincarnate()


## Whether a stat of it is high enough for a legend (RanchData.LEGEND_STAT).
func _fit_for_legend() -> bool:
	for stat: String in stats:
		if stat != "hp" and stats[stat] >= RanchData.LEGEND_STAT:
			return true
	return false


## The name of the form it has now.
func _form_name() -> String:
	if EvolutionData.grows(sprite):
		return EvolutionData.tree_of(sprite)["name"]
	for entry: Dictionary in EvolutionData.all_trees().values():
		for branch: Dictionary in entry["into"]:
			if branch["sprite"] == sprite:
				return branch["name"]
	return nickname


## Into one of the forms of the tree of what it is now. What it has trained is kept.
func _evolve() -> String:
	var branch := EvolutionData.pick(sprite, self)
	if branch.is_empty():
		return ""
	var share := hp_ratio()
	# All it has trained in its life, not only at this stage.
	var gained := {}
	var untrained := _species_stats()
	for stat: String in stats:
		gained[stat] = stats[stat] - untrained[stat]
	var was_named_so := nickname == _form_name()
	# A dyed baby into a dyed form keeps its own colour, as Slimie does into Chubby.
	var keeps_dye := SpriteData.is_dyed(sprite) and SpriteData.is_dyed(branch["sprite"])
	if grew_from != "":
		older_forms.append(grew_from)
	grew_from = species_id
	sprite = branch["sprite"]
	species_id = branch["sprite"]
	if not keeps_dye:
		tint = MonsterData.MONSTERS[species_id]["color"]
	if was_named_so:
		nickname = branch["name"]
	stage = RanchData.STAGES[RanchData.STAGES.find(stage) + 1]
	var fresh := _species_stats()
	for stat: String in fresh:
		stats[stat] = fresh[stat] + gained[stat]
	stage_stats = stats.duplicate()
	stage_since = lived
	hp = stats["hp"] * share
	leave_station()
	print("[Evolve] %s became %s (%s) | %s" % [nickname, branch["name"], stage, stats])
	return "Evolved into %s!" % branch["name"]


## Whether it may go on an expedition: a challenger or better that has not been at this tier.
## Debug: as many trips as you like.
static var unlimited_trips := false

func can_expedition() -> bool:
	return hatched and stage in ExpeditionData.TIERS and (unlimited_trips or not expeditions.has(stage))


## Takes what an expedition brought home. The bonuses go into the stats and into the
## stats it started the stage with alike, so evolution counts them but they use up none of
## the training limit. A full run (`iv_stat` not "") also raises that stat's IV by one.
func finish_expedition(gains: Dictionary, iv_stat: String) -> void:
	for stat: String in gains:
		_shift(stat, gains[stat])
	if iv_stat != "" and iv[iv_stat] < RanchData.IV_MAX:
		var before := RanchData.iv_bonus(iv_stat, iv[iv_stat], stage)
		iv[iv_stat] += 1
		_shift(iv_stat, RanchData.iv_bonus(iv_stat, iv[iv_stat], stage) - before)
	expeditions.append(stage)


func _shift(stat: String, by: int) -> void:
	var before: int = stats[stat]
	stats[stat] = maxi(1, before + by)
	stage_stats[stat] += stats[stat] - before
	hp = minf(hp, stats["hp"])


## Whether you may reincarnate it now: a legend that has been one long enough.
func can_reincarnate() -> bool:
	return hatched and stage == "legend" and days_in_stage() >= RanchData.LEGEND_WAIT_DAYS


## Reincarnates a legend at your word. Returns what happened for the screen, or "".
func reincarnate_now() -> String:
	return _reincarnate() if can_reincarnate() else ""


## Back to a baby, with its individual values raised by what it trained this
## life, by how far up its line it got (RanchData.IV_BONUS).
func _reincarnate() -> String:
	var order: Array = MonsterData.STAT_NAMES.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool:
			var left: float = life_trained.get(a, 0.0)
			var right: float = life_trained.get(b, 0.0)
			return left > right if left != right else MonsterData.STAT_NAMES.find(a) < MonsterData.STAT_NAMES.find(b))
	var bonuses: Array = RanchData.IV_BONUS.get(stage, [])
	var rest: int = RanchData.IV_REST.get(stage, 0)
	for i in order.size():
		var stat: String = order[i]
		var bonus := rest
		if i < bonuses.size():
			bonus = bonuses[i] if life_trained.get(stat, 0.0) > 0.0 else rest
		iv[stat] = mini(RanchData.IV_MAX, iv[stat] + bonus)
	var was_named_so := nickname == _form_name()
	sprite = root
	species_id = EvolutionData.TREES[root]["species"]
	tint = baby_tint
	if was_named_so:
		nickname = EvolutionData.TREES[root]["name"]
	stage = "baby"
	grew_from = ""
	older_forms.clear()
	stats = _species_stats()
	stage_stats = stats.duplicate()
	stage_since = lived
	life_trained.clear()
	expeditions.clear()
	battles = 0
	petted = 0.0
	hp = stats["hp"]
	leave_station()
	print("[Reincarnate] %s is a baby again | iv %s | %s" % [nickname, iv, stats])
	return "Reincarnated!"


## Counts down to the next dropping. True when it is time for one.
func digest(delta: float) -> bool:
	dropping_in -= delta
	if dropping_in > 0.0:
		return false
	dropping_in = _next_dropping()
	return true


func _next_dropping() -> float:
	return randf_range(RanchData.DROPPING_SECONDS.x, RanchData.DROPPING_SECONDS.y)


# --- Growing up --------------------------------------------------------------

## Its "stamina" or "bond" by now. Both rise on their own.
func grown(trait_name: String) -> int:
	var start: int = MonsterData.MONSTERS[species_id][trait_name]
	var gained := int(lived / RanchData.SECONDS_PER_TRAIT_POINT)
	return clampi(start + gained, start, maxi(start, RanchData.TRAIT_MAX))


## Everything Monster.setup() needs to put this monster in a fight.
func combat_stats() -> Dictionary:
	var result := stats.duplicate()
	result["stamina"] = grown("stamina")
	result["bond"] = grown("bond")
	return result


## Why it cannot be on a battle team, or "" if it can.
func battle_refusal() -> String:
	if injured:
		return "Too hurt to fight"
	return ""


## Being defeated is the only thing that hurts it. A hurt one cannot stay in
## training.
func lose_battle() -> void:
	injured = true
	print("[Battle] %s was defeated and is hurt" % nickname)
	if in_station() and not RanchData.STATIONS[station_id].has("rest"):
		leave_station()


## Whether it would take this item ("food" or "medicine") right now.
func wants(item: String) -> bool:
	if not hatched:
		return false
	match item:
		"food":
			return fullness < RanchData.EATS_BELOW_FULLNESS
		"medicine":
			return injured
	return false


## Takes the medicine, or one bite of food.
func use_item(item: String) -> bool:
	if not wants(item):
		return false
	if item == "food":
		fullness = minf(100.0, fullness + RanchData.FOOD_FULLNESS / RanchData.FOOD_BITES)
	else:
		injured = false
	print("[Item] %s took %s | fullness %d injured %s" % [nickname, item, fullness, injured])
	return true


# --- Stations ---------------------------------------------------------------

func in_station() -> bool:
	return station_id != ""


func enter_station(id: String, anchor: Vector2i, spot: Vector2) -> void:
	station_id = id
	station_anchor = anchor
	station_timer = 0.0
	heal_timer = 0.0
	position = spot
	print("[Station] %s enters %s | HP %d" % [nickname, RanchData.STATIONS[id]["name"], hp])


func leave_station() -> void:
	if not in_station():
		return
	print("[Station] %s leaves %s" % [nickname, RanchData.STATIONS[station_id]["name"]])
	station_id = ""


## How far along the current repetition (or healing) is, 0..1.
func station_progress() -> float:
	if not in_station():
		return 0.0
	var station: Dictionary = RanchData.STATIONS[station_id]
	if station.has("heal"):
		return heal_timer / station["heal"] if injured else hp_ratio()
	if station.has("feed"):
		return minf(hp_ratio(), fullness / 100.0)
	if station.has("rest"):
		return hp_ratio()
	return station_timer / RanchData.REP_SECONDS


## Advances the station the monster is in. Returns the things that happened,
## as short strings for the screen. It may leave the station.
func use_station(delta: float) -> Array[String]:
	if not in_station():
		return []
	var station: Dictionary = RanchData.STATIONS[station_id]
	if station.has("rest"):
		_recover(station, delta)
		return []

	station_timer += delta
	if station_timer < RanchData.REP_SECONDS:
		return []
	station_timer -= RanchData.REP_SECONDS
	return train_rep(station_id)


## What a stat becomes when a station changes it: no further than its potential
## at this stage allows.
func changed_stat(stat: String, change: int) -> int:
	var now: int = stats[stat]
	if change > 0:
		# What is left of this stage's room across all stats.
		var left := maxf(0.0, RanchData.total_room(stage) - stage_used_total())
		change = mini(change, floori(left * RanchData.POTENTIAL_SCALE.get(stat, 1.0) + 0.001))
	var limits := RanchData.stat_range(stat, stage_stats[stat], stage)
	# One that already sits outside the limits is not pushed back inside them.
	return clampi(now + change, mini(now, limits.x), maxi(now, limits.y))


## Training done in a stat at this stage, in points (HP in threes).
func stage_used(stat: String) -> float:
	return maxf(0.0, stats[stat] - stage_stats[stat]) / RanchData.POTENTIAL_SCALE.get(stat, 1.0)


func stage_used_total() -> float:
	var total := 0.0
	for stat: String in stats:
		total += stage_used(stat)
	return total


## How full a stat's room is at this stage, 0 to 1.
func stat_fill(stat: String) -> float:
	return clampf(stage_used(stat) / RanchData.POTENTIAL[stage]["up"], 0.0, 1.0)


## What a station gives of a stat it lists at `base`: rolled between half and one and a
## half times as much, and the fuller the stat is the less of the top of that it can give.
## `pick` 0..1 chooses where in the range, for tests.
func rolled_gain(stat: String, base: int, pick := -1.0) -> int:
	if base <= 0:
		return base
	if pick < 0.0:
		pick = randf()
	var span := RanchData.gain_range(base)
	var top := span.y - roundi(stat_fill(stat) * (span.y - span.x))
	return span.x + roundi(pick * (top - span.x))


## Whether the station it is training in can no longer raise the stat it is for:
## that stat sits at the most its potential allows.
func training_capped() -> bool:
	return in_station() and _capped_at(station_id)


func _capped_at(id: String) -> bool:
	var gains: Dictionary = RanchData.STATIONS[id].get("gains", {})
	var raises := false
	for stat: String in gains:
		if gains[stat] > 0:
			raises = true
			if changed_stat(stat, gains[stat]) > stats[stat]:
				return false
	return raises


## Finishes one repetition. Pass a roll (0..1) to decide the outcome in tests.
func train_rep(training_id: String, roll := -1.0, gain_pick := -1.0) -> Array[String]:
	var station: Dictionary = RanchData.STATIONS[training_id]
	if roll < 0.0:
		roll = randf()
	var chance := fail_chance(training_id)
	var failed := roll < chance
	var capped := _capped_at(training_id)
	var happened: Array[String] = []
	var cost: float = station["cost"]

	if failed:
		cost += RanchData.FAILED_REP_EXTRA_COST
		happened.append("Failed!")
	else:
		for stat: String in station["gains"]:
			var before: int = stats[stat]
			stats[stat] = changed_stat(stat, rolled_gain(stat, station["gains"][stat], gain_pick))
			if stats[stat] > before:
				life_trained[stat] = life_trained.get(stat, 0.0) \
						+ (stats[stat] - before) / RanchData.POTENTIAL_SCALE.get(stat, 1.0)
			if stats[stat] != before:
				happened.append("%+d %s" % [stats[stat] - before, MonsterData.STAT_LABELS[stat]])
		if capped:
			happened.append("At its limit!")

	# The most it can have may just have dropped.
	hp = clampf(hp - cost, 0.0, stats["hp"])
	fullness = maxf(0.0, fullness - RanchData.HUNGER_PER_REP)
	print("[Train] %s at %s: %s (fail chance %d%%) | HP %d fullness %d | %s" % [
			nickname, station["name"], "FAIL" if failed else "ok", roundi(chance * 100.0),
			hp, fullness, stats])

	if hp_ratio() <= RanchData.QUIT_HP:
		happened.append("Low HP!")
		leave_station()
	return happened


func _recover(station: Dictionary, delta: float) -> void:
	restore_hp(station["rest"] * delta)
	var feeds: bool = station.has("feed")
	if feeds:
		fullness = minf(100.0, fullness + station["feed"] * delta)
	var cures: bool = station.has("heal")
	if cures and injured:
		heal_timer += delta
		if heal_timer >= station["heal"]:
			injured = false
	if hp >= stats["hp"] and not (cures and injured) and not (feeds and fullness < 100.0):
		leave_station()

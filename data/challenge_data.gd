class_name ChallengeData
extends RefCounted
## The challenge battles: fights held on set days of the year (the calendar in
## ranch_data.gd), against a fixed team, so a missed one comes round again next year.
## Each has a medal of its own, given only the first time you win it, so that the same
## easy fight cannot be farmed for ranks; winning again pays credits only. Any medal counts
## towards a rank, however easy the fight was for you.
##   season, day   when it is held, every year
##   team          ids from RanchData.FREE_BATTLE_ENEMIES
##   training      how much of all the training they could have had, 0 to 1
##   medal         the medal's name, given the first time you win; none if left out
##   rank          the rank you need to enter it, if it is not open from the start
##   rare          the medal is a rare one
##   hard          too strong for a first year: shown, but you will lose it then
##   qualify       a league qualification fight (QUALIFIERS), which raises your rank
##   final         a championship fight (FINALS), by its place in the run, from 0
##   master        the master challenge: needs the top rank and a pile of medals
## Veterans are the late-game goal; legends only turn up in five places here (the temple, the
## ascent and the master challenge), as the league tier above them.
## All the numbers are placeholders.

const CHALLENGES: Array[Dictionary] = [
	{"id": "meadow", "name": "Meadow Match", "season": "Spring", "day": 2,
			"team": ["shroomie"], "training": 0, "medal": "Meadow Medal"},
	{"id": "puddle", "name": "Puddle Cup", "season": "Spring", "day": 3,
			"team": ["tidlet", "tidlet"], "training": 0, "medal": "Puddle Medal"},
	{"id": "gears", "name": "Gear Grinder", "season": "Spring", "day": 6, "rank": 3,
			"team": ["mach", "drillop"], "training": 0.5, "medal": "Gear Medal"},
	{"id": "halo", "name": "Holy Ground", "season": "Spring", "day": 7, "rank": 4,
			"team": ["seraph", "holy_snake"], "training": 0.65, "medal": "Halo Medal"},
	{"id": "slime", "name": "Slime Scramble", "season": "Spring", "day": 5,
			"team": ["slimie", "slimie", "slimie"], "training": 0.05, "medal": "Slime Medal"},
	{"id": "fluff", "name": "Fluff Parade", "season": "Winter", "day": 5, "rank": 2,
			"team": ["fluff", "puff"], "training": 0.05, "medal": "Fluff Medal"},
	{"id": "deep", "name": "Deep Dive", "season": "Spring", "day": 5, "rank": 2,
			"team": ["mermaid", "sealeon"], "training": 0.5, "medal": "Deep Medal"},
	{"id": "wind", "name": "Wind Council", "season": "Spring", "day": 7, "rank": 5,
			"team": ["birdman", "veil_spirit", "needle_wyrm"], "training": 0.8, "medal": "Wind Medal"},
	{"id": "pibble", "name": "Pibble Pit", "season": "Summer", "day": 5, "rank": 1,
			"team": ["pibble", "gablino"], "training": 0.1, "medal": "Pibble Medal"},
	{"id": "gauntlet", "name": "Iron Gauntlet", "season": "Summer", "day": 4, "rank": 2, "hard": true,
			"team": ["gablino", "gablino", "shroomie"], "training": 1, "medal": "Iron Medal"},
	{"id": "sand", "name": "Sand Sprint", "season": "Summer", "day": 1,
			"team": ["lizard", "redhorn"], "training": 0.1, "medal": "Sand Medal"},
	{"id": "knight", "name": "Knight's Trial", "season": "Summer", "day": 7, "rank": 4,
			"team": ["bird_knight", "fire_dog", "seraph"], "training": 0.7, "medal": "Knight Medal"},
	{"id": "stars", "name": "Orrery Hall", "season": "Summer", "day": 7, "rank": 5,
			"team": ["orrery", "sleeping_guardian"], "training": 0.85, "medal": "Stars Medal"},
	{"id": "brawl", "name": "Brawl Cup", "season": "Summer", "day": 2,
			"team": ["gablino"], "training": 0.2, "medal": "Brawl Medal"},
	{"id": "croc", "name": "Croc Crossing", "season": "Summer", "day": 4,
			"team": ["croc", "loko"], "training": 0.2, "medal": "Croc Medal"},
	{"id": "maze", "name": "Mind Maze", "season": "Summer", "day": 6, "rank": 3,
			"team": ["brainoscope", "brainy"], "training": 0.55, "medal": "Maze Medal"},
	{"id": "fang", "name": "Twin Fang", "season": "Summer", "day": 6, "rank": 4,
			"team": ["twin_dog", "ferret"], "training": 0.7, "medal": "Fang Medal"},
	{"id": "ember", "name": "Ember Duel", "season": "Summer", "day": 2, "rank": 1,
			"team": ["embereen"], "training": 0.25, "medal": "Ember Medal"},
	{"id": "harvest", "name": "Harvest Duel", "season": "Autumn", "day": 2,
			"team": ["gablino", "shroomie"], "training": 0.2, "medal": "Harvest Medal"},
	{"id": "spore", "name": "Mushroom March", "season": "Winter", "day": 6, "rank": 2,
			"team": ["shroomie", "shroomie", "sob"], "training": 0.25, "medal": "Spore Medal"},
	{"id": "flame", "name": "Flame Pack", "season": "Autumn", "day": 6, "rank": 3,
			"team": ["fire_dog", "fire_cannonier"], "training": 0.6, "medal": "Flame Medal"},
	{"id": "temple", "name": "Temple Trial", "season": "Autumn", "day": 7, "rank": 5,
			"team": ["temple_cat", "bell_warden"], "training": 0.9, "medal": "Temple Medal"},
	{"id": "feather", "name": "Keewee Cup", "season": "Autumn", "day": 2,
			"team": ["keewee", "teddy"], "training": 0.3, "medal": "Feather Medal"},
	{"id": "stone", "name": "Rock Hard", "season": "Autumn", "day": 3,
			"team": ["steeli", "jadkin"], "training": 0.3, "medal": "Stone Medal"},
	{"id": "bruiser", "name": "Bear and Ox", "season": "Autumn", "day": 6, "rank": 4,
			"team": ["sand_bear", "gold_ox"], "training": 0.75, "medal": "Bruiser Medal"},
	{"id": "beast", "name": "Savage Pack", "season": "Autumn", "day": 7, "rank": 5,
			"team": ["yaldabaoth", "twin_dog", "sand_bear"], "training": 0.95, "medal": "Savage Medal"},
	{"id": "tide", "name": "Sealeon Splash", "season": "Autumn", "day": 4, "rank": 1,
			"team": ["sealeon", "tidlet", "tidlet"], "training": 0.35, "medal": "Tide Medal"},
	{"id": "frost", "name": "Frost Fight", "season": "Winter", "day": 1,
			"team": ["maaph", "lopper"], "training": 0.3, "medal": "Frost Medal"},
	{"id": "moon", "name": "Lunar Lullaby", "season": "Winter", "day": 2,
			"team": ["luna", "meggstic"], "training": 0.35, "medal": "Moon Medal"},
	{"id": "snow", "name": "Snow Siege", "season": "Winter", "day": 5, "rank": 3,
			"team": ["ice_mage", "lopper", "maaph"], "training": 0.6, "medal": "Snow Medal"},
	{"id": "court", "name": "Frozen Court", "season": "Winter", "day": 6, "rank": 4,
			"team": ["snow_fox", "bell_warden"], "training": 0.75, "medal": "Court Medal"},
	{"id": "mind", "name": "Brain Bout", "season": "Winter", "day": 3,
			"team": ["brainy", "skopt"], "training": 0.4, "medal": "Mind Medal"},
	{"id": "helm", "name": "Helmer's Hall", "season": "Winter", "day": 3, "rank": 1,
			"team": ["helmer", "chubby", "mourner"], "training": 0.45, "medal": "Helm Medal"},
	{"id": "ascent", "name": "Winged Ascent", "season": "Winter", "day": 7, "rank": 5, "rare": true,
			"team": ["falcon_god", "birdman"], "training": 1, "medal": "Ascent Medal"},
	{"id": "grand", "name": "Grand Challenge", "season": "Winter", "day": 7, "rank": 4, "rare": true,
			"team": ["croc", "luna", "sealeon"], "training": 0.6, "medal": "Rare Medal"},
	{"id": "master", "name": "Master Challenge", "season": "Winter", "day": 7, "rank": 5, "rare": true, "master": true,
			"team": ["phoenix", "serpent", "baboon"], "training": 1, "medal": "Master Medal"},
]

## Challenges cost 3x the Free Battle fee for the same team and pay back twice
## their entry fee on a win (3x the Free Battle profit).
const CHALLENGE_FEE_SCALE := 3
const CHALLENGE_PAYOUT := 2


static func fee(challenge: Dictionary) -> int:
	if challenge.has("final"):
		return 0
	return RanchData.free_fee(challenge["team"]) * CHALLENGE_FEE_SCALE


static func reward(challenge: Dictionary) -> int:
	return fee(challenge) * CHALLENGE_PAYOUT

## The medals in all you need for the next qualification, by your rank now: 3 for the first
## rank, then 4 more for the next, and so on (5, 6 and 7 more).
const TITLE_MEDALS: Array[int] = [3, 7, 12, 18, 25]
## The medals in all for the master challenge: 10 more than the last rank.
const MASTER_MEDALS := 35


# --- The league -------------------------------------------------------------

## The qualification fights, one for each rank, in order. You may take the next one on any
## day once you have its TITLE_MEDALS; medals won early are kept, but never raise your rank
## by themselves. Teams and training are placeholders.
const QUALIFIERS: Array[Dictionary] = [
	{"id": "qualify_1", "name": "Qualification 1", "qualify": true,
			"team": ["helmer", "shellter", "croc"], "training": 0.4},
	{"id": "qualify_2", "name": "Qualification 2", "qualify": true,
			"team": ["snoobb", "luna", "skopt"], "training": 0.55},
	{"id": "qualify_3", "name": "Qualification 3", "qualify": true,
			"team": ["crasher", "fire_cannonier", "seraph"], "training": 0.65},
	{"id": "qualify_4", "name": "Qualification 4", "qualify": true,
			"team": ["holy_snake", "prophecy", "bell_warden"], "training": 0.8},
	{"id": "qualify_5", "name": "Qualification 5", "qualify": true,
			"team": ["gold_ox", "birdman", "yaldabaoth"], "training": 0.95},
]
## The championship: fought back to back, with the HP you have left, once you have passed
## every qualification. Winning the last makes you champion. No fee and no credits.
const FINALS: Array[Dictionary] = [
	{"id": "final_1", "name": "Championship 1 of 3", "final": 0,
			"team": ["spirit_fox", "veil_spirit", "needle_wyrm"], "training": 1},
	{"id": "final_2", "name": "Championship 2 of 3", "final": 1,
			"team": ["phoenix", "sleeping_guardian", "sand_bear"], "training": 1},
	{"id": "final_3", "name": "Championship Final", "final": 2,
			"team": ["temple_cat", "jackal_beast", "birdman"], "training": 1},
]


## Why you cannot take the next qualification now, or "" if you can.
static func qualify_refusal(rank: int, medals: int) -> String:
	if rank >= QUALIFIERS.size():
		return "You have passed them all"
	if medals < TITLE_MEDALS[rank]:
		return "Needs %d medals (you have %d)" % [TITLE_MEDALS[rank], medals]
	return ""


static func final_refusal(rank: int) -> String:
	if rank < QUALIFIERS.size():
		return "Pass all %d qualifications (%d so far)" % [QUALIFIERS.size(), rank]
	return ""


## The challenges held on a day, counted from 1.
static func on(day: int) -> Array[Dictionary]:
	var date := RanchData.date(day)
	var held: Array[Dictionary] = []
	for challenge in CHALLENGES:
		if challenge["season"] == date["season"] and challenge["day"] == date["day"]:
			held.append(challenge)
	return held


## The challenges of one season, in the order of the days.
static func in_season(season: String) -> Array[Dictionary]:
	var held: Array[Dictionary] = []
	for challenge in CHALLENGES:
		if challenge["season"] == season:
			held.append(challenge)
	held.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["day"] < b["day"])
	return held


static func training_of(challenge: Dictionary, _rank: int) -> float:
	return challenge["training"]


## Whether it is kept out of sight: one that waits for a rank you do not have yet.
static func hidden(challenge: Dictionary, rank: int) -> bool:
	return rank < challenge.get("rank", 0)


## What you may bring to a fight, by its id. The early ones (rank 0) have none: just beat
## them. Rank 1 gets very easy ones, rank 2 one that asks for a little, and from rank 3 you
## need a build, or a monster strong enough to fight three on its own; rank 4 is harder
## and rank 5 asks for a good build and strong monsters. League fights have none.
##   max N                  bring at most N monsters
##   tier / tier_max / tier_min   only that tier, that tier or weaker, that tier or stronger
##   stat, min, each        each (or, if "each" is false, at least one) has that stat that high
##   different              no two of the same species
## The stat numbers are placeholders until the stats are tuned.
const RULES := {
	"ember": [{"tier_max": "rookie"}],
	"pibble": [{"different": true}],
	"tide": [{"max": 2}],
	"helm": [{"stat": "def", "min": 12, "each": true}],
	"deep": [{"tier": "rookie"}],
	"fluff": [{"max": 1}],
	"gauntlet": [{"stat": "atk", "min": 25, "each": false}],
	"spore": [{"different": true}],
	"snow": [{"max": 1}],
	"flame": [{"stat": "atk", "min": 30, "each": true}],
	"gears": [{"tier": "rookie"}],
	"maze": [{"stat": "int", "min": 35, "each": false}],
	"bruiser": [{"max": 1}, {"stat": "def", "min": 45, "each": true}],
	"court": [{"stat": "wis", "min": 45, "each": true}],
	"fang": [{"tier": "challenger"}],
	"grand": [{"max": 1}, {"stat": "speed", "min": 40, "each": true}],
	"halo": [{"max": 1}],
	"knight": [{"max": 1}, {"stat": "def", "min": 50, "each": true}],
	"ascent": [{"max": 1}, {"stat": "speed", "min": 70, "each": true}],
	"beast": [{"max": 1}, {"stat": "atk", "min": 65, "each": true}],
	"master": [{"tier_min": "master"}, {"different": true}],
	"stars": [{"max": 2}, {"stat": "int", "min": 60, "each": true}],
	"temple": [{"max": 1}, {"stat": "wis", "min": 70, "each": true}],
	"wind": [{"tier": "master"}],
}


static func rules_of(challenge: Dictionary) -> Array:
	return RULES.get(challenge["id"], [])


## The rule in a few words.
static func rule_text(rule: Dictionary) -> String:
	if rule.has("max"):
		return "Bring only 1" if rule["max"] == 1 else "Bring up to %d" % rule["max"]
	for key: String in ["tier", "tier_max", "tier_min"]:
		if rule.has(key):
			var name := _tier_name(rule[key])
			return {"tier": "%s only", "tier_max": "%s or weaker", "tier_min": "%s or stronger"}[key] % name
	if rule.has("stat"):
		return "%s has %d %s" % ["Each" if rule["each"] else "One", rule["min"], MonsterData.STAT_LABELS[rule["stat"]]]
	return "All different species"


static func _tier_name(stage: String) -> String:
	return "Veteran" if stage == "master" else stage.capitalize()


## All of a fight's rules on one line, "" if it has none.
static func rule_line(challenge: Dictionary) -> String:
	return ", ".join(rules_of(challenge).map(rule_text))


## The most monsters the rules let you bring, or the number given if they set no limit.
static func team_limit(challenge: Dictionary, most: int) -> int:
	for rule: Dictionary in rules_of(challenge):
		most = mini(most, rule.get("max", most))
	return most


## The first rule this team breaks, in words, or "" if it keeps them all.
static func team_refusal(challenge: Dictionary, team: Array) -> String:
	for rule: Dictionary in rules_of(challenge):
		if not _keeps(rule, team):
			return rule_text(rule)
	return ""


static func _keeps(rule: Dictionary, team: Array) -> bool:
	if rule.has("max"):
		return team.size() <= rule["max"]
	for key: String in ["tier", "tier_max", "tier_min"]:
		if rule.has(key):
			var wanted: int = RanchData.STAGES.find(rule[key])
			return team.all(func(m: RaisedMonster) -> bool:
				var tier := RanchData.STAGES.find(m.stage)
				return tier == wanted if key == "tier" else (tier <= wanted if key == "tier_max" else tier >= wanted))
	if rule.has("stat"):
		var enough := func(m: RaisedMonster) -> bool: return m.stats[rule["stat"]] >= rule["min"]
		return team.all(enough) if rule["each"] else team.any(enough)
	var seen := {}
	for m: RaisedMonster in team:
		if seen.has(m.species_id):
			return false
		seen[m.species_id] = true
	return true


## Why you cannot enter it now, or "" if you can.
static func refusal(challenge: Dictionary, rank: int, medals: int) -> String:
	if rank < challenge.get("rank", 0):
		return "Needs rank %d" % challenge["rank"]
	if challenge.get("master", false):
		if medals < MASTER_MEDALS:
			return "Needs %d medals (you have %d)" % [MASTER_MEDALS, medals]
		return ""
	return ""

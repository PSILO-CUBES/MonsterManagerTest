class_name ExpeditionData
extends RefCounted
## The expeditions: short scripted trips a monster goes on, once for each tier from
## challenger up (challenger, veteran, legend). A trip is a map with obstacles in a row and
## a goal at the end. At each obstacle you pick a careful way or a risky one; the monster's
## stat decides whether it gets through. Slip once and the trip ends there. What it brings
## back is a bonus on top of its stats that evolution counts but training does not (the
## training limit moves with it), and a full run also gives +1 IV in the stat it is for.
##
## Each stat has a trip, and a harsh one that gives more but takes something away from
## two other stats, however the trip goes. Pick one trip a tier.
##
## A trip in TRIPS:
##   name, about   shown on the card
##   stat          the stat it trains
##   reward        its bonus for a full run at challenger, in that stat's own points (HP counts in threes)
##   stops         the obstacles in order: [how it is drawn, what is in the way, the careful
##                 way, the risky way, how hard the careful way is]. The risky way is 8 harder
##                 and worth half as much again; hardness is a stat value at challenger.
## A harsh trip in HARSH: its base trip, name, about and what it costs (stat -> points).
## All the numbers are placeholders.

## How much more a tier asks and gives, by the tier the monster is at.
const STAGE_SCALE := {"challenger": 1.0, "master": 1.7, "legend": 2.4}
const TIERS: Array[String] = ["challenger", "master", "legend"]
const RISKY_EXTRA := 8
const HARSH_EXTRA := 6
const HARSH_REWARD := 1.8

const TRIPS := {
	"windy_canyon": {"name": "Windy Canyon", "stat": "speed", "about": "Cross the canyon before the river rises.",
		"reward": 6, "stops": [
			["stones", "Hop across the stepping stones", "Careful hops", "Long leaps", 14],
			["branches", "Dodge the falling branches", "Slip by one at a time", "Dash straight through", 18],
			["river", "Outrun the rising river", "Keep to the high path", "Race along the bank", 22]]},
	"mountain_trek": {"name": "Mountain Trek", "stat": "hp", "about": "Climb the mountain with a heavy pack.",
		"reward": 14, "stops": [
			["slope", "Climb the steep trail", "Slow and steady", "Charge up the slope", 12],
			["river", "Wade the icy stream", "Hold on to the rocks", "Push through the current", 16],
			["slope", "Haul the pack over the ridge", "Rest on the way", "Haul it in one go", 20]]},
	"moonlit_spring": {"name": "Moonlit Spring", "stat": "mp", "about": "Gather the spring's glowing light.",
		"reward": 6, "stops": [
			["orbs", "Gather the drifting lights", "Wait for them to come", "Reach into the swarm", 16],
			["runes", "Wake the sleeping stones", "Hum softly", "Call out loud", 20],
			["orbs", "Hold the great light", "Cup it gently", "Pull it close", 24]]},
	"logging_camp": {"name": "Logging Camp", "stat": "atk", "about": "Fell trees and break stone.",
		"reward": 6, "stops": [
			["logs", "Break the log pile", "Take it log by log", "Smash the whole stack", 8],
			["boulders", "Shatter the boulder", "Chip away at it", "One mighty swing", 12],
			["logs", "Fell the giant tree", "Cut it down in steps", "Topple it in one blow", 16]]},
	"rockfall_pass": {"name": "Rockfall Pass", "stat": "def", "about": "Stand firm as the mountain falls.",
		"reward": 6, "stops": [
			["boulders", "Weather the rockfall", "Cover up and wait", "Hold your ground", 6],
			["branches", "Brace under the falling timbers", "Duck behind a ledge", "Take it on the shell", 10],
			["boulders", "Outlast the great slide", "Dig in low", "Stand and push back", 14]]},
	"ruined_library": {"name": "Ruined Library", "stat": "int", "about": "Solve the riddles of the old library.",
		"reward": 6, "stops": [
			["runes", "Read the carved runes", "Work it out slowly", "Take a bold guess", 6],
			["gate", "Open the sealed door", "Try the levers one by one", "Pull them all at once", 10],
			["runes", "Beat the last riddle", "Check every clue", "Trust a hunch", 14]]},
	"old_shrine": {"name": "Old Shrine", "stat": "wis", "about": "Listen to the sage and answer well.",
		"reward": 6, "stops": [
			["gate", "Answer the sage's question", "Think before you speak", "Answer at once", 7],
			["orbs", "Read the lights of the shrine", "Watch them patiently", "Follow the brightest", 11],
			["gate", "Pass the final test", "Stay calm", "Speak the hard truth", 15]]},
}

const HARSH := {
	"thunder_plains": {"base": "windy_canyon", "name": "Thunder Plains", "about": "Run the storm. Lowers DEF and WIS.",
		"costs": {"def": 3, "wis": 3}},
	"frozen_peak": {"base": "mountain_trek", "name": "Frozen Peak", "about": "Climb through the blizzard. Lowers SPEED and MP.",
		"costs": {"speed": 3, "mp": 3}},
	"cursed_well": {"base": "moonlit_spring", "name": "Cursed Well", "about": "Draw light from a cursed well. Lowers DEF and HP.",
		"costs": {"def": 3, "hp": 7}},
	"warlords_pit": {"base": "logging_camp", "name": "Warlord's Pit", "about": "Fight in the pit. Lowers WIS and DEF.",
		"costs": {"wis": 3, "def": 3}},
	"iron_forge": {"base": "rockfall_pass", "name": "Iron Forge", "about": "Be hammered like iron. Lowers SPEED and INT.",
		"costs": {"speed": 3, "int": 3}},
	"mad_scholars_tower": {"base": "ruined_library", "name": "Mad Scholar's Tower", "about": "Climb the tower of riddles. Lowers ATK and HP.",
		"costs": {"atk": 3, "hp": 7}},
	"silent_monastery": {"base": "old_shrine", "name": "Silent Monastery", "about": "A vow of silence. Lowers SPEED and ATK.",
		"costs": {"speed": 3, "atk": 3}},
}


## Every trip's id: the plain ones, then the harsh ones.
static func ids() -> Array[String]:
	var all: Array[String] = []
	all.assign(TRIPS.keys())
	all.append_array(HARSH.keys())
	return all


static func is_harsh(id: String) -> bool:
	return HARSH.has(id)


static func base_id(id: String) -> String:
	return HARSH[id]["base"] if HARSH.has(id) else id


## A trip in full: name, about, stat, reward, costs and obstacles with their two options.
static func trip(id: String) -> Dictionary:
	var harsh: Dictionary = HARSH.get(id, {})
	var base: Dictionary = TRIPS[harsh["base"] if not harsh.is_empty() else id]
	var extra := HARSH_EXTRA if not harsh.is_empty() else 0
	var obstacles: Array = []
	for stop: Array in base["stops"]:
		obstacles.append({"kind": stop[0], "text": stop[1], "options": [
			{"label": stop[2], "hard": stop[4] + extra, "points": 1.0},
			{"label": stop[3], "hard": stop[4] + extra + RISKY_EXTRA, "points": 1.5}]})
	return {
		"name": harsh.get("name", base["name"]), "about": harsh.get("about", base["about"]),
		"stat": base["stat"], "obstacles": obstacles, "costs": harsh.get("costs", {}),
		"reward": {base["stat"]: roundi(base["reward"] * (HARSH_REWARD if not harsh.is_empty() else 1.0))},
	}


static func scale_of(stage: String) -> float:
	return STAGE_SCALE.get(stage, 1.0)


## The chance a monster with this stat value gets through an obstacle of this hardness:
## even when they match, and 2.5% better or worse for each point of difference. HP is
## counted in threes, as in training.
static func chance(stat: String, value: int, hard: int, stage: String) -> float:
	var points: float = value / RanchData.POTENTIAL_SCALE.get(stat, 1.0)
	return clampf(0.5 + (points - hard * scale_of(stage)) * 0.025, 0.1, 0.95)


## What a trip brings back: bonuses by stat, from the points earned of `count` obstacles.
static func gains(expedition: Dictionary, stage: String, points: float, count: int) -> Dictionary:
	var result := {}
	for stat: String in expedition["reward"]:
		var amount := floori(expedition["reward"][stat] * scale_of(stage) * points / count)
		if points > 0.0:
			amount = maxi(1, amount)
		result[stat] = amount
	return result


## What a trip takes away, which does not depend on how it went.
static func costs(expedition: Dictionary, stage: String) -> Dictionary:
	var result := {}
	for stat: String in expedition["costs"]:
		result[stat] = -roundi(expedition["costs"][stat] * scale_of(stage))
	return result

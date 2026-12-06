class_name ExpeditionData
extends RefCounted
## The expeditions: short scripted trips a monster goes on, once for each tier from
## challenger up (challenger, veteran, legend). A trip is a map with obstacles in a row and
## a goal at the end. At each obstacle you pick a careful way or a risky one; the monster's
## stat decides whether it gets through. Slip once and the trip ends there. What it brings
## back is a bonus on top of its stats that evolution counts but training does not (the
## training limit moves with it), and a full run also gives +1 IV in the stat it is for.
##
##   name, about   shown on the card
##   stat          the stat it trains
##   reward        stat -> bonus for a full run at challenger
##   costs         stat -> what it takes away, however the trip goes (harsher trips only)
##   obstacles     in order: kind (how it is drawn), text, and two options, each with a
##                 label, how hard it is ("hard", a stat value at challenger) and its points
## The bonus is reward times the points earned over the number of obstacles, so careful
## all the way is the whole reward, and the risky options add up to half as much again.
## All the numbers are placeholders.

## How much more a tier asks and gives, by the tier the monster is at.
const STAGE_SCALE := {"challenger": 1.0, "master": 1.7, "legend": 2.4}
const TIERS: Array[String] = ["challenger", "master", "legend"]

const EXPEDITIONS := {
	"windy_canyon": {
		"name": "Windy Canyon", "stat": "speed",
		"about": "Cross the canyon before the river rises.",
		"reward": {"speed": 6}, "costs": {},
		"obstacles": [
			{"kind": "stones", "text": "Hop across the stepping stones", "options": [
				{"label": "Careful hops", "hard": 14, "points": 1.0},
				{"label": "Long leaps", "hard": 22, "points": 1.5}]},
			{"kind": "branches", "text": "Dodge the falling branches", "options": [
				{"label": "Slip by one at a time", "hard": 18, "points": 1.0},
				{"label": "Dash straight through", "hard": 26, "points": 1.5}]},
			{"kind": "river", "text": "Outrun the rising river", "options": [
				{"label": "Keep to the high path", "hard": 22, "points": 1.0},
				{"label": "Race along the bank", "hard": 30, "points": 1.5}]},
		],
	},
}


static func scale_of(stage: String) -> float:
	return STAGE_SCALE.get(stage, 1.0)


## The chance a monster with this stat value gets through an obstacle of this hardness:
## even when they match, and 2.5% better or worse for each point of difference.
static func chance(value: int, hard: int, stage: String) -> float:
	return clampf(0.5 + (value - hard * scale_of(stage)) * 0.025, 0.1, 0.95)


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

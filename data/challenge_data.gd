class_name ChallengeData
extends RefCounted
## The challenge battles: fights held on set days of the year (the calendar in
## ranch_data.gd), against a fixed team, so a missed one comes round again next year.
##   season, day   when it is held, every year
##   team          ids from RanchData.FREE_BATTLE_ENEMIES
##   training      how much of all the training they could have had, 0 to 1
##   money         credits paid every time you win
##   medal         the medal's name, given the first time you win; none if left out
##   rare          the medal is a rare one
##   hard          too strong for a first year: shown, but you will lose it then
##   title         the title match: needs medals, and winning it raises your rank
## All the numbers are placeholders.

const CHALLENGES: Array[Dictionary] = [
	{"id": "meadow", "name": "Meadow Match", "season": "Spring", "day": 6,
			"team": ["shroomie"], "training": 0.0, "money": 100, "medal": "Meadow Medal"},
	{"id": "gauntlet", "name": "Iron Gauntlet", "season": "Summer", "day": 2, "hard": true,
			"team": ["gablino", "gablino", "shroomie"], "training": 1.0, "money": 500,
			"medal": "Iron Medal"},
	{"id": "brawl", "name": "Brawl Cup", "season": "Summer", "day": 6,
			"team": ["gablino"], "training": 0.2, "money": 150, "medal": "Brawl Medal"},
	{"id": "harvest", "name": "Harvest Duel", "season": "Autumn", "day": 6,
			"team": ["gablino", "shroomie"], "training": 0.2, "money": 200, "medal": "Harvest Medal"},
	{"id": "title", "name": "Title Match", "season": "Autumn", "day": 8, "title": true,
			"team": ["gablino", "gablino", "shroomie"], "training": 0.4, "money": 300},
	{"id": "grand", "name": "Grand Challenge", "season": "Winter", "day": 6, "rare": true,
			"team": ["gablino", "gablino", "shroomie"], "training": 0.6, "money": 1000,
			"medal": "Rare Medal"},
]

## Medals you need to enter the title match, by your rank now. At the last rank
## there is nothing more to win.
const TITLE_MEDALS: Array[int] = [3, 5]
## Each rank makes the title match this much better trained.
const TITLE_TRAINING_PER_RANK := 0.3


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


static func training_of(challenge: Dictionary, rank: int) -> float:
	var extra := TITLE_TRAINING_PER_RANK * rank if challenge.get("title", false) else 0.0
	return minf(1.0, challenge["training"] + extra)


## Why you cannot enter it now, or "" if you can.
static func refusal(challenge: Dictionary, rank: int, medals: int) -> String:
	if not challenge.get("title", false):
		return ""
	if rank >= TITLE_MEDALS.size():
		return "You are the top rank"
	if medals < TITLE_MEDALS[rank]:
		return "Needs %d medals (you have %d)" % [TITLE_MEDALS[rank], medals]
	return ""

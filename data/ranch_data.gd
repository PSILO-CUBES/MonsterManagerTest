class_name RanchData
extends RefCounted
## Ranch tuning: layout, stations, monster condition and items.
## Monster species and their stats stay in monster_data.gd.

# --- Eggs ---

## The species that comes out of the eggs (an id in MonsterData.MONSTERS).
const EGG_SPECIES := "pip"
## One egg per entry. "sprite" is a sheet in sprite_data.gd; "color" spots the egg
## and marks the monster on station signs.
const STARTERS: Array[Dictionary] = [
	{"name": "Zygot", "sprite": "zygot", "color": Color("9badb7")},
]
## Seconds an egg takes to hatch by itself, on the ranch clock. Clicks speed it up:
## this many are enough on their own.
const EGG_SECONDS := 120.0
const EGG_TAPS := 5
## How much your monsters can weigh together, eggs among them. You can only catch one
## that still fits. Evolving is never stopped by it: that can take you over, and then
## you catch nothing until there is room again.
const ROOM := 32
## What a monster weighs, by evolution stage. An egg is a baby.
const WEIGHTS := {"baby": 6, "rookie": 7, "challenger": 8, "master": 10, "legend": 12}

# --- Layout ---

## The ranch is a strip of hexes, ROWS tall, that scrolls sideways.
## Tile (column, row) uses axial coordinates; each row sits half a tile to the
## right of the one above it.
## COLUMNS is the whole strip, at the top rank. The ranch starts START_COLUMNS wide, around the
## platform, and gains a column on each rank in GROWTH_RANKS (right, then left, and so on):
## 6 x 2 - 4 = 8 free cells at first, 13 x 2 - 4 = 22 in the end.
const COLUMNS := 13
const ROWS := 2
const START_COLUMNS := 6
## A rank listed twice gains two columns.
const GROWTH_RANKS: Array[int] = [1, 2, 3, 4, 4, 5, 5]
## The column coordinate of the middle of the platform, which sits on the world origin.
const CENTER_COLUMN := 5.75
## The neutral platform in the middle. Nothing can be built on it.
## Move these tiles if you change COLUMNS.
const PLATFORM_HEXES: Array[Vector2i] = [
	Vector2i(5, 0), Vector2i(6, 0), Vector2i(5, 1), Vector2i(6, 1),
]
## Two things to try, both easy to turn off: the cells you have not unlocked yet are shown
## with a lock, and the ranch wraps around, so scrolling off one end brings you to the other.
const SHOW_LOCKED := true
const WRAP_AROUND := true
## The trainer rank the ranch is sized for. The game sets it.
static var open_rank := 0


## The first and last column of the ranch at this rank.
static func first_column(rank := open_rank) -> int:
	return (COLUMNS - START_COLUMNS) / 2 - grown(rank) / 2


static func last_column(rank := open_rank) -> int:
	return (COLUMNS - START_COLUMNS) / 2 + START_COLUMNS - 1 + (grown(rank) + 1) / 2


## How many columns the ranch has gained by this rank.
static func grown(rank: int) -> int:
	return GROWTH_RANKS.filter(func(r: int) -> bool: return r <= rank).size()
## Centre-to-corner size of one tile, in pixels. With TILT below, a tile is
## exactly 104 art pixels wide and tall, with clean 2:1 slanted edges.
const HEX_RADIUS := 277.128
## How much the ground is squashed top to bottom, to look seen from an angle.
const TILT := 0.866025
## Monsters in the same station keep at least this far apart if they can.
const PERSONAL_SPACE := 120.0

# --- Stations ---
# One entry = one station.
#   shape    the tiles it covers, as offsets from the tile it is anchored on:
#            (1, 0) is the tile to the right, (0, 1) the one below-right and
#            (-1, 1) the one below-left
# Training stations also use:
#   gains    stat changes per finished repetition: each raises one stat and
#            lowers another
#   cost     HP spent per repetition
#   risk     chance (0..1) that a repetition fails while the monster has most of
#            its HP
# A level 2 station is a bigger version of a level 1 station, with double the
# gains and cost. It also uses:
#   theme    the level 1 station whose floor and furniture it shares
# Healing stations also use:
#   rest     HP recovered per second
#   heal     seconds needed to cure an injury (leave out if it cannot)
# The build tray lists them in this order, eight to a row.
# HP counts in POTENTIAL_SCALE per point, so a cage's HP is its points times that: Wading Pool
# gives 2 points (5 HP) where the others give 2 of their stat, and the II tier 4 points (9 HP).

const STATIONS := {
	"pool": {
		"name": "Wading Pool",
		"shape": [Vector2i(0, 0)],
		"gains": {"hp": 5, "mp": -1}, "cost": 2, "risk": 0.02,
	},
	"garden": {
		"name": "Focus Garden",
		"shape": [Vector2i(0, 0), Vector2i(1, 0)],
		"gains": {"mp": 2, "hp": -2}, "cost": 2, "risk": 0.02,
	},
	"post": {
		"name": "Punching Post",
		"shape": [Vector2i(0, 0)],
		"gains": {"atk": 2, "int": -1}, "cost": 2, "risk": 0.02,
	},
	"log": {
		"name": "Log Haul",
		"shape": [Vector2i(0, 0), Vector2i(0, 1)],
		"gains": {"def": 2, "speed": -1}, "cost": 2, "risk": 0.02,
	},
	"spar": {
		"name": "Old Library",
		"shape": [Vector2i(0, 0), Vector2i(1, 0)],
		"gains": {"int": 2, "atk": -1}, "cost": 2, "risk": 0.02,
	},
	"track": {
		"name": "Running Track",
		"shape": [Vector2i(0, 0), Vector2i(1, 0)],
		"gains": {"speed": 2, "wis": -1}, "cost": 2, "risk": 0.02,
	},
	"shrine": {
		"name": "Wind Shrine",
		"shape": [Vector2i(0, 0)],
		"gains": {"wis": 2, "def": -1}, "cost": 2, "risk": 0.02,
	},
	"nest": {
		"name": "Nest",
		"shape": [Vector2i(0, 0)],
		"rest": 3.0, "feed": 3.0,
	},
	"pool2": {
		"name": "Wading Pool II", "theme": "pool",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"gains": {"hp": 9, "speed": -2}, "cost": 4, "risk": 0.12,
	},
	"garden2": {
		"name": "Focus Garden II", "theme": "garden",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
		"gains": {"mp": 4, "def": -2}, "cost": 4, "risk": 0.12,
	},
	"post2": {
		"name": "Punching Post II", "theme": "post",
		"shape": [Vector2i(0, 0), Vector2i(1, 0)],
		"gains": {"atk": 4, "wis": -2}, "cost": 4, "risk": 0.12,
	},
	"log2": {
		"name": "Log Haul II", "theme": "log",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
		"gains": {"def": 4, "int": -2}, "cost": 4, "risk": 0.12,
	},
	"spar2": {
		"name": "Old Library II", "theme": "spar",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"gains": {"int": 4, "def": -2}, "cost": 4, "risk": 0.12,
	},
	"track2": {
		"name": "Running Track II", "theme": "track",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		"gains": {"speed": 4, "hp": -2}, "cost": 4, "risk": 0.12,
	},
	"shrine2": {
		"name": "Wind Shrine II", "theme": "shrine",
		"shape": [Vector2i(0, 0), Vector2i(1, 0)],
		"gains": {"wis": 4, "atk": -2}, "cost": 4, "risk": 0.12,
	},
	"nest2": {
		"name": "Nest II", "theme": "nest",
		"shape": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
		"rest": 6.0, "feed": 6.0,
	},
	"clinic": {
		"name": "Clinic",
		"shape": [Vector2i(0, 0)],
		"rest": 1.0, "heal": 8.0,
	},
	"clinic2": {
		"name": "Clinic II", "theme": "clinic",
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
		"rest": 2.0, "heal": 4.0,
	},
}

# --- Shop ---
# Credits are the money (challenge battles pay them). What you own is kept in Game.

## The stations you start with: one cage each for atk, hp and wis, and a clinic. They
## already stand on these tiles, around the platform.
const START_STATIONS: Dictionary[String, Vector2i] = {
	"post": Vector2i(4, 1), "pool": Vector2i(7, 0), "shrine": Vector2i(4, 0), "clinic": Vector2i(7, 1),
}
## Food and medicine you start with, and what one costs.
const START_STOCK := {"food": 5, "medicine": 2}
const SUPPLY_PRICES := {"food": 5, "medicine": 15}
const SUPPLY_NAMES := {"food": "Food", "medicine": "Medicine"}
## Upgrades to the ranch, bought once. "effect" is two short lines for its card.
const UPGRADES := {
	"care_reader": {"name": "Care Reader", "rank": 1, "price": 200, "effect": ["Shows the", "Care window"]},
	"moves_reader": {"name": "Moves Reader", "rank": 2, "price": 400, "effect": ["Shows the", "Moves window"]},
	"iv_reader": {"name": "IV Reader", "rank": 3, "price": 600, "effect": ["Shows your", "monsters' IVs"]},
	"beach_ball": {"name": "Beach Ball", "toy": true, "price": 150, "effect": ["Keep it up", "together"]},
}
## What a station costs. A level 2 station is sold once you own its level 1, and
## both are kept.
const STATION_PRICES := {
	"pool": 150, "garden": 150, "post": 150, "log": 150, "spar": 150, "track": 150,
	"shrine": 150, "nest": 200, "clinic": 200,
	"pool2": 400, "garden2": 400, "post2": 400, "log2": 400, "spar2": 400,
	"track2": 400, "shrine2": 400, "nest2": 400, "clinic2": 400,
}

## The rank that opens a station for sale, when it is not there from the start. You start
## with the ones for atk, hp and wis; rank 1 and 2 bring the other four, and then the
## level 2 ones come round again, the starting three first.
const STATION_RANKS := {"log": 1, "spar": 1, "garden": 2, "track": 2,
		"pool2": 3, "post2": 3, "shrine2": 3, "log2": 4, "spar2": 4, "garden2": 5, "track2": 5, "clinic2": 3, "nest2": 4}

# --- Training ---

## Seconds one training repetition takes.
const REP_SECONDS := 3.0
## Stations cannot lower a stat below this. MP keeps enough for one special
## (MonsterData.SPECIAL_COST).
const STAT_MIN := 1
## At this share of its HP or less, failures get likelier.
const LOW_HP := 0.5
## Extra failure chance for every percent of HP below LOW_HP.
const FAIL_PER_LOW_PERCENT := 0.01
## HP spent on top of the normal cost when a repetition fails.
const FAILED_REP_EXTRA_COST := 2.0
## A monster walks out of training at this share of its HP.
const QUIT_HP := 0.3

# --- Battles ---

## The faces of the battle pyramid. The last one is on its base; adding entries
## adds sides. "open" ones can be picked.
const BATTLE_MODES := [
	{"name": ["Free", "Battle"], "color": "5a9e2f", "open": true,
			"about": "Free Battle: 1v1, 2v2 or 3v3 against wild monsters."},
	{"name": ["Challenge", "Battle"], "color": "5b6ee1", "open": true, "challenges": true,
			"about": "Challenge Battle: set fights on set days. Check the calendar (C)."},
	{"name": ["League", "Battle"], "color": "ac3232", "open": true, "league": true,
			"about": "League Battle: qualify to rank up, then win the championship."},
	{"name": ["???"], "color": "76687e", "open": false, "about": "???"},
]
## The wild monsters of a Free Battle (ids in monster_data.gd), each with its
## sheet in sprite_data.gd.
const FREE_BATTLE_ENEMIES := {
	"pip": "zygot", "tidlet": "tidlet", "slimie": "slimie",
	"gablino": "gablino", "shroomie": "shroomie",
	# The rest are only met in challenge battles.
	"mach": "mach", "drillop": "drillop", "seraph": "seraph", "holy_snake": "holy_snake",
	"fluff": "fluff", "puff": "puff", "mermaid": "mermaid", "sealeon": "sealeon",
	"birdman": "birdman", "veil_spirit": "veil_spirit", "needle_wyrm": "needle_wyrm", "pibble": "pibble",
	"lizard": "lizard", "redhorn": "redhorn", "bird_knight": "bird_knight", "fire_dog": "fire_dog",
	"orrery": "orrery", "sleeping_guardian": "sleeping_guardian", "croc": "croc", "loko": "loko",
	"brainoscope": "brainoscope", "brainy": "brainy", "twin_dog": "twin_dog", "ferret": "ferret",
	"embereen": "embereen", "sob": "sob", "fire_cannonier": "fire_cannonier", "temple_cat": "temple_cat",
	"spirit_fox": "spirit_fox", "keewee": "keewee", "teddy": "teddy", "steeli": "steeli",
	"jadkin": "jadkin", "sand_bear": "sand_bear", "gold_ox": "gold_ox", "leaf_guardian": "leaf_guardian",
	"jackal_beast": "jackal_beast", "maaph": "maaph", "lopper": "lopper", "luna": "luna",
	"meggstic": "meggstic", "ice_mage": "ice_mage", "snow_fox": "snow_fox", "bell_warden": "bell_warden",
	"skopt": "skopt", "helmer": "helmer", "chubby": "chubby", "mourner": "mourner",
	"phoenix": "phoenix", "falcon_god": "falcon_god", "serpent": "serpent", "baboon": "baboon",
	"spirit_monk": "spirit_monk", "shellter": "shellter", "snoobb": "snoobb", "crasher": "crasher",
	"prophecy": "prophecy", "yaldabaoth": "yaldabaoth",
}
## The teams you can choose to fight in a Free Battle, each a list of ids from
## FREE_BATTLE_ENEMIES. You bring as many monsters as the team has (up to three). They run
## from babies to veterans, with teams that mix the tiers. No legends: those are for the
## challenge battles.
const FREE_BATTLE_TEAMS: Array[Array] = [
	# One opponent: one of each tier up to veteran.
	["fluff"], ["slimie"], ["gablino"], ["embereen"], ["mach"], ["fire_dog"], ["sand_bear"],
	# Two: each tier, and blends of two.
	["pip", "tidlet"], ["fluff", "puff"],
	["gablino", "shroomie"], ["croc", "loko"],
	["slimie", "gablino"], ["pibble", "teddy"],
	["keewee", "mach"], ["sob", "drillop"],
	["drillop", "fire_dog"], ["seraph", "mermaid"],
	["bird_knight", "birdman"],
	# Three.
	["pip", "tidlet", "slimie"], ["lizard", "redhorn", "fluff"],
	["gablino", "gablino", "shroomie"], ["croc", "steeli", "luna"],
	["slimie", "gablino", "teddy"], ["puff", "embereen", "keewee"],
	["gablino", "croc", "mach"], ["chubby", "helmer", "fire_cannonier"],
	["mach", "fire_dog", "mermaid"], ["seraph", "ice_mage", "holy_snake"],
	["brainoscope", "fire_cannonier", "orrery"],
]

## The trainer rank a Free Battle team opens at, by how hard it is: babies and rookies from
## the start, a lone challenger or a mix with weaker monsters at rank 1, a team of challengers
## at rank 2 and the ones with a veteran at rank 4.
## What a free battle costs to enter: so much for each monster on the team, by its tier.
## Losing keeps the fee; a win pays it back FREE_PAYOUT times over, to the nearest 5.
const FREE_FEE_PER_MONSTER := {"baby": 5, "rookie": 10, "challenger": 20, "master": 45, "legend": 100}
const FREE_PAYOUT := 1.75
## You start with enough for a few of the easy ones.
const START_MONEY := 30


static func free_fee(team: Array) -> int:
	var fee := 0
	for id: String in team:
		fee += FREE_FEE_PER_MONSTER[EvolutionData.stage_of(FREE_BATTLE_ENEMIES[id])]
	return fee


## The Free Battles that cost nothing to enter and still pay, so that spending all your
## money never leaves you without a way to earn more.
const NO_FEE_TEAMS: Array[Array] = [["fluff"], ["slimie"]]


static func entry_fee(team: Array) -> int:
	return 0 if NO_FEE_TEAMS.has(team) else free_fee(team)


static func free_reward(team: Array) -> int:
	return roundi(free_fee(team) * FREE_PAYOUT / 5.0) * 5


## The trainer rank a Free Battle team opens at, by how hard it is: babies and rookies from
## the start, a lone challenger or a mix with weaker monsters at rank 1, a team of challengers
## at rank 2 and the ones with a veteran at rank 4.
static func team_rank(team: Array) -> int:
	var top := 0
	var weakest := RanchData.STAGES.size()
	for id: String in team:
		var tier := RanchData.STAGES.find(EvolutionData.stage_of(FREE_BATTLE_ENEMIES[id]))
		top = maxi(top, tier)
		weakest = mini(weakest, tier)
	if top >= RanchData.STAGES.find("master"):
		return 4
	if top == RanchData.STAGES.find("challenger"):
		return 1 if weakest < top or team.size() == 1 else 2
	return 0


# --- Potential ---

## How far training can move a stat at each evolution stage, up and down,
## counted from what the stat was when the monster reached that stage.
const POTENTIAL := {
	"baby": {"up": 6, "down": 4},
	"rookie": {"up": 8, "down": 5},
	"challenger": {"up": 10, "down": 6},
	"master": {"up": 17, "down": 9},
	"legend": {"up": 24, "down": 12},
}
## HP counts in threes: three HP for every point of another stat, in training and IVs.
const POTENTIAL_SCALE := {"hp": 2.3}
## Builds for balance playtests (debug menu): training points put into stats of a species'
## base, as if it had been trained there and nowhere else. Two stats at 65 are the most
## a challenger could do across its life with the total cap, one stat at 65 the least spread.
const TEST_BUILDS := {
	"untrained": {},
	"spread": {"hp": 28, "atk": 28, "def": 28, "speed": 28, "int": 28, "wis": 28},
	"glass": {"atk": 65},
	"hp+def": {"hp": 65, "def": 65},
	"hp+atk": {"hp": 65, "atk": 65},
	"atk+spd": {"atk": 65, "speed": 65},
	"def+spd": {"def": 65, "speed": 65},
	"int+hp": {"int": 65, "hp": 65},
	"int+wis": {"int": 65, "wis": 65},
	"wis+hp": {"wis": 65, "hp": 65},
	"mp+int": {"mp": 65, "int": 65},
}
## The balance test: you play each of these in turn, as the first build against the second.
const TEST_FIGHTS: Array[Array] = [
	["fire_dog", "hp+def", "atk+spd"],
	["fire_dog", "hp+atk", "def+spd"],
	["fire_dog", "glass", "hp+def"],
	["fire_dog", "atk+spd", "hp+atk"],
	["fire_cannonier", "int+hp", "spread"],
	["fire_cannonier", "mp+int", "spread"],
]


static func test_stats(species: String, build: String) -> Dictionary:
	var result: Dictionary = MonsterData.MONSTERS[species]["stats"].duplicate()
	var points: Dictionary = TEST_BUILDS[build]
	for stat: String in points:
		result[stat] += roundi(points[stat] * POTENTIAL_SCALE.get(stat, 1.0))
	return result


## All the training a stage allows, across every stat, as this many stats' worth of room:
## you can fill a stat or two and the rest has to wait for another stage.
const TOTAL_SHARE := 3.0
## A station's gain is rolled between these shares of what it lists.
const GAIN_LOW := 0.5
const GAIN_HIGH := 1.5


static func total_room(stage: String) -> float:
	return POTENTIAL[stage]["up"] * TOTAL_SHARE


## The lowest and highest a station may give of a stat it lists at `base`.
static func gain_range(base: int) -> Vector2i:
	return Vector2i(maxi(1, roundi(base * GAIN_LOW)), maxi(1, roundi(base * GAIN_HIGH)))

# --- Days ---

## How long one day on the ranch lasts. The day clock stands still in build mode,
## in the battle menu and during battles.
const DAY_SECONDS := 720.0
## Four seasons of 8 days make a 32-day year.
const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]
const DAYS_PER_SEASON := 8
const DAYS_PER_YEAR := 32


## Year, season (a name) and day of the season for a day counted from 1.
static func date(day: int) -> Dictionary:
	var index := day - 1
	return {
		"year": index / DAYS_PER_YEAR + 1,
		"season": SEASONS[index % DAYS_PER_YEAR / DAYS_PER_SEASON],
		"day": index % DAYS_PER_SEASON + 1,
	}


# --- Evolution and reincarnation ---

## The tiers, youngest first. A monster's `stage` is one of these.
const STAGES: Array[String] = ["baby", "rookie", "challenger", "master", "legend"]
## Whole days spent at a tier before it grows into the next one, or, at the last
## tier there is a form for, before it is reincarnated. Tiers not listed last
## for good. Only babies and rookies exist so far, so rookies reincarnate.
const STAGE_DAYS := {"baby": 3, "rookie": 10, "challenger": 12, "master": 15}
## How many points of training one stat must lead by for a form to pick it.
const CLEAR_LEAD := 2.0
## Days a legend must have been one before you can reincarnate it. It never does on its own.
const LEGEND_WAIT_DAYS := 15
## Individual values: what a perfect one (IV_MAX) adds to a stat at each stage, less in
## proportion. The bonus of a stage takes the place of the one before. They start at a
## random 0 to IV_START_MAX and the reincarnation bonus raises them up to IV_MAX.
## With the best base stat (5, 10, 18, 32, 38), all training so far and perfect IVs, a
## stat reaches 15, 30, 50, 85 and 120.
const IV_PERFECT := {"baby": 4, "rookie": 6, "challenger": 8, "master": 12, "legend": 17}
const IV_START_MAX := 7
const IV_MAX := 15
## What a veteran needs to grow into a legend: one of its stats (not HP) at least this
## high. A veteran at best has base 32, all its training (41) and its IV: a wild one has
## at most 7, which tops out near 79, so it takes the IV a reincarnation adds (8 or more,
## about 80) as well as all the training to get there. The number is a placeholder.
const LEGEND_STAT := 60
## The reincarnation bonus by the stage it is done from: the most trained stat gets the
## first, the second most trained the second, and so on; the rest get IV_REST (nothing
## if it has no entry), and a ranked stat that was not trained gets IV_REST too. Each tier up adds one more.
const IV_BONUS := {
	"challenger": [1],
	"master": [2, 1],
	"legend": [3, 2],
}
## What every other stat gets, trained or not, by the stage it is done from.
const IV_REST := {"legend": 1}

# --- Growing up ---

## Stamina and bond rise on their own: one point each per this many seconds on
## the ranch, from the species values up to the most below. No station trains
## them, and time stands still in build mode.
const SECONDS_PER_TRAIT_POINT := 60.0
const TRAIT_MAX := 15

# --- Condition ---

## HP recovered per second while just wandering around.
const IDLE_HP_PER_SECOND := 0.3
## Fullness goes from 100 (stuffed) to 0 (starving).
const HUNGER_PER_SECOND := 0.6
const HUNGER_PER_REP := 3.0
const HUNGRY_FULLNESS := 30.0
const HUNGRY_FAIL_BONUS := 0.2

# --- Items ---

## What a whole piece of food fills, shared out over its bites.
const FOOD_FULLNESS := 50.0
const FOOD_BITES := 3
## Seconds one bite takes.
const BITE_SECONDS := 1.0
## A monster only eats when its fullness is below this, so one that fills up
## partway leaves the rest.
const EATS_BELOW_FULLNESS := 70.0
## Food left this long after it was dropped or last bitten goes bad.
const FOOD_SPOILS_AFTER := 40.0
## The share of its HP a monster has left after training all night.
const NIGHT_TRAINING_HP := 0.08
## Good food and medicine that can lie on the ground at once; the oldest
## disappears first. Spoiled food stays until you sweep it up.
const MAX_ITEMS := 6

# --- Droppings ---

## Each monster leaves a little heap of data every so often, this many seconds
## apart at least and at most.
const DROPPING_SECONDS := Vector2(45.0, 90.0)
## No more appear while this many are waiting to be swept up.
const MAX_DROPPINGS := 12


## The least a station can lower this stat to.
static func stat_min(stat: String) -> int:
	return int(MonsterData.SPECIAL_COST) if stat == "mp" else STAT_MIN


## The lowest and highest training can take a stat that was `start` when the
## monster reached `stage`.
static func stat_range(stat: String, start: int, stage: String) -> Vector2i:
	var scale: float = POTENTIAL_SCALE.get(stat, 1.0)
	var down := roundi(POTENTIAL[stage]["down"] * scale)
	var up := roundi(POTENTIAL[stage]["up"] * scale)
	return Vector2i(maxi(start - down, stat_min(stat)), start + up)


## What an individual value adds to a stat at a stage.
static func iv_bonus(stat: String, value: int, stage: String) -> int:
	return int(IV_PERFECT[stage] * POTENTIAL_SCALE.get(stat, 1.0) * value / IV_MAX + 0.001)


## How much of its training a wild team has in a Free Battle, by trainer rank: none at the
## start, and more with each rank, as much as 60% at the top.
const FREE_TRAINING_PER_RANK := 0.12
const FREE_TRAINING_MOST := 0.6


static func free_training(rank: int) -> float:
	return minf(FREE_TRAINING_MOST, FREE_TRAINING_PER_RANK * rank)


## The stats of a species that has had this share, 0 to 1, of the training a player could
## give it by this stage, and of perfect individual values. A player can fill three stats
## (TOTAL_SHARE), so the training goes to the three the species is best at, in HP's own
## scale, and not to every stat: a monster is as lopsided as one a player trains.
static func trained_stats(species: String, stage: String, share: float) -> Dictionary:
	var perfect := float(IV_PERFECT[stage])
	var room := 0.0
	for each: String in STAGES:
		room += POTENTIAL[each]["up"]
		if each == stage:
			break
	var result: Dictionary = MonsterData.MONSTERS[species]["stats"].duplicate()
	var best: Array = ["hp", "atk", "def", "int", "wis", "speed"]
	best.sort_custom(func(a: String, b: String) -> bool:
		return result[a] / POTENTIAL_SCALE.get(a, 1.0) > result[b] / POTENTIAL_SCALE.get(b, 1.0))
	for stat: String in result:
		var points := perfect * share
		if best.slice(0, int(TOTAL_SHARE)).has(stat):
			points += room * share
		result[stat] += roundi(points * POTENTIAL_SCALE.get(stat, 1.0))
	return result


## Whose floor and furniture a station (or other room style) uses.
static func theme_of(style: String) -> String:
	return STATIONS.get(style, {}).get("theme", style)


## What a station says it gives of a stat it lists at `base`: a gain is rolled, so it is
## a range such as "+1~3", and a loss is always the same.
static func gain_text(base: int) -> String:
	if base <= 0:
		return "%+d" % base
	var span := gain_range(base)
	return "+%d" % span.x if span.x == span.y else "+%d~%d" % [span.x, span.y]


## Short text for what a station does, e.g. "+2 SPEED -1 DEF".
static func effect_text(station_id: String) -> String:
	var station: Dictionary = STATIONS[station_id]
	if station.has("heal"):
		return "Heals injuries"
	if station.has("feed"):
		return "Heals Feeds"
	if station.has("rest"):
		return "Heals HP"
	var parts: Array[String] = []
	for stat: String in station["gains"]:
		var base: int = station["gains"][stat]
		if base > 0:
			var span := gain_range(base)
			parts.append("+%d ~ %d %s" % [span.x, span.y, MonsterData.STAT_LABELS[stat]])
		else:
			parts.append("%+d %s" % [base, MonsterData.STAT_LABELS[stat]])
	return " ".join(parts)

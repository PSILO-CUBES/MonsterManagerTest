class_name HuntData
extends RefCounted
## Where you can go to catch monsters, and the ropes you catch them with.
## Distances are in world pixels; a screen shows 1920 x 1080 of them.

## One entry = one place on the globe, listed in the order they are meant to open.
##   at         where it is on the globe: degrees east, degrees north
##   biome      a key of GlobeMenu.BIOMES and ThemeData.THEMES
##   ground     the shape of the place, rows from data/hunt_maps.gd
##   odds       out of 100, how likely each of its monsters is to be of each stage
##   wild       the species of each stage that walk around there
##   rare       species that come up on their own, out of 100 of all its monsters
##   flowers    how many bits of decoration lie scattered about
## The first one faces you when the game starts. A place or an item of the gear with a
## "rank" stays out of sight until your trainer rank gets there: plains and the forest are
## open from the start, the desert and swamp come at rank 1, the caverns and volcano at 2,
## and the snow and sky garden at 3.
const NODES := {
	"plains": {
		"name": "Plains", "at": Vector2(0, 8), "biome": "plains",
		"ground": HuntMaps.PLAINS, "flowers": 140,
		"odds": {"baby": 90, "rookie": 10, "challenger": 0},
		# A name listed twice comes up twice as often.
		"wild": {"baby": ["slimie","slimie","fluff","egg"],
				"rookie": ["gablino","chubby"],
				"challenger": []},
	},
	"forest": {
		"name": "Forest", "at": Vector2(75, 22), "biome": "forest",
		"ground": HuntMaps.FOREST, "flowers": 130,
		"rare": {"keewee": 2},
		"odds": {"baby": 90, "rookie": 10, "challenger": 0},
		"wild": {"baby": ["slimie","fluff","pibble"],
				"rookie": ["gablino","gablino","gablino","gablino","gablino","gablino","teddy"],
				"challenger": ["mach"]},
	},
	"desert": {
		"name": "Desert", "rank": 1, "at": Vector2(140, -18), "biome": "desert",
		"ground": HuntMaps.DESERT, "flowers": 110,
		"odds": {"baby": 89, "rookie": 10, "challenger": 1},
		"wild": {"baby": ["lizard","redhorn","egg"],
				"rookie": ["croc","loko","helmer"],
				"challenger": ["drillop"]},
	},
	"swamp": {
		"name": "Swamp", "rank": 1, "at": Vector2(-55, -52), "biome": "swamp",
		"ground": HuntMaps.SWAMP, "flowers": 120,
		"rare": {"sealeon": 2},
		"odds": {"baby": 83, "rookie": 15, "challenger": 2},
		"wild": {"baby": ["tidlet","puff"],
				"rookie": ["shellter","shroomie","sob"],
				"challenger": ["mermaid"]},
	},
	"caverns": {
		"name": "Caverns", "rank": 2, "at": Vector2(-80, -2), "biome": "caverns",
		"ground": HuntMaps.CAVERNS, "flowers": 60,
		"odds": {"baby": 77, "rookie": 20, "challenger": 3},
		"wild": {"baby": ["pibble"],
				"rookie": ["steeli","brainy","skopt","jadkin"],
				"challenger": ["brainoscope"]},
		"rare": {"glow": 5},
	},
	"volcano": {
		"name": "Volcano", "rank": 2, "at": Vector2(-140, 18), "biome": "volcano",
		"ground": HuntMaps.VOLCANO, "flowers": 60,
		"rare": {"embereen": 2},
		"odds": {"baby": 75, "rookie": 20, "challenger": 5},
		"wild": {"baby": ["lizard","redhorn"],
				"rookie": ["loko","croc"],
				"challenger": ["fire_dog","fire_cannonier"]},
	},
	"snow": {
		"name": "Snow", "rank": 3, "at": Vector2(25, 70), "biome": "snow",
		"ground": HuntMaps.SNOW, "flowers": 70,
		"odds": {"baby": 73, "rookie": 20, "challenger": 7},
		"wild": {"baby": ["puff"],
				"rookie": ["maaph"],
				"challenger": ["ice_mage"]},
		"rare": {"zygot": 5, "lopper": 2, "sealeon": 1},
	},
	"sky_garden": {
		"name": "Sky Garden", "rank": 3, "at": Vector2(150, 42), "biome": "sky_garden",
		"ground": HuntMaps.SKY_GARDEN, "flowers": 90,
		"odds": {"baby": 65, "rookie": 25, "challenger": 10},
		"wild": {"baby": ["fluff"],
				"rookie": ["meggstic","luna"],
				"challenger": ["seraph","holy_snake","bird_knight"]},
		"rare": {"glow": 10, "zygot": 10, "keewee": 2},
	},
}

## How a companion helps, by its best stat: "offense" weakens, "guard" dazes, "wise" tames.
static func help_style(stats: Dictionary) -> String:
	var top := ""
	var best := -1
	for stat: String in MonsterData.STAT_NAMES:
		if stats[stat] > best:
			best = stats[stat]
			top = stat
	if top in ["atk", "int", "speed"]:
		return "offense"
	return "guard" if top in ["hp", "def"] else "wise"


const HELP_WORDS := {"offense": "Weakens", "guard": "Dazes", "wise": "Tames"}

## How many monsters walk about on a visit, and the most of them that are challengers.
const WILD_COUNT := 10
const MOST_CHALLENGERS := 1
## How each stage runs, a key of TEMPERS.
const STAGE_TEMPER := {"baby": "easy", "rookie": "wary", "challenger": "fierce"}
## Species that only turn up by the water.
const BY_WATER: Array[String] = ["tidlet"]


## A wild monster by the name of its picture, as RaisedMonster.create_grown() takes it.
static func entry_of(sprite: String, stage: String) -> Dictionary:
	# Zygot goes by another name in the data.
	var species := "pip" if sprite == "zygot" else sprite
	var data: Dictionary = MonsterData.MONSTERS[species]
	var color: Color = Color("847e87") if sprite == "slimie" else data["color"]
	return {"name": data["name"], "sprite": sprite, "species": species, "color": color,
			"stage": stage, "temper": STAGE_TEMPER[stage]}


## Whether your rank is high enough to go there, or to buy this item.
## Debug: everything is open whatever the trainer rank.
static var ignore_rank := false
## Debug: pretend to be this trainer rank (0 and up), or -1 for your real one.
static var emulated_rank := -1


static func open(item: Dictionary, rank: int) -> bool:
	return ignore_rank or item.get("rank", 0) <= rank


## Who one more monster of a place turns out to be, with `challengers` already there.
static func roll(id: String, challengers: int, luck := 1.0) -> Dictionary:
	var place: Dictionary = NODES[id]
	var left := randf() * 100.0
	var rare: Dictionary = place.get("rare", {})
	for species: String in rare:
		left -= float(rare[species]) * luck
		if left < 0.0:
			return entry_of(species, "baby")
	var odds: Dictionary = place["odds"]
	var wild: Dictionary = place["wild"]
	var rest := randf() * 100.0
	var stage := "baby"
	if rest < float(odds["challenger"]) and challengers < MOST_CHALLENGERS:
		stage = "challenger"
	elif rest < float(odds["challenger"]) + float(odds["rookie"]):
		stage = "rookie"
	return entry_of((wild[stage] as Array).pick_random(), stage)


## How a roped monster fights to get to a cave or off the map. A wild entry names
## one with "temper". How much HP it has comes from its species.
##   speed       how fast it runs
##   turn        how fast it can change direction, in radians a second
##   weave       how far it swings from side to side as it runs, in radians, and
##   weave_time  the seconds one swing there and back takes: regular, easy to read
##   jink        the sharpest sudden turn it throws in, in radians, and
##   jink_every  the seconds between those, shortest and longest; zero is never
##   dash        how many times its speed it goes in a dash,
##   dash_time   the seconds a dash lasts, and
##   dash_every  the seconds between dashes, shortest and longest; zero is never
const TEMPERS := {
	"easy": {"speed": 140.0, "turn": 2.2, "weave": 0.35, "weave_time": 2.4,
			"jink": 0.0, "jink_every": Vector2.ZERO,
			"dash": 1.0, "dash_time": 0.0, "dash_every": Vector2.ZERO},
	"wary": {"speed": 165.0, "turn": 2.6, "weave": 0.5, "weave_time": 2.0,
			"jink": 0.5, "jink_every": Vector2(2.5, 4.0),
			"dash": 1.0, "dash_time": 0.0, "dash_every": Vector2.ZERO},
	"fierce": {"speed": 190.0, "turn": 3.0, "weave": 0.6, "weave_time": 1.8,
			"jink": 0.8, "jink_every": Vector2(2.0, 3.5),
			"dash": 1.6, "dash_time": 0.6, "dash_every": Vector2(3.0, 5.0)},
}

## What you throw. Two better ones are bought, each best at one thing.
##   trail   how long a line you can draw; the oldest end drops off
##   near    in the tug of war it wears the monster down while your hand is this
##   far     far from it at least, and this far at most
##   reach   further from the monster than this and the rope breaks
##   speed   moving your hand faster than this breaks it
##   drag    how fast the taut rope pulls the monster towards your hand, for each
##           pixel further than "near"
##   yank    how much of a sharp tug of your hand the monster is jerked along
##   drain   HP taken off each second your hand is the right distance away
##   twist   its colours, as Lasso.TWIST
const ROPES := {
	"basic": {"trail": 960.0, "near": 180.0, "far": 300.0, "reach": 430.0, "speed": 3200.0,
			"drag": 1.0, "yank": 0.6, "drain": 3.3, "twist": ["eec39a", "eec39a", "d9a066", "8f563b"]},
	"tough": {"trail": 960.0, "near": 180.0, "far": 300.0, "reach": 560.0, "speed": 4500.0,
			"drag": 1.2, "yank": 0.8, "drain": 4.0, "twist": ["cbdbfc", "cbdbfc", "9badb7", "595652"]},
	"draining": {"trail": 960.0, "near": 180.0, "far": 300.0, "reach": 460.0, "speed": 3500.0,
			"drag": 1.2, "yank": 0.8, "drain": 6.0, "twist": ["d77bba", "d77bba", "9a4f96", "45283c"]},
	"steel": {"trail": 1200.0, "near": 180.0, "far": 300.0, "reach": 680.0, "speed": 5200.0,
			"drag": 1.4, "yank": 1.0, "drain": 5.0, "twist": ["e6e6f0", "e6e6f0", "9badb7", "595652"]},
	"silk": {"trail": 1080.0, "near": 180.0, "far": 300.0, "reach": 600.0, "speed": 4800.0,
			"drag": 1.3, "yank": 0.9, "drain": 4.6, "twist": ["f5ecd2", "f5ecd2", "d9c9a0", "8f7a56"]},
	"gold": {"trail": 1500.0, "near": 180.0, "far": 300.0, "reach": 800.0, "speed": 6500.0,
			"drag": 1.6, "yank": 1.2, "drain": 7.5, "twist": ["fbf236", "fbf236", "df7126", "8f563b"]},
}

## What can hang on your tool belt, one of each kind at a time. What has no price
## you start with, and put away for good once you have something better.
##   kind    the socket of the belt it goes in: "rope", "cage" or "bait"
##   icon    a picture in art/; a rope has "rope" instead, a key of ROPES
##   effect  two short lines for its card in the shop
##   about   one line for the belt screen
##   pack    for what gets used up: how many you get for the price
##   sight   for bait: how far away a monster notices it; for a cage, how many times as far
##           it draws monsters from the bait inside it
##   keeps   for a cage: it stays set and baited after a catch
##   quick   for a cage: how many times as fast the door drops
##   luck    for bait: how many times as likely the rare finds of a place are, rolled
##           when you set out, so it has to be on the belt then
const GEAR := {
	"basic_rope": {"kind": "rope", "name": "Basic Rope", "rope": "basic",
			"about": "An ordinary rope."},
	"tough_rope": {"kind": "rope", "name": "Tough Rope", "rank": 1, "rope": "tough", "price": 300,
			"effect": ["Hard to", "break"], "about": "Drains a little faster, and is much harder to break."},
	"steel_rope": {"kind": "rope", "name": "Steel Rope", "rank": 3, "rope": "steel", "price": 900,
			"effect": ["Long and", "strong"], "about": "A longer line that is hard to break, and drains well."},
	"gold_rope": {"kind": "rope", "name": "Gold Rope", "rank": 5, "rope": "gold", "price": 2500,
			"effect": ["The best", "of all"], "about": "The longest and strongest line, and it drains fastest."},
	"draining_rope": {"kind": "rope", "name": "Draining Rope", "rank": 1, "rope": "draining", "price": 300,
			"effect": ["+80%", "drain"], "about": "A little harder to break, and drains much faster."},
	"silk_rope": {"kind": "rope", "name": "Silk Rope", "rank": 2, "rope": "silk", "price": 600,
			"effect": ["Longer,", "tougher"], "about": "A longer line that is harder to break, and drains a bit more."},
	"basic_cage": {"kind": "cage", "name": "Basic Cage", "icon": "items/cage",
			"about": "Needs new bait after every catch."},
	"strong_cage": {"kind": "cage", "name": "Strong Cage", "rank": 1, "icon": "items/cage", "price": 300,
			"keeps": true, "effect": ["Keeps", "its bait"], "about": "Stays set and baited after a catch."},
	"roomy_cage": {"kind": "cage", "name": "Roomy Cage", "rank": 2, "icon": "items/cage", "price": 600,
			"keeps": true, "sight": 1.3, "effect": ["Reach", "+30%"],
			"about": "Stays baited, and monsters come to it from a little further."},
	"wide_cage": {"kind": "cage", "name": "Wide Cage", "rank": 3, "icon": "items/cage", "price": 900,
			"keeps": true, "sight": 1.6, "effect": ["Reach", "+60%"],
			"about": "Stays baited, and monsters come to it from much further."},
	"swift_cage": {"kind": "cage", "name": "Swift Cage", "rank": 4, "icon": "items/cage", "price": 1600,
			"keeps": true, "sight": 1.8, "quick": 1.5, "effect": ["+80% reach", "Quick door"],
			"about": "Stays baited, draws from much further and the door drops faster."},
	"steel_cage": {"kind": "cage", "name": "Steel Cage", "rank": 5, "icon": "items/cage", "price": 2500,
			"keeps": true, "sight": 2.0, "quick": 2.0, "effect": ["2x reach", "Fast door"],
			"about": "Stays baited, draws from twice as far and the door drops twice as fast."},
	"food": {"kind": "bait", "name": "Food", "icon": "items/food", "sight": 360.0,
			"about": "Calms monsters, and baits the cage."},
	"tasty_bait": {"kind": "bait", "name": "Tasty Bait", "rank": 1, "icon": "items/tasty_bait", "sight": 640.0, "price": 200,
			"effect": ["Longer", "reach"], "about": "Like food, but draws monsters from much further."},
	"rare_lure": {"kind": "bait", "name": "Rare Lure", "rank": 3, "icon": "items/rare_lure", "sight": 360.0,
			"price": 400, "luck": 3.0, "effect": ["Rares", "x3"],
			"about": "Like food, and rare monsters turn up three times as often. Put it on the belt before you set out."},
	"prime_lure": {"kind": "bait", "name": "Prime Lure", "rank": 4, "icon": "items/prime_lure", "sight": 360.0,
			"price": 1500, "luck": 6.0, "effect": ["Rares", "x6"],
			"about": "Like food, and rare monsters turn up six times as often. Put it on the belt before you set out."},
	"sleep_bait": {"kind": "bait", "name": "Sleep Bait", "rank": 2, "icon": "items/sleep_bait", "sight": 180.0,
			"price": 500, "pack": 100, "effect": ["Pack", "of 100"],
			"about": "Short reach. Puts monsters to sleep. Does not go in cages."},
}
## What hangs on the belt at first.
## What it costs to go hunting somewhere, by the trainer rank the place opens at.
const FEES: Array[int] = [10, 25, 50, 100]


static func fee(node_id: String) -> int:
	return FEES[mini(NODES[node_id].get("rank", 0), FEES.size() - 1)]


const START_BELT := {"rope": "basic_rope", "cage": "basic_cage", "bait": "food"}
## How long sleep bait works. On the rope it wakes once it has lost this share of
## the HP it had.
const SLEEP_SECONDS := 10.0
const SLEEP_SHARE := 0.5

## How hard a monster is to pull about, by evolution stage: both the drag of the
## rope and a yank move it this many times less.
const HEFT := {"baby": 1.0, "rookie": 1.6, "challenger": 2.4, "master": 3.5, "legend": 3.5}
## A hand pulling a taut rope faster than this yanks it.
const YANK_SPEED := 700.0
## The fastest a yank can ever send a monster, however good the rope; a heavier
## one has a lower limit.
const YANK_LIMIT := 600.0

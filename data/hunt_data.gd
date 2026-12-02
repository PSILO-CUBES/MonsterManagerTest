class_name HuntData
extends RefCounted
## Where you can go to catch monsters, and the ropes you catch them with.
## Distances are in world pixels; a screen shows 1920 x 1080 of them.

## One entry = one place on the globe.
##   at         where it is on the globe: degrees east, degrees north
##   biome      a key of GlobeMenu.BIOMES: what the globe looks like around it
## A place can be visited once it has its map:
##   ground     the shape of the place, rows from data/hunt_maps.gd
##   wild       who walks around there: a monster as in RaisedMonster.create_grown()
##              and how many
##   flowers    how many bits of decoration lie scattered about
## The first one faces you when the game starts.
## Planned: Tidlet is a wild catch, near ponds only, but not in the Plains. It can grow
## into a starter's evolution (Sealeon), so it waits for a later place and a high enough
## trainer rank (Game.rank).
const NODES := {
	"plains": {
		"name": "Plains",
		"at": Vector2(0, 8),
		"biome": "plains",
		"ground": HuntMaps.PLAINS,
		"wild": [
			{"name": "Slimie", "sprite": "slimie", "color": Color("847e87"),
					"species": "slimie", "stage": "baby", "temper": "easy", "count": 10},
		],
		"flowers": 140,
	},
	"forest": {"name": "Forest", "at": Vector2(75, 22), "biome": "forest"},
	"desert": {
		"name": "Desert",
		"at": Vector2(140, -18),
		"biome": "desert",
		"ground": HuntMaps.DESERT,
		# Stands in until the desert has monsters of its own.
		"wild": [
			{"name": "Slimie", "sprite": "slimie", "color": Color("847e87"),
					"species": "slimie", "stage": "baby", "temper": "easy", "count": 10},
		],
		"flowers": 110,
	},
	"volcano": {"name": "Volcano", "at": Vector2(-140, 18), "biome": "volcano"},
	"swamp": {"name": "Swamp", "at": Vector2(-55, -52), "biome": "swamp"},
	"snow": {"name": "Snow", "at": Vector2(25, 70), "biome": "snow"},
}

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
			"drag": 1.0, "yank": 0.6, "drain": 10.0, "twist": ["eec39a", "eec39a", "d9a066", "8f563b"]},
	"tough": {"trail": 960.0, "near": 180.0, "far": 300.0, "reach": 560.0, "speed": 4500.0,
			"drag": 1.2, "yank": 0.8, "drain": 12.0, "twist": ["cbdbfc", "cbdbfc", "9badb7", "595652"]},
	"draining": {"trail": 960.0, "near": 180.0, "far": 300.0, "reach": 460.0, "speed": 3500.0,
			"drag": 1.2, "yank": 0.8, "drain": 18.0, "twist": ["d77bba", "d77bba", "9a4f96", "45283c"]},
}

## What can hang on your tool belt, one of each kind at a time. What has no price
## you start with, and put away for good once you have something better.
##   kind    the socket of the belt it goes in: "rope", "cage" or "bait"
##   icon    a picture in art/; a rope has "rope" instead, a key of ROPES
##   effect  two short lines for its card in the shop
##   about   one line for the belt screen
##   pack    for what gets used up: how many you get for the price
##   sight   for bait: how far away a monster notices it
const GEAR := {
	"basic_rope": {"kind": "rope", "name": "Basic Rope", "rope": "basic",
			"about": "An ordinary rope."},
	"tough_rope": {"kind": "rope", "name": "Tough Rope", "rope": "tough", "price": 300,
			"effect": ["Hard to", "break"], "about": "Drains a little faster, and is much harder to break."},
	"draining_rope": {"kind": "rope", "name": "Draining Rope", "rope": "draining", "price": 300,
			"effect": ["+80%", "drain"], "about": "A little harder to break, and drains much faster."},
	"basic_cage": {"kind": "cage", "name": "Basic Cage", "icon": "items/cage",
			"about": "Needs new bait after every catch."},
	"strong_cage": {"kind": "cage", "name": "Strong Cage", "icon": "items/cage", "price": 300,
			"effect": ["Keeps", "its bait"], "about": "Stays set and baited after a catch."},
	"food": {"kind": "bait", "name": "Food", "icon": "items/food", "sight": 360.0,
			"about": "Calms monsters, and baits the cage."},
	"tasty_bait": {"kind": "bait", "name": "Tasty Bait", "icon": "items/food", "sight": 640.0, "price": 200,
			"effect": ["Longer", "reach"], "about": "Like food, but draws monsters from much further."},
	"sleep_bait": {"kind": "bait", "name": "Sleep Bait", "icon": "items/sleep_bait", "sight": 180.0,
			"price": 500, "pack": 100, "effect": ["Pack", "of 100"],
			"about": "Short reach. Puts monsters to sleep. Does not go in cages."},
}
## What hangs on the belt at first.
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

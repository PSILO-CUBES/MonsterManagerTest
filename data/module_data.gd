class_name ModuleData
extends RefCounted
## Modules: keys bought in the shop and plugged into your sockets. One only works
## while it is plugged in.

## How many can be plugged in at once.
const SOCKETS := 4
## The tabs of the drawer, by type, and the colour of their keys.
const TYPES := {
	"analyzer": {"name": "Analyzers", "color": Color("4fa83a")},
	"radar": {"name": "Radars", "color": Color("5b6ee1")},
}
## One entry = one module.
##   type     a key of TYPES
##   reads    for an analyzer: the line about a wild monster it fills in
##   finds    for a radar: what it puts on the hunt's map, a stage, "cave" or "loot"
##   picture  what is on its little screen, 9 x 7 art pixels
const MODULES := {
	"hp_analyzer": {
		"name": "HP Analyzer", "type": "analyzer", "reads": "hp", "price": 100,
		"about": "Shows the HP of wild monsters.",
		"picture": [".##...##.", "#########", "#########", ".#######.", "..#####..", "...###...", "....#...."],
	},
	"stage_analyzer": {
		"name": "Stage Analyzer", "type": "analyzer", "reads": "stage", "price": 100,
		"about": "Shows the evolution stage of wild monsters.",
		"picture": ["......##.", "......##.", "...##.##.", "...##.##.", "##.##.##.", "##.##.##.", "##.##.##."],
	},
	"temper_analyzer": {
		"name": "Temper Analyzer", "rank": 1, "type": "analyzer", "reads": "temper", "price": 150,
		"about": "Shows how hard wild monsters fight the rope.",
		"picture": ["##.....##", ".##...##.", "..#...#..", ".........", "..#####..", ".#.....#.", "........."],
	},
	"iv_analyzer": {
		"name": "IV Analyzer", "rank": 3, "type": "analyzer", "reads": "iv", "price": 600,
		"about": "Shows the IV total of wild monsters.",
		"picture": ["###.#...#", ".#..#...#", ".#..#...#", ".#..#...#", ".#...#.#.", "###...#..", "........."],
	},
	"baby_radar": {
		"name": "Baby Radar", "type": "radar", "finds": "baby", "price": 300,
		"about": "Shows Baby monsters on the hunt map.",
		"picture": ["..#####..", ".#.....#.", "#...#...#", "#..###..#", "#...#...#", ".#.....#.", "..#####.."],
	},
	"rookie_radar": {
		"name": "Rookie Radar", "rank": 1, "type": "radar", "finds": "rookie", "price": 500,
		"about": "Shows Rookie monsters on the hunt map.",
		"picture": ["..#####..", ".#.....#.", "#..#.#..#", "#..#.#..#", "#..#.#..#", ".#.....#.", "..#####.."],
	},
	"challenger_radar": {
		"name": "Challenger Radar", "rank": 3, "type": "radar", "finds": "challenger", "price": 1000,
		"about": "Shows Challenger monsters on the hunt map.",
		"picture": ["..#####..", ".#.....#.", "#.#.#.#.#", "#.#.#.#.#", "#.#.#.#.#", ".#.....#.", "..#####.."],
	},
	"cave_radar": {
		"name": "Cave Radar", "rank": 1, "type": "radar", "finds": "cave", "price": 200,
		"about": "Shows caves on the hunt map.",
		"picture": ["...###...", "..#####..", ".#######.", ".##...##.", "##.....##", "##.....##", "##.....##"],
	},
	"loot_radar": {
		"name": "Loot Radar", "type": "radar", "finds": "loot", "price": 250,
		"about": "Shows loot stars on the hunt map.",
		"picture": ["....#....", "....#....", "...###...", "#########", "..#####..", "..##.##..", ".##...##."],
	},
}

class_name AchievementData
extends RefCounted
## What you can achieve once, and the gems it pays. Game.achieve() gives them, and
## Game.review_achievements() hands out the ones whose condition (Game.achievement_met)
## has come true. They are listed in the order the screen shows them, by group.

const GROUPS: Array[String] = ["Ranch", "Training", "Hunting", "Battles", "Collection"]

const ACHIEVEMENTS := {
	"hatch_egg": {"group": "Ranch", "name": "Hatch an egg", "gems": 100},
	"ball_100": {"group": "Ranch", "name": "Keep the beach ball up 100 times", "gems": 300},
	"evolve_first": {"group": "Ranch", "name": "Evolve a monster", "gems": 200},
	"reborn_first": {"group": "Ranch", "name": "Reincarnate a monster", "gems": 150},
	"starter_all": {"group": "Ranch", "name": "Evolve Zygot into all four rookies", "gems": 400},
	"stage_challenger": {"group": "Ranch", "name": "Raise a challenger", "gems": 250},
	"stage_veteran": {"group": "Ranch", "name": "Raise a veteran", "gems": 400},
	"stage_legend": {"group": "Ranch", "name": "Raise a legend", "gems": 800},
	"stat_limit": {"group": "Training", "name": "Train a stat to its limit", "gems": 200},
	"ranch_full": {"group": "Training", "name": "Fill the ranch", "gems": 200},
	"first_catch": {"group": "Hunting", "name": "Catch a monster", "gems": 100},
	"all_babies": {"group": "Hunting", "name": "Catch every kind of baby", "gems": 500},
	"rare_catch": {"group": "Hunting", "name": "Catch a Glow or a Zygot", "gems": 300},
	"challenger_catch": {"group": "Hunting", "name": "Catch a challenger", "gems": 400},
	"all_places": {"group": "Hunting", "name": "Visit every hunting ground", "gems": 300},
	"first_win": {"group": "Battles", "name": "Win a battle", "gems": 100},
	"first_medal": {"group": "Battles", "name": "Win a challenge medal", "gems": 200},
	"five_medals": {"group": "Battles", "name": "Win 5 medals", "gems": 500},
	"rank_up": {"group": "Battles", "name": "Rank up", "gems": 500},
	"champion": {"group": "Battles", "name": "Become the champion", "gems": 1000},
	"dex_25": {"group": "Collection", "name": "Find 25 monsters", "gems": 300},
	"dex_50": {"group": "Collection", "name": "Find 50 monsters", "gems": 600},
	"dex_all": {"group": "Collection", "name": "Find every monster", "gems": 1500},
}

## How many monsters there are to find, listed in the evolution trees.
static func monster_total() -> int:
	var all := {}
	for from: String in EvolutionData.all_trees():
		all[from] = true
		for branch: Dictionary in EvolutionData.all_trees()[from]["into"]:
			all[branch["sprite"]] = true
	return all.size()

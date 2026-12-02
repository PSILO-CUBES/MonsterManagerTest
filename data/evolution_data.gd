class_name EvolutionData
extends RefCounted
## What each baby can grow into, shown in the Monstropedia and used to evolve.
## Keyed by the baby's sheet in sprite_data.gd. "species" is what the baby is in
## monster_data.gd. Each branch has the sheet and name of what it becomes (its
## species has the same id as its sheet) and two tiers of how to get it: "hint",
## something vague to aim towards, and "needs", the exact conditions in words.
## The rules themselves are the keys beside them, tried in order:
##   "top"      the stat it trained most (clearly ahead of the rest) is one of these
##   "min"      stats it has at least this much of, with "battles" fought
## A branch with neither is what it grows into when no other fits.
## Branches may merge: more than one baby can grow into the same monster, each with its
## own hint and conditions. Give it the same "sprite" and "name" in each.
## What the player has found out is kept in Game.evolution_seen, evolution_hinted
## and evolution_known (by sheet) and evolution_routes (by route_key): an unseen branch shows as a black shape, and its
## hint and conditions stay "???" until found out. All the hints and numbers are
## placeholders.

const TREES := {
	"zygot": {"name": "Zygot", "species": "pip", "into": [
		{"sprite": "embereen", "name": "Embereen", "hint": "Burns brightest when it fights",
				"needs": "Top stat: ATK/INT", "top": ["atk", "int"]},
		{"sprite": "keewee", "name": "Keewee", "hint": "Grows sturdy on good food",
				"needs": "Top stat: HP", "top": ["hp"]},
		{"sprite": "sealeon", "name": "Sealeon", "hint": "Calm, and wise beyond its years",
				"needs": "Top stat: WIS", "top": ["wis"]},
		{"sprite": "lopper", "name": "Lopper", "hint": "Even-tempered, nothing stands out",
				"needs": "Top stat lead < 2"},
	]},
	"tidlet": {"name": "Tidlet", "species": "tidlet", "into": [
		{"sprite": "sealeon", "name": "Sealeon", "hint": "Drawn to deep, still water",
				"needs": "Top stat: WIS/MP", "top": ["wis", "mp"]},
		{"sprite": "jadkin", "name": "Jadkin", "hint": "Finds its feet on dry land",
				"needs": "None of the others"},
	]},
	"slimie": {"name": "Slimie", "species": "slimie", "into": [
		{"sprite": "gablino", "name": "Gablino", "hint": "Likes a good scrap",
				"needs": "ATK >= 9, DEF >= 9, Battles >= 3", "min": {"atk": 9, "def": 9}, "battles": 3},
		{"sprite": "shroomie", "name": "Shroomie", "hint": "Soaks up the quiet",
				"needs": "WIS >= 11, Battles >= 2", "min": {"wis": 11}, "battles": 2},
		{"sprite": "brainy", "name": "Brainy", "hint": "Always thinking",
				"needs": "INT >= 13, Battles >= 1", "min": {"int": 13}, "battles": 1},
		{"sprite": "chubby", "name": "Chubby", "hint": "Left alone for too long",
				"needs": "None of the others"},
	]},
}


## How Game.evolution_routes names growing from one monster into another.
static func route_key(from: String, to: String) -> String:
	return "%s>%s" % [from, to]


## The baby a sheet belongs to: itself if it is one, or the one that grows into
## it. "" if it is in no tree. Of several babies it is the first in TREES, which is
## only a guess for a monster you did not raise: one you did keeps its own root.
static func root_of(sprite: String) -> String:
	if TREES.has(sprite):
		return sprite
	for root: String in TREES:
		for branch: Dictionary in TREES[root]["into"]:
			if branch["sprite"] == sprite:
				return root
	return ""


## Whether this sheet grows into anything: only babies do, for now.
static func grows(sprite: String) -> bool:
	return TREES.has(sprite)


## The branch of a baby's tree that this monster grows into now.
static func pick(root: String, monster: RaisedMonster) -> Dictionary:
	var branches: Array = TREES[root]["into"]
	var fallback: Dictionary = {}
	var best_branch: Dictionary = {}
	var best_value := -INF
	var best_rest := 0.0
	var gains := monster.trained_gains()
	for branch: Dictionary in branches:
		if branch.has("min"):
			var ok: bool = monster.battles >= branch["battles"]
			for stat: String in branch["min"]:
				ok = ok and monster.stats[stat] >= branch["min"][stat]
			if ok:
				return branch
		elif branch.has("top"):
			var value := -INF
			for stat: String in branch["top"]:
				value = maxf(value, gains[stat])
			if value > best_value:
				best_value = value
				best_branch = branch
				best_rest = -INF
				for stat: String in gains:
					if not branch["top"].has(stat):
						best_rest = maxf(best_rest, gains[stat])
		else:
			fallback = branch
	if not best_branch.is_empty() and best_value - best_rest >= RanchData.CLEAR_LEAD:
		return best_branch
	return fallback

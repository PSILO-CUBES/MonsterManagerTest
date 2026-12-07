extends SceneTree
# Real arena duels between stat builds of one species (Fire Dog), to check the formula sweep.
# Not part of run.sh. Run it on the test copy:
#   G --headless --path <copy> --fixed-fps 60 --script <copy>/tests/arena_duel.gd -- quick

const BASE := {"hp": 90.0, "atk": 30.0, "def": 30.0, "speed": 30.0, "int": 30.0, "wis": 30.0, "mp": 30.0}
## Builds for a monster that attacks with INT.
const MAGIC_BUILDS := {
	"spread": {"hp": 28, "int": 28, "wis": 28, "speed": 28},
	"atk-only": {"atk": 65},
	"int-glass": {"int": 65},
	"int+wis+hp": {"hp": 65, "int": 65, "wis": 40, "speed": 25},
	"wis-wall": {"hp": 65, "wis": 65, "int": 35, "speed": 30},
	"mp-caster": {"hp": 45, "int": 55, "mp": 65, "wis": 30},
}
const BUILDS := {
	"spread": {"hp": 28, "atk": 28, "def": 28, "speed": 28},
	"glass": {"atk": 65},
	"atk+spd": {"hp": 45, "atk": 55, "speed": 65},
	"old-best": {"hp": 45, "atk": 65, "def": 25, "speed": 60},
	"tank": {"hp": 65, "def": 65, "atk": 35, "speed": 30},
	"hp+atk+def": {"hp": 65, "atk": 65, "def": 40, "speed": 25},
}
## Two stats at 65 each, so the budgets are equal.
const PAIRS := {
	"hp+def": {"hp": 65, "def": 65},
	"atk+spd": {"atk": 65, "speed": 65},
	"hp+atk": {"hp": 65, "atk": 65},
	"def+spd": {"def": 65, "speed": 65},
}
const MAX_FRAMES := 5400

var arena
var species := "fire_dog"
var builds := BUILDS


func _initialize() -> void:
	_run()


func _stats(points: Dictionary) -> Dictionary:
	var result := {}
	for stat: String in BASE:
		var add: float = points.get(stat, 0.0) * RanchData.POTENTIAL_SCALE.get(stat, 1.0)
		result[stat] = BASE[stat] + add
	return result


func _duel(a: String, b: String, swap := false) -> Dictionary:
	# Shots, clouds and the rest hold on to the last fighters, so they go too.
	for child in arena.units.get_children():
		child.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.controlled = null
	arena.battle_over = false
	await physics_frame
	await process_frame
	var middle: Vector2 = load("res://scripts/arena_floor.gd").CENTER
	var left = arena._spawn_monster(species, 0, middle + Vector2(-200, 0), 1.0, _stats(builds[b if swap else a]))
	var right = arena._spawn_monster(species, 1, middle + Vector2(200, 0), 1.0, _stats(builds[a if swap else b]))
	arena.team.append(left)
	arena.enemies.append(right)
	left.brain = load("res://scripts/brains/enemy_brain.gd").new(arena)
	right.brain = load("res://scripts/brains/enemy_brain.gd").new(arena)
	var frames := 0
	while frames < MAX_FRAMES and not left.is_down() and not right.is_down():
		await physics_frame
		await process_frame
		frames += 1
	var winner := "draw"
	var left_won: bool = right.is_down() and not left.is_down()
	var right_won: bool = left.is_down() and not right.is_down()
	if left_won:
		winner = b if swap else a
	elif right_won:
		winner = a if swap else b
	# Out of time: the one with more of its HP left is ahead, if by a clear margin.
	var share := ""
	if winner == "draw":
		var a_left: float = left.hp / left.max_hp
		var b_left: float = right.hp / right.max_hp
		share = " (HP left %d%% vs %d%%)" % [roundi(a_left * 100.0), roundi(b_left * 100.0)]
		if a_left > b_left + 0.15:
			winner = a + "*"
		elif b_left > a_left + 0.15:
			winner = b + "*"
	return {"winner": winner + share, "seconds": frames / 60.0}


## Three against three: two plain Fire Dogs and one test slot on each side. One side's test
## slot is the build under test, the other's is the spread build.
func _team_fight(subject: String, build: String, on_team_0: bool) -> Dictionary:
	for child in arena.units.get_children():
		child.free()
	arena.shots.clear()
	arena.team.clear()
	arena.enemies.clear()
	arena.controlled = null
	arena.battle_over = false
	await physics_frame
	await process_frame
	var middle: Vector2 = load("res://scripts/arena_floor.gd").CENTER
	var brain = load("res://scripts/brains/enemy_brain.gd")
	var mine: Array = []
	var theirs: Array = []
	for i in 3:
		var y := -120.0 + 120.0 * i
		var species_a := "fire_dog" if i < 2 else subject
		var species_b := "fire_dog" if i < 2 else subject
		var tested: Dictionary = _stats(BUILDS["spread"] if i < 2 else MAGIC_BUILDS[build])
		var plain: Dictionary = _stats(BUILDS["spread"])
		var stats_a: Dictionary = tested if on_team_0 else plain
		var stats_b: Dictionary = plain if on_team_0 else tested
		var a = arena._spawn_monster(species_a, 0, middle + Vector2(-260, y), 1.0, stats_a)
		var b = arena._spawn_monster(species_b, 1, middle + Vector2(260, y), 1.0, stats_b)
		a.brain = brain.new(arena)
		b.brain = brain.new(arena)
		mine.append(a)
		theirs.append(b)
		arena.team.append(a)
		arena.enemies.append(b)
	var frames := 0
	var down := func(group: Array) -> bool: return group.all(func(m) -> bool: return m.is_down())
	while frames < 7200 and not down.call(mine) and not down.call(theirs):
		await physics_frame
		await process_frame
		frames += 1
	var left := func(group: Array) -> float:
		var total := 0.0
		for m in group:
			total += m.hp if not m.is_down() else 0.0
		return total
	var line := ""
	for m in mine + theirs:
		line += " %s/%d:%d" % [m.display_name, m.team, roundi(m.hp)]
	var team_0_won: bool = down.call(theirs) and not down.call(mine)
	var team_1_won: bool = down.call(mine) and not down.call(theirs)
	# What matters is whether the side with the build under test won.
	return {"won": team_0_won if on_team_0 else team_1_won, "lost": team_1_won if on_team_0 else team_0_won,
			"mine": left.call(mine), "theirs": left.call(theirs), "seconds": frames / 60.0}


func _team_run(subject: String) -> void:
	var names: Array = ["spread", "int-glass", "int+wis+hp", "wis-wall", "mp-caster", "atk-only"]
	if OS.get_cmdline_user_args().size() > 2:
		names = [OS.get_cmdline_user_args()[2]]
	for build: String in names:
		var wins := 0
		var losses := 0
		var seconds := 0.0
		var share := 0.0
		for run in 4:
			var result: Dictionary = await _team_fight(subject, build, run % 2 == 0)
			wins += 1 if result["won"] else 0
			losses += 1 if result["lost"] else 0
			seconds += result["seconds"]
			share += result["mine"] / 450.0 if result["won"] else -result["theirs"] / 450.0
		print("TEAM %s slot %s: its side won %d, lost %d of 4 (half on each side), avg %.0f s" % [subject, build, wins, losses, seconds / 4.0])
	print("failures: 0")
	quit(0)


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await process_frame
	if args.size() > 0 and args[0] == "pairs":
		builds = PAIRS
		var names: Array = PAIRS.keys()
		var wins := {}
		for n in names:
			wins[n] = 0
		for i in names.size():
			for j in range(i + 1, names.size()):
				var line := ""
				var a_wins := 0
				for run in 4:
					var result: Dictionary = await _duel(names[i], names[j], run % 2 == 1)
					var who: String = result["winner"].split(" ")[0].trim_suffix("*")
					line += " " + who
					if wins.has(who):
						wins[who] += 1
				print("PAIR %s vs %s: %s" % [names[i], names[j], line])
		print("PAIR wins (of 12 each): ", wins)
		print("failures: 0")
		quit(0)
		return
	if args.size() > 1 and args[0] == "team":
		await _team_run(args[1])
		return
	if args.size() > 0 and args[0] != "quick":
		species = args[0]
		builds = MAGIC_BUILDS
	var names := builds.keys()
	var wins := {}
	for n in names:
		wins[n] = 0
	var total := 0.0
	var count := 0
	for i in names.size():
		for j in range(i + 1, names.size()):
			var result: Dictionary = await _duel(names[i], names[j])
			print("DUEL %s vs %s -> %s in %.0f s" % [names[i], names[j], result["winner"], result["seconds"]])
			total += result["seconds"]
			count += 1
			var who: String = result["winner"].split(" ")[0].trim_suffix("*")
			if wins.has(who):
				wins[who] += 1 if not result["winner"].split(" ")[0].ends_with("*") else 0.5
	print("DUEL wins: ", wins)
	print("DUEL average length: %.0f s" % (total / maxf(count, 1)))
	print("failures: 0")
	quit(0)

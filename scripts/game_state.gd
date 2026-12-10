extends Node
## Autoload "Game": everything that must survive changing scenes.

## Emitted when stations are placed, moved or stored.
signal layout_changed
## Emitted the first time you achieve something, a key of AchievementData.ACHIEVEMENTS.
signal achieved(id: String)

## Where choices that last after the game is closed are kept.
const SETTINGS_PATH := "user://settings.cfg"
## Where your gems, achievements, skins and what you have found out about monsters
## are kept. A new ranch does not touch them.
const COLLECTION_PATH := "user://collection.cfg"

var monsters: Array[RaisedMonster] = []
## The one that goes hunting with you, picked on the globe. Not kept between sessions.
var companion: RaisedMonster = null
## What the evolution tree shows: the sheets of evolutions you have seen, and of
## those with a hint, and those whose exact conditions you know (see evolution_data.gd).
var evolution_seen := {}
var evolution_hinted := {}
var evolution_known := {}
## Sheets you have only seen, hunting or in a fight: the Monstropedia half shows them.
var evolution_spotted := {}
## What you have done so far, for the achievements. Kept like them, through a new ranch:
## "caught" (sprite -> stage), "places" (hunting grounds visited), and the counts
## "wins", "evolved" and "reborn".
var progress := {}
## The evolutions that have happened on your ranch, by EvolutionData.route_key: a
## monster that several babies grow into has a way there from each to find.
var evolution_routes := {}
## Debug menu: the Monstropedia shows everything, without touching what you have found.
var reveal_evolutions := false
## Debug: credits that never run out (topped up every frame), kept out of saves.
var infinite_credits := false
## Stations on the ranch: station id -> anchor tile. The rest are in storage.
var stations := {}
## Which controls you fight with: WASD, otherwise MOBA. Change it with
## choose_controls, which remembers it.
var wasd_controls := false
## Seconds the ranch's clock has run since the eggs arrived.
var ranch_seconds := 0.0
## How many times faster the ranch clock runs, 1 to 4.
var time_speed := 1
## What challenge battles pay and give: credits, the medals won (by challenge id), and
## your trainer rank.
var money := 0
var medals := {}
## Whether you have won the championship.
var champion := false
var rank := 0:
	set(value):
		rank = value
		refresh_rank()
## The challenge battles (by id) you have ticked in the calendar, to see them come up.
var tracked := {}
## Stations you have bought (placed or in storage), and the food and medicine left.
var owned: Array[String] = []
var stock := {}
## Ranch upgrades you have bought, keys of RanchData.UPGRADES. They work at once.
var upgrades: Array[String] = []
## Modules you have bought, and the one in each socket ("" for an empty one).
var modules: Array[String] = []
var sockets: Array[String] = []
## Hunting gear you have, keys of HuntData.GEAR, what hangs on your tool belt (one
## for each kind), and the sleep bait left.
var gear: Array[String] = []
var belt := {}
var sleep_bait := 0
## The skins of the hub island and the battle arena, keys of ThemeData.SKINS.
var island_theme := "sky_garden"
var arena_theme := "sky_garden"
## Gems, what you have achieved, and the hub island's skins you have.
var gems := 0
var achievements: Array[String] = []
var skins: Array[String] = []


## Where the ranch and how far you have got are kept. Opened when the game starts,
## written every few seconds and whenever something is bought or built.
const RANCH_PATH := "user://ranch.save"
const SAVE_VERSION := 3
const SAVE_EVERY := 10.0
## What of this script goes into the save: add a variable here (medals and rank
## already do) and it is kept. One an older save lacks keeps its start value.
const SAVED: Array[String] = ["ranch_seconds", "time_speed", "money", "medals", "rank", "tracked", "owned",
		"stock", "upgrades", "modules", "sockets", "gear", "belt", "sleep_bait", "stations",
		"arena_theme", "champion"]

## True when playing from the editor, false in an exported release: no debug menu or
## debug keys there, a start menu, and one reset. Set it to false to try the release.
var dev := OS.is_debug_build()
## Whether there was a ranch to open when the game started.
var had_save := false
## Off while testing something that must not touch the file.
var saving := true
var _since_save := 0.0
var _dirty := false
var _review_in := 0.0


func _ready() -> void:
	_load_settings()
	_load_collection()
	had_save = load_ranch()
	if not had_save:
		new_ranch()
		# In a release nothing is written until Play, so that closing the start menu
		# does not leave a ranch to continue.
		saving = dev
	layout_changed.connect(func() -> void: _dirty = true)
	get_tree().auto_accept_quit = false


func _process(delta: float) -> void:
	if infinite_credits:
		money = maxi(money, 999999)
	_review_in -= delta
	if _review_in <= 0.0:
		_review_in = 2.0
		review_achievements()
	_since_save += delta
	if _since_save >= (2.0 if _dirty else SAVE_EVERY):
		save_ranch()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_ranch()
		get_tree().quit()


## Picked in the battle menu.
func choose_controls(wasd: bool) -> void:
	if wasd == wasd_controls:
		return
	wasd_controls = wasd
	var file := ConfigFile.new()
	file.set_value("battle", "wasd_controls", wasd)
	var error := file.save(SETTINGS_PATH)
	if error != OK:
		push_warning("[Game] could not save the control choice: %s" % error_string(error))


func _load_settings() -> void:
	var file := ConfigFile.new()
	# No file yet means nothing has been chosen.
	if file.load(SETTINGS_PATH) == OK:
		wasd_controls = file.get_value("battle", "wasd_controls", false)


## Ticks a challenge battle in the calendar, or takes the tick off.
func toggle_track(id: String) -> void:
	if tracked.has(id):
		tracked.erase(id)
	else:
		tracked[id] = true


## The day you are on, starting at 1.
func day() -> int:
	return int(ranch_seconds / RanchData.DAY_SECONDS) + 1


## Seconds until the next day starts.
func day_time_left() -> float:
	return RanchData.DAY_SECONDS - fmod(ranch_seconds, RanchData.DAY_SECONDS)


## Fresh start: eggs on the central platform, the first stations around it.
func new_ranch() -> void:
	ranch_seconds = 0.0
	time_speed = 1
	money = RanchData.START_MONEY
	medals.clear()
	tracked.clear()
	rank = 0
	champion = false
	owned.assign(RanchData.START_STATIONS.keys())
	stock = RanchData.START_STOCK.duplicate()
	modules.clear()
	upgrades.clear()
	gear.assign(HuntData.START_BELT.values())
	belt = HuntData.START_BELT.duplicate()
	sleep_bait = 0
	sockets.resize(ModuleData.SOCKETS)
	sockets.fill("")
	stations.assign(RanchData.START_STATIONS)
	monsters.clear()
	# The middle of the platform is the middle of the ranch, at the origin.
	for i in RanchData.STARTERS.size():
		var monster := RaisedMonster.create_egg(RanchData.STARTERS[i])
		# Spread them in a circle, the first one in front of the middle.
		var angle := PI / 2.0 + TAU * i / RanchData.STARTERS.size()
		monster.position = Vector2.from_angle(angle) * 92.0
		monsters.append(monster)
	print("[Game] new ranch with %d eggs" % monsters.size())
	layout_changed.emit()


## What all your monsters weigh together. More than RanchData.ROOM after evolving
## past it.
func room_used() -> int:
	var used := 0
	for monster in monsters:
		used += RanchData.WEIGHTS[monster.stage]
	return used


## Whether you can take in another monster of this stage.
func has_room(stage := "baby") -> bool:
	return room_used() + RanchData.WEIGHTS[stage] <= RanchData.ROOM


# --- Stations ---

## The tiles a station would cover if anchored on a given tile.
func cells_at(station_id: String, anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset: Vector2i in RanchData.STATIONS[station_id]["shape"]:
		cells.append(anchor + offset)
	return cells


## The tiles a placed station covers (none if it is in storage).
func station_cells(station_id: String) -> Array[Vector2i]:
	if not is_placed(station_id):
		return []
	return cells_at(station_id, stations[station_id])


## The station covering a tile, or "" if there is none.
func station_at(hex: Vector2i) -> String:
	for station_id: String in stations:
		if station_cells(station_id).any(func(cell: Vector2i) -> bool:
				return HexGrid.wrap_hex(cell) == HexGrid.wrap_hex(hex)):
			return station_id
	return ""


func is_placed(station_id: String) -> bool:
	return stations.has(station_id)


func stored_stations() -> Array[String]:
	var stored: Array[String] = []
	for station_id in owned:
		if not is_placed(station_id):
			stored.append(station_id)
	return stored


func fits_grid(station_id: String, anchor: Vector2i) -> bool:
	return cells_at(station_id, anchor).all(HexGrid.is_on_ranch)


## Why a station cannot go there, or "" if it can.
func placement_problem(station_id: String, anchor: Vector2i) -> String:
	if not fits_grid(station_id, anchor):
		return "It does not fit there."
	for hex in cells_at(station_id, anchor):
		if HexGrid.is_platform(hex):
			return "Nothing can be built on the central platform."
		var other := station_at(hex)
		if other != "" and other != station_id:
			return "The %s is in the way." % RanchData.STATIONS[other]["name"]
	return ""


## Where a dragged station would land for a cursor position: the anchor tile,
## or null if the cursor is off the ranch. `grab` is the offset of the tile it
## was picked up by, so a placed station does not jump when you start dragging.
func snap_anchor(station_id: String, point: Vector2, grab: Variant = null) -> Variant:
	var under := HexGrid.from_world(point)
	if not HexGrid.is_on_ranch(under):
		return null
	if grab != null and (placement_problem(station_id, under - grab) == ""
			or not station_at(under) in ["", station_id] and can_place(station_id, under - grab)):
		return HexGrid.wrap_hex(under - grab)
	# Otherwise try every way of putting one of its tiles under the cursor and
	# take the most centred one, preferring spots where it is allowed.
	var best: Variant = null
	var best_score := INF
	for offset: Vector2i in RanchData.STATIONS[station_id]["shape"]:
		var anchor := HexGrid.wrap_hex(under - offset)
		if not fits_grid(station_id, anchor):
			continue
		var middle := Vector2.ZERO
		for hex in cells_at(station_id, anchor):
			middle += HexGrid.to_world(hex)
		middle /= RanchData.STATIONS[station_id]["shape"].size()
		var score := HexGrid.nearest_copy(middle, point).distance_to(point)
		if placement_problem(station_id, anchor) != "":
			# A free spot first, then a swap, then a refusal.
			score += 50000.0 if can_place(station_id, anchor) else 100000.0
		if score < best_score:
			best_score = score
			best = anchor
	return best


## What gives way when a station is put on top of another: {"other", "to"}, where
## "to" is the other one's new anchor, or null for back to the tray. Empty if no
## swap is possible. Only one other station can be in the way.
func swap_plan(station_id: String, anchor: Vector2i) -> Dictionary:
	if not fits_grid(station_id, anchor):
		return {}
	var others := {}
	for hex in cells_at(station_id, anchor):
		if HexGrid.is_platform(hex):
			return {}
		var found := station_at(hex)
		if found != "" and found != station_id:
			others[found] = true
	if others.size() != 1:
		return {}
	var other: String = others.keys()[0]
	# One from the tray takes the place of the other, which goes to the tray.
	if not is_placed(station_id):
		return {"other": other, "to": null}
	# Two placed ones trade places: the other must fit where this one was.
	var before := stations.duplicate()
	var spots: Array[Vector2i] = [stations[station_id]]
	for hex in station_cells(station_id):
		for offset: Vector2i in RanchData.STATIONS[other]["shape"]:
			spots.append(HexGrid.wrap_hex(hex - offset))
	stations.erase(other)
	stations[station_id] = anchor
	var plan := {}
	for spot in spots:
		if placement_problem(other, spot) == "":
			plan = {"other": other, "to": spot}
			break
	stations.assign(before)
	return plan


func can_place(station_id: String, anchor: Vector2i) -> bool:
	return placement_problem(station_id, anchor) == "" or not swap_plan(station_id, anchor).is_empty()


## Puts a station on the ranch, from storage or from another spot, swapping with
## a station in the way. Returns false if it cannot go there.
func place_station(station_id: String, anchor: Vector2i) -> bool:
	var problem := placement_problem(station_id, anchor)
	var swap := {} if problem == "" else swap_plan(station_id, anchor)
	if problem != "" and swap.is_empty():
		print("[Build] %s refused at %s: %s" % [station_id, anchor, problem])
		return false
	if stations.get(station_id) == anchor:
		return true
	if not swap.is_empty():
		if swap["to"] == null:
			stations.erase(swap["other"])
		else:
			stations[swap["other"]] = swap["to"]
	stations[station_id] = anchor
	print("[Build] %s placed at %s (%d placed)" % [station_id, anchor, stations.size()])
	_release_displaced()
	layout_changed.emit()
	return true


func store_station(station_id: String) -> void:
	if not is_placed(station_id):
		return
	stations.erase(station_id)
	print("[Build] %s stored (%d placed)" % [station_id, stations.size()])
	_release_displaced()
	layout_changed.emit()


## Monsters whose station moved away are left standing where they were.
func _release_displaced() -> void:
	for monster in monsters:
		if monster.in_station() and stations.get(monster.station_id) != monster.station_anchor:
			monster.leave_station()


## The monsters inside a station.
func occupants(station_id: String) -> Array[RaisedMonster]:
	var inside: Array[RaisedMonster] = []
	for monster in monsters:
		if monster.station_id == station_id:
			inside.append(monster)
	return inside


## A spot in a station near the wanted one that keeps clear of the other
## monsters inside. Falls back to the roomiest spot there is.
func free_spot(station_id: String, wanted: Vector2, monster: RaisedMonster) -> Vector2:
	var cells := station_cells(station_id)
	var candidates: Array[Vector2] = []
	if station_at(HexGrid.from_world(wanted)) == station_id:
		candidates.append(wanted)
	for hex in cells:
		var center := HexGrid.to_world(hex)
		candidates.append(center)
		for reach: float in [0.4, 0.56]:
			for i in 6:
				var offset := Vector2.from_angle(TAU * i / 6.0) * RanchData.HEX_RADIUS * reach
				candidates.append(center + offset * Vector2(1.0, RanchData.TILT))
	var best := wanted
	var best_score := -INF
	for spot in candidates:
		var clearance := RanchData.PERSONAL_SPACE
		for other in occupants(station_id):
			if other != monster:
				clearance = minf(clearance, other.position.distance_to(spot))
		# Room matters most; after that, stay close to the wanted spot.
		var score := clearance * 1000.0 - spot.distance_to(wanted)
		if score > best_score:
			best_score = score
			best = spot
	return best


## Why this monster cannot use a station, or "" if it can.
func refusal(monster: RaisedMonster, station_id: String) -> String:
	if not monster.hatched:
		return "Eggs cannot use stations"
	var heals: bool = RanchData.STATIONS[station_id].has("rest")
	if monster.injured and not heals:
		return "%s is too hurt to train" % monster.display_name()
	return ""


# --- Challenges ---

## The trainer rank in force: the one picked in the debug menu, if any.
func effective_rank() -> int:
	if HuntData.emulated_rank >= 0:
		return HuntData.emulated_rank
	return maxi(rank, ChallengeData.TITLE_MEDALS.size()) if HuntData.ignore_rank else rank


## Sizes the ranch for the rank in force. Call it when the rank or the debug rank changes.
func refresh_rank() -> void:
	RanchData.open_rank = effective_rank()
	layout_changed.emit()


## The challenge battles held today.
func challenges_today() -> Array[Dictionary]:
	var current := effective_rank()
	return ChallengeData.on(day()).filter(func(c: Dictionary) -> bool: return not ChallengeData.hidden(c, current))


## Whether a league fight is waiting for you: a qualification, or the championship you
## have yet to win.
func league_ready() -> bool:
	var current := effective_rank()
	if ChallengeData.qualify_refusal(current, medals.size()) == "":
		return true
	return ChallengeData.final_refusal(current) == "" and not champion


## Why a challenge cannot be entered, or "" if it can.
func challenge_refusal(challenge: Dictionary) -> String:
	return ChallengeData.refusal(challenge, effective_rank(), medals.size())


# --- Shop ---

## The level 1 station a level 2 one upgrades, or "" for a level 1 station.
func upgrade_of(station_id: String) -> String:
	return RanchData.STATIONS[station_id].get("theme", "")


## Whether the shop has it for sale: not owned yet, and an upgrade only once you
## have the station it upgrades.
func for_sale(station_id: String) -> bool:
	if owned.has(station_id) or RanchData.STATION_RANKS.get(station_id, 0) > effective_rank():
		return false
	var base := upgrade_of(station_id)
	return base == "" or owned.has(base)


## Why a station cannot be bought, or "" if it can.
func buy_problem(station_id: String) -> String:
	if money < RanchData.STATION_PRICES[station_id]:
		return "Not enough credits"
	return ""


## Buys a station. A level 2 one is a station of its own: the level 1 stays.
func buy_station(station_id: String) -> bool:
	if not for_sale(station_id) or buy_problem(station_id) != "":
		return false
	money -= RanchData.STATION_PRICES[station_id]
	owned.append(station_id)
	print("[Shop] bought %s, %d credits left" % [station_id, money])
	# Paint its room now, so its first ghost in build mode does not stall.
	Transition.warm("room " + station_id, func() -> void:
		RoomPainter.room(RanchData.theme_of(station_id), RanchData.STATIONS[station_id]["shape"]))
	layout_changed.emit()
	return true


## Buys one piece of food or medicine.
func buy_supply(kind: String) -> bool:
	if money < RanchData.SUPPLY_PRICES[kind]:
		return false
	money -= RanchData.SUPPLY_PRICES[kind]
	stock[kind] += 1
	layout_changed.emit()
	return true


## Uses up one piece of food or medicine. False if there is none.
func use_supply(kind: String) -> bool:
	if stock[kind] <= 0:
		return false
	stock[kind] -= 1
	layout_changed.emit()
	return true


## Buys a ranch upgrade.
func buy_upgrade(id: String) -> bool:
	var price: int = RanchData.UPGRADES[id]["price"]
	if upgrades.has(id) or money < price or not HuntData.open(RanchData.UPGRADES[id], effective_rank()):
		return false
	money -= price
	upgrades.append(id)
	print("[Shop] bought %s, %d credits left" % [id, money])
	layout_changed.emit()
	return true


## Buys a module. It still has to be plugged in to work.
func buy_module(id: String) -> bool:
	var price: int = ModuleData.MODULES[id]["price"]
	if modules.has(id) or money < price or not HuntData.open(ModuleData.MODULES[id], effective_rank()):
		return false
	money -= price
	modules.append(id)
	print("[Shop] bought %s, %d credits left" % [id, money])
	layout_changed.emit()
	return true


## Buys hunting gear. A better rope, cage or bait goes straight on the belt; bait
## that gets used up comes in packs and only goes on when you put it there.
## How many times as likely rare finds are with the bait on the belt.
func hunt_luck() -> float:
	return float(HuntData.GEAR[belt["bait"]].get("luck", 1.0))


func buy_gear(id: String) -> bool:
	var item: Dictionary = HuntData.GEAR[id]
	var pack: int = item.get("pack", 0)
	if (pack == 0 and gear.has(id)) or money < item["price"] or not HuntData.open(item, effective_rank()):
		return false
	money -= item["price"]
	if not gear.has(id):
		gear.append(id)
	if pack > 0:
		sleep_bait += pack
	else:
		belt[item["kind"]] = id
	print("[Shop] bought %s, %d credits left" % [id, money])
	layout_changed.emit()
	return true


# --- Saving ---

## Writes the ranch: the things of SAVED, and every monster.
func save_ranch() -> void:
	_since_save = 0.0
	_dirty = false
	if not saving:
		return
	var data := {"version": SAVE_VERSION, "monsters": monsters.map(
			func(m: RaisedMonster) -> Dictionary: return m.to_save())}
	for name: String in SAVED:
		var value: Variant = get(name)
		data[name] = value.duplicate() if value is Array or value is Dictionary else value
	# Written beside it and then moved over, so that a crash cannot leave half a file.
	var temp := RANCH_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("[Game] could not save the ranch: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var(data)
	file.close()
	DirAccess.rename_absolute(temp, RANCH_PATH)


## Opens the saved ranch. False if there is none, or it could not be read (that file
## is kept as ranch.save.bad).
func load_ranch() -> bool:
	if not FileAccess.file_exists(RANCH_PATH):
		return false
	var file := FileAccess.open(RANCH_PATH, FileAccess.READ)
	var data: Variant = file.get_var() if file != null else null
	if file != null:
		file.close()
	if not data is Dictionary or not data.has("monsters"):
		push_warning("[Game] the saved ranch could not be read, starting over")
		DirAccess.rename_absolute(RANCH_PATH, RANCH_PATH + ".bad")
		return false
	new_ranch()
	for name: String in SAVED:
		if not data.has(name):
			continue
		var now: Variant = get(name)
		if now is Array or now is Dictionary:
			now.assign(data[name])
		else:
			set(name, data[name])
	# Versions 2 and 3 each moved the platform one column to the right.
	var moved := 3 - int(data.get("version", 1))
	if moved > 0:
		for station_id: String in stations:
			stations[station_id] += Vector2i(moved, 0)
	monsters.clear()
	for saved: Dictionary in data["monsters"]:
		monsters.append(RaisedMonster.from_save(saved))
	# A station whose shape changed since the save may no longer fit: back in the tray.
	for station_id: String in stations.keys():
		if placement_problem(station_id, stations[station_id]) != "":
			stations.erase(station_id)
	_release_displaced()
	print("[Game] opened the saved ranch: day %d, %d monsters" % [day(), monsters.size()])
	layout_changed.emit()
	return true


## Starts over with a fresh ranch and forgets the saved one. Gems, skins, achievements
## and what you found out about monsters stay, unless `everything`.
func reset(everything := false) -> void:
	new_ranch()
	if everything:
		reset_collection()
	save_ranch()


# --- Monstropedia ---

## Call it when a monster you do not have is on screen, in a hunt or a fight.
func spot(sprite: String) -> void:
	if evolution_spotted.has(sprite) or evolution_seen.has(sprite):
		return
	evolution_spotted[sprite] = true
	_dirty = true
	save_collection()


## Call it for any monster of yours, with what it just grew from if it evolved. What
## you find out is yours for good.
func remember(sprite: String, from := "") -> void:
	var route := "" if from == "" else EvolutionData.route_key(from, sprite)
	if evolution_seen.has(sprite) and (route == "" or evolution_routes.has(route)):
		return
	evolution_seen[sprite] = true
	if route != "":
		evolution_seen[from] = true
		evolution_routes[route] = true
	save_collection()


# --- Achievements ---

## Counts one more of something you did, such as "wins".
func count(what: String) -> void:
	progress[what] = progress.get(what, 0) + 1
	review_achievements()


## Notes a monster caught in the wild, by sheet and stage.
func note_catch(sprite: String, stage: String) -> void:
	var caught: Dictionary = progress.get("caught", {})
	caught[sprite] = stage
	progress["caught"] = caught
	review_achievements()


func note_place(id: String) -> void:
	var places: Dictionary = progress.get("places", {})
	places[id] = true
	progress["places"] = places
	review_achievements()


## Gives every achievement whose condition has come true.
func review_achievements() -> void:
	for id: String in AchievementData.ACHIEVEMENTS:
		if not achievements.has(id) and achievement_met(id):
			achieve(id)


## Whether training has taken one of its stats as far as its potential allows.
func _at_a_limit(monster: RaisedMonster) -> bool:
	if not monster.hatched:
		return false
	for stat: String in MonsterData.STAT_NAMES:
		var most := RanchData.stat_range(stat, monster.stage_stats[stat], monster.stage).y
		if monster.stats[stat] > monster.stage_stats[stat] and monster.stats[stat] >= most:
			return true
	return false


func achievement_met(id: String) -> bool:
	var caught: Dictionary = progress.get("caught", {})
	match id:
		"ball_100":
			return progress.get("ball_best", 0) >= 100
		"hatch_egg":
			return monsters.any(func(m: RaisedMonster) -> bool: return m.hatched)
		"evolve_first":
			return progress.get("evolved", 0) > 0
		"reborn_first":
			return progress.get("reborn", 0) > 0
		"starter_all":
			return EvolutionData.TREES["zygot"]["into"].all(func(branch: Dictionary) -> bool:
					return evolution_routes.has(EvolutionData.route_key("zygot", branch["sprite"])))
		"stage_challenger", "stage_veteran", "stage_legend":
			var stage: String = {"stage_challenger": "challenger", "stage_veteran": "master",
					"stage_legend": "legend"}[id]
			return monsters.any(func(m: RaisedMonster) -> bool: return m.stage == stage)
		"stat_limit":
			return monsters.any(_at_a_limit)
		"ranch_full":
			return not has_room("baby")
		"first_catch":
			return not caught.is_empty()
		"all_babies":
			return EvolutionData.TREES.keys().all(func(sprite: String) -> bool: return caught.has(sprite))
		"rare_catch":
			return caught.has("glow") or caught.has("zygot")
		"challenger_catch":
			return caught.values().has("challenger")
		"all_places":
			return progress.get("places", {}).size() >= HuntData.NODES.size()
		"first_win":
			return progress.get("wins", 0) > 0
		"first_medal":
			return medals.size() >= 1
		"five_medals":
			return medals.size() >= 5
		"rank_up":
			return rank >= 1
		"champion":
			return champion
		"dex_25":
			return evolution_seen.size() >= 25
		"dex_50":
			return evolution_seen.size() >= 50
		"dex_all":
			return evolution_seen.size() >= AchievementData.monster_total()
	return false


# --- Gems ---

## Call it whenever the thing happens: only the first time counts.
func achieve(id: String) -> void:
	if achievements.has(id):
		return
	achievements.append(id)
	gems += AchievementData.ACHIEVEMENTS[id]["gems"]
	save_collection()
	print("[Game] achieved %s, %d gems" % [id, gems])
	achieved.emit(id)


## Buys a skin of the hub island. It still has to be put on.
func buy_skin(theme_id: String) -> bool:
	var price: int = ThemeData.SKIN_PRICES[theme_id]
	if skins.has(theme_id) or gems < price:
		return false
	gems -= price
	skins.append(theme_id)
	save_collection()
	print("[Shop] bought skin %s, %d gems left" % [theme_id, gems])
	return true


func save_collection() -> void:
	var file := ConfigFile.new()
	file.set_value("collection", "gems", gems)
	file.set_value("collection", "achievements", achievements)
	file.set_value("collection", "skins", skins)
	file.set_value("collection", "evolution_seen", evolution_seen)
	file.set_value("collection", "evolution_hinted", evolution_hinted)
	file.set_value("collection", "evolution_known", evolution_known)
	file.set_value("collection", "evolution_spotted", evolution_spotted)
	file.set_value("collection", "progress", progress)
	file.set_value("collection", "evolution_routes", evolution_routes)
	file.set_value("collection", "island_theme", island_theme)
	var error := file.save(COLLECTION_PATH)
	if error != OK:
		push_warning("[Game] could not save the gems and skins: %s" % error_string(error))


## For testing: no gems, achievements, bought skins or monster info.
func reset_collection() -> void:
	evolution_seen.clear()
	evolution_hinted.clear()
	evolution_known.clear()
	evolution_spotted.clear()
	evolution_routes.clear()
	progress.clear()
	gems = 0
	achievements.clear()
	skins.assign(_free_skins())
	island_theme = "sky_garden"
	save_collection()


func _load_collection() -> void:
	var file := ConfigFile.new()
	# No file yet leaves everything as it is at the start.
	file.load(COLLECTION_PATH)
	gems = file.get_value("collection", "gems", 0)
	achievements.assign(file.get_value("collection", "achievements", []))
	skins.assign(file.get_value("collection", "skins", []))
	evolution_seen = file.get_value("collection", "evolution_seen", {})
	evolution_hinted = file.get_value("collection", "evolution_hinted", {})
	evolution_known = file.get_value("collection", "evolution_known", {})
	evolution_spotted = file.get_value("collection", "evolution_spotted", {})
	progress = file.get_value("collection", "progress", {})
	evolution_routes = file.get_value("collection", "evolution_routes", {})
	for theme_id: String in _free_skins():
		if not skins.has(theme_id):
			skins.append(theme_id)
	var worn: String = file.get_value("collection", "island_theme", island_theme)
	if skins.has(worn) and ThemeData.SKINS.has(worn):
		island_theme = worn


func _free_skins() -> Array:
	return ThemeData.SKIN_PRICES.keys().filter(
			func(id: String) -> bool: return ThemeData.SKIN_PRICES[id] == 0)


# --- Tool belt ---

## What you can hang in a socket of the belt. What you started with is left out
## once you have something better.
func gear_for(kind: String) -> Array[String]:
	var all: Array[String] = gear.filter(func(id: String) -> bool:
		return HuntData.GEAR[id]["kind"] == kind)
	var better := all.any(func(id: String) -> bool:
		return HuntData.GEAR[id].has("price") and not HuntData.GEAR[id].has("pack"))
	return all.filter(func(id: String) -> bool: return not better or HuntData.GEAR[id].has("price"))


func equip(id: String) -> void:
	if gear.has(id):
		belt[HuntData.GEAR[id]["kind"]] = id
		print("[Belt] %s" % [belt])


# --- Modules ---

## Puts a module you own in a socket. One already there goes to the socket this one
## came from, or comes out.
func plug(id: String, socket: int) -> void:
	if not modules.has(id):
		return
	var from := sockets.find(id)
	if from >= 0:
		sockets[from] = sockets[socket]
	sockets[socket] = id
	print("[Modules] %s" % [sockets])


func unplug(id: String) -> void:
	var from := sockets.find(id)
	if from >= 0:
		sockets[from] = ""
		print("[Modules] %s" % [sockets])


## Whether a plugged in module has this, such as "reads" with "hp".
func has_module(key: String, value: String) -> bool:
	return sockets.any(func(id: String) -> bool:
		return id != "" and ModuleData.MODULES[id].get(key, "") == value)


## Pays out a won challenge, and returns what you got for the screen.
func win_challenge(challenge: Dictionary) -> String:
	var payout := ChallengeData.reward(challenge)
	money += payout
	var got := "%d credits" % payout
	if challenge.get("qualify", false):
		rank = mini(rank + 1, ChallengeData.QUALIFIERS.size())
		return "%s. Rank up!" % got
	if challenge.get("final", -1) == ChallengeData.FINALS.size() - 1:
		champion = true
		achieve("champion")
		return "You are the champion!"
	if challenge.has("medal") and not medals.has(challenge["id"]):
		medals[challenge["id"]] = true
		got += " and the %s" % challenge["medal"]
	return got

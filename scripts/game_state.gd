extends Node
## Autoload "Game": everything that must survive changing scenes.

## Emitted when stations are placed, moved or stored.
signal layout_changed
## Emitted the first time you achieve something, a key of AchievementData.ACHIEVEMENTS.
signal achieved(id: String)

## Where choices that last after the game is closed are kept.
const SETTINGS_PATH := "user://settings.cfg"
## Where your gems, achievements and skins are kept. A new ranch does not touch them.
const COLLECTION_PATH := "user://collection.cfg"

var monsters: Array[RaisedMonster] = []
## What the evolution tree shows: the sheets of evolutions you have seen, and of
## those with a hint, and those whose exact conditions you know (see evolution_data.gd).
var evolution_seen := {}
var evolution_hinted := {}
var evolution_known := {}
## The evolutions that have happened on your ranch, by EvolutionData.route_key: a
## monster that several babies grow into has a way there from each to find.
var evolution_routes := {}
## Debug menu: the Monstropedia shows everything, without touching what you have found.
var reveal_evolutions := false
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
var rank := 0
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


func _ready() -> void:
	_load_settings()
	_load_collection()
	new_ranch()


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
	money = 0
	medals.clear()
	rank = 0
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
	evolution_seen.clear()
	evolution_hinted.clear()
	evolution_known.clear()
	evolution_routes.clear()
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
		if station_cells(station_id).has(hex):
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
	if not is_placed(station_id) and stations.size() >= RanchData.STATION_LIMIT:
		return "The ranch is full (%d). Store a station first." % RanchData.STATION_LIMIT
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
	if grab != null and fits_grid(station_id, under - grab):
		return under - grab
	# Otherwise try every way of putting one of its tiles under the cursor and
	# take the most centred one, preferring spots where it is allowed.
	var best: Variant = null
	var best_score := INF
	for offset: Vector2i in RanchData.STATIONS[station_id]["shape"]:
		var anchor := under - offset
		if not fits_grid(station_id, anchor):
			continue
		var middle := Vector2.ZERO
		for hex in cells_at(station_id, anchor):
			middle += HexGrid.to_world(hex)
		middle /= RanchData.STATIONS[station_id]["shape"].size()
		var score := middle.distance_to(point)
		if placement_problem(station_id, anchor) != "":
			score += 100000.0
		if score < best_score:
			best_score = score
			best = anchor
	return best


## Puts a station on the ranch, from storage or from another spot. Returns
## false if it cannot go there.
func place_station(station_id: String, anchor: Vector2i) -> bool:
	var problem := placement_problem(station_id, anchor)
	if problem != "":
		print("[Build] %s refused at %s: %s" % [station_id, anchor, problem])
		return false
	if stations.get(station_id) == anchor:
		return true
	stations[station_id] = anchor
	print("[Build] %s placed at %s (%d/%d)" % [
			station_id, anchor, stations.size(), RanchData.STATION_LIMIT])
	_release_displaced()
	layout_changed.emit()
	return true


func store_station(station_id: String) -> void:
	if not is_placed(station_id):
		return
	stations.erase(station_id)
	print("[Build] %s stored (%d/%d)" % [station_id, stations.size(), RanchData.STATION_LIMIT])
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
	if cells.has(HexGrid.from_world(wanted)):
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

## The challenge battles held today.
func challenges_today() -> Array[Dictionary]:
	return ChallengeData.on(day())


## Why a challenge cannot be entered, or "" if it can.
func challenge_refusal(challenge: Dictionary) -> String:
	return ChallengeData.refusal(challenge, rank, medals.size())


# --- Shop ---

## The level 1 station a level 2 one upgrades, or "" for a level 1 station.
func upgrade_of(station_id: String) -> String:
	return RanchData.STATIONS[station_id].get("theme", "")


## Whether the shop has it for sale: not owned yet, and an upgrade only once you
## have the station it upgrades.
func for_sale(station_id: String) -> bool:
	if owned.has(station_id):
		return false
	var base := upgrade_of(station_id)
	return base == "" or owned.has(base)


## Why a station cannot be bought, or "" if it can.
func buy_problem(station_id: String) -> String:
	if money < RanchData.STATION_PRICES[station_id]:
		return "Not enough credits"
	return ""


## Buys a station. An upgrade takes the place of the level 1 station, which is
## given up (taken off the ranch first if it was placed).
func buy_station(station_id: String) -> bool:
	if not for_sale(station_id) or buy_problem(station_id) != "":
		return false
	money -= RanchData.STATION_PRICES[station_id]
	var base := upgrade_of(station_id)
	if base != "":
		store_station(base)
		owned.erase(base)
	owned.append(station_id)
	print("[Shop] bought %s, %d credits left" % [station_id, money])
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
	if upgrades.has(id) or money < price:
		return false
	money -= price
	upgrades.append(id)
	print("[Shop] bought %s, %d credits left" % [id, money])
	layout_changed.emit()
	return true


## Buys a module. It still has to be plugged in to work.
func buy_module(id: String) -> bool:
	var price: int = ModuleData.MODULES[id]["price"]
	if modules.has(id) or money < price:
		return false
	money -= price
	modules.append(id)
	print("[Shop] bought %s, %d credits left" % [id, money])
	layout_changed.emit()
	return true


## Buys hunting gear. A better rope, cage or bait goes straight on the belt; bait
## that gets used up comes in packs and only goes on when you put it there.
func buy_gear(id: String) -> bool:
	var item: Dictionary = HuntData.GEAR[id]
	var pack: int = item.get("pack", 0)
	if (pack == 0 and gear.has(id)) or money < item["price"]:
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
	file.set_value("collection", "island_theme", island_theme)
	var error := file.save(COLLECTION_PATH)
	if error != OK:
		push_warning("[Game] could not save the gems and skins: %s" % error_string(error))


## For testing: no gems, achievements or bought skins.
func reset_collection() -> void:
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
	money += challenge["money"]
	var got := "%d credits" % challenge["money"]
	if challenge.get("title", false):
		rank += 1
		return "%s. Rank up!" % got
	if challenge.has("medal") and not medals.has(challenge["id"]):
		medals[challenge["id"]] = true
		got += " and the %s" % challenge["medal"]
	return got

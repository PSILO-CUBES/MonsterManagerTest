class_name MonsterCard
extends Control
## The hover panel, laid out like a handheld monster raiser's status screen:
## what it is doing on top, its portrait beside its stats and its name below.
## It also describes stations.
##
## Rows that the station under (or around) the monster raises light up gold, and
## the ones it lowers red.

const CREATURE := preload("res://scenes/creature_view.tscn")
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

const WIDTH := 381.0
const PAD := 9.0
const GAP := 6.0
const HEADER_HEIGHT := 36.0
const PORTRAIT_WIDTH := 141.0
const ROW_HEIGHT := 30.0
const ROW_STEP := 33.0
const MIDDLE_HEIGHT := 228.0
const NAME_HEIGHT := 39.0
## The most screen pixels a monster takes up in its portrait, and the most one
## of its art pixels is enlarged to.
const PORTRAIT_ROOM := Vector2(129.0, 144.0)
const PORTRAIT_PIXEL := 5
## The least, for the biggest monsters.
const PORTRAIT_SMALLEST := 2
## The station pictures that are not the station's first prop.
const STATION_PICTURES := {"track": "flag", "nest": "nest", "post": "post", "pool": "float",
		"log": "logs", "garden": "lantern", "spar": "book_stack", "shrine": "shrine", "clinic": "bed"}

const WHITE := Color("ffffff")
const LIT := Color("fbf236")

## What is on the panel right now. Rows are [label, value, change]; a row with a
## change is highlighted.
var header := ""
var title := ""
var rows: Array = []

## Kept open for the monster you clicked: the page is picked by the tabs under it.
var pinned := false
## The page the tabs picked.
var tab := "stats"
## The tab the mouse is over, "" if none.
var hover_tab := ""
var _monster: RaisedMonster
## What the panel shows of a monster: "stats", "care" (held Shift) or "kit" (held Ctrl).
var _page := "stats"
var _target := ""
## The station the panel is about when it is not about a monster.
var _station := ""
var _creature: Node2D
## Where the portrait's shadow goes.
var _feet := Vector2.ZERO
## Screen pixels per art pixel of the portrait.
var _pixel := PORTRAIT_PIXEL

## What each sheet's frames cover, measured once.
static var _covers := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_creature = CREATURE.instantiate()
	add_child(_creature)
	visible = false


## A hatched monster. `target` is the station it is training in, or is being
## held over.
func show_monster(monster: RaisedMonster, target := "", keep := false) -> void:
	pinned = keep
	_monster = monster
	_station = ""
	_target = target
	_fill()

	_creature.visible = not _wide()
	_creature.show_monster(monster)
	_creature.set_pose(_pose(monster), false)
	_frame_creature(monster.sprite, _portrait_middle())
	_open()


func show_station(station_id: String) -> void:
	pinned = false
	_monster = null
	_page = "stats"
	_station = station_id
	title = RanchData.STATIONS[station_id]["name"]
	header = station_header(station_id)
	rows = station_rows(station_id)
	_creature.visible = false
	_open()


## Flips the page of a monster's panel while Shift or Ctrl is held.
func _process(_delta: float) -> void:
	if visible and _monster != null and _page != page_wanted():
		_fill()
		queue_redraw()
	if visible and pinned and _monster != null and _monster.can_expedition():
		queue_redraw()


func page_wanted() -> String:
	if pinned:
		return tab if _unlocked(tab) else "stats"
	if Input.is_key_pressed(KEY_SHIFT) and _unlocked("care"):
		return "care"
	if Input.is_key_pressed(KEY_CTRL) and _unlocked("kit"):
		return "kit"
	return "stats"


## The Care and Moves pages each take their reader from the shop.
func _unlocked(page: String) -> bool:
	var needs: String = {"care": "care_reader", "kit": "moves_reader"}.get(page, "")
	return needs == "" or Game.upgrades.has(needs)


func _fill() -> void:
	_page = page_wanted()
	if _creature != null:
		_creature.visible = not _wide()
	title = "%s - %s" % [_monster.display_name(), _monster.stage.capitalize()]
	match _page:
		"care":
			header = "Care"
			rows = care_rows(_monster)
		"kit":
			header = "Moves"
			rows = kit_rows(_monster)
		_:
			header = station_header(_monster.station_id) if _monster.in_station() else "Wandering"
			rows = monster_rows(_monster, _target)


func hide_card() -> void:
	visible = false


# --- What it says -----------------------------------------------------------

static func monster_rows(monster: RaisedMonster, target: String) -> Array:
	var gains: Dictionary = {}
	if target != "" and Game.refusal(monster, target) == "":
		gains = RanchData.STATIONS[target].get("gains", {})
	var result: Array = []
	for stat in MonsterData.STAT_NAMES:
		var now: int = monster.stats[stat]
		# Only which way it goes: a gain is rolled, and the card has no room for a range.
		var change := monster.changed_stat(stat, gains.get(stat, 0)) - now
		var shown := "+" if change > 0 else ("-" if change < 0 else "")
		var value := str(now)
		if stat == "hp":
			value = "%d/%s" % [int(monster.hp), value]
		if Game.upgrades.has("iv_reader") and monster.iv.get(stat, 0) > 0:
			value += " (iv %d)" % monster.iv[stat]
		result.append([MonsterData.STAT_LABELS[stat], value, shown, monster.stat_fill(stat)])
	return result


## Hunger, health and weight, and how long until it grows.
static func care_rows(monster: RaisedMonster) -> Array:
	var days: int = RanchData.STAGE_DAYS.get(monster.stage, -1)
	var next := "Final form"
	var after := "-"
	if days >= 0:
		var left := maxi(0, days - monster.days_in_stage())
		next = "Due now" if left == 0 else "%d day%s" % [left, "" if left == 1 else "s"]
		after = "Evolves" if EvolutionData.grows(monster.sprite) else "Reincarnates"
	if monster.stage == "legend":
		var wait := maxi(0, RanchData.LEGEND_WAIT_DAYS - monster.days_in_stage())
		next = "Ready" if wait == 0 else "%d day%s" % [wait, "" if wait == 1 else "s"]
		after = "Press R" if wait == 0 else "Can reincarnate"
	return [
		["Food", "%d%%" % roundi(monster.fullness), ""],
		["Health", "%d%%" % roundi(monster.hp_ratio() * 100.0), ""],
		["Weight", str(RanchData.WEIGHTS[monster.stage]), ""],
		["Room", "%d/%d" % [Game.room_used(), RanchData.ROOM], ""],
		["Day", "%d" % (monster.days_in_stage() + 1), ""],
		["Grows in", next, ""],
		["Then", after, ""],
	]


## Its attack, ability, ultimate and passives.
static func kit_rows(monster: RaisedMonster) -> Array:
	var kit := MonsterData.kit_for(monster.species_id, monster.grew_from, monster.older_forms)
	var result: Array = [
		["Attack", _named(kit["attack"]), ""],
		["Ability", _named(kit["special"]), ""],
		["Ultimate", _named(kit["ultimate"]), ""],
	]
	for i in 2:
		result.append(["Passive", _named(kit["passives"][i]) if i < kit["passives"].size() else "-", ""])
	return result


static func _named(id: String) -> String:
	return id.replace("_", " ").capitalize() if id != "" else "-"


static func station_header(station_id: String) -> String:
	return "Healing" if RanchData.STATIONS[station_id].has("rest") else "Training"


static func station_rows(station_id: String) -> Array:
	var station: Dictionary = RanchData.STATIONS[station_id]
	if station.has("rest"):
		var rows: Array = [
			["HP", "+%d/sec" % int(station["rest"]), ""],
			["Cures", "%d sec" % int(station["heal"]) if station.has("heal") else "no", ""],
		]
		if station.has("feed"):
			rows.append(["Food", "+%d/sec" % int(station["feed"]), ""])
		return rows
	var result: Array = []
	for stat: String in station["gains"]:
		result.append([MonsterData.STAT_LABELS[stat], "", RanchData.gain_text(station["gains"][stat])])
	result.append(["HP cost", str(station["cost"]), ""])
	result.append(["Risk", "%d%%" % roundi(station["risk"] * 100.0), ""])
	return result


# --- Looks ------------------------------------------------------------------

func _open() -> void:
	size = Vector2(WIDTH, PAD + HEADER_HEIGHT + GAP + MIDDLE_HEIGHT + GAP + NAME_HEIGHT + PAD)
	visible = true
	queue_redraw()


func _pose(monster: RaisedMonster) -> String:
	if monster.injured:
		return "hurt"
	if monster.in_station():
		return "hurt" if RanchData.STATIONS[monster.station_id].has("rest") else "train"
	return "tired" if monster.is_low_hp() or monster.is_hungry() else "idle"


func _portrait_middle() -> Vector2:
	return Vector2(PAD + 69.0, PAD + HEADER_HEIGHT + GAP + 114.0)


## Sizes and places the monster so that all of its animation sits in the middle
## of the hexagon, enlarged a whole number of times.
func _frame_creature(sprite: String, middle: Vector2) -> void:
	var sheet: Dictionary = SpriteData.SHEETS[sprite]
	var cover := covered_by(sprite)
	# Sheet pixels in one art pixel; on the ranch an art pixel is 3 world pixels.
	var art: float = RanchArt.PX / float(sheet["scale"])
	var pixel := PORTRAIT_PIXEL
	while pixel > PORTRAIT_SMALLEST and (cover.size.x / art * pixel > PORTRAIT_ROOM.x
			or cover.size.y / art * pixel > PORTRAIT_ROOM.y):
		pixel -= 1
	_pixel = pixel
	var times := float(pixel) / RanchArt.PX
	_creature.scale = Vector2.ONE * times
	var per_sheet_pixel: float = times * sheet["scale"]
	_feet = (middle - cover.get_center() * per_sheet_pixel).round()
	_creature.position = _feet - Vector2(0.0, _creature.GROUND * times)


## The area all of a sheet's animation frames cover, in sheet pixels measured
## from the feet.
static func covered_by(sprite: String) -> Rect2:
	if not _covers.has(sprite):
		var sheet: Dictionary = SpriteData.SHEETS[sprite]
		var image := RanchArt.texture("sprites/" + sprite).get_image()
		var cell := Vector2i(sheet["cell"], sheet["cell"])
		var area := Rect2i()
		for pose: String in ["idle", "walk", "train", "tired", "hurt"]:
			for frame in SpriteData.cells_of(sprite, pose):
				var used := image.get_region(Rect2i(frame * cell, cell)).get_used_rect()
				# Poses drawn low in their frame are shown that much higher.
				used.position.y -= int(sheet.get("lower", {}).get(pose, 0))
				area = used if not area.has_area() else area.merge(used)
		_covers[sprite] = Rect2(Vector2(area.position) - sheet["feet"], area.size)
	return _covers[sprite]


func _draw() -> void:
	if title == "":
		return
	RanchArt.panel(self, Rect2(Vector2.ZERO, size - Vector2(0.0, 3.0)), RanchArt.PAPER, RanchArt.WOOD)
	var inner := WIDTH - PAD * 2.0

	# What it is doing.
	var y := PAD
	RanchArt.panel(self, Rect2(PAD, y, inner, HEADER_HEIGHT - 3.0), Color("df7126"), Color("8f4a24"))
	RanchArt.text(self, header, Vector2(WIDTH / 2.0, y + 27.0), RanchArt.BIG, WHITE, RanchArt.INK)

	# Portrait and stats.
	y += HEADER_HEIGHT + GAP
	var left := PAD
	if not _wide():
		_draw_portrait()
		_draw_total(Rect2(PAD + 6.0, y + MIDDLE_HEIGHT - 33.0, PORTRAIT_WIDTH - 12.0, 30.0))
		left = PAD + PORTRAIT_WIDTH + GAP
	var width := WIDTH - PAD - left
	for i in rows.size():
		_draw_row(rows[i], Rect2(left, y + i * ROW_STEP, width, ROW_HEIGHT - 3.0))

	# Name.
	y += MIDDLE_HEIGHT + GAP
	RanchArt.panel(self, Rect2(PAD, y, inner, NAME_HEIGHT - 3.0), Color("6abe30"), Color("37946e"))
	RanchArt.text(self, title, Vector2(WIDTH / 2.0, y + 27.0), RanchArt.BIG, WHITE, RanchArt.INK)
	if _monster != null and pinned:
		_draw_tabs()
	elif _monster != null:
		var keys: Array[String] = []
		if _unlocked("care"):
			keys.append("Shift: care")
		if _unlocked("kit"):
			keys.append("Ctrl: moves")
		RanchArt.text(self, "   ".join(keys), Vector2(WIDTH / 2.0, size.y + 15.0), RanchArt.SMALL, WHITE, RanchArt.INK)


## The tabs under a pinned card: the pages, and the expedition once it is a challenger.
func tab_list() -> Array[Dictionary]:
	var tabs: Array[Dictionary] = [{"id": "stats", "text": "Stats"}, {"id": "care", "text": "Care"}, {"id": "kit", "text": "Moves"}]
	tabs = tabs.filter(func(entry: Dictionary) -> bool: return _unlocked(entry["id"]))
	if _monster != null and _monster.stage in ExpeditionData.TIERS:
		tabs.append({"id": "trip", "text": "Trip"})
	var width := (WIDTH - 7.0 * (tabs.size() - 1)) / tabs.size()
	for i in tabs.size():
		tabs[i]["rect"] = Rect2(i * (width + 7.0), size.y + 4.0, width, 33.0)
	return tabs


## Told where the mouse is on the screen: lights the tab under it.
func hover_at(point: Vector2) -> void:
	var over := ""
	if visible and pinned and _monster != null:
		for entry in tab_list():
			if entry["rect"].has_point(point - global_position):
				over = entry["id"]
	if over != hover_tab:
		hover_tab = over
		queue_redraw()


func _draw_tabs() -> void:
	for entry in tab_list():
		var rect: Rect2 = entry["rect"]
		var on: bool = entry["id"] == tab
		var lit: bool = entry["id"] == hover_tab and not on
		RanchArt.panel(self, rect, Color("df7126") if on else (Color("ffe3b0") if lit else RanchArt.PAPER),
				Color("8f4a24") if on else (Color("df7126") if lit else RanchArt.WOOD))
		RanchArt.text(self, entry["text"], rect.get_center() + Vector2(0.0, 8.0), RanchArt.SMALL,
				WHITE if on else RanchArt.INK, RanchArt.INK if on else Color.TRANSPARENT)
		if entry["id"] == "trip" and _monster.can_expedition():
			# A pulsing badge: there is a trip to go on.
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			var at := rect.position + Vector2(rect.size.x - 4.0, 2.0)
			draw_circle(at, 11.0 + 3.0 * pulse, Color("fbf236", 0.35))
			draw_circle(at, 9.0, Color("e8423a"))
			RanchArt.text(self, "!", at + Vector2(0.0, 6.0), RanchArt.SMALL, WHITE)


## A click while pinned: a tab changes the page, "trip" asks for the expedition, "card"
## is anywhere else on the panel, and "" is off it.
func press_at(point: Vector2) -> String:
	if not visible or not pinned or _monster == null:
		return ""
	var local := point - global_position
	for entry in tab_list():
		if entry["rect"].has_point(local):
			if entry["id"] == "trip":
				return "trip"
			tab = entry["id"]
			_fill()
			queue_redraw()
			return "tab"
	return "card" if Rect2(Vector2.ZERO, size).has_point(local) else ""


## Care and moves have no portrait: the rows take the whole width, as their words are long.
func _wide() -> bool:
	return _monster != null and _page != "stats"


func _draw_portrait() -> void:
	var middle := _portrait_middle()
	_hexagon(middle, Vector2(69.0, 111.0), Color("306082"))
	_hexagon(middle, Vector2(63.0, 105.0), Color("5b6ee1"))
	_hexagon(middle, Vector2(48.0, 81.0), Color("639bff"))
	if _station != "":
		_draw_station(middle)
	else:
		var shadow := MonsterShade.shadow_for(_monster.sprite)
		# A big monster's shadow is shrunk along with it.
		var span := shadow.get_size() * minf(4.0, _pixel)
		draw_texture_rect(shadow, Rect2(_feet - span / 2.0, span), false)


## The station's main piece of furniture, as large as fits in the hexagon.
func _draw_station(middle: Vector2) -> void:
	var theme := RanchData.theme_of(_station)
	var picture: String = STATION_PICTURES.get(theme, RanchArt.PROPS[theme][0][0][0])
	var image := RanchArt.texture("props/" + picture)
	var art := image.get_size()
	var times := mini(6, mini(floori(114.0 / art.x), floori(132.0 / art.y)))
	var span := art * times
	draw_texture_rect(image, Rect2((middle - span / 2.0).round(), span), false)


## A hexagon with a point at the top and bottom, built from pixel-high strips.
func _hexagon(middle: Vector2, half: Vector2, color: Color) -> void:
	var p := float(RanchArt.PX)
	var y := -half.y
	while y < half.y:
		var from_middle := absf(y + p / 2.0)
		var reach := half.x * minf(1.0, (half.y - from_middle) / (half.y / 2.0))
		reach = snappedf(reach, p)
		draw_rect(Rect2(middle.x - reach, middle.y + y, reach * 2.0, p), color)
		y += p


func _draw_row(row: Array, area: Rect2) -> void:
	var change: String = row[2]
	var fill := Color("4b692f")
	var edge := Color("323c39")
	var ink := RanchArt.PAPER
	if change.begins_with("+"):
		fill = Color("8a6f30")
		edge = RanchArt.GOLD
		ink = LIT
	elif change.begins_with("-"):
		fill = Color("7a3030")
		edge = Color("d95763")
		ink = Color("ffb0a0")
	RanchArt.panel(self, area, fill, edge)
	var baseline := area.position.y + (19.0 if row.size() > 3 else 21.0)
	_write(row[0], area.position.x + 9.0, baseline, ink, RanchArt.INK)
	# A monster's values leave a column free for the changes beside them.
	var value_end := area.end.x - (48.0 if _monster != null and not _wide() else 9.0)
	_write_to(row[1], value_end, baseline, WHITE)
	_write_to(change, area.end.x - 9.0, baseline, ink)
	if row.size() > 3:
		_draw_bar(Rect2(area.position.x + 9.0, area.end.y - 5.0, area.size.x - 18.0, 2.0), row[3])


## A thin bar, filled from the left; the fuller, the redder.
func _draw_bar(area: Rect2, share: float) -> void:
	draw_rect(area, Color("1d2420"))
	var color := Color("8bd450").lerp(Color("d95763"), clampf((share - 0.6) / 0.4, 0.0, 1.0))
	draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(share, 0.0, 1.0), area.size.y)), color)


## How much of this stage's training room is used, over all stats.
func _draw_total(area: Rect2) -> void:
	if _monster == null or rows.is_empty() or rows[0].size() < 4:
		return
	var room := RanchData.total_room(_monster.stage)
	var used := minf(_monster.stage_used_total(), room)
	RanchArt.panel(self, area, Color("4b692f"), Color("323c39"))
	_write("Train %d/%d" % [roundi(used), roundi(room)], area.position.x + 9.0, area.position.y + 16.0, RanchArt.PAPER, RanchArt.INK)
	_draw_bar(Rect2(area.position.x + 9.0, area.end.y - 8.0, area.size.x - 18.0, 3.0), used / room)


## Small text starting at x.
func _write(what: String, x: float, baseline: float, color: Color, shadow := Color.TRANSPARENT) -> void:
	var middle := x + RanchArt.text_width(what, RanchArt.SMALL) / 2.0
	RanchArt.text(self, what, Vector2(middle, baseline), RanchArt.SMALL, color, shadow)


## Small text ending at x.
func _write_to(what: String, x: float, baseline: float, color: Color, shadow := RanchArt.INK) -> void:
	if what != "":
		_write(what, x - RanchArt.text_width(what, RanchArt.SMALL), baseline, color, shadow)

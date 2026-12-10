extends Control
## What shows when a battle is over: the result, and for each side who dealt the most
## damage, who took the most and who healed the most. It only shows things, so clicks
## pass through it; the button back to the ranch is the HUD's.

const SHEET := Rect2(250.0, 30.0, 780.0, 480.0)
const PURSE_TOP := 520.0
## Where the medal hovers, and how big it is there and in its slot.
const HOVER := Vector2(640.0, 340.0)
const BIG := 34.0
const SLOT_R := 8.0
const Creature := preload("res://scenes/creature_view.tscn")
## Where the feet of the monsters on the stage stand.
const STAGE_Y := 224.0
## The most height a monster on the stage may take.
const STAGE_H := 100.0
## The champion has no stats to make room for, so the team stands lower and bigger.
const CHAMPION_Y := 300.0
## On a rank up the team stands higher and smaller, to leave the list its room.
const RANK_Y := 164.0
const RANK_H := 52.0
const CHAMPION_H := 170.0
const LeagueCard := preload("res://scripts/ranch/league_card.gd")
const WIN := Color("37946e")
const LOSS := Color("ac3232")
const STATS := [["Most damage", "dealt"], ["Most tanked", "tanked"], ["Most healed", "healed"]]
const TITLES := ["Your team", "Opponents"]

var _won := true
var _notes := ""
var _arena: Arena
var _money := 0.0:
	set(value):
		_money = value
		queue_redraw()
var _reward := 0
var _stage: Array[Node] = []
var _medal_visible := false
var _medal_pos := HOVER:
	set(value):
		_medal_pos = value
		queue_redraw()
var _medal_scale := 0.0:
	set(value):
		_medal_scale = value
		queue_redraw()
## Whether the medal has landed in its slot, and a flash as it does.
var _landed := false
var _rank_a := 0.0:
	set(value):
		_rank_a = value
		queue_redraw()
var _flash := 0.0:
	set(value):
		_flash = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func show_summary(arena: Arena, won: bool, notes: String, money_before := 0, reward := 0) -> void:
	_arena = arena
	_won = won
	_notes = notes
	_money = float(money_before)
	_reward = reward if won else 0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	_set_stage()
	var wait := 0.7
	if _reward > 0:
		# The purse fills up once the sheet is in.
		var count := create_tween()
		count.tween_interval(wait)
		count.tween_property(self, "_money", float(money_before + _reward), 1.0)
		wait += 1.2
	_medal_visible = false
	_landed = false
	if _has_medal():
		_award_medal(wait)
	elif _has_rank_up():
		_rank_a = 0.0
		var rank := create_tween()
		rank.tween_interval(wait)
		rank.tween_property(self, "_rank_a", 1.0, 0.5)
	queue_redraw()


## Every medal there is, in the order of the calendar.
static func slots() -> Array[String]:
	var ids: Array[String] = []
	for fight: Dictionary in ChallengeData.CHALLENGES:
		if fight.has("medal"):
			ids.append(fight["id"])
	return ids


func _has_medal() -> bool:
	return _arena != null and _won and _arena.medal_id != ""


func _has_champion() -> bool:
	return _arena != null and _won and _arena.champion


func _has_rank_up() -> bool:
	return _arena != null and _won and (_arena.rank_up_to > 0 or _arena.champion)


## How many slots the case has: the medals the next rank asks for, and no more.
func _slot_count() -> int:
	return maxi(1, _arena.medals_needed)


## The slot the new medal goes in: the next free one, or the last if the row is full.
func _target_slot() -> int:
	return mini(_arena.medals_before.size(), _slot_count() - 1)


func _case_rect() -> Rect2:
	return Rect2(262.0, PURSE_TOP + 62.0, 756.0, 50.0)


func _slot_at(index: int) -> Vector2:
	var count := _slot_count()
	var step := minf(44.0, (_case_rect().size.x - 28.0) / maxf(1.0, count - 1.0))
	var left := _case_rect().get_center().x - step * (count - 1) / 2.0
	return Vector2(left + step * index, _case_rect().get_center().y)


func _slot_radius() -> float:
	return 13.0 if _slot_count() <= 18 else SLOT_R


## The medal drops in, hovers, then flies into its slot in the case.
func _award_medal(wait: float) -> void:
	var seq := create_tween()
	seq.tween_interval(wait)
	seq.tween_callback(func() -> void:
		_medal_visible = true
		_medal_pos = HOVER)
	seq.tween_property(self, "_medal_scale", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Hovering: a slow bob.
	seq.tween_method(func(t: float) -> void:
		_medal_pos = HOVER + Vector2(0.0, sin(t * TAU * 1.5) * 8.0), 0.0, 1.0, 1.4)
	var fly := seq.tween_property(self, "_medal_pos", _slot_at(_target_slot()), 0.55)
	fly.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	seq.parallel().tween_property(self, "_medal_scale", _slot_radius() / BIG, 0.55)
	seq.tween_callback(func() -> void:
		_medal_visible = false
		_landed = true
		_flash = 1.0)
	seq.tween_property(self, "_flash", 0.0, 0.5)


## Where the bottom of everything is, for the button under it.
func bottom() -> float:
	if _has_champion():
		return SHEET.end.y
	return PURSE_TOP + (124.0 if _has_medal() or _has_rank_up() else 60.0)


static func medal_color(id: String) -> Color:
	var fight: Dictionary = {}
	for each: Dictionary in ChallengeData.CHALLENGES:
		if each["id"] == id:
			fight = each
	if fight.get("rare", false):
		return Color("e0b030")
	return Color.from_hsv(float(hash(id) % 360) / 360.0, 0.5, 0.85)


func _draw_medal(at: Vector2, radius: float, color: Color) -> void:
	paint_medal(self, at, radius, color)


## A medal on any canvas, such as the calendar's.
static func paint_medal(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(at + Vector2(0.0, radius * 0.12), radius, Color(0, 0, 0, 0.25))
	canvas.draw_circle(at, radius, color.darkened(0.35))
	canvas.draw_circle(at, radius * 0.82, color)
	canvas.draw_arc(at, radius * 0.6, 0.0, TAU, 24, color.lightened(0.4), maxf(1.0, radius * 0.1))
	canvas.draw_circle(at + Vector2(-radius * 0.3, -radius * 0.3), radius * 0.16, Color(1, 1, 1, 0.7))


## Your monsters along the top: cheering if they stood at the end, flat out if they fell.
func _set_stage() -> void:
	for old in _stage:
		old.queue_free()
	_stage.clear()
	var team := _arena.team
	for i in team.size():
		var fighter: Monster = team[i]
		if fighter.art_sprite == "" or i >= _arena.challengers.size():
			continue
		var view: Node2D = Creature.instantiate()
		view.scale = Vector2.ONE
		add_child(view)
		view.show_sprite(fighter.art_sprite, _arena.challengers[i].color())
		var x := SHEET.position.x + SHEET.size.x * (i + 1.0) / (team.size() + 1.0)
		# As big as fits between the header and the stats, and between its neighbours.
		view.set_pose("idle", false)
		var tall: float = maxf(16.0, view.GROUND - view.head_height())
		var wide: float = view._sheet["cell"] * view._sheet["scale"]
		var fit := minf(_stage_height() / tall, SHEET.size.x / (team.size() + 1.0) / wide)
		view.scale = Vector2.ONE * clampf(fit, 0.3, 2.0)
		view.position = Vector2(x, _stage_feet() - view.GROUND * view.scale.y)
		var fell := fighter.is_down()
		view.set_pose("hurt" if fell else ("happy" if _won else "tired"), false)
		if fell:
			view.modulate = Color(0.6, 0.6, 0.6, 0.85)
		elif _won:
			var hop := create_tween().set_loops()
			hop.tween_interval(randf() * 0.5)
			hop.tween_property(view, "position:y", view.position.y - 18.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			hop.tween_property(view, "position:y", view.position.y, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			hop.tween_interval(0.35)
		_stage.append(view)


func _stage_feet() -> float:
	if _has_champion():
		return CHAMPION_Y
	return RANK_Y if _has_rank_up() else STAGE_Y


func _stage_height() -> float:
	if _has_champion():
		return CHAMPION_H
	return RANK_H if _has_rank_up() else STAGE_H


## Who on a side did most of something, null if nobody did any.
static func best_of(group: Array, stat: String) -> Monster:
	var best: Monster = null
	for monster: Monster in group:
		if monster.get(stat) > 0.0 and (best == null or monster.get(stat) > best.get(stat)):
			best = monster
	return best


func _draw() -> void:
	if _arena == null:
		return
	RanchArt.panel(self, SHEET, RanchArt.PAPER, RanchArt.WOOD)
	if _has_champion():
		_draw_champion()
		return
	var head := Rect2(SHEET.position + Vector2(12.0, 12.0), Vector2(SHEET.size.x - 24.0, 52.0))
	RanchArt.panel(self, head, WIN if _won else LOSS, (WIN if _won else LOSS).darkened(0.3))
	RanchArt.text(self, "VICTORY" if _won else "DEFEAT", head.get_center() + Vector2(0.0, 10.0),
			RanchArt.BIG, Color.WHITE, RanchArt.INK)
	if _notes != "":
		RanchArt.text(self, _notes, Vector2(SHEET.get_center().x, head.end.y + 22.0), RanchArt.SMALL, RanchArt.INK)
	var groups := [_arena.team, _arena.enemies]
	var top := 238.0
	for side in 2:
		var column := Rect2(SHEET.position.x + 16.0 + side * (SHEET.size.x / 2.0 - 4.0), top,
				SHEET.size.x / 2.0 - 20.0, SHEET.end.y - top - 16.0)
		RanchArt.panel(self, column, Color("e7dcc2"), Color("8f7a56"))
		RanchArt.text(self, TITLES[side], Vector2(column.get_center().x, column.position.y + 28.0),
				RanchArt.BIG, RanchArt.INK)
		for i in STATS.size():
			var y := column.position.y + 50.0 + i * 66.0
			RanchArt.text(self, STATS[i][0], Vector2(column.get_center().x, y + 16.0), RanchArt.SMALL, Color("8f4a24"))
			var who := best_of(groups[side], STATS[i][1])
			var line := "-" if who == null else "%s   %d" % [who.display_name, roundi(who.get(STATS[i][1]))]
			RanchArt.text(self, line, Vector2(column.get_center().x, y + 46.0), RanchArt.BIG,
					RanchArt.INK if who != null else Color("847e87"))
	_draw_purse()


## The credits you have, with what the win paid counting into them.
func _draw_purse() -> void:
	var purse := Rect2(SHEET.position.x, PURSE_TOP, SHEET.size.x, bottom() - PURSE_TOP)
	RanchArt.panel(self, purse, Color("e7dcc2"), Color("8f7a56"))
	var middle := Vector2(purse.get_center().x, PURSE_TOP + 40.0)
	if _has_medal():
		_draw_case()
	elif _has_rank_up():
		_draw_rank_up()
	if _reward <= 0:
		RanchArt.text(self, "No credits this time", middle, RanchArt.BIG, Color("847e87"))
	else:
		RanchArt.text(self, "Credits  %d" % roundi(_money), middle - Vector2(60.0, 0.0), RanchArt.BIG, RanchArt.INK)
		RanchArt.text(self, "+%d" % _reward, middle + Vector2(200.0, 0.0), RanchArt.BIG, WIN)
	if _medal_visible:
		_draw_medal(_medal_pos, BIG * _medal_scale, medal_color(_arena.medal_id))
		if _medal_scale >= 0.99 and _medal_pos.distance_to(HOVER) < 12.0:
			RanchArt.text(self, _arena.medal_name, HOVER + Vector2(0.0, BIG + 34.0), RanchArt.BIG, Color.WHITE, RanchArt.INK)


## The medal case: a slot for every medal, lit for the ones you have.
func _draw_case() -> void:
	var box := _case_rect()
	RanchArt.panel(self, box, Color("4d3a2a"), Color("2b2018"))
	var target := _target_slot()
	for i in _slot_count():
		var at := _slot_at(i)
		if _landed and i == target:
			_draw_medal(at, _slot_radius(), medal_color(_arena.medal_id))
		elif i < _arena.medals_before.size() and i != target:
			_draw_medal(at, _slot_radius(), medal_color(_arena.medals_before[i]))
		else:
			draw_circle(at, _slot_radius() * 0.85, Color("2b2018"))
	if _flash > 0.0:
		draw_circle(_slot_at(target), _slot_radius() + 10.0 * (1.0 - _flash), Color(1, 1, 1, _flash * 0.6))


## A qualification won: a line in the case row, and a sheet over the stats, below your
## team, with all it opens.
func _draw_rank_up() -> void:
	var box := _case_rect()
	RanchArt.panel(self, box, Color("4d3a2a"), Color("2b2018"))
	var a := _rank_a
	RanchArt.text(self, "RANK UP!   Rank %d" % _arena.rank_up_to, box.get_center() + Vector2(0.0, 8.0),
			RanchArt.BIG, Color(0.88, 0.69, 0.19, a), Color(0, 0, 0, a))
	var top := RANK_Y + 8.0
	var sheet := Rect2(Vector2(SHEET.position.x + 16.0, top), Vector2(SHEET.size.x - 32.0, SHEET.end.y - top - 10.0))
	RanchArt.panel(self, sheet, Color(0.91, 0.86, 0.76, a), Color(0.56, 0.48, 0.34, a))
	var y := sheet.position.y + 30.0
	RanchArt.text(self, "Rank %d" % _arena.rank_up_to, Vector2(sheet.get_center().x, y), RanchArt.BIG,
			Color(0.55, 0.29, 0.14, a))
	y += 32.0
	var wrapped: Array = _arena.rank_up_lines.map(func(line: String) -> Array[String]: return _wrap(line, 70))
	var rows := 0
	for block: Array in wrapped:
		rows += block.size()
	# The rows close up when there is a lot to list.
	var step := minf(24.0, (sheet.end.y - 12.0 - y - 5.0 * (wrapped.size() - 1)) / maxf(1.0, rows - 1.0))
	for block: Array in wrapped:
		for row: String in block:
			RanchArt.text(self, row, Vector2(sheet.get_center().x, y), RanchArt.SMALL, Color(0.13, 0.12, 0.2, a))
			y += step
		y += 5.0


## The championship won, and nothing else on the sheet: your team on a golden step, then
## the title between two trophies.
func _draw_champion() -> void:
	var head := Rect2(SHEET.position + Vector2(12.0, 12.0), Vector2(SHEET.size.x - 24.0, 52.0))
	RanchArt.panel(self, head, Color("c08a1c"), Color("8a5a14"))
	RanchArt.text(self, "CHAMPION!", head.get_center() + Vector2(0.0, 10.0), RanchArt.BIG, Color.WHITE, RanchArt.INK)
	var middle := SHEET.get_center().x
	draw_rect(Rect2(SHEET.position.x + 40.0, CHAMPION_Y, SHEET.size.x - 80.0, 12.0), Color("f0c030"))
	draw_rect(Rect2(SHEET.position.x + 56.0, CHAMPION_Y + 12.0, SHEET.size.x - 112.0, 10.0), Color("c08a1c"))
	for x: float in [middle - 290.0, middle + 234.0]:
		_draw_icon(LeagueCard.TROPHY, Vector2(x, 350.0), 4.0)
	RanchArt.text(self, "Champion of the league", Vector2(middle, 384.0), RanchArt.BIG, Color("8f4a24"))
	for i in _arena.rank_up_lines.size():
		RanchArt.text(self, _arena.rank_up_lines[i], Vector2(middle, 424.0 + i * 28.0), RanchArt.SMALL, RanchArt.INK)


func _draw_icon(rows: Array[String], corner: Vector2, block: float) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if LeagueCard.COLORS.has(rows[y][x]):
				draw_rect(Rect2(corner + Vector2(x, y) * block, Vector2(block, block)), LeagueCard.COLORS[rows[y][x]])

## A line cut into rows of about this many letters, at the commas.
static func _wrap(line: String, width: int) -> Array[String]:
	var rows: Array[String] = []
	var row := ""
	for word in line.split(" "):
		if row != "" and row.length() + word.length() + 1 > width:
			rows.append(row)
			row = word
		else:
			row = word if row == "" else row + " " + word
	rows.append(row)
	return rows

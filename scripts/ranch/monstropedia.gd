class_name Monstropedia
extends MenuScreen
## The Monstropedia: one monster at a time (in the middle or at an end, with a line on the left to
## each monster it grows from and one on the right to each it can become, and beside
## each a box with its name and how to get there), picked from a strip below that is
## swung by dragging it, or every tree on one page.
## What you have not found out yet is a black shape and "???". The trees are in
## evolution_data.gd, what you know in Game.evolution_seen, evolution_hinted,
## evolution_known and evolution_routes.

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const AREA := Rect2(30.0, 70.0, 1220.0, 520.0)
const MIDDLE_X := 640.0
## Where it stands instead when it has nothing on one side: a baby at the left, one
## that grows into nothing at the right.
const FIRST_X := 220.0
const LAST_X := 1060.0
## Where the monsters it grows from and into stand, and their boxes start.
const BEFORE_FEET_X := 465.0
const AFTER_FEET_X := 815.0
const BEFORE_BOX_X := 48.0
const AFTER_BOX_X := 880.0
const BOX_SIZE := Vector2(360.0, 90.0)
## The two lines under a name are smaller, so the longest fit.
const LINE_SIZE := 16
## Art is shown this much bigger than on the ranch.
const SHRINK := 1.3
const LINE := Color("222034")
const LINE_WIDTH := 12.0
const BOX := Color("2b2b2b")
## One monster in the strip below the tree, the room between them, and the extra
## room between the babies and the rookies.
const PICK := Vector2(80.0, 86.0)
const PICK_GAP := 10.0
const STAGE_GAP := 28.0
const STRIP_Y := 604.0
## The middle of the strip: between the page tabs and the close button.
const STRIP_X := 735.0
## The room there between the arrows. The rest of the strip is dragged into it.
const STRIP_WIDTH := 440.0
## A press moving this far swings the strip and picks nothing.
const SWING_START := 8.0
## How fast a swung strip slows down: the share of its speed lost each second, as
## the rate of an exponential.
const SWING_DRAG := 4.0
## The page with every tree.
const GRAPH := Color("66779a")
const GRID := Color("7587aa")
const ARROW := Color("e8b64a")
## An arrow of the monster pointed at that nobody has found, and how faint the
## rest becomes meanwhile.
const ARROW_TRACED := Color("fff1d6")
const FADED := 0.2
## The picture of a monster you have only seen.
const SPOTTED := Color(0.42, 0.46, 0.62)
## Each tier is one line in a band of its own, all of them on screen at once, with
## its name at the left.
const TIER_ROOM := 122.0
const GRAPH_SIDE := 22.0
const TIERS: Array[String] = ["Babies", "Rookies", "Challengers", "Veterans", "Legends"]
const BAND := Color(0.13, 0.13, 0.2, 0.22)
## The arrows when none is pointed at, there to be seen but not to stand out.
const ARROW_DIM := Color("4a5778")
const ARROW_WIDTH := 3.0
## How far the page with every tree can be zoomed in; at the first it all fits.
const ZOOMS: Array[float] = [1.0, 1.25, 1.5, 2.0, 2.5, 3.0]
const GRID_STEP := 32.0

## The monsters in the strip, by sheet (the babies, then the rookies, then the
## challengers, then the veterans), and which one is on screen.
var ids: Array[String] = []
## The trees: what each monster can become (evolution_data.gd). Replaced in tests.
var data: Dictionary = EvolutionData.all_trees()
var selected := 0
var left_button := Button.new()
var right_button := Button.new()
## The two pages: one baby at a time, or every tree.
var single_tab := Button.new()
var all_tab := Button.new()
var zoom_out_button := Button.new()
var zoom_in_button := Button.new()
## Whether the page with every tree is showing.
var all := false

var _title := Label.new()
## Holds the pictures and boxes of the tree on screen, and draws its lines.
var _tree := Control.new()
## The row of monsters to pick from, one button each, and the window it slides in.
var _strip := Control.new()
var _window := Control.new()
## Whether the strip is held, whether that has moved it, how far, and how fast it is
## sliding.
var _holding := false
var _swung := false
var _held_for := 0.0
var _speed := 0.0
var _moved_at := 0
var _picks: Array[Button] = []
## The all trees page: where each monster stands, the arrows between them, and
## their names and the size they are drawn at.
var _nodes := {}
var _arrows: Array[Array] = []
var _names := {}
var _graph_shrink := 1.0
## How tall one tier's band is, and where each monster stands in its line.
var _rise := 0.0
var _places := {}
## The order of each row, worked out once for the trees it was worked out from.
var _rows: Array[Array] = []
var _rows_of := 0
## What is drawn on that page, each monster's picture and name, and the one the
## mouse is on ("" for none).
var _page: Control
var _parts := {}
var _traced := ""
## Which of ZOOMS it is at, how far it has been dragged, and whether it is being.
var _zoom_index := 0
var _pan := Vector2.ZERO
var _dragging := false
var _zoom_hint := Label.new()


func _ready() -> void:
	build(0.82)

	_add_label(_title, 14.0, 36)
	_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_tree)
	_screen.add_child(_tree)
	var left := STRIP_X - STRIP_WIDTH / 2.0
	_window.position = Vector2(left, STRIP_Y)
	_window.size = Vector2(STRIP_WIDTH, PICK.y)
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_window)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(_strip)

	var babies := _babies()
	var rookies := _grown_from(babies)
	var challengers := _grown_from(rookies)
	var veterans := _grown_from(challengers)
	ids.assign(babies + rookies + challengers + veterans)
	var x := 0.0
	for i in ids.size():
		if i in [babies.size(), babies.size() + rookies.size(), ids.size() - veterans.size()]:
			var divider := ColorRect.new()
			divider.color = RanchArt.GOLD
			divider.position = Vector2(x + (STAGE_GAP - PICK_GAP) / 2.0 - 2.0, 8.0)
			divider.size = Vector2(4.0, PICK.y - 16.0)
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_strip.add_child(divider)
			x += STAGE_GAP
		var pick := Button.new()
		pick.position = Vector2(x, 0.0)
		pick.size = PICK
		pick.focus_mode = Control.FOCUS_NONE
		pick.pressed.connect(func() -> void:
			if not _swung:
				select(i))
		# A bigger sheet is shrunk more, to stay inside its button.
		var fit := 0.8 * minf(1.0, 64.0 / SpriteData.SHEETS[ids[i]]["cell"])
		pick.add_child(_picture(ids[i], Vector2(PICK.x / 2.0, PICK.y - 10.0), Color.WHITE, fit))
		_strip.add_child(pick)
		_picks.append(pick)
		x += PICK.x + PICK_GAP
	_strip.size = Vector2(x - PICK_GAP, PICK.y)
	for arrow: Button in [left_button, right_button]:
		arrow.text = "<" if arrow == left_button else ">"
		arrow.size = Vector2(60.0, PICK.y)
		arrow.focus_mode = Control.FOCUS_NONE
		_screen.add_child(arrow)
	left_button.position = Vector2(left - 70.0, STRIP_Y)
	right_button.position = Vector2(left + STRIP_WIDTH + 10.0, STRIP_Y)
	left_button.pressed.connect(step.bind(-1))
	right_button.pressed.connect(step.bind(1))
	add_close_button("Close (M)", Rect2(1040.0, 630.0, 200.0, 48.0))
	for tab: Button in [single_tab, all_tab]:
		tab.toggle_mode = true
		tab.size = Vector2(190.0, 48.0)
		tab.position.y = 630.0
		tab.focus_mode = Control.FOCUS_NONE
		_screen.add_child(tab)
	single_tab.text = "Monster"
	single_tab.position.x = 40.0
	single_tab.pressed.connect(show_all.bind(false))
	all_tab.text = "All trees"
	all_tab.position.x = 240.0
	all_tab.pressed.connect(show_all.bind(true))
	for button: Button in [zoom_out_button, zoom_in_button]:
		button.text = "-" if button == zoom_out_button else "+"
		button.position = Vector2(460.0 if button == zoom_out_button else 530.0, 630.0)
		button.size = Vector2(60.0, 48.0)
		button.focus_mode = Control.FOCUS_NONE
		_screen.add_child(button)
	zoom_out_button.pressed.connect(zoom.bind(-1, AREA.get_center()))
	zoom_in_button.pressed.connect(zoom.bind(1, AREA.get_center()))
	_zoom_hint.text = "Point to trace, scroll to zoom"
	_zoom_hint.position = Vector2(610.0, 630.0)
	_zoom_hint.size = Vector2(410.0, 48.0)
	_zoom_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_hint.add_theme_color_override("font_color", Color("fff1d6"))
	_screen.add_child(_zoom_hint)


## Opens on the first baby you have, else the first, on the page of one tree.
func open() -> void:
	all = false
	selected = 0
	_zoom_index = 0
	_pan = Vector2.ZERO
	_dragging = false
	_traced = ""
	for i in ids.size():
		if Game.monsters.any(func(m: RaisedMonster) -> bool: return m.sprite == ids[i]):
			selected = i
			break
	visible = true
	_holding = false
	_swung = false
	_show()
	_centre_strip()


## Picks the monster to look at.
func select(index: int) -> void:
	selected = index
	_show()
	# Slides to it only if it is not all in the window already.
	var at: float = _strip.position.x + _picks[index].position.x
	if at < 0.0 or at + PICK.x > STRIP_WIDTH:
		_centre_strip()


## Slides the strip so that the monster on screen is in the middle, or as near as
## its ends allow.
func _centre_strip() -> void:
	_speed = 0.0
	_slide_strip(STRIP_WIDTH / 2.0 - _picks[selected].position.x - PICK.x / 2.0)


func _slide_strip(to: float) -> void:
	_strip.position.x = clampf(to, minf(0.0, STRIP_WIDTH - _strip.size.x), 0.0)


## A swung strip slides on and slows down.
func _process(delta: float) -> void:
	if _holding or _speed == 0.0:
		return
	var before := _strip.position.x
	_slide_strip(before + _speed * delta)
	_speed *= exp(-SWING_DRAG * delta)
	if absf(_speed) < 20.0 or _strip.position.x == before:
		_speed = 0.0


## The next monster along, round to the other end.
func step(by: int) -> void:
	select(posmod(selected + by, ids.size()))


## Switches between one tree and all of them.
func show_all(on: bool) -> void:
	all = on
	_dragging = false
	_traced = ""
	_show()


## Zooms the page with every tree in (positive) or out, keeping what is at a point of
## the screen where it is.
func zoom(steps: int, at: Vector2) -> void:
	var before := ZOOMS[_zoom_index]
	_zoom_index = clampi(_zoom_index + steps, 0, ZOOMS.size() - 1)
	var from := at - AREA.get_center()
	_move_graph(from - (from - _pan) * ZOOMS[_zoom_index] / before)


## Drags the page with every tree to somewhere, no further than its edges.
func _move_graph(to: Vector2) -> void:
	var room := AREA.size * (ZOOMS[_zoom_index] - 1.0) / 2.0
	_pan = to.clamp(-room, room)
	_show()


func _show() -> void:
	for old in _tree.get_children():
		_tree.remove_child(old)
		old.queue_free()
	single_tab.set_pressed_no_signal(not all)
	all_tab.set_pressed_no_signal(all)
	for control: Control in [_window, left_button, right_button]:
		control.visible = not all
	for control: Control in [zoom_out_button, zoom_in_button, _zoom_hint]:
		control.visible = all
	zoom_out_button.disabled = _zoom_index == 0
	zoom_in_button.disabled = _zoom_index == ZOOMS.size() - 1
	if all:
		_title.text = "Monstropedia: all evolutions"
		_show_all_trees()
		_tree.queue_redraw()
		return
	_title.text = "Monstropedia: %s" % tree()["name"] if revealed(ids[selected]) \
			else "Monstropedia: ???"
	var own := _tint(ids[selected])
	_tree.add_child(_picture(ids[selected], Vector2(_own_x(), _middle() + 45.0), own))
	for side: String in ["before", "into"]:
		var branches: Array = tree()[side]
		for i in branches.size():
			_add_branch(branches[i], _row(i, branches.size()), side == "before", branches.size())
	for i in _picks.size():
		_picks[i].get_child(0).self_modulate = _tint(ids[i])
		var style := StyleBoxFlat.new()
		style.bg_color = BOX
		style.set_corner_radius_all(9)
		style.set_border_width_all(6 if i == selected else 0)
		style.border_color = RanchArt.GOLD
		for state in ["normal", "hover", "pressed", "focus"]:
			_picks[i].add_theme_stylebox_override(state, style)
	_tree.queue_redraw()


## The monster on screen: its name, a branch for each monster it grows from
## ("before") and one for each it can become ("into").
func tree() -> Dictionary:
	var sprite := ids[selected]
	var title: String = data.get(sprite, {}).get("name", "")
	var before := []
	for from: String in data:
		for branch: Dictionary in data[from]["into"]:
			if branch["sprite"] == sprite:
				title = branch["name"]
				var back := branch.duplicate()
				back.merge({"sprite": from, "name": data[from]["name"], "from": from, "to": sprite}, true)
				before.append(back)
	return {"name": title, "before": before, "into": data.get(sprite, {}).get("into", [])}


## How far across the monster on screen stands.
func _own_x() -> float:
	if tree()["before"].is_empty():
		return FIRST_X
	return LAST_X if tree()["into"].is_empty() else MIDDLE_X


## Every monster once, in rows by how many evolutions it takes to get there, the
## babies at the bottom, with an arrow up for each way of becoming another. A monster
## that more than one can become stands once, with an arrow from each. Ones you have
## not found are shapes. Pointing at one picks out where it comes from and can go.
func _show_all_trees() -> void:
	_layout_graph()
	# Laid out again at each zoom, not stretched, so that the writing stays sharp.
	var times := ZOOMS[_zoom_index]
	_graph_shrink = times
	for sprite: String in _nodes:
		_nodes[sprite] = _on_screen(_nodes[sprite])
	# Cuts off what is past the edge of the page. Inside, places are still the screen's.
	var frame := Control.new()
	frame.position = AREA.position + Vector2.ONE * 6.0
	frame.size = AREA.size - Vector2.ONE * 12.0
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.add_child(frame)
	_page = Control.new()
	_page.position = -frame.position
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_graph.bind(_page))
	frame.add_child(_page)
	_parts.clear()
	for h in _rows.size():
		var tier := Label.new()
		tier.text = TIERS[mini(h, TIERS.size() - 1)]
		tier.position = _on_screen(Vector2(AREA.position.x + 12.0, AREA.end.y - _rise * (h + 0.5) - 12.0))
		tier.add_theme_font_size_override("font_size", int(15 * times))
		tier.add_theme_color_override("font_color", RanchArt.GOLD)
		tier.add_theme_color_override("font_outline_color", RanchArt.INK)
		tier.add_theme_constant_override("outline_size", 5)
		_page.add_child(tier)
	for sprite: String in _nodes:
		var middle: Vector2 = _nodes[sprite]
		# A bigger sheet is shrunk more, so that they all fill about the same box.
		var fit := 0.5 * minf(1.0, 64.0 / SpriteData.SHEETS[sprite]["cell"]) * times
		var picture := _picture(sprite, middle + Vector2(0.0, 14.0) * times,
				_tint(sprite), fit)
		_page.add_child(picture)
		_parts[sprite] = [picture]
		if revealed(sprite):
			var name_label := Label.new()
			name_label.text = _names[sprite]
			# Neighbours have their names at two heights, so that they do not meet.
			name_label.position = middle + Vector2(-60.0, 13.0 + 12.0 * (_places[sprite] % 2)) * times
			name_label.size.x = 120.0 * times
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.add_theme_font_size_override("font_size", int(11 * times))
			name_label.add_theme_color_override("font_color", Color("fff1d6"))
			name_label.add_theme_color_override("font_outline_color", RanchArt.INK)
			name_label.add_theme_constant_override("outline_size", 4)
			_page.add_child(name_label)
			_parts[sprite].append(name_label)
	trace(_traced)


## Where a spot of the page, as it is when it all fits, is on screen.
func _on_screen(at: Vector2) -> Vector2:
	return AREA.get_center() + (at - AREA.get_center()) * ZOOMS[_zoom_index] + _pan


## Picks out one monster of the page with every tree, with all it comes from and all
## it can become, and fades the rest. "" shows everything again.
func trace(sprite: String) -> void:
	_traced = sprite if _nodes.has(sprite) else ""
	var kept := {_traced: true}
	for arrow: Array in _traced_arrows():
		kept[arrow[0]] = true
		kept[arrow[1]] = true
	for other: String in _parts:
		for part: CanvasItem in _parts[other]:
			part.modulate.a = 1.0 if _traced == "" or kept.has(other) else FADED
	_page.queue_redraw()


## The arrows that lead to the monster pointed at, and on from it.
func _traced_arrows() -> Array:
	var traced := []
	# Down towards the babies, then up towards the last evolutions.
	for end in [1, 0]:
		var reached := [_traced]
		var next := 0
		while next < reached.size():
			for arrow in _arrows:
				if arrow[end] == reached[next]:
					traced.append(arrow)
					reached.append(arrow[1 - end])
			next += 1
	return traced


## The monster of that page at a point of the screen, "" if there is none.
func _monster_at(point: Vector2) -> String:
	if not AREA.has_point(point):
		return ""
	for sprite: String in _nodes:
		if Rect2(_nodes[sprite] + Vector2(-27.0, -32.0) * _graph_shrink,
				Vector2(54.0, 70.0) * _graph_shrink).has_point(point):
			return sprite
	return ""


## Works out where each monster stands (_nodes) and the arrows between them.
func _layout_graph() -> void:
	_nodes.clear()
	_arrows.clear()
	_names.clear()
	var order: Array[String] = []
	var parents := {}
	for baby: String in data:
		_names[baby] = data[baby]["name"]
		if not baby in order:
			order.append(baby)
		for branch: Dictionary in data[baby]["into"]:
			var sprite: String = branch["sprite"]
			if not _names.has(sprite):
				_names[sprite] = branch["name"]
			if not sprite in order:
				order.append(sprite)
			parents[sprite] = parents.get(sprite, []) + [baby]
			_arrows.append([baby, sprite])
	if _rows_of != data.hash():
		_rows_of = data.hash()
		_rows = _order_rows(order, parents)
	_rise = AREA.size.y / _rows.size()
	var width := AREA.size.x - TIER_ROOM - GRAPH_SIDE
	_places.clear()
	for h in _rows.size():
		var row: Array = _rows[h]
		# Short lines are spread out, but not all the way across.
		var step := minf(width / row.size(), 100.0)
		for i in row.size():
			_places[row[i]] = i
			_nodes[row[i]] = Vector2(
					AREA.position.x + TIER_ROOM + width / 2.0 + (i - (row.size() - 1) / 2.0) * step,
					AREA.end.y - _rise * (h + 0.5))


## The monsters in rows by how many evolutions in they are (the longest way from any
## baby), each row ordered so that as few arrows cross, and run as short, as can be
## found by moving one monster at a time.
func _order_rows(order: Array[String], parents: Dictionary) -> Array[Array]:
	var depth := {}
	for sprite in order:
		depth[sprite] = 0
	for pass_number in order.size():
		for child: String in parents:
			for parent: String in parents[child]:
				depth[child] = maxi(depth[child], depth[parent] + 1)
	var rows: Array[Array] = [[]]
	for sprite in order:
		while rows.size() <= depth[sprite]:
			rows.append([])
		rows[depth[sprite]].append(sprite)
	# Scoring each try with _tangle takes seconds. A move only changes how far arrows
	# run, and which of the monsters it passes have theirs crossing.
	var best := _tangle(rows)
	var better := true
	while better:
		better = false
		for h in rows.size():
			var row: Array = rows[h]
			var across := _across(rows)
			var crossings := _crossings(rows, h, across)
			# The arrows that end in this row: where in it, and how far across the other end is.
			var ends: Array[Array] = []
			for arrow: Array in _arrows:
				for end in 2:
					if row.has(arrow[end]):
						ends.append([arrow[end], across[arrow[1 - end]]])
			var run := _run_in(row, ends)
			for from in row.size():
				for to in row.size():
					var before: Array = row.duplicate()
					var moved: String = row.pop_at(from)
					row.insert(to, moved)
					var new_run := _run_in(row, ends)
					var score := best + new_run - run
					for i in range(mini(from, to), maxi(from, to) + 1):
						var passed: String = before[i]
						if passed != moved:
							var change: int = crossings[moved].get(passed, 0) - crossings[passed].get(moved, 0)
							score += change if to < from else -change
					if score < best - 0.001:
						best = score
						run = new_run
						better = true
					else:
						row.assign(before)
	return rows


## How far across the page each monster is with the rows in this order, 0 to 1.
func _across(rows: Array[Array]) -> Dictionary:
	var across := {}
	for row in rows:
		for i in row.size():
			across[row[i]] = (i + 0.5) / row.size()
	return across


## For two monsters of a row, how many pairs of their arrows cross with the first on
## the left.
func _crossings(rows: Array[Array], h: int, across: Dictionary) -> Dictionary:
	var height := {}
	for row in rows.size():
		for sprite: String in rows[row]:
			height[sprite] = row
	var crossings := {}
	for sprite: String in rows[h]:
		crossings[sprite] = {}
	for end in 2:
		for a: Array in _arrows:
			if height[a[end]] != h:
				continue
			for b: Array in _arrows:
				if b[end] != a[end] and height[b[end]] == h and height[b[1 - end]] == height[a[1 - end]] 						and across[a[1 - end]] > across[b[1 - end]]:
					crossings[a[end]][b[end]] = crossings[a[end]].get(b[end], 0) + 1
	return crossings


## The sideways part of _tangle for the arrows that end in one row.
func _run_in(row: Array, ends: Array[Array]) -> float:
	var at := {}
	for i in row.size():
		at[row[i]] = (i + 0.5) / row.size()
	var total := 0.0
	for end in ends:
		var run: float = at[end[0]] - end[1]
		total += run * run
	return total


## How hard to follow the arrows are with the rows in this order: mostly how many
## pairs cross, then how far they run sideways.
func _tangle(rows: Array[Array]) -> float:
	var across := {}
	var height := {}
	for row in rows.size():
		for i in rows[row].size():
			across[rows[row][i]] = (i + 0.5) / rows[row].size()
			height[rows[row][i]] = row
	var score := 0.0
	for i in _arrows.size():
		var a: Array = _arrows[i]
		var run: float = across[a[1]] - across[a[0]]
		score += run * run
		for j in range(i + 1, _arrows.size()):
			var b: Array = _arrows[j]
			if height[a[0]] == height[b[0]] and height[a[1]] == height[b[1]] \
					and (across[a[0]] - across[b[0]]) * (across[a[1]] - across[b[1]]) < 0.0:
				score += 1.0
	return score


## Whether you have, or have found out about, a monster.
func found(sprite: String) -> bool:
	return Game.reveal_evolutions or Game.evolution_seen.has(sprite) \
			or Game.monsters.any(func(m: RaisedMonster) -> bool: return m.hatched and m.sprite == sprite)


## Whether the branch's monster has been found out, and its way there.
func seen(branch: Dictionary) -> bool:
	return revealed(branch["sprite"])


## Whether you have only seen it, hunting or fighting. That shows its name and how to
## get it, and the picture dimmed.
func spotted(sprite: String) -> bool:
	return Game.evolution_spotted.has(sprite)


## Whether its name is shown: you have it, or have seen it.
func revealed(sprite: String) -> bool:
	return found(sprite) or spotted(sprite)


## The picture of one: its colours, half of them, or a black shape.
func _tint(sprite: String) -> Color:
	if found(sprite):
		return Color.WHITE
	return SPOTTED if spotted(sprite) else Color.BLACK


## You get the vague hints of the tree on screen once you have a monster of it to watch.
func hinted(branch: Dictionary) -> bool:
	var root: String = branch.get("from", ids[selected])
	return Game.reveal_evolutions or spotted(branch["sprite"]) \
			or Game.evolution_hinted.has(branch.get("to", branch["sprite"])) \
			or Game.evolution_seen.has(root) or Game.monsters.any(
				func(m: RaisedMonster) -> bool: return m.hatched and (m.root == root or m.sprite == root))


## The exact way there is yours only once you have done that very evolution: other
## monsters have other thresholds for the same one.
func known(branch: Dictionary) -> bool:
	return route_found(branch.get("from", ids[selected]), branch.get("to", branch["sprite"]))


## Whether one monster has really grown into another.
func route_found(from: String, to: String) -> bool:
	return Game.reveal_evolutions or Game.evolution_routes.has(EvolutionData.route_key(from, to))


func _middle() -> float:
	return AREA.position.y + AREA.size.y / 2.0


## The middle height of one of the rows the branches are spread over.
func _row(index: int, count: int) -> float:
	var room := AREA.size.y - 16.0
	return AREA.position.y + 8.0 + room * (index + 0.5) / count


## One monster beside the one on screen, on the left if that grows from it.
func _add_branch(branch: Dictionary, middle: float, before: bool, count: int) -> void:
	var tint := _tint(branch["sprite"])
	# A bigger sheet is shrunk more, to leave room for the line.
	var shrink := minf(1.0, 64.0 / SpriteData.SHEETS[branch["sprite"]]["cell"]) * (0.8 if count > 4 else 1.0)
	_tree.add_child(_picture(branch["sprite"],
			Vector2(BEFORE_FEET_X if before else AFTER_FEET_X, middle + 40.0), tint, shrink))
	var box := PanelContainer.new()
	box.position = Vector2(BEFORE_BOX_X if before else AFTER_BOX_X, middle - BOX_SIZE.y / 2.0)
	box.custom_minimum_size = BOX_SIZE
	box.size = BOX_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = BOX
	style.set_border_width_all(3)
	style.border_color = Color("8f563b")
	style.set_content_margin_all(9.0)
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	box.add_child(column)
	var name_label := Label.new()
	name_label.text = branch["name"] if seen(branch) else "???"
	name_label.add_theme_font_size_override("font_size", RanchArt.BIG)
	name_label.add_theme_color_override("font_color", Color("fff1d6"))
	column.add_child(name_label)
	# Two lines: something vague to aim for, then the exact conditions.
	for tier in [["hint", hinted(branch)], ["needs", known(branch)]]:
		var line := Label.new()
		line.text = branch[tier[0]] if tier[1] else "???"
		# It is unlocked, just not by this monster.
		if tier[0] == "needs" and not tier[1] and found(branch["sprite"]):
			line.text = "Not done from this one"
		line.add_theme_font_size_override("font_size", LINE_SIZE)
		line.add_theme_color_override("font_color", Color("cbdbfc") if tier[1] else Color("847e87"))
		column.add_child(line)
	_tree.add_child(box)


func _picture(sprite: String, feet: Vector2, tint: Color, shrink := SHRINK) -> Sprite2D:
	var picture := Sprite2D.new()
	MonsterShade.show_portrait(picture, sprite, feet, shrink, tint)
	return picture


## The wheel and dragging: of the strip, or of the page with every tree.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not all:
		_swing(event)
		return
	if event is InputEventMouseButton:
		var inside := AREA.has_point(event.position)
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				_dragging = event.pressed and inside
			MOUSE_BUTTON_WHEEL_UP when event.pressed and inside:
				zoom(1, event.position)
			MOUSE_BUTTON_WHEEL_DOWN when event.pressed and inside:
				zoom(-1, event.position)
	elif event is InputEventMouseMotion and not _dragging:
		var pointed := _monster_at(event.position)
		if pointed != _traced:
			trace(pointed)
	elif event is InputEventMouseMotion:
		if event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
			_move_graph(_pan + event.relative)
		else:
			# Let go outside the window.
			_dragging = false


## Dragging the strip swings it, and the wheel over it moves it along. This only
## watches: the buttons still get the events, and ignore a press that swung.
func _swing(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var inside: bool = _window.get_global_rect().has_point(event.position)
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_holding = inside
					_swung = false
					_held_for = 0.0
					if inside:
						_speed = 0.0
						_moved_at = Time.get_ticks_msec()
				else:
					_holding = false
					# Held still before letting go: it stays put.
					if Time.get_ticks_msec() - _moved_at > 100:
						_speed = 0.0
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN when event.pressed and inside:
				_speed = 0.0
				var way := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				_slide_strip(_strip.position.x + way * (PICK.x + PICK_GAP))
	elif event is InputEventMouseMotion and _holding:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_holding = false
			return
		_held_for += event.relative.x
		_swung = _swung or absf(_held_for) >= SWING_START
		if not _swung:
			return
		var now := Time.get_ticks_msec()
		_speed = event.relative.x / maxf(0.008, (now - _moved_at) / 1000.0)
		_moved_at = now
		_slide_strip(_strip.position.x + event.relative.x)


## Left and right pick the monster too.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or all:
		return
	if event.is_action_pressed("move_left"):
		step(-1)
	elif event.is_action_pressed("move_right"):
		step(1)


func _draw_tree() -> void:
	if all:
		RanchArt.panel(_tree, AREA, GRAPH, RanchArt.WOOD)
		return
	RanchArt.panel(_tree, AREA, RanchArt.PAPER, RanchArt.WOOD)
	for side: String in ["before", "into"]:
		var count: int = tree()[side].size()
		if count == 0:
			continue
		# Out from the monster, along an upright bar, then across to each of the others.
		var way := -1.0 if side == "before" else 1.0
		var end := (BEFORE_FEET_X if way < 0.0 else AFTER_FEET_X) - way * 65.0
		var bar := end - way * 22.0
		var top := minf(_middle(), _row(0, count))
		var bottom := maxf(_middle(), _row(count - 1, count))
		_draw_line_piece(Vector2(_own_x() + way * 65.0, _middle()), Vector2(bar, _middle()))
		_draw_line_piece(Vector2(bar, top), Vector2(bar, bottom))
		for i in count:
			_draw_line_piece(Vector2(bar, _row(i, count)), Vector2(end, _row(i, count)))


## A level or upright piece of those lines, square at its ends so that corners close.
func _draw_line_piece(from: Vector2, to: Vector2) -> void:
	var half := Vector2.ONE * LINE_WIDTH / 2.0
	_tree.draw_rect(Rect2(from.min(to) - half, (to - from).abs() + half * 2.0), LINE)


## The page with every tree: a dark grid with a band for each tier, and a faint line
## with square corners from each monster to what it can become. Those of the monster
## pointed at light up, gold where that has been found out.
func _draw_graph(page: Control) -> void:
	var square := GRID_STEP * ZOOMS[_zoom_index]
	var middle := AREA.get_center() + _pan
	var x := AREA.position.x + fposmod(middle.x - AREA.position.x, square)
	while x < AREA.end.x:
		page.draw_line(Vector2(x, AREA.position.y), Vector2(x, AREA.end.y), GRID, 2.0)
		x += square
	var y := AREA.position.y + fposmod(middle.y - AREA.position.y, square)
	while y < AREA.end.y:
		page.draw_line(Vector2(AREA.position.x, y), Vector2(AREA.end.x, y), GRID, 2.0)
		y += square
	for h in range(0, _rows.size(), 2):
		var from := _on_screen(Vector2(0.0, AREA.end.y - _rise * (h + 1))).y
		page.draw_rect(Rect2(AREA.position.x, from, AREA.size.x, _rise * ZOOMS[_zoom_index]), BAND)
	for arrow in _arrows:
		_draw_link(page, arrow, ARROW_DIM)
	var traced := _traced_arrows()
	# The found ones over the others, so that where they meet the brighter stays whole.
	for layer in 2:
		for arrow in traced:
			var is_found := route_found(arrow[0], arrow[1])
			if layer == (1 if is_found else 0):
				_draw_link(page, arrow, ARROW if is_found else ARROW_TRACED)


## Up from one monster, level between the bands, and up into the other. All the
## arrows between two bands run level along the same line.
func _draw_link(page: Control, arrow: Array, color: Color) -> void:
	var times := _graph_shrink
	var start: Vector2 = _nodes[arrow[0]] - Vector2(0.0, 30.0 * times)
	var end: Vector2 = _nodes[arrow[1]] + Vector2(0.0, 40.0 * times)
	var level: float = end.y + 14.0 * times
	page.draw_polyline(PackedVector2Array([start, Vector2(start.x, level),
			Vector2(end.x, level), Vector2(end.x, end.y + 6.0 * times)]), color, ARROW_WIDTH)
	page.draw_colored_polygon(PackedVector2Array([end + Vector2(-5.0, 7.0) * times, end,
			end + Vector2(5.0, 7.0) * times]), color)


func _add_label(label: Label, top: float, print_size: int) -> void:
	label.position = Vector2(0.0, top)
	label.size = Vector2(1280.0, 45.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", print_size)
	label.add_theme_color_override("font_color", Color("fff1d6"))
	label.add_theme_color_override("font_shadow_color", RanchArt.INK)
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	_screen.add_child(label)


## The monsters that those grow into, as the trees list them.
func _grown_from(parents: Array) -> Array:
	var found_here := {}
	for parent: String in parents:
		for branch: Dictionary in data.get(parent, {}).get("into", []):
			if not branch["sprite"] in parents:
				found_here[branch["sprite"]] = true
	return found_here.keys()


## The monsters that nothing evolves into: the ones the strip lists first.
func _babies() -> Array:
	var evolved := {}
	for entry: Dictionary in data.values():
		for branch: Dictionary in entry["into"]:
			evolved[branch["sprite"]] = true
	return data.keys().filter(func(sprite: String) -> bool: return not evolved.has(sprite))

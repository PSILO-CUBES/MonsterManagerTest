class_name Monstropedia
extends CanvasLayer
## The Monstropedia: the evolution tree of one baby at a time (the baby on the left,
## a line to each monster it can become, and beside each a box with its name and how
## to get it), picked from a strip of babies below, or every tree on one page.
## What you have not found out yet is a black shape and "???". The trees are in
## evolution_data.gd, what you know in Game.evolution_seen, evolution_hinted,
## evolution_known and evolution_routes.

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const AREA := Rect2(120.0, 70.0, 1040.0, 520.0)
const BASE_FEET := Vector2(260.0, 0.0)
const BRANCH_FEET_X := 600.0
const BOX_X := 760.0
const BOX_SIZE := Vector2(360.0, 100.0)
## Art is shown this much bigger than on the ranch.
const SHRINK := 1.3
const LINE := Color("222034")
const LINE_WIDTH := 12.0
const BOX := Color("2b2b2b")
## One baby in the strip below the tree, and the room between them and above.
const PICK := Vector2(110.0, 86.0)
const PICK_GAP := 14.0
const STRIP_Y := 604.0
## The middle of the strip: between the page tabs and the close button.
const STRIP_X := 735.0
## The page with every tree.
const GRAPH := Color("66779a")
const GRID := Color("7587aa")
const ARROW := Color("e8b64a")
const ARROW_UNSEEN := Color("2f3750")
## Half the width of a monster on it, before it shrinks to fit.
const NODE_HALF := 50.0
const GRAPH_STEP := 300.0
const ARROW_WIDTH := 6.0
## How far apart the arrows of two monsters turn, so that each can be followed.
const LANE := 20.0
const GRAPH_MARGIN := 110.0
## How far the page with every tree can be zoomed in; at the first it all fits.
const ZOOMS: Array[float] = [1.0, 1.25, 1.5, 2.0, 2.5, 3.0]
const GRID_STEP := 32.0

## The babies in the strip, by sheet, and which one is on screen.
var ids: Array[String] = []
## The trees: what each monster can become (evolution_data.gd). Replaced in tests.
var data: Dictionary = EvolutionData.TREES
var selected := 0
var left_button := Button.new()
var right_button := Button.new()
var close_button := Button.new()
## The two pages: one baby at a time, or every tree.
var single_tab := Button.new()
var all_tab := Button.new()
var zoom_out_button := Button.new()
var zoom_in_button := Button.new()
## Whether the page with every tree is showing.
var all := false

var _screen := Control.new()
var _title := Label.new()
## Holds the pictures and boxes of the tree on screen, and draws its lines.
var _tree := Control.new()
## The row of babies to pick from, one button each.
var _strip := Control.new()
var _picks: Array[Button] = []
## The all trees page: where each monster stands, the arrows between them, and
## their names and the size they are drawn at.
var _nodes := {}
var _arrows: Array[Array] = []
var _names := {}
var _graph_shrink := 1.0
## Which of ZOOMS it is at, how far it has been dragged, and whether it is being.
var _zoom_index := 0
var _pan := Vector2.ZERO
var _dragging := false
var _zoom_hint := Label.new()


func _ready() -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	# Covers the ranch, so clicks stay in the menu.
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)

	_add_label(_title, 14.0, 36)
	_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_tree)
	_screen.add_child(_tree)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_strip)

	ids.assign(_babies())
	var total := ids.size() * (PICK.x + PICK_GAP) - PICK_GAP
	var left := STRIP_X - total / 2.0
	for i in ids.size():
		var pick := Button.new()
		pick.position = Vector2(left + i * (PICK.x + PICK_GAP), STRIP_Y)
		pick.size = PICK
		pick.focus_mode = Control.FOCUS_NONE
		pick.pressed.connect(select.bind(i))
		pick.add_child(_picture(ids[i], Vector2(PICK.x / 2.0, PICK.y - 10.0), Color.WHITE, 0.8))
		_screen.add_child(pick)
		_picks.append(pick)
	for arrow: Button in [left_button, right_button]:
		arrow.text = "<" if arrow == left_button else ">"
		arrow.size = Vector2(60.0, PICK.y)
		arrow.focus_mode = Control.FOCUS_NONE
		_screen.add_child(arrow)
	left_button.position = Vector2(left - 80.0, STRIP_Y)
	right_button.position = Vector2(left + total + 20.0, STRIP_Y)
	left_button.pressed.connect(step.bind(-1))
	right_button.pressed.connect(step.bind(1))
	close_button.text = "Close (M)"
	close_button.position = Vector2(1040.0, 630.0)
	close_button.size = Vector2(200.0, 48.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	_screen.add_child(close_button)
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
	_zoom_hint.text = "Scroll to zoom, drag to move"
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
	for i in ids.size():
		if Game.monsters.any(func(m: RaisedMonster) -> bool: return m.sprite == ids[i]):
			selected = i
			break
	visible = true
	_show()


func close() -> void:
	visible = false


## Picks the baby whose tree to look at.
func select(index: int) -> void:
	selected = index
	_show()


## The next baby along, round to the other end.
func step(by: int) -> void:
	select(posmod(selected + by, ids.size()))


## Switches between one tree and all of them.
func show_all(on: bool) -> void:
	all = on
	_dragging = false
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
	for button: Button in _picks + [left_button, right_button]:
		button.visible = not all
	for control: Control in [zoom_out_button, zoom_in_button, _zoom_hint]:
		control.visible = all
	zoom_out_button.disabled = _zoom_index == 0
	zoom_in_button.disabled = _zoom_index == ZOOMS.size() - 1
	if all:
		_title.text = "Monstropedia: all evolutions"
		_show_all_trees()
		_tree.queue_redraw()
		return
	_title.text = "Monstropedia: %s" % tree()["name"] if found(ids[selected]) \
			else "Monstropedia: ???"
	var branches: Array = tree()["into"]
	var baby := Color.WHITE if found(ids[selected]) else Color.BLACK
	_tree.add_child(_picture(ids[selected], Vector2(BASE_FEET.x, _middle() + 45.0), baby))
	for i in branches.size():
		_add_branch(branches[i], _row(i, branches.size()))
	for i in _picks.size():
		_picks[i].get_child(0).self_modulate = Color.WHITE if found(ids[i]) else Color.BLACK
		var style := StyleBoxFlat.new()
		style.bg_color = BOX
		style.set_corner_radius_all(9)
		style.set_border_width_all(6 if i == selected else 0)
		style.border_color = RanchArt.GOLD
		for state in ["normal", "hover", "pressed", "focus"]:
			_picks[i].add_theme_stylebox_override(state, style)
	_tree.queue_redraw()


## The tree on screen.
func tree() -> Dictionary:
	return data[ids[selected]]


## Every monster once, in columns by how many evolutions it takes to get there, with
## an arrow for each way of becoming another. A monster that more than one can
## become stands once, with an arrow from each. Ones you have not found are shapes.
func _show_all_trees() -> void:
	_layout_graph()
	# Laid out again at each zoom, not stretched, so that the writing stays sharp.
	var times := ZOOMS[_zoom_index]
	_graph_shrink *= times
	for sprite: String in _nodes:
		_nodes[sprite] = AREA.get_center() + (_nodes[sprite] - AREA.get_center()) * times + _pan
	# Cuts off what is past the edge of the page. Inside, places are still the screen's.
	var frame := Control.new()
	frame.position = AREA.position + Vector2.ONE * 6.0
	frame.size = AREA.size - Vector2.ONE * 12.0
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.add_child(frame)
	var page := Control.new()
	page.position = -frame.position
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.draw.connect(_draw_graph.bind(page))
	frame.add_child(page)
	for sprite: String in _nodes:
		var middle: Vector2 = _nodes[sprite]
		page.add_child(_picture(sprite, middle + Vector2(0.0, 40.0 * _graph_shrink),
				Color.WHITE if found(sprite) else Color.BLACK, _graph_shrink))
		if found(sprite):
			var name_label := Label.new()
			name_label.text = _names[sprite]
			name_label.position = Vector2(middle.x - 80.0, middle.y + 46.0 * _graph_shrink)
			name_label.size.x = 160.0
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			# The last ones stand close above each other: their names go beside them.
			if not data.has(sprite):
				name_label.position = middle + Vector2(NODE_HALF * _graph_shrink + 12.0, -10.0)
				name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_label.add_theme_color_override("font_color", Color("fff1d6"))
			page.add_child(name_label)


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
	# How many evolutions in: the longest way from any baby.
	var depth := {}
	for sprite in order:
		depth[sprite] = 0
	for pass_number in order.size():
		for child: String in parents:
			for parent: String in parents[child]:
				depth[child] = maxi(depth[child], depth[parent] + 1)
	var columns := 1
	for sprite in order:
		columns = maxi(columns, depth[sprite] + 1)
	var rows := {}
	var most := 1
	for column in columns:
		var here := order.filter(func(s: String) -> bool: return depth[s] == column)
		# Level with where its parents stand, to keep the arrows from crossing.
		if column > 0:
			var aim := func(s: String) -> float:
				var total := 0.0
				for parent: String in parents[s]:
					total += rows[parent]
				return total / parents[s].size()
			here.sort_custom(func(a: String, b: String) -> bool:
				return aim.call(a) < aim.call(b) or (aim.call(a) == aim.call(b)
						and order.find(a) < order.find(b)))
		for i in here.size():
			rows[here[i]] = (i + 0.5) / here.size()
		most = maxi(most, here.size())
	_graph_shrink = clampf((AREA.size.y - 60.0) / most / 130.0, 0.5, 1.0)
	var step := minf(GRAPH_STEP, (AREA.size.x - 2.0 * GRAPH_MARGIN) / maxi(1, columns - 1))
	for sprite in order:
		_nodes[sprite] = Vector2(
				AREA.get_center().x + (depth[sprite] - (columns - 1) / 2.0) * step,
				AREA.position.y + 30.0 + (AREA.size.y - 60.0) * rows[sprite])


## Whether you have, or have found out about, a monster.
func found(sprite: String) -> bool:
	return Game.evolution_seen.has(sprite) \
			or Game.monsters.any(func(m: RaisedMonster) -> bool: return m.sprite == sprite)


## Whether the branch's monster has been found out, and its way there.
func seen(branch: Dictionary) -> bool:
	return found(branch["sprite"])


## You get the vague hints of the tree on screen once you have a monster of it to watch.
func hinted(branch: Dictionary) -> bool:
	var root := ids[selected]
	return Game.evolution_hinted.has(branch["sprite"]) or Game.monsters.any(
			func(m: RaisedMonster) -> bool: return m.hatched and m.root == root)


## The exact way there is yours once you have been that monster, by that way.
func known(branch: Dictionary) -> bool:
	return Game.evolution_known.has(branch["sprite"]) \
			or route_found(ids[selected], branch["sprite"])


## Whether one monster growing into another has been found out. Having the second is
## enough when there is only one way to it; where branches merge it has to have happened.
func route_found(from: String, to: String) -> bool:
	if Game.evolution_routes.has(EvolutionData.route_key(from, to)):
		return true
	var ways := 0
	for entry: Dictionary in data.values():
		for branch: Dictionary in entry["into"]:
			if branch["sprite"] == to:
				ways += 1
	return ways == 1 and found(to)


func _middle() -> float:
	return AREA.position.y + AREA.size.y / 2.0


## The middle height of one of the rows the branches are spread over.
func _row(index: int, count: int) -> float:
	var room := AREA.size.y - 40.0
	return AREA.position.y + 20.0 + room * (index + 0.5) / count


func _add_branch(branch: Dictionary, middle: float) -> void:
	var tint := Color.WHITE if seen(branch) else Color.BLACK
	_tree.add_child(_picture(branch["sprite"], Vector2(BRANCH_FEET_X, middle + 45.0), tint))
	var box := PanelContainer.new()
	box.position = Vector2(BOX_X, middle - BOX_SIZE.y / 2.0)
	box.custom_minimum_size = BOX_SIZE
	box.size = BOX_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = BOX
	style.set_corner_radius_all(9)
	style.set_content_margin_all(9.0)
	box.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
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
		line.add_theme_color_override("font_color", Color("cbdbfc") if tier[1] else Color("847e87"))
		column.add_child(line)
	_tree.add_child(box)


func _picture(sprite: String, feet: Vector2, tint: Color, shrink := SHRINK) -> Sprite2D:
	var picture := Sprite2D.new()
	MonsterShade.show_portrait(picture, sprite, feet, shrink, tint)
	return picture


## The wheel and dragging, on the page with every tree.
func _input(event: InputEvent) -> void:
	if not visible or not all:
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
	elif event is InputEventMouseMotion and _dragging:
		if event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
			_move_graph(_pan + event.relative)
		else:
			# Let go outside the window.
			_dragging = false


## Left and right pick the baby too.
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
	var count: int = tree()["into"].size()
	for i in count:
		_tree.draw_line(Vector2(BASE_FEET.x + 85.0, _middle()),
				Vector2(BRANCH_FEET_X - 85.0, _row(i, count)), LINE, LINE_WIDTH)


## The page with every tree: a dark grid, and an arrow from each monster to what it
## can become, gold where that has been found out.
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
	var half := NODE_HALF * _graph_shrink
	# Arrows nobody has found first, then the found ones over them, so that where
	# they share a line the gold stays whole.
	for found_pass in [false, true]:
		for arrow in _arrows:
			if route_found(arrow[0], arrow[1]) != found_pass:
				continue
			var from: Vector2 = _nodes[arrow[0]]
			var to: Vector2 = _nodes[arrow[1]]
			var color := ARROW if found_pass else ARROW_UNSEEN
			var start := Vector2(from.x + half, from.y)
			var end := Vector2(to.x - half - 16.0, to.y)
			var lane := data.keys().find(arrow[0]) - (data.size() - 1) / 2.0
			var turn := clampf((start.x + end.x) / 2.0 + lane * LANE * ZOOMS[_zoom_index], start.x + 8.0, end.x - 8.0)
			var points := PackedVector2Array([start, Vector2(turn, start.y),
					Vector2(turn, end.y), end + Vector2(2.0, 0.0)])
			page.draw_polyline(points, color, ARROW_WIDTH)
			# Square corners, so that the lines join without a notch.
			for corner in [points[1], points[2]]:
				page.draw_rect(Rect2(corner - Vector2.ONE * ARROW_WIDTH / 2.0,
						Vector2.ONE * ARROW_WIDTH), color)
			page.draw_colored_polygon(PackedVector2Array([end + Vector2(0.0, -11.0),
					end + Vector2(18.0, 0.0), end + Vector2(0.0, 11.0)]), color)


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


## The monsters that nothing evolves into: the ones the strip lists.
func _babies() -> Array:
	var evolved := {}
	for entry: Dictionary in data.values():
		for branch: Dictionary in entry["into"]:
			evolved[branch["sprite"]] = true
	return data.keys().filter(func(sprite: String) -> bool: return not evolved.has(sprite))

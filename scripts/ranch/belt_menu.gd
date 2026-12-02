class_name BeltMenu
extends CanvasLayer
## Your tool belt: a round socket each for the rope, the cage and the bait you take
## on a hunt. Click one for a list of what you own of that kind, and click there to
## hang it on the belt. Opened from the globe.

signal closed

const KINDS := {"rope": "Rope", "cage": "Cage", "bait": "Bait"}
## The strap, and the middles of its sockets.
const STRAP := Rect2(-12.0, 252.0, 1304.0, 84.0)
const FIRST := Vector2(340.0, 294.0)
const STEP := 300.0
const SOCKET := 72.0
## One line of the list under a socket.
const ROW := Vector2(276.0, 60.0)

## The socket whose list is open, a key of KINDS, or "".
var opened := ""

var _screen := Control.new()
var _board := Control.new()
var _mouse := Vector2.ZERO


func _ready() -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_board_input)
	_screen.add_child(_board)
	var button := Button.new()
	button.text = "Back (Esc)"
	button.position = Vector2(550.0, 657.0)
	button.size = Vector2(180.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(close)
	_screen.add_child(button)


func open() -> void:
	opened = ""
	visible = true
	_board.queue_redraw()


func close() -> void:
	visible = false
	closed.emit()


## Esc closes the list first, then the screen.
func back() -> void:
	if opened == "":
		close()
	else:
		opened = ""
		_board.queue_redraw()


func socket_at(kind: String) -> Vector2:
	return FIRST + Vector2(KINDS.keys().find(kind) * STEP, 0.0)


## Where each thing in the open list is.
func row_at(index: int) -> Rect2:
	return Rect2(socket_at(opened) + Vector2(-ROW.x / 2.0, SOCKET + 24.0 + index * ROW.y), ROW)


func _socket_under(point: Vector2) -> String:
	for kind: String in KINDS:
		if socket_at(kind).distance_to(point) < SOCKET:
			return kind
	return ""


## The gear in the open list under a point, or "".
func _row_under(point: Vector2) -> String:
	if opened != "":
		var choices := Game.gear_for(opened)
		for i in choices.size():
			if row_at(i).has_point(point):
				return choices[i]
	return ""


func _on_board_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
		_board.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var chosen := _row_under(_mouse)
		var socket := _socket_under(_mouse)
		if chosen != "":
			Game.equip(chosen)
			opened = ""
		else:
			opened = socket if socket != opened else ""


# --- Looks ------------------------------------------------------------------

func _draw_board() -> void:
	var row := _row_under(_mouse)
	var socket := _socket_under(_mouse)
	var shown := row
	if shown == "" and socket != "":
		shown = Game.belt[socket]
	var box := Rect2(290.0, 40.0, 700.0, 112.0)
	RanchArt.panel(_board, box, RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.text(_board, "Tool belt" if shown == "" else HuntData.GEAR[shown]["name"], Vector2(640.0, 84.0),
			RanchArt.BIG, RanchArt.INK if shown == "" else RanchArt.ACCENT)
	RanchArt.text(_board, "Click a socket to choose what to bring" if shown == "" else HuntData.GEAR[shown]["about"],
			Vector2(640.0, 124.0), RanchArt.SMALL, RanchArt.INK)

	RanchArt.panel(_board, STRAP, RanchArt.WOOD, RanchArt.WOOD_DARK)
	# The stitches along both edges.
	for x in range(6, 1280, 24):
		for y: float in [STRAP.position.y + 12.0, STRAP.end.y - 15.0]:
			_board.draw_rect(Rect2(x, y, 12.0, 3.0), RanchArt.CREAM)
	for kind: String in KINDS:
		var at := socket_at(kind)
		_disc(at + Vector2(0.0, 6.0), SOCKET, Color("45283c"))
		_disc(at, SOCKET, RanchArt.GOLD if kind == opened or kind == socket else Color("cbdbfc"))
		_disc(at, SOCKET - 6.0, RanchArt.WOOD_DARK)
		_disc(at, SOCKET - 12.0, Color("323c58"))
		GearIcon.paint(_board, Game.belt[kind], at, 3 if kind == "rope" else 4)
		if Game.belt[kind] == "sleep_bait":
			RanchArt.text(_board, "x%d" % Game.sleep_bait, at + Vector2(0.0, 54.0), RanchArt.SMALL, Color.WHITE, RanchArt.INK)
		RanchArt.text(_board, KINDS[kind], at + Vector2(0.0, -SOCKET - 15.0), RanchArt.BIG, RanchArt.PAPER, RanchArt.INK)

	if opened == "":
		return
	var choices := Game.gear_for(opened)
	for i in choices.size():
		var id := choices[i]
		var area := row_at(i)
		RanchArt.panel(_board, area.grow_individual(0.0, 0.0, 0.0, -6.0),
				Color("ffffff") if id == row else RanchArt.PAPER,
				RanchArt.GOLD if id == Game.belt[opened] else RanchArt.WOOD)
		GearIcon.paint(_board, id, area.position + Vector2(36.0, 27.0), 2)
		var label: String = HuntData.GEAR[id]["name"]
		if HuntData.GEAR[id].has("pack"):
			label += " x%d" % Game.sleep_bait
		RanchArt.text(_board, label, area.position + Vector2(165.0, 33.0), RanchArt.SMALL, RanchArt.INK)


## A circle of art pixels.
func _disc(middle: Vector2, radius: float, color: Color) -> void:
	var p := float(RanchArt.PX)
	var rows := int(radius / p)
	for y in range(-rows, rows):
		var half := roundf(sqrt(maxf(0.0, radius * radius - pow((y + 0.5) * p, 2.0))) / p) * p
		_board.draw_rect(Rect2(middle.x - half, middle.y + y * p, half * 2.0, p), color)

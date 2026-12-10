class_name ModuleMenu
extends MenuScreen
## Where modules are plugged in: the sockets on the left, a drawer with the ones you
## own on the right, and what the one you point at does on top. Drag a key into a
## socket to plug it in, and out of it to take it back. Opened from the globe and
## from Manage.

const PX := 3
const KEY := ModuleKey.SIZE * PX
## The metal block the sockets are in, and the middle of the first one's mouth.
const BLOCK := Rect2(0.0, 190.0, 150.0, 440.0)
const FIRST_SOCKET := Vector2(150.0, 250.0)
const SOCKET_STEP := 106.0
## The drawer once it is out.
const DRAWER := Rect2(820.0, 190.0, 420.0, 440.0)
const ROW_STEP := 68.0
## Let go this near a socket and the key goes in.
const SNAP := 110.0
## This near, the key in your hand already sits plugged in; from SNAP on it is drawn
## in the more the nearer you bring it.
const SEATED := 42.0
const SLIDE_SECONDS := 0.25
const PLUG_SECONDS := 0.14
const SPARK_SECONDS := 0.3

## Which tab is open, a key of ModuleData.TYPES.
var type := "analyzer"
var tabs := {}
## The key in your hand, "" if none.
var held := ""

## Everything that is drawn, and takes the dragging.
var _board := Control.new()
## Where on the key it was picked up.
var _grab := Vector2.ZERO
var _mouse := Vector2.ZERO
## How far out the drawer is, 0 to 1.
var _out := 0.0
## The socket a key is going into, seconds since it was let go, and how far from
## in place it was then.
var _plugging := -1
var _plug_time := 0.0
var _plug_from := Vector2.ZERO
## The socket the key in your hand is seated in, -1 if none.
var _seated := -1
## The socket sparks are flying from, and for how long they have.
var _sparking := -1
var _spark_time := 0.0


func _ready() -> void:
	build(0.9)
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_board_input)
	_screen.add_child(_board)

	var group := ButtonGroup.new()
	for id: String in ModuleData.TYPES:
		var tab := Button.new()
		tab.text = ModuleData.TYPES[id]["name"]
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.size = Vector2(180.0, 48.0)
		tab.pressed.connect(show_type.bind(id))
		_screen.add_child(tab)
		tabs[id] = tab
	add_close_button()


func open() -> void:
	held = ""
	_out = 0.0
	_plugging = -1
	_seated = -1
	_sparking = -1
	tabs[type].set_pressed_no_signal(true)
	visible = true


func close() -> void:
	held = ""
	visible = false


func show_type(id: String) -> void:
	type = id


func _process(delta: float) -> void:
	if not visible:
		return
	_out = minf(1.0, _out + delta / SLIDE_SECONDS)
	# They click, and spark, as the plug goes home: in your hand, or sliding in after
	# you let go short of it.
	_spark_time += delta
	if _spark_time > SPARK_SECONDS:
		_sparking = -1
	var near := _socket_near()
	var seated := near if _pull(near) >= 1.0 else -1
	if seated != _seated:
		_seated = seated
		if seated >= 0:
			_spark(seated)
	if _plugging >= 0:
		_plug_time += delta
		if _plug_time >= PLUG_SECONDS:
			_spark(_plugging)
			_plugging = -1
	var x := _drawer().position.x + 24.0
	for id: String in tabs:
		tabs[id].position = Vector2(x, DRAWER.position.y + 18.0)
		x += 192.0
	_board.queue_redraw()


func _spark(socket: int) -> void:
	_sparking = socket
	_spark_time = 0.0

## The modules in the open tab of the drawer.
func in_drawer() -> Array[String]:
	return Game.modules.filter(func(id: String) -> bool:
		return ModuleData.MODULES[id]["type"] == type and not Game.sockets.has(id))


## Where a module's key lies, its top left corner.
func place_of(id: String) -> Vector2:
	var socket := Game.sockets.find(id)
	if socket >= 0:
		return _plugged_at(socket)
	return _drawer().position + Vector2((DRAWER.size.x - KEY.x) / 2.0,
			92.0 + in_drawer().find(id) * ROW_STEP)


## The middle of a socket's mouth.
func socket_at(socket: int) -> Vector2:
	return FIRST_SOCKET + Vector2(0.0, socket * SOCKET_STEP)


func _plugged_at(socket: int) -> Vector2:
	return socket_at(socket) - Vector2(ModuleKey.PLUG * PX, KEY.y / 2.0)


func _drawer() -> Rect2:
	var gone := (1.0 - ease(_out, 0.3)) * (1280.0 - DRAWER.position.x)
	return Rect2(DRAWER.position + Vector2(roundf(gone), 0.0), DRAWER.size)


## The key under a point, "" if none.
func _key_at(point: Vector2) -> String:
	var here: Array[String] = in_drawer()
	here.append_array(Game.sockets.filter(func(id: String) -> bool: return id != ""))
	for id in here:
		if Rect2(place_of(id), KEY).has_point(point):
			return id
	return ""


## The socket the key in your hand would go into, -1 if none.
func _socket_near() -> int:
	if held == "":
		return -1
	var nearest := -1
	var best := SNAP
	for socket in ModuleData.SOCKETS:
		var distance := _gap(socket)
		if distance < best:
			best = distance
			nearest = socket
	return nearest


## How far the plug of the key in your hand is from a socket. Pushed in past the
## mouth is no further.
func _gap(socket: int) -> float:
	var from := _mouse - _grab + Vector2(0.0, KEY.y / 2.0) - socket_at(socket)
	return Vector2(maxf(from.x, 0.0), from.y).length()


## How much a socket has drawn in the key in your hand, 0 to 1.
func _pull(socket: int) -> float:
	return 0.0 if socket < 0 else 1.0 - smoothstep(SEATED, SNAP, _gap(socket))


## Where the key in your hand shows, its top left corner.
func _held_at() -> Vector2:
	var loose := _mouse - _grab
	var near := _socket_near()
	if near < 0:
		return RanchArt.snap(loose)
	return RanchArt.snap(loose.lerp(_plugged_at(near), _pull(near)))

func _on_board_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			held = _key_at(_mouse)
			if held != "":
				_grab = _mouse - place_of(held)
		else:
			_let_go()


## Near a socket the key goes in. Anywhere else it goes back to the drawer.
func _let_go() -> void:
	if held == "":
		return
	var socket := _socket_near()
	if socket >= 0:
		_plug_from = _held_at() - _plugged_at(socket)
		# Already clicked in while you held it: nothing left to slide or spark.
		_plugging = -1 if socket == _seated and _pull(socket) >= 1.0 else socket
		_plug_time = 0.0
		_seated = -1
		Game.plug(held, socket)
	else:
		type = ModuleData.MODULES[held]["type"]
		tabs[type].set_pressed(true)
		Game.unplug(held)
	held = ""


# --- Looks ------------------------------------------------------------------

func _draw_board() -> void:
	var shown := held if held != "" else _key_at(_mouse)
	_draw_about(shown)

	var drawer := _drawer()
	RanchArt.panel(_board, drawer, Color("323c58"), RanchArt.WOOD)
	for id in in_drawer():
		if id != held:
			ModuleKey.paint(_board, id, place_of(id), PX)
	if in_drawer().is_empty():
		RanchArt.text(_board, "Nothing here", drawer.get_center(), RanchArt.SMALL, Color("9badb7"))

	for socket in ModuleData.SOCKETS:
		var id := Game.sockets[socket]
		if id != "" and id != held:
			var push := Vector2.ZERO
			if socket == _plugging:
				push = RanchArt.snap(_plug_from * (1.0 - minf(1.0, _plug_time / PLUG_SECONDS)))
			# One that the key in your hand is about to replace is hidden by it.
			if socket != _socket_near() or _pull(socket) < 1.0:
				ModuleKey.paint(_board, id, _plugged_at(socket) + push, PX)
	# Nearly in, it goes under the block as a plugged one does.
	var going_in := held != "" and _pull(_socket_near()) > 0.85
	if going_in:
		ModuleKey.paint(_board, held, _held_at(), PX)
	# Over the keys, so that their plugs are inside it.
	_draw_block()
	if _sparking >= 0:
		_draw_sparks(socket_at(_sparking), _spark_time / SPARK_SECONDS)
	if held != "" and not going_in:
		ModuleKey.paint(_board, held, _held_at(), PX)


func _draw_about(id: String) -> void:
	var box := Rect2(290.0, 40.0, 700.0, 112.0)
	RanchArt.panel(_board, box, RanchArt.PAPER, RanchArt.WOOD)
	var middle := box.get_center().x
	if id == "":
		RanchArt.text(_board, "Modules", Vector2(middle, 84.0), RanchArt.BIG, RanchArt.INK)
		RanchArt.text(_board, "Drag a key into a socket" if not Game.modules.is_empty()
				else "Buy modules in the shop", Vector2(middle, 124.0), RanchArt.SMALL, RanchArt.INK)
		return
	RanchArt.text(_board, ModuleData.MODULES[id]["name"], Vector2(middle, 84.0), RanchArt.BIG, RanchArt.ACCENT)
	RanchArt.text(_board, ModuleData.MODULES[id]["about"], Vector2(middle, 124.0), RanchArt.SMALL, RanchArt.INK)


## The block of sockets: a lamp and a mouth for each.
func _draw_block() -> void:
	RanchArt.panel(_board, BLOCK.grow_individual(12.0, 0.0, 0.0, 0.0), RanchArt.WOOD, RanchArt.WOOD_DARK)
	var near := _socket_near()
	for socket in ModuleData.SOCKETS:
		var mouth := socket_at(socket)
		var id := Game.sockets[socket]
		var seated := near == socket and _pull(socket) >= 1.0
		var full := seated or (id != "" and id != held)
		# The metal collar round the mouth.
		_board.draw_rect(Rect2(mouth + Vector2(-60.0, -33.0), Vector2(66.0, 66.0)), RanchArt.INK)
		_board.draw_rect(Rect2(mouth + Vector2(-57.0, -30.0), Vector2(60.0, 60.0)), ModuleKey.METAL_DARK)
		_board.draw_rect(Rect2(mouth + Vector2(-57.0, -30.0), Vector2(60.0, 51.0)), ModuleKey.METAL)
		_board.draw_rect(Rect2(mouth + Vector2(-57.0, -30.0), Vector2(60.0, 3.0)), Color.WHITE)
		if not full:
			_board.draw_rect(Rect2(mouth + Vector2(-33.0, -15.0), Vector2(36.0, 30.0)), RanchArt.INK)
		var lamp := Color("45283c")
		if near == socket and not seated:
			lamp = RanchArt.GOLD
		elif full:
			lamp = Color("99e550")
		_board.draw_rect(Rect2(mouth + Vector2(-108.0, -12.0), Vector2(24.0, 24.0)), RanchArt.INK)
		_board.draw_rect(Rect2(mouth + Vector2(-105.0, -9.0), Vector2(18.0, 18.0)), lamp)


## Sparks from a socket as a key clicks in.
func _draw_sparks(at: Vector2, t: float) -> void:
	for i in 8:
		var way := Vector2.from_angle(-PI / 2.0 + PI * i / 7.0)
		var spot := RanchArt.snap(at + way * (36.0 + 48.0 * t))
		_board.draw_rect(Rect2(spot, Vector2.ONE * PX * 2.0), Color(RanchArt.GOLD, 1.0 - t))

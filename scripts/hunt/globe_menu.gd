class_name GlobeMenu
extends CanvasLayer
## The globe: drag to turn it, and pick a place to go and catch monsters. The
## places are listed in hunt_data.gd.

signal node_chosen(node_id: String)
signal modules_pressed
signal belt_pressed

## The globe's middle on screen, and its size in art pixels.
const MIDDLE := Vector2(640.0, 348.0)
const RADIUS := 80
const PIXEL := 3
## Its radius on screen. Dragging this far turns it one radian, so the ground
## stays under your cursor.
const REACH := float(RADIUS * PIXEL)
## Moving further than this with the button down is a drag, not a click.
const DRAG_DISTANCE := 8.0
## How far it can be tipped, in radians, so north stays up.
const MAX_TILT := 1.4
## A place is shown while it faces you at least this much: 0 is the globe's edge.
const IN_VIEW := 0.25
## The planet's map, in pixels.
const MAP_SIZE := Vector2i(512, 256)
## How far round a place there is always land, in radians.
const HOME_GROUND := 0.45
const SEA := Color("3b6f9e")
const SHALLOWS := Color("4b86b4")
## Each biome's ground, patches, details and shore, and how much of it the
## details cover: the lower the number, the more.
const BIOMES := {
	"plains": {"ground": Color("5c9a3c"), "patch": Color("6fb043"), "detail": Color("b9d965"),
			"shore": Color("eec39a"), "sparse": 0.5},
	"forest": {"ground": Color("3f7a34"), "patch": Color("356b30"), "detail": Color("1f4a2c"),
			"shore": Color("d9a066"), "sparse": 0.12},
	"desert": {"ground": Color("e3b26e"), "patch": Color("cf955c"), "detail": Color("f4d9a4"),
			"shore": Color("f4d9a4"), "sparse": 0.45},
	"volcano": {"ground": Color("524b55"), "patch": Color("3a3340"), "detail": Color("df7126"),
			"shore": Color("2c2733"), "sparse": 0.0},
	"swamp": {"ground": Color("6b6f33"), "patch": Color("55612c"), "detail": Color("35504a"),
			"shore": Color("8a6f30"), "sparse": 0.25},
	"snow": {"ground": Color("e6eef8"), "patch": Color("cbdbfc"), "detail": Color("ffffff"),
			"shore": Color("9fc4d8"), "sparse": 0.4},
}
const GlobeShader := preload("res://scripts/hunt/globe.gdshader")

static var _map: ImageTexture

## Which way it is turned: the longitude and latitude facing you, in radians.
var turn := 0.0
var tilt := 0.0
## One button per place, by its id.
var places := {}

var _screen := Control.new()
var _ball := ColorRect.new()
var _pins := Control.new()
## The button is down, and whether it has moved far enough to be a drag.
var _pressing := false
var _dragged := false
var _last := Vector2.ZERO

var belt_button := Button.new()


func _ready() -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)

	# Covers the ranch, so clicks stay in the menu.
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)

	_ball.position = MIDDLE - Vector2(REACH, REACH)
	_ball.size = Vector2(REACH, REACH) * 2.0
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = GlobeShader
	material.set_shader_parameter("pixels", RADIUS * 2.0)
	_ball.material = material
	_screen.add_child(_ball)
	_pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pins.draw.connect(_draw_pins)
	_screen.add_child(_pins)

	_add_label("Where to?", 18.0, 36)
	_add_label("Drag to turn the globe", 63.0, RanchArt.SMALL)

	for node_id: String in HuntData.NODES:
		var button := Button.new()
		button.text = HuntData.NODES[node_id]["name"]
		button.size = Vector2(132.0, 48.0)
		button.focus_mode = Control.FOCUS_NONE
		# Greyed out until it has a map.
		button.disabled = not HuntData.NODES[node_id].has("wild")
		button.pressed.connect(_choose.bind(node_id))
		_screen.add_child(button)
		places[node_id] = button

	var back := Button.new()
	back.text = "Back (Esc)"
	back.position = Vector2(550.0, 657.0)
	back.size = Vector2(180.0, 48.0)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	_screen.add_child(back)

	var modules := Button.new()
	modules.text = "Modules"
	modules.position = Vector2(1084.0, 657.0)
	modules.size = Vector2(180.0, 48.0)
	modules.focus_mode = Control.FOCUS_NONE
	modules.pressed.connect(func() -> void: modules_pressed.emit())
	_screen.add_child(modules)

	belt_button.text = "Tool belt"
	belt_button.position = Vector2(16.0, 657.0)
	belt_button.size = Vector2(180.0, 48.0)
	belt_button.focus_mode = Control.FOCUS_NONE
	belt_button.pressed.connect(func() -> void: belt_pressed.emit())
	_screen.add_child(belt_button)

	var first: Vector2 = HuntData.NODES.values()[0]["at"]
	turn = deg_to_rad(first.x)
	tilt = deg_to_rad(first.y)


func _add_label(text: String, top: float, print_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0.0, top)
	label.size = Vector2(1280.0, 45.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", print_size)
	label.add_theme_color_override("font_color", Color("fff1d6"))
	_screen.add_child(label)


## Paints the planet ahead of the globe being opened, while the loading bar runs.
static func prepare() -> void:
	if _map == null:
		var image: Image = await Transition.work(paint_map)
		_map = ImageTexture.create_from_image(image)


func open() -> void:
	if _map == null:
		_map = ImageTexture.create_from_image(paint_map())
	(_ball.material as ShaderMaterial).set_shader_parameter("map", _map)
	_pressing = false
	_dragged = false
	visible = true
	_turned()


func close() -> void:
	visible = false


## Runs before the buttons, so a drag can start on one without pressing it.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pressing = event.pressed
		if event.pressed:
			_dragged = false
			_last = event.position
	elif event is InputEventMouseMotion and _pressing:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			# Let go outside the window.
			_pressing = false
			return
		if not _dragged and event.position.distance_to(_last) <= DRAG_DISTANCE:
			return
		_dragged = true
		drag(event.position - _last)
		_last = event.position


## Turns the globe as a hand moving this far across it would.
func drag(moved: Vector2) -> void:
	turn = wrapf(turn - moved.x / REACH, -PI, PI)
	tilt = clampf(tilt + moved.y / REACH, -MAX_TILT, MAX_TILT)
	_turned()


func _choose(node_id: String) -> void:
	if not _dragged:
		node_chosen.emit(node_id)


## Turns a direction on the planet into one on screen: x right, y up, z towards
## you.
func view_basis() -> Basis:
	return Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, -turn)


## The way out from the middle of the planet at a longitude and latitude in
## degrees.
static func direction(at: Vector2) -> Vector3:
	var east := deg_to_rad(at.x)
	var north := deg_to_rad(at.y)
	return Vector3(cos(north) * sin(east), sin(north), cos(north) * cos(east))


## Where a place's pin is on screen, and in z how much it faces you.
func mark_of(node_id: String) -> Vector3:
	var seen := view_basis() * direction(HuntData.NODES[node_id]["at"])
	var on_screen := MIDDLE + Vector2(seen.x, -seen.y) * REACH
	return Vector3(on_screen.x, on_screen.y, seen.z)


## Puts everything where the globe's new facing has it.
func _turned() -> void:
	(_ball.material as ShaderMaterial).set_shader_parameter("to_planet", view_basis().transposed())
	var ids := places.keys()
	# The nearest last, so its button lies on top.
	ids.sort_custom(func(a: String, b: String) -> bool: return mark_of(a).z < mark_of(b).z)
	for node_id: String in ids:
		var mark := mark_of(node_id)
		var button: Button = places[node_id]
		button.visible = mark.z > IN_VIEW
		button.position = Vector2(mark.x - button.size.x / 2.0, mark.y + 15.0).round()
		_screen.move_child(button, -1)
	_pins.queue_redraw()


## A pin on each place in view.
func _draw_pins() -> void:
	for node_id: String in HuntData.NODES:
		var mark := mark_of(node_id)
		if mark.z <= IN_VIEW:
			continue
		var at := Vector2(mark.x, mark.y).round()
		var fill := RanchArt.GOLD if HuntData.NODES[node_id].has("wild") else Color("cbdbfc")
		for step: Array in [[12.0, RanchArt.INK], [9.0, fill], [3.0, RanchArt.ACCENT]]:
			var reach: float = step[0]
			_pins.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -reach),
					at + Vector2(reach, 0.0), at + Vector2(0.0, reach), at + Vector2(-reach, 0.0)]),
					step[1])


## Sea and land all round the planet. The land takes the biome of the nearest
## place, with ragged borders.
static func paint_map() -> Image:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	noise.seed = 7
	var homes: Array[Vector3] = []
	var styles: Array[Dictionary] = []
	for node_id: String in HuntData.NODES:
		homes.append(direction(HuntData.NODES[node_id]["at"]))
		styles.append(BIOMES[HuntData.NODES[node_id]["biome"]])
	var image := Image.create_empty(MAP_SIZE.x, MAP_SIZE.y, false, Image.FORMAT_RGBA8)
	for y in MAP_SIZE.y:
		var north := (0.5 - (y + 0.5) / MAP_SIZE.y) * PI
		for x in MAP_SIZE.x:
			var east := ((x + 0.5) / MAP_SIZE.x - 0.5) * TAU
			var here := Vector3(cos(north) * sin(east), sin(north), cos(north) * cos(east))
			var ragged := Vector3(noise.get_noise_3dv(here * 5.0),
					noise.get_noise_3dv(here * 5.0 + Vector3(31.0, 0.0, 0.0)),
					noise.get_noise_3dv(here * 5.0 + Vector3(0.0, 57.0, 0.0)))
			var shifted := (here + ragged * 0.2).normalized()
			var nearest := 0
			for i in range(1, homes.size()):
				if shifted.dot(homes[i]) > shifted.dot(homes[nearest]):
					nearest = i
			var away := shifted.angle_to(homes[nearest])
			var height := noise.get_noise_3dv(here * 2.2) \
					+ maxf(0.0, 1.0 - away / HOME_GROUND)
			var style: Dictionary = styles[nearest]
			var color := SEA
			if height > 0.2:
				color = style["ground"]
				if noise.get_noise_3dv(here * 7.0) > 0.25:
					color = style["patch"]
				var fine := noise.get_noise_3dv(here * 17.0)
				# A volcano's details are cracks of lava; the rest are specks.
				if style == BIOMES["volcano"]:
					if absf(noise.get_noise_3dv(here * 8.0)) < 0.035 or away < 0.12:
						color = style["detail"]
				elif fine > style["sparse"]:
					color = style["detail"]
			elif height > 0.14:
				color = style["shore"]
			elif height > 0.06:
				color = SHALLOWS
			image.set_pixel(x, y, color)
	return image

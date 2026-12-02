extends CanvasLayer
## A testing tool, opened with F1 on the ranch: one button per monster, each
## click putting one more of it on the ranch, already hatched. Below them, the skins
## of the island and of the battle arena to try on, and a button that takes away your
## gems, achievements and bought skins.

signal spawn_chosen(entry: Dictionary)
## The skin the island should get.
signal island_chosen(theme_id: String)

## "species" is an id in MonsterData.MONSTERS, which gives the stats and attacks.
## The first four are what the starters have used; the rest have their own
## species data.
const SPAWNS: Array[Dictionary] = [
	{"name": "Zygot", "sprite": "zygot", "color": Color("9badb7"),
			"species": "pip", "stage": "baby"},
	{"name": "Embereen", "sprite": "embereen", "color": Color("d95763"),
			"species": "embereen", "stage": "rookie"},
	{"name": "Keewee", "sprite": "keewee", "color": Color("6abe30"),
			"species": "keewee", "stage": "rookie"},
	{"name": "Sealeon", "sprite": "sealeon", "color": Color("5fcde4"),
			"species": "sealeon", "stage": "rookie"},
	{"name": "Lopper", "sprite": "lopper", "color": Color("b9c1d2"),
			"species": "lopper", "stage": "rookie"},
	{"name": "Gablino", "sprite": "gablino", "color": Color("8f974a"),
			"species": "gablino", "stage": "rookie"},
	{"name": "Slimie", "sprite": "slimie", "color": Color("847e87"),
			"species": "slimie", "stage": "baby"},
	{"name": "Shroomie", "sprite": "shroomie", "color": Color("80593a"),
			"species": "shroomie", "stage": "rookie"},
	{"name": "Chubby", "sprite": "chubby", "color": Color("696a6a"),
			"species": "chubby", "stage": "rookie"},
	{"name": "Brainy", "sprite": "brainy", "color": Color("d77bba"),
			"species": "brainy", "stage": "rookie"},
	{"name": "Tidlet", "sprite": "tidlet", "color": Color("44609a"),
			"species": "tidlet", "stage": "baby"},
	{"name": "Jadkin", "sprite": "jadkin", "color": Color("67efd3"),
			"species": "jadkin", "stage": "rookie"},
]

var buttons := GridContainer.new()


func _ready() -> void:
	layer = 3
	visible = false

	var panel := PanelContainer.new()
	panel.theme = RanchTheme.create()
	var style: StyleBox = RanchTheme.box(RanchArt.WOOD_DARK, Color("45283c"), RanchArt.WOOD, 1).duplicate()
	style.set_content_margin_all(12.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 66.0
	add_child(panel)

	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var title := Label.new()
	title.text = "Debug: spawn a monster (F1 closes)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("fff1d6"))
	rows.add_child(title)
	buttons.columns = 6
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 8)
	rows.add_child(buttons)
	for entry in SPAWNS:
		var button := Button.new()
		button.text = entry["name"]
		button.custom_minimum_size = Vector2(100.0, 48.0)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void: spawn_chosen.emit(entry))
		buttons.add_child(button)

	var skins := HBoxContainer.new()
	skins.alignment = BoxContainer.ALIGNMENT_CENTER
	skins.add_theme_constant_override("separation", 8)
	rows.add_child(skins)
	var island := _skin_button(skins)
	island.pressed.connect(func() -> void:
		island_chosen.emit(ThemeData.next_skin(Game.island_theme)))
	var arena := _skin_button(skins)
	arena.pressed.connect(func() -> void:
		Game.arena_theme = ThemeData.next_skin(Game.arena_theme)
		arena.text = "Arena: " + ThemeData.SKINS[Game.arena_theme])
	var reset := _skin_button(skins)
	reset.text = "Reset gems"
	reset.pressed.connect(func() -> void:
		Game.reset_collection()
		island_chosen.emit(Game.island_theme))
	visibility_changed.connect(func() -> void:
		island.text = "Island: " + ThemeData.SKINS[Game.island_theme]
		arena.text = "Arena: " + ThemeData.SKINS[Game.arena_theme])


func _skin_button(row: HBoxContainer) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(250.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	return button

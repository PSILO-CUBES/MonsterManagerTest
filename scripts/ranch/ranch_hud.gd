extends CanvasLayer
## Everything on top of the ranch: messages, the hover panel, the station tray
## and the item buttons. It reports clicks; the ranch decides what they do.

signal build_pressed
signal battle_pressed
signal hunt_pressed
signal monstropedia_pressed
signal calendar_pressed
signal skip_day_pressed
signal shop_pressed
signal modules_pressed
signal achievements_pressed
signal options_pressed
signal item_pressed(kind: String)
## The mouse went down on a stored station in the tray.
signal station_grabbed(station_id: String)

const MESSAGE_SECONDS := 3.0
const CARD_MARGIN := 15.0
## The panel changes sides once the cursor comes this close to it.
const CARD_CLEARANCE := 60.0
const RoomSign := preload("res://scripts/ranch/room_sign.gd")

## Where the mouse is across the screen; set by the ranch.
var cursor_x := 0.0
## Which side of the screen the panel is on. It stays there between showings.
var _card_on_left := false

var _message_left := 0.0
var _building := false

@onready var buttons: HBoxContainer = $Bar/Rows/Buttons

@onready var message_label: Label = $Message
@onready var card: MonsterCard = $Card
@onready var bar: PanelContainer = $Bar
## The stored stations, in one row that scrolls sideways with the mouse wheel.
@onready var tray_scroll: ScrollContainer = $Bar/Rows/TrayScroll
@onready var tray: HBoxContainer = $Bar/Rows/TrayScroll/Tray
@onready var food_button: Button = $Bar/Rows/Buttons/Food
@onready var medicine_button: Button = $Bar/Rows/Buttons/Medicine
@onready var broom_button: Button = $Bar/Rows/Buttons/Broom
@onready var play_button: Button = $Bar/Rows/Buttons/Play
@onready var manage_button: Button = $Bar/Rows/Buttons/Manage
@onready var play_menu: PanelContainer = $PlayMenu
@onready var manage_menu: PanelContainer = $ManageMenu
@onready var battle_button: Button = $PlayMenu/Items/Battle
@onready var hunt_button: Button = $PlayMenu/Items/Hunt
@onready var monstropedia_button: Button = $PlayMenu/Items/Monstropedia
@onready var build_button: Button = $ManageMenu/Items/Build
@onready var calendar_button: Button = $ManageMenu/Items/Calendar
@onready var clock: Control = $Clock
@onready var speed_button: Button = $Speed
@onready var skip_day_button: Button = $ManageMenu/Items/SkipDay
@onready var shop_button: Button = $ManageMenu/Items/Shop
@onready var modules_button: Button = $ManageMenu/Items/Modules
@onready var achievements_button: Button = $ManageMenu/Items/Achievements
@onready var options_button: Button = $ManageMenu/Items/Options


func _ready() -> void:
	var style := RanchTheme.create()
	for control: Control in [message_label, bar, play_menu, manage_menu, speed_button]:
		control.theme = style
	for menu: PanelContainer in [play_menu, manage_menu]:
		menu.add_theme_stylebox_override("panel", RanchTheme.box(RanchArt.WOOD_DARK, Color("45283c"), RanchArt.WOOD, 1).duplicate())
	play_button.toggled.connect(func(on: bool) -> void: _open_menu(play_menu if on else null))
	manage_button.toggled.connect(_manage_toggled)
	for button: Button in [battle_button, hunt_button, monstropedia_button, build_button, calendar_button, skip_day_button,
			shop_button, modules_button, achievements_button, options_button]:
		button.pressed.connect(close_menus)
	shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	modules_button.pressed.connect(func() -> void: modules_pressed.emit())
	achievements_button.pressed.connect(func() -> void: achievements_pressed.emit())
	options_button.pressed.connect(func() -> void: options_pressed.emit())
	calendar_button.pressed.connect(func() -> void: calendar_pressed.emit())
	skip_day_button.pressed.connect(func() -> void: skip_day_pressed.emit())
	speed_button.pressed.connect(_cycle_speed)
	speed_button.text = "x%d" % Game.time_speed
	var purse := Purse.new()
	purse.position = Vector2(1280.0 - 15.0 - Purse.SIZE.x, clock.position.y)
	add_child(purse)
	var room_sign := RoomSign.new()
	room_sign.position = Vector2(clock.position.x, clock.position.y + clock.size.y + 3.0)
	room_sign.size = Vector2(135.0, clock.size.y)
	add_child(room_sign)
	move_child(room_sign, speed_button.get_index())
	food_button.icon = RanchArt.icon("items/food", 2)
	medicine_button.icon = RanchArt.icon("items/medicine", 2)
	broom_button.icon = RanchArt.icon("items/broom", 2)
	broom_button.pressed.connect(func() -> void: item_pressed.emit("broom"))
	build_button.pressed.connect(func() -> void: build_pressed.emit())
	battle_button.pressed.connect(func() -> void: battle_pressed.emit())
	hunt_button.pressed.connect(func() -> void: hunt_pressed.emit())
	monstropedia_button.pressed.connect(func() -> void: monstropedia_pressed.emit())
	clock.pressed.connect(func() -> void: calendar_pressed.emit())
	food_button.pressed.connect(func() -> void: item_pressed.emit("food"))
	medicine_button.pressed.connect(func() -> void: item_pressed.emit("medicine"))


## x1, x2, x3, x4 and round again.
func _cycle_speed() -> void:
	Game.time_speed = Game.time_speed % 4 + 1
	speed_button.text = "x%d" % Game.time_speed


## Play and Manage each open a short list above their button. While building,
## Manage is the button that ends it.
func _manage_toggled(on: bool) -> void:
	if _building:
		manage_button.set_pressed_no_signal(true)
		build_pressed.emit()
		return
	_open_menu(manage_menu if on else null)


func _open_menu(menu: PanelContainer) -> void:
	play_menu.visible = menu == play_menu
	manage_menu.visible = menu == manage_menu
	play_button.set_pressed_no_signal(menu == play_menu)
	if not _building:
		manage_button.set_pressed_no_signal(menu == manage_menu)
	if menu == null:
		return
	var opener := play_button if menu == play_menu else manage_button
	menu.reset_size()
	var rect := opener.get_global_rect()
	menu.position = Vector2(rect.position.x, rect.position.y - menu.size.y - 6.0)


func close_menus() -> void:
	_open_menu(null)


## A click away from an open list closes it; so does Esc. The mouse wheel over
## the station tray scrolls it sideways.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and tray_scroll.visible \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and tray_scroll.get_global_rect().has_point(event.position):
		tray_scroll.scroll_horizontal += 120 * (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if not (play_menu.visible or manage_menu.visible):
		return
	if event.is_action_pressed("ui_cancel"):
		close_menus()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not is_over_bar(event.position):
		close_menus()


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			message_label.text = ""


## A message that shows for a few seconds.
func say(text: String) -> void:
	message_label.text = text
	_message_left = MESSAGE_SECONDS


func clear_message() -> void:
	_message_left = 0.0
	message_label.text = ""


## The status panel for a monster; `target` is the station it is training in or
## being held over.
func show_monster(monster: RaisedMonster, target := "", keep := false) -> void:
	card.show_monster(monster, target, keep)
	_place_card()


func show_station(station_id: String) -> void:
	card.show_station(station_id)
	_place_card()


func hide_card() -> void:
	card.hide_card()


## Keeps the card on one side until the cursor comes near it, then moves it to
## the other, so it never hides what you are pointing at and never flickers
## from side to side.
func _place_card() -> void:
	var screen_width := get_viewport().get_visible_rect().size.x
	# A card kept open for a click stays where it is, so its tabs can be reached.
	if card.pinned:
		return
	var reach := CARD_MARGIN + card.size.x + CARD_CLEARANCE
	if _card_on_left and cursor_x < reach:
		_card_on_left = false
	elif not _card_on_left and cursor_x > screen_width - reach:
		_card_on_left = true
	card.position.x = CARD_MARGIN if _card_on_left else screen_width - card.size.x - CARD_MARGIN


func is_over_bar(screen_position: Vector2) -> bool:
	# While playing, the bar is invisible apart from its buttons.
	var area: Control = bar if _building else buttons
	for menu: PanelContainer in [play_menu, manage_menu]:
		if menu.visible and menu.get_global_rect().grow(6.0).has_point(screen_position):
			return true
	return area.get_global_rect().grow(6.0).has_point(screen_position)


func refresh(build_mode: bool, tool: String) -> void:
	if build_mode != _building:
		close_menus()
	_building = build_mode
	var shelf: StyleBox = StyleBoxEmpty.new()
	if build_mode:
		shelf = RanchTheme.box(RanchArt.WOOD_DARK, Color("45283c"), RanchArt.WOOD, 1).duplicate()
		shelf.set_content_margin_all(6.0)
	else:
		shelf.content_margin_bottom = 12.0
	bar.add_theme_stylebox_override("panel", shelf)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP if build_mode else Control.MOUSE_FILTER_IGNORE
	tray_scroll.visible = build_mode
	food_button.text = str(Game.stock["food"])
	medicine_button.text = str(Game.stock["medicine"])
	food_button.disabled = build_mode
	medicine_button.disabled = build_mode
	broom_button.disabled = build_mode
	play_button.disabled = build_mode
	manage_button.set_pressed_no_signal(build_mode)
	manage_button.text = "Done building (B)" if build_mode else "Manage"
	manage_button.custom_minimum_size.x = 250.0 if build_mode else 175.0
	food_button.set_pressed_no_signal(tool == "food")
	medicine_button.set_pressed_no_signal(tool == "medicine")
	broom_button.set_pressed_no_signal(tool == "broom")
	_fill_tray()


func _fill_tray() -> void:
	for button in tray.get_children():
		tray.remove_child(button)
		button.queue_free()
	for station_id in Game.stored_stations():
		var button := StationButton.new(station_id)
		button.button_down.connect(func() -> void: station_grabbed.emit(station_id))
		tray.add_child(button)

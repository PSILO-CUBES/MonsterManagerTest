class_name ShopScreen
extends MenuScreen
## The shop: tabs along the top for the credit shop and the gem shop, a bar with the
## categories of the open one down the left side, and the cards of the open category
## beside it. Opened from Manage or with P. Prices are in ranch_data.gd, and those of
## skins in theme_data.gd.

## A skin you own should go on the hub island.
signal skin_chosen(theme_id: String)

## The shops and their categories. Add a name to get another tab, and fill it in _fill().
const SHOPS := {
	"Shop": ["Ranch", "Stations", "Hunting", "Modules"],
	"Gem Shop": ["Hub Skins"],
}
## The kinds of hunting gear and the title over each.
const GEAR_HEADINGS := {"rope": "Ropes", "cage": "Cages", "bait": "Bait"}
const BAR_WIDTH := 240.0
const PAPER := Color("fff1d6")
const INK := Color("222034")

## One button for each shop, by its name, and one for each category.
var shop_tabs := {}
var tabs := {}
## Which shop is open, and which category of each.
var shop := "Shop"
var categories := {}

var _page := Control.new()
var _cards := HFlowContainer.new()
## The credits as of last frame, to catch them being spent.
var _money := 0


func _ready() -> void:
	build(0.9)

	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel",
			RanchTheme.box(RanchArt.WOOD_DARK, Color("45283c"), RanchArt.WOOD, 1))
	bar.position = Vector2.ZERO
	bar.size = Vector2(BAR_WIDTH, 720.0)
	_screen.add_child(bar)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_screen.add_child(_page)

	var group := ButtonGroup.new()
	for shop_name: String in SHOPS:
		var area := Rect2(BAR_WIDTH + 30.0 + shop_tabs.size() * 186.0, 20.0, 170.0, 56.0)
		shop_tabs[shop_name] = _tab(shop_name, group, area)
		shop_tabs[shop_name].pressed.connect(show_shop.bind(shop_name))
		categories[shop_name] = SHOPS[shop_name][0]
		var side_group := ButtonGroup.new()
		for i: int in SHOPS[shop_name].size():
			var what: String = SHOPS[shop_name][i]
			tabs[what] = _tab(what, side_group,
					Rect2(18.0, 148.0 + i * 76.0, BAR_WIDTH - 36.0, 62.0))
			tabs[what].pressed.connect(show_category.bind(what))

	_cards.position = Vector2(BAR_WIDTH + 30.0, 96.0)
	_cards.size = Vector2(1280.0 - BAR_WIDTH - 60.0, 600.0)
	_cards.add_theme_constant_override("h_separation", 16)
	_cards.add_theme_constant_override("v_separation", 16)
	_screen.add_child(_cards)

	add_close_button("Close (P)", Rect2(18.0, 644.0, BAR_WIDTH - 36.0, 52.0))
	Game.layout_changed.connect(_fill)


func open() -> void:
	_money = Game.money
	visible = true
	show_shop(shop)


func _process(_delta: float) -> void:
	if not visible:
		return
	if Game.money < _money:
		_show_spent(_money - Game.money)
	if Game.money != _money:
		_money = Game.money
		_page.queue_redraw()


## What you just paid drops away under your credits, as it does on the globe.
func _show_spent(amount: int) -> void:
	var label := Label.new()
	label.text = "-%dC" % amount
	label.position = Vector2(0.0, 112.0)
	label.size = Vector2(BAR_WIDTH, 30.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", RanchArt.BIG)
	label.add_theme_color_override("font_color", Color("f6757a"))
	label.add_theme_color_override("font_shadow_color", INK)
	_screen.add_child(label)
	var seconds := GlobeMenu.SPEND_SECONDS
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 10.0, seconds).set_ease(Tween.EASE_OUT) \
			.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(label, "modulate:a", 0.0, seconds * 0.3).set_delay(seconds * 0.7)
	tween.chain().tween_callback(label.queue_free)

func show_shop(shop_name: String) -> void:
	shop = shop_name
	shop_tabs[shop].set_pressed_no_signal(true)
	for what: String in tabs:
		tabs[what].visible = what in SHOPS[shop]
	show_category(categories[shop])


## One of the open shop's.
func show_category(what: String) -> void:
	categories[shop] = what
	tabs[what].set_pressed_no_signal(true)
	_fill()


func _tab(text: String, group: ButtonGroup, area: Rect2) -> Button:
	var tab := Button.new()
	tab.text = text
	tab.toggle_mode = true
	tab.button_group = group
	tab.focus_mode = Control.FOCUS_NONE
	tab.position = area.position
	tab.size = area.size
	_screen.add_child(tab)
	return tab


## A skin's card buys it, or puts it on once it is yours.
func _pick_skin(theme_id: String) -> void:
	if Game.skins.has(theme_id):
		skin_chosen.emit(theme_id)
	elif Game.buy_skin(theme_id):
		_fill()


func _fill() -> void:
	if not visible:
		return
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	var category: String = categories[shop]
	if category == "Hub Skins":
		for theme_id: String in ThemeData.SKINS:
			var card := SkinCard.new(theme_id)
			card.pressed.connect(_pick_skin.bind(theme_id))
			_cards.add_child(card)
	elif category == "Ranch":
		_heading("Supplies")
		for kind: String in RanchData.SUPPLY_PRICES:
			var card := ShopCard.new("", RanchData.SUPPLY_PRICES[kind], kind)
			card.pressed.connect(func() -> void: Game.buy_supply(kind))
			_cards.add_child(card)
		# The upgrades, and then the toys, which are bought the same way.
		for toys: bool in [false, true]:
			var headed := false
			for id: String in RanchData.UPGRADES:
				var upgrade: Dictionary = RanchData.UPGRADES[id]
				if upgrade.get("toy", false) != toys or not HuntData.open(upgrade, Game.effective_rank()):
					continue
				if not headed:
					_heading("Toys" if toys else "Upgrades")
					headed = true
				var card := ShopCard.new("", upgrade["price"], "", "", "", id)
				card.pressed.connect(func() -> void: Game.buy_upgrade(id))
				_cards.add_child(card)
	elif category == "Modules":
		for type: String in ModuleData.TYPES:
			var headed := false
			for id: String in ModuleData.MODULES:
				var module: Dictionary = ModuleData.MODULES[id]
				if module["type"] != type or Game.modules.has(id) or not HuntData.open(module, Game.effective_rank()):
					continue
				if not headed:
					_heading(ModuleData.TYPES[type]["name"])
					headed = true
				var card := ShopCard.new("", module["price"], "", id)
				card.pressed.connect(func() -> void: Game.buy_module(id))
				_cards.add_child(card)
	elif category == "Hunting":
		for kind: String in GEAR_HEADINGS:
			var headed := false
			for id: String in HuntData.GEAR:
				var item: Dictionary = HuntData.GEAR[id]
				var owned: bool = Game.gear.has(id) and not item.has("pack")
				if item["kind"] != kind or not item.has("price") or owned \
						or not HuntData.open(item, Game.effective_rank()):
					continue
				if not headed:
					_heading(GEAR_HEADINGS[kind])
					headed = true
				var card := ShopCard.new("", item["price"], "", "", id)
				card.pressed.connect(func() -> void: Game.buy_gear(id))
				_cards.add_child(card)
	else:
		for station_id: String in RanchData.STATIONS:
			if not Game.for_sale(station_id):
				continue
			var card := ShopCard.new(station_id, RanchData.STATION_PRICES[station_id])
			card.pressed.connect(func() -> void: Game.buy_station(station_id))
			_cards.add_child(card)
	_page.queue_redraw()


## A title over the cards that follow, on a line of its own.
func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = _cards.size.x
	label.add_theme_font_size_override("font_size", RanchArt.BIG)
	label.add_theme_color_override("font_color", PAPER)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 6)
	_cards.add_child(label)


func _draw_page() -> void:
	RanchArt.text(_page, "Shop", Vector2(BAR_WIDTH / 2.0, 46.0), RanchArt.BIG, PAPER, INK)
	RanchArt.text(_page, "Credits %d" % Game.money, Vector2(BAR_WIDTH / 2.0, 76.0),
			RanchArt.SMALL, RanchArt.GOLD, INK)
	SkinCard.paint_gems(_page, "Gems %d" % Game.gems, Vector2(BAR_WIDTH / 2.0, 104.0), PAPER, INK)
	if _cards.get_child_count() == 0:
		RanchArt.text(_page, "Sold out", Vector2(BAR_WIDTH + (1280.0 - BAR_WIDTH) / 2.0, 170.0),
				RanchArt.BIG, PAPER, INK)

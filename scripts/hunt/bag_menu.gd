extends Control
## What is in your bag: every monster you have, the ones caught on this visit in gold,
## each of which you can release. Opened and closed by the hunt, which waits meanwhile.

signal release_chosen(monster: RaisedMonster)
signal close_chosen

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const CARD := Vector2(180.0, 240.0)

var cards := HBoxContainer.new()
var close_button := Button.new()
var _empty := Label.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	# Covers the hunt, so clicks stay in the bag.
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.text = "Bag: your monsters (gold: caught this visit)"
	_add_label(title, 150.0, 36)
	_empty.text = "Nothing in it yet."
	_add_label(_empty, 320.0, RanchArt.BIG)

	cards.position = Vector2(40.0, 218.0)
	cards.size = Vector2(1200.0, CARD.y)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 18)
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards)

	close_button.text = "Close (Esc)"
	close_button.position = Vector2(535.0, 500.0)
	close_button.size = Vector2(210.0, 48.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close_chosen.emit)
	add_child(close_button)


## Fills it with a card for each monster.
func show_monsters(monsters: Array[RaisedMonster], fresh: Array[RaisedMonster]) -> void:
	for old in cards.get_children():
		cards.remove_child(old)
		old.queue_free()
	for monster in monsters:
		cards.add_child(_card(monster, monster in fresh))
	_empty.visible = monsters.is_empty()


## Its name, how it looks and the button that lets it go.
func _card(monster: RaisedMonster, is_fresh: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD
	var column := VBoxContainer.new()
	card.add_child(column)

	var title := Label.new()
	title.text = monster.display_name()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", RanchArt.BIG)
	if is_fresh:
		title.add_theme_color_override("font_color", RanchArt.GOLD)
	column.add_child(title)

	var window := Control.new()
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var portrait := Sprite2D.new()
	window.add_child(portrait)
	MonsterShade.show_portrait(portrait, monster.sprite, Vector2((CARD.x - 36.0) / 2.0, 114.0),
			MonsterShade.card_shrink(monster.sprite, Vector2(CARD.x - 36.0, 114.0)), Color.WHITE,
			monster.color())
	column.add_child(window)

	var release := Button.new()
	release.name = "Release"
	release.text = "Release"
	release.focus_mode = Control.FOCUS_NONE
	release.pressed.connect(release_chosen.emit.bind(monster))
	column.add_child(release)
	# Room between the button and the card's thick underside.
	var foot := Control.new()
	foot.custom_minimum_size.y = 6.0
	column.add_child(foot)
	return card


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
	add_child(label)

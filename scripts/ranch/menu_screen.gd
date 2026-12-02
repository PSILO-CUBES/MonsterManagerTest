class_name MenuScreen
extends CanvasLayer
## What every full-screen menu shares: the dark shade over what is behind it, the
## ranch's look, opening and closing. A new one extends this, calls build() first in
## its _ready(), puts its things in _screen, and gets a line in _add_menus() of ranch.gd.

## Made by add_close_button().
var close_button: Button

var _screen := Control.new()


## `dark` is how much the shade hides, 0 to 1.
func build(dark: float) -> void:
	layer = 2
	visible = false
	_screen.theme = RanchTheme.create()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	# Covers what is behind, so clicks stay in the menu.
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.09, 0.16, dark)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(shade)


func add_close_button(text := "Back (Esc)", area := Rect2(550.0, 657.0, 180.0, 48.0)) -> void:
	close_button = Button.new()
	close_button.text = text
	close_button.position = area.position
	close_button.size = area.size
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	_screen.add_child(close_button)


func open() -> void:
	visible = true


func close() -> void:
	visible = false


## What Esc does.
func back() -> void:
	close()

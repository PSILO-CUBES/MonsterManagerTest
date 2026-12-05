extends CanvasLayer
## Overlay: settings and controls on top, your team down the left, result banner.

const MOBA_CONTROLS := "Right-click move   Q attack   W ability   E ultimate   Space/Shift dash"
const WASD_CONTROLS := "WASD move   LMB/J attack   RMB/K ability   E ultimate   Space/Shift dash"

@onready var info_label: Label = $Info
@onready var team_list: TeamList = $Team
@onready var banner_label: Label = $Banner


func refresh(arena: Arena) -> void:
	var controls := WASD_CONTROLS if Game.wasd_controls else MOBA_CONTROLS
	var switch_keys := "Q/Tab" if Game.wasd_controls else "Tab"
	if arena.is_free_battle():
		info_label.text = controls
		if arena.team.size() > 1:
			info_label.text += "   1-%d/%s switch   F ally order\nAllies: %s" % [
					arena.team.size(), switch_keys, arena.ally_order.to_upper()]
	else:
		info_label.text = ("Enemies: %d   Enemy strength: x%.2f   Allies: %s\n" + controls
				+ "   1-3/%s switch   F ally order"
				+ "   |   Backspace restart   [ ] enemy strength   N enemy count") % [
						arena.enemies.size(), Arena.enemy_scale, arena.ally_order.to_upper(),
						switch_keys]
	team_list.refresh(arena)


func show_banner(text: String) -> void:
	banner_label.text = text
	banner_label.visible = true


## A button back to the ranch, under the banner. It appears after a moment, so a
## last flurry of clicks does not press it.
func offer_return(pressed: Callable) -> void:
	var button := Button.new()
	button.name = "Return"
	button.text = "Back to the ranch"
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2(520.0, 490.0)
	button.size = Vector2(240.0, 56.0)
	button.theme = RanchTheme.create()
	button.visible = false
	button.pressed.connect(pressed)
	add_child(button)
	create_tween().tween_callback(button.show).set_delay(0.8)

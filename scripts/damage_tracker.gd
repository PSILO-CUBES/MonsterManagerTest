extends Control
## A small live tally in a corner of the battle: how much each fighter has taken off the
## other side so far, yours above and theirs below, bars all on the same scale. It only
## shows things, so clicks pass through it.

const WIDTH := 252.0
const ROW := 24.0
const HEAD := 26.0
const PAD := 8.0
const NAME_WIDTH := 96.0
const YOURS := Color("6abe30")
const THEIRS := Color("d95763")

var _arena: Arena


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(arena: Arena) -> void:
	_arena = arena
	var rows := arena.team.size() + arena.enemies.size()
	size = Vector2(WIDTH, HEAD + rows * ROW + PAD * 2.0 + (6.0 if arena.enemies.size() > 0 else 0.0))
	position = Vector2(get_viewport_rect().size.x - WIDTH - 12.0, get_viewport_rect().size.y - size.y - 12.0)
	queue_redraw()


func _draw() -> void:
	if _arena == null:
		return
	RanchArt.panel(self, Rect2(Vector2.ZERO, size), Color("222034"), RanchArt.WOOD_DARK, 0.82)
	RanchArt.text(self, "Damage", Vector2(WIDTH / 2.0, PAD + 17.0), RanchArt.SMALL, RanchArt.PAPER, RanchArt.INK)
	var most := 1.0
	for monster in _arena.team + _arena.enemies:
		most = maxf(most, monster.dealt)
	var y := PAD + HEAD
	for group: Array in [_arena.team, _arena.enemies]:
		for monster: Monster in group:
			_draw_row(monster, y, most, YOURS if monster.team == Monster.PLAYER_TEAM else THEIRS)
			y += ROW
		y += 6.0


func _draw_row(monster: Monster, y: float, most: float, color: Color) -> void:
	var dim := monster.is_down()
	var ink := Color(RanchArt.PAPER, 0.5 if dim else 1.0)
	var label := monster.display_name
	# Long names are cut to fit before the bar.
	while label.length() > 3 and RanchArt.text_width(label, RanchArt.SMALL) > NAME_WIDTH - 6.0:
		label = label.substr(0, label.length() - 1)
	RanchArt.text(self, label, Vector2(PAD + RanchArt.text_width(label, RanchArt.SMALL) / 2.0, y + 16.0),
			RanchArt.SMALL, ink, RanchArt.INK)
	var bar := Rect2(PAD + NAME_WIDTH, y + 4.0, WIDTH - PAD * 2.0 - NAME_WIDTH, 14.0)
	draw_rect(bar, RanchArt.INK)
	var filled := bar.grow(-2.0)
	filled.size.x *= monster.dealt / most
	draw_rect(filled, Color(color, 0.45 if dim else 1.0))
	var number := str(int(round(monster.dealt)))
	RanchArt.text(self, number, Vector2(bar.end.x - RanchArt.text_width(number, RanchArt.SMALL) / 2.0 - 5.0, y + 16.0),
			RanchArt.SMALL, Color.WHITE, RanchArt.INK)

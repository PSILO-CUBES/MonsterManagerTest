extends Control
## The controlled monster's moves, top left in a battle: the key for each, its name, and
## whether it is ready or how long it has to wait. It only shows things, so clicks pass
## through it.

## A box is this wide at least, and wider for a long name.
const BOX := Vector2(104.0, 62.0)
const GAP := 5.0
const AT := Vector2(12.0, 10.0)
const LIGHT := Color("fff1d6")
const DIM := Color("b8b0a8")

var _monster: Monster
## The longest each wait has been since it started, by slot, to shade the share left.
var _longest := [0.0, 0.0, 0.0, 0.0]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = AT


func refresh(arena: Arena) -> void:
	if arena.controlled != _monster:
		_monster = arena.controlled
		_longest = [0.0, 0.0, 0.0, 0.0]
	visible = _monster != null and not arena.battle_over
	queue_redraw()


## One box per move: its key, name, seconds left to wait, and why else it cannot be used.
func slots() -> Array[Dictionary]:
	var wasd: bool = Game.wasd_controls
	var special: String = _monster.data["special"]
	var ultimate: String = _monster.data["ultimate"]
	return [
		{"key": "LMB / J" if wasd else "Q", "name": _title(_monster.data["attack"]),
				"left": _monster.cooldown_left(0), "why": "Tired" if _monster.tired else ""},
		{"key": "RMB / K" if wasd else "W", "name": _title(special), "left": _monster.cooldown_left(1),
				"why": "None" if special == "" else ("Active" if _monster.special_problem() == "active"
						else ("Need MP" if _monster.mp < _monster.special_cost() else ""))},
		{"key": "E", "name": _title(ultimate), "left": _monster.cooldown_left(2),
				"why": "None" if ultimate == "" else ("Need MP" if _monster.mp < _monster.ultimate_cost() else "")},
		{"key": "Space", "name": "Dash", "left": _monster.cooldown_left(3),
				"why": "Tired" if _monster.tired else ""},
	]


func _title(id: String) -> String:
	return id.replace("_", " ").capitalize() if id != "" else "-"


func _draw() -> void:
	if _monster == null:
		return
	var moves := slots()
	var x := 0.0
	for i in moves.size():
		var move := moves[i]
		var width := maxf(BOX.x, RanchArt.text_width(move["name"], RanchArt.SMALL) + 16.0)
		var left: float = move["left"]
		_longest[i] = maxf(_longest[i], left) if left > 0.0 else 0.0
		var ready: bool = left <= 0.0 and move["why"] == ""
		var box := Rect2(Vector2(x, 0.0), Vector2(width, BOX.y))
		x += width + GAP
		RanchArt.panel(self, box, Color("4d3a2a") if ready else Color("2b2830"),
				RanchArt.GOLD if ready else RanchArt.WOOD_DARK, 0.92)
		# The wait drains away from the top.
		if left > 0.0 and _longest[i] > 0.0:
			draw_rect(Rect2(box.position + Vector2(4.0, 4.0),
					Vector2(box.size.x - 8.0, (box.size.y - 8.0) * left / _longest[i])), Color(0, 0, 0, 0.45))
		var middle := box.get_center().x
		RanchArt.text(self, move["key"], Vector2(middle, 18.0), RanchArt.SMALL, RanchArt.GOLD, RanchArt.INK)
		RanchArt.text(self, move["name"], Vector2(middle, 37.0), RanchArt.SMALL, LIGHT if ready else DIM, RanchArt.INK)
		var state := "Ready"
		if move["why"] == "None":
			state = ""
		elif left > 0.05:
			state = "%.1f s" % left
		elif move["why"] != "":
			state = move["why"]
		RanchArt.text(self, state, Vector2(middle, 56.0), RanchArt.SMALL,
				Color("8bd450") if ready else DIM, RanchArt.INK)

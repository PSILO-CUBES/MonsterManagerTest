extends MenuScreen
## The break between two championship fights: your team heals up, all but the ones that
## were knocked out, then it faces the next team, and Fight! starts it.

signal fight_pressed

const Creature := preload("res://scenes/creature_view.tscn")
const FEET := 400.0
## The most a monster takes up.
const ROOM := Vector2(170.0, 170.0)
const HEAL_BAR := Vector2(180.0, 18.0)

var fight_button := Button.new()
## False while the team heals, true once the two teams face each other.
var versus := false

var _team: Array[RaisedMonster] = []
## The HP share each of them came out of the last fight with.
var _from: Array[float] = []
## The fight coming up, an entry of ChallengeData.FINALS.
var _next := {}
var _canvas := Control.new()
var _views: Array[Node] = []
var _healed := 0.0:
	set(value):
		_healed = value
		_canvas.queue_redraw()


func _ready() -> void:
	build(1.0)
	# The ranch stands still behind this, but not this.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	_screen.add_child(_canvas)
	fight_button.text = "Fight!"
	fight_button.position = Vector2(520.0, 580.0)
	fight_button.size = Vector2(240.0, 60.0)
	fight_button.focus_mode = Control.FOCUS_NONE
	fight_button.pressed.connect(func() -> void: fight_pressed.emit())
	_screen.add_child(fight_button)


## There is no leaving a championship half way.
func back() -> void:
	pass


## `team` is everyone who started the championship, `from` their HP shares after the last
## fight. The ones still standing are expected to be healed already.
func show_break(next: Dictionary, team: Array[RaisedMonster], from: Array[float]) -> void:
	_next = next
	_team = team
	_from = from
	versus = false
	fight_button.hide()
	_healed = 0.0
	_clear()
	for i in _team.size():
		var view := _stand(_team[i].sprite, _team[i].color(), _slot_x(i, _team.size(), 640.0, 280.0), false)
		if _out(i):
			view.set_pose("hurt", false)
			view.modulate = Color(0.45, 0.45, 0.45, 0.9)
	open()
	var heal := create_tween()
	heal.tween_interval(0.6)
	heal.tween_property(self, "_healed", 1.0, 1.4)
	heal.tween_interval(0.9)
	heal.tween_callback(_face_off)


## Your monsters on the left, theirs on the right.
func _face_off() -> void:
	versus = true
	_clear()
	var mine := _standing()
	for i in mine.size():
		_stand(mine[i].sprite, mine[i].color(), _slot_x(i, mine.size(), 320.0, 180.0), false)
	var theirs: Array = _next["team"]
	for i in theirs.size():
		var looks: String = RanchData.FREE_BATTLE_ENEMIES[theirs[i]]
		_stand(looks, SpriteData.roll_color(looks, Color.TRANSPARENT), _slot_x(i, theirs.size(), 960.0, 180.0), true)
	fight_button.show()
	_canvas.queue_redraw()


func _standing() -> Array[RaisedMonster]:
	var result: Array[RaisedMonster] = []
	result.assign(_team.filter(func(m: RaisedMonster) -> bool: return m.battle_refusal() == ""))
	return result


func _out(index: int) -> bool:
	return _team[index].battle_refusal() != ""


func _slot_x(index: int, count: int, middle: float, step: float) -> float:
	return middle + step * (index - (count - 1) / 2.0)


func _clear() -> void:
	for view in _views:
		view.queue_free()
	_views.clear()


func _stand(sprite: String, color: Color, x: float, turned: bool) -> Node2D:
	var view: Node2D = Creature.instantiate()
	add_child(view)
	view.show_sprite(sprite, color)
	view.set_pose("idle", false)
	var tall: float = maxf(16.0, view.GROUND - view.head_height())
	var wide: float = view._sheet["cell"] * view._sheet["scale"]
	var fit := clampf(minf(ROOM.y / tall, ROOM.x / wide), 0.3, 2.0)
	view.scale = Vector2(-fit if turned else fit, fit)
	view.position = Vector2(x, FEET - view.GROUND * fit)
	_views.append(view)
	return view


func _paint() -> void:
	if _next.is_empty():
		return
	if versus:
		_text(_next["name"], Vector2(640.0, 110.0), RanchArt.BIG, RanchArt.GOLD)
		_text("Your team", Vector2(320.0, 190.0), RanchArt.BIG, Color("fff1d6"))
		_text("Opponents", Vector2(960.0, 190.0), RanchArt.BIG, Color("fff1d6"))
		_text("VS", Vector2(640.0, 340.0), RanchArt.BIG * 2, Color("ff7a5a"))
		var mine := _standing()
		for i in mine.size():
			_text(mine[i].display_name(), Vector2(_slot_x(i, mine.size(), 320.0, 180.0), FEET + 40.0),
					RanchArt.SMALL, Color("fff1d6"))
		var theirs: Array = _next["team"]
		for i in theirs.size():
			_text(MonsterData.MONSTERS[theirs[i]]["name"],
					Vector2(_slot_x(i, theirs.size(), 960.0, 180.0), FEET + 40.0), RanchArt.SMALL, Color("fff1d6"))
		return
	_text("Fight won!", Vector2(640.0, 110.0), RanchArt.BIG, RanchArt.GOLD)
	_text("Your team recovers.", Vector2(640.0, 160.0), RanchArt.SMALL, Color("fff1d6"))
	for i in _team.size():
		var x := _slot_x(i, _team.size(), 640.0, 280.0)
		var share := 0.0 if _out(i) else lerpf(_from[i], 1.0, _healed)
		var bar := Rect2(Vector2(x - HEAL_BAR.x / 2.0, FEET + 30.0), HEAL_BAR)
		_canvas.draw_rect(bar.grow(3.0), RanchArt.WOOD_DARK)
		_canvas.draw_rect(bar, Color("c4a888"))
		_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color("4fa83a"))
		_text("Knocked out" if _out(i) else "HP %d/%d" % [roundi(share * _team[i].stats["hp"]), _team[i].stats["hp"]],
				Vector2(x, FEET + 84.0), RanchArt.SMALL, Color("ff7a7a") if _out(i) else Color("fff1d6"))


func _text(words: String, at: Vector2, print_size: int, color: Color) -> void:
	RanchArt.text(_canvas, words, at, print_size, color, RanchArt.INK)

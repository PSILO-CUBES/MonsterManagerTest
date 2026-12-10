extends Node2D
## Your cage, set down on its own. Bait put next to it goes inside, and the first
## monster to eat that is shut in, and waits there for you to take it.

const CreatureScene := preload("res://scenes/creature_view.tscn")
## How long a monster eats at the bait before the door drops.
const EAT_SECONDS := 1.0

## Who is in it, an entry of HuntData.NODES[...]["wild"]; empty while it is open.
var entry := {}
var creature: Node2D = CreatureScene.instantiate()
## Which apple is in it, a picture in res://art/items.
var bait_look := "food"
## Whether bait lies in it. Only a baited cage draws monsters in.
var baited := false:
	set(value):
		baited = value
		queue_redraw()
## Outlined, to show that a click would take what is in it.
var highlighted := false:
	set(value):
		highlighted = value
		creature.highlighted = value

## The bars in front of whoever is inside, and the tag over it all.
var _front := Node2D.new()
var _status := Node2D.new()


func _ready() -> void:
	creature.visible = false
	add_child(creature)
	_front.draw.connect(func() -> void:
		RanchArt.stamp(_front, "props/cage_shut" if is_full() else "props/cage_open", _foot()))
	add_child(_front)
	_status.z_index = 5
	_status.draw.connect(_draw_status)
	add_child(_status)


func is_full() -> bool:
	return not entry.is_empty()


## The middle of it, where a click acts on it.
func middle() -> Vector2:
	return position + Vector2(0.0, -9.0)


## The door drops on a monster.
func shut(who: Dictionary) -> void:
	entry = who
	creature.show_sprite(who["sprite"], who["color"])
	creature.set_pose("tired", false)
	creature.visible = true
	queue_redraw()
	_front.queue_redraw()
	_status.queue_redraw()
	# It rattles as it closes.
	var tween := create_tween()
	for across: float in [-6.0, 6.0, -3.0, 3.0, 0.0]:
		tween.tween_property(_front, "position:x", across, 0.05)


## Empties it. The bait is still there.
func reopen() -> void:
	entry = {}
	creature.visible = false
	highlighted = false
	queue_redraw()
	_front.queue_redraw()
	_status.queue_redraw()


## Where it touches the ground.
func _foot() -> Vector2:
	return Vector2(0.0, RanchArt.FEET + 6.0)


func _draw() -> void:
	var shadow := RoomPainter.shadow(34)
	var span := shadow.get_size() * RanchArt.PX
	draw_texture_rect(shadow, Rect2(RanchArt.snap(_foot() - Vector2(span.x / 2.0 + 6.0,
			span.y / 2.0)), span), false)
	RanchArt.stamp(self, "props/cage_back", _foot())
	if baited and not is_full():
		RanchArt.stamp(self, "items/" + bait_look, Vector2(0.0, RanchArt.FEET - 3.0))


func _draw_status() -> void:
	if not is_full():
		return
	var width := RanchArt.text_width("GRAB", RanchArt.BIG) + 18.0
	var top := RanchArt.FEET - 129.0
	RanchArt.panel(_status, Rect2(-width / 2.0, top, width, 33.0), RanchArt.GOLD, RanchArt.WOOD)
	RanchArt.text(_status, "GRAB", Vector2(0.0, top + 27.0), RanchArt.BIG, RanchArt.INK)

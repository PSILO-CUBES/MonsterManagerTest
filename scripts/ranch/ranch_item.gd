class_name RanchItem
extends Node2D
## Something lying on the ground, drawn from res://art/items: food, medicine or
## the "data" a monster leaves behind.

## Where it touches the ground, below its position.
const GROUND := 15.0

var kind := "food"
## For bait with a picture of its own, its name in res://art/items. It still is food.
var look := ""
## Bites taken out of it, if it is food.
var bites := 0
## Food that has gone bad. Nobody eats it; it has to be swept up.
var spoiled := false
## Outlined, to show that a click would pick it up.
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			_outline.queue_redraw()

## Seconds food has lain untouched.
var _age := 0.0
## How far above the ground it still is.
var _height := 45.0
## Drawn from the point it is depth sorted by.
var _picture := Node2D.new()
## The highlight, drawn over everything so it shows even behind something.
var _outline := Node2D.new()
## The flies over a mess, in front of everything.
var _flies := Node2D.new()
var _time := randf() * 100.0


func _ready() -> void:
	y_sort_enabled = true
	_picture.position.y = GROUND - RanchArt.FEET
	_picture.draw.connect(_draw_picture)
	add_child(_picture)
	_outline.position = _picture.position
	_outline.z_index = 1
	_outline.draw.connect(_draw_outline)
	add_child(_outline)
	_flies.position = _picture.position
	_flies.z_index = 1
	_flies.draw.connect(_draw_flies)
	add_child(_flies)
	# Drops the last little way and bounces.
	create_tween().tween_property(self, "_height", 0.0, 0.4) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Lets food age. The ranch stops calling it in build mode.
func step(delta: float) -> void:
	if kind != "food" or spoiled:
		return
	_age += delta
	if _age >= RanchData.FOOD_SPOILS_AFTER:
		spoiled = true
		set_process(true)
		_picture.queue_redraw()
		_outline.queue_redraw()
		print("[Item] food went bad at %s" % position.round())


## Takes one bite out of the food. True once there is nothing left.
func bite() -> bool:
	bites += 1
	_age = 0.0
	_picture.queue_redraw()
	_outline.queue_redraw()
	return bites >= RanchData.FOOD_BITES


## Whether it only waits to be swept up: spoiled food or a dropping.
func is_mess() -> bool:
	return kind == "data" or spoiled


## The name of its picture in res://art/items.
func picture() -> String:
	if kind != "food" and kind != "sleep_bait":
		return kind
	var result := "food_bad" if spoiled else look if look != "" else kind
	# There are two bitten pictures; with more bites they are shared out.
	if bites > 0:
		result += "_%d" % clampi(ceili(bites * 2.0 / (RanchData.FOOD_BITES - 1)), 1, 2)
	return result


func _process(delta: float) -> void:
	_time += delta
	_picture.queue_redraw()
	_outline.queue_redraw()
	_flies.queue_redraw()
	# It keeps going for the flies over a mess.
	set_process(_height > 0.0 or is_mess())


## A few flies buzzing over a mess, their wings flicking.
func _draw_flies() -> void:
	if not is_mess() or _height > 1.0:
		return
	var rows := RanchArt.texture("items/" + picture()).get_height()
	var centre := _drawn_at() + Vector2(0.0, -(rows - 3) * RanchArt.PX * 0.6)
	var px := float(RanchArt.PX)
	for i in 3:
		var t := _time * (2.2 + i * 0.8) + i * 2.1
		var spot := RanchArt.snap(centre + Vector2(sin(t) * 21.0 + sin(t * 2.3) * 6.0,
				cos(t * 1.3) * 11.0 + sin(t * 3.1) * 4.0 - 6.0))
		# Wings up, then down.
		var wing_y := -px if int(_time * 16.0 + i) % 2 == 0 else 0.0
		_flies.draw_rect(Rect2(spot + Vector2(-px, wing_y), Vector2(px, px)), Color(1.0, 1.0, 1.0, 0.9))
		_flies.draw_rect(Rect2(spot + Vector2(px, wing_y), Vector2(px, px)), Color(1.0, 1.0, 1.0, 0.9))
		_flies.draw_rect(Rect2(spot, Vector2(px, px)), RanchArt.INK)


func _draw_picture() -> void:
	RanchArt.stamp(_picture, "items/" + picture(), _drawn_at())


func _draw_outline() -> void:
	if highlighted:
		RanchArt.outline(_outline, "items/" + picture(), _drawn_at())


## Where the picture stands, from the point it is depth sorted by.
func _drawn_at() -> Vector2:
	return Vector2(0.0, RanchArt.FEET - _height)

class_name SweepEffect
extends Node2D
## What you see when something is swept up: a dustpan on its left, and a broom
## that pushes it into the pan as dust, in two strokes. It frees itself after.

## Seconds until the broom reaches the thing and turns it to dust.
const HIT := 0.12
const FADE_FROM := 0.72
const DURATION := 0.96
## Where the broom is: [seconds, x, height off the ground].
const STROKES := [
	[0.0, 48.0, 15.0], [0.1, 42.0, 0.0], [0.3, 18.0, 0.0],
	[0.42, 36.0, 9.0], [0.48, 36.0, 0.0], [0.66, 6.0, 0.0],
]
## Middle of the dustpan, and the x past which dust is inside it.
const PAN_X := -36.0
const PAN_MOUTH := -9.0
## From the middle of the broom to the front of its bristles.
const BRISTLES := 18.0
const SPECKS := 34
const DUST: Array[Color] = [Color("d9a066"), Color("eec39a"), Color("cbdbfc")]

## The swept thing's picture in res://art/items. Set before adding the node.
var picture := "food"

var _time := 0.0
## One entry per crumb: where it is, relative to the ground, and so on.
var _specks: Array[Dictionary] = []
## Little clouds the bristles throw up.
var _puffs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## The effect for a thing lying at `item`, positioned to depth sort like it.
static func at(item: RanchItem) -> SweepEffect:
	var effect := SweepEffect.new()
	effect.picture = item.picture()
	effect.position = RanchArt.snap(item.position
			+ Vector2(0.0, RanchItem.GROUND - RanchArt.FEET))
	return effect


func _ready() -> void:
	# Half the crumbs are the colour of what was swept, half plain dust.
	var image := RanchArt.texture("items/" + picture).get_image()
	var own: Array[Color] = []
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.9:
				own.append(image.get_pixel(x, y))
	for i in SPECKS:
		_specks.append({
			"at": Vector2(_rng.randf_range(-12.0, 15.0), _rng.randf_range(-9.0, 0.0)),
			"height": _rng.randf_range(0.0, 24.0),
			# How far ahead of the bristles it rides.
			"lead": _rng.randf_range(0.0, 12.0),
			# Where it ends up, heaped in the pan.
			"rest": Vector2(_rng.randf_range(-45.0, -21.0), -3.0 - 12.0 * _rng.randf() * _rng.randf()),
			"inside": false,
			# Across, in art pixels.
			"size": 2.0 if i % 3 != 2 else 1.0,
			"color": own[_rng.randi() % own.size()] if i % 2 == 0 else DUST[_rng.randi() % DUST.size()],
		})


func _process(delta: float) -> void:
	var before := _time
	_time += delta
	if _time >= DURATION:
		queue_free()
		return

	var broom := _broom()
	var edge := broom.x - BRISTLES
	var sweeping := _time >= HIT and broom.y == 0.0 and _broom_at(before).x > broom.x
	for speck in _specks:
		speck["height"] = move_toward(speck["height"], 0.0, delta * 150.0)
		var spot: Vector2 = speck["at"]
		if speck["inside"]:
			speck["at"] = spot.move_toward(speck["rest"], delta * 180.0)
			continue
		if sweeping:
			spot.x = minf(spot.x, edge - speck["lead"])
		speck["at"] = spot
		speck["inside"] = spot.x < PAN_MOUTH
	if sweeping and _rng.randf() < delta * 40.0:
		_puffs.append({
			"at": Vector2(edge + _rng.randf_range(-6.0, 9.0), _rng.randf_range(-6.0, 3.0)),
			"age": 0.0,
		})
	for puff in _puffs:
		puff["age"] += delta
		puff["at"] += Vector2(-12.0, -42.0) * delta

	modulate.a = 1.0 - clampf((_time - FADE_FROM) / (DURATION - FADE_FROM), 0.0, 1.0)
	queue_redraw()


## Where the broom is now: x, and its height off the ground.
func _broom() -> Vector2:
	return _broom_at(_time)


func _broom_at(seconds: float) -> Vector2:
	for i in range(1, STROKES.size()):
		var to: Array = STROKES[i]
		if seconds < to[0]:
			var from: Array = STROKES[i - 1]
			var done: float = (seconds - from[0]) / (to[0] - from[0])
			return Vector2(lerpf(from[1], to[1], done), lerpf(from[2], to[2], done))
	return Vector2(STROKES[-1][1], STROKES[-1][2])


func _draw() -> void:
	var ground := Vector2(0.0, RanchArt.FEET)
	var broom := _broom()
	_draw_shadow(ground + Vector2(PAN_X - 3.0, 3.0), 20)
	_draw_shadow(ground + Vector2(broom.x - 6.0, 3.0), 11)
	RanchArt.stamp(self, "items/dustpan", ground + Vector2(PAN_X, 0.0))
	if _time < HIT:
		RanchArt.stamp(self, "items/" + picture, ground)
	else:
		for speck in _specks:
			var spot: Vector2 = ground + speck["at"] + Vector2(0.0, -speck["height"])
			draw_rect(Rect2(RanchArt.snap(spot), Vector2.ONE * RanchArt.PX * speck["size"]),
					speck["color"])
	RanchArt.stamp(self, "items/broom", ground + Vector2(broom.x, -broom.y))
	for puff in _puffs:
		var left: float = 1.0 - puff["age"] / 0.3
		if left > 0.0:
			var size := Vector2.ONE * RanchArt.PX * (2.0 if left > 0.5 else 1.0)
			draw_rect(Rect2(RanchArt.snap(ground + puff["at"]), size),
					Color(DUST[1], 0.75 * left))


func _draw_shadow(middle: Vector2, width: int) -> void:
	var soft := RoomPainter.shadow(width)
	var size := soft.get_size() * RanchArt.PX
	draw_texture_rect(soft, Rect2(RanchArt.snap(middle - size / 2.0), size), false)

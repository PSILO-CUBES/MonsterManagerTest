class_name EvolutionScene
extends CanvasLayer
## What a monster goes through when it evolves or is reincarnated, in the manner of
## Digimon World Championship: everything stops, the view closes in on the monster,
## the whole screen becomes a dark blue stage with the word scrolling across it, the
## monster turns into a white silhouette that flickers between its old and new shape,
## a flash, and the new form is revealed.

signal finished
## The flash, when nothing of the ranch shows: the time to swap in the new form.
signal covered

const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")
const WHITE := preload("res://scripts/visuals/white_glow.gdshader")

## Seconds into the scene when each part ends.
const IRIS := 0.6        # the view closes in on the monster
const BACKDROP := 1.1    # the stage fades in and the monster pops up on it
const WHITEN := 1.7      # the monster turns white
const MORPH := 3.1       # the silhouette flickers, then the flash
const REVEAL := 4.1      # the new colours come back
const HOLD := 4.9        # the name stays up, then it goes dark
const DARK := 5.3
const END := 5.9         # the view opens on the ranch again
const ZOOM := 3.0
const FLOOR_Y := 470.0
const PX := 3.0

var _t := 0.0
var _scroll := 0.0
var _flick := 0.0
var _size := Vector2(1280.0, 720.0)
## Where the view closes in on, and where the monster stands on the stage.
var _focus := Vector2.ZERO
var _feet := Vector2.ZERO
var _title := "EVOLUTION"
var _caption := ""
var _old_id := ""
var _new_id := ""
var _motes: Array[Dictionary] = []
var _spawn := 0.0
var _burst_done := false
var _rng := RandomNumberGenerator.new()

var _back := Control.new()
var _old := Sprite2D.new()
var _old_white := Sprite2D.new()
var _new := Sprite2D.new()
var _new_white := Sprite2D.new()
var _front := Control.new()


## `focus` is where the monster is on the screen, `dye` its colour as a baby. An
## empty `old_sprite` is an egg, spotted `egg_spots`, for hatching.
func play(old_sprite: String, new_sprite: String, title: String, caption: String, focus: Vector2,
		dye := Color.TRANSPARENT, egg_spots := Color.WHITE) -> void:
	layer = 60
	_size = get_viewport().get_visible_rect().size
	_focus = focus
	_feet = Vector2(_size.x / 2.0, FLOOR_Y)
	_title = "-%s-" % title
	_caption = caption
	_old_id = old_sprite
	_new_id = new_sprite
	for area: Control in [_back, _front]:
		area.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The front one stops clicks from reaching the ranch.
	_front.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	_front.draw.connect(_draw_front)
	add_child(_back)
	var white := ShaderMaterial.new()
	white.shader = WHITE
	for entry in [[_old, _old_id, false], [_old_white, _old_id, true],
			[_new, _new_id, false], [_new_white, _new_id, true]]:
		var picture: Sprite2D = entry[0]
		if entry[1] == "":
			picture.texture = _egg(egg_spots)
			picture.centered = false
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		else:
			MonsterShade.show_portrait(picture, entry[1], _feet, ZOOM, Color.WHITE, dye)
		if entry[2]:
			picture.material = white
		picture.visible = false
		add_child(picture)
	add_child(_front)
	_update_pictures()


func _process(delta: float) -> void:
	_t += delta
	if _t >= END:
		finished.emit()
		queue_free()
		return
	var ramp := clampf((_t - BACKDROP) / (MORPH - BACKDROP), 0.0, 1.0)
	_scroll += delta * (lerpf(70.0, 560.0, ramp) if _t < MORPH else 140.0)
	if _t >= WHITEN and _t < MORPH:
		var p := (_t - WHITEN) / (MORPH - WHITEN)
		_flick += delta / lerpf(0.4, 0.07, p * p)
	_update_motes(delta)
	_update_pictures()
	_back.queue_redraw()
	_front.queue_redraw()


## Which of the four pictures shows, and how big.
func _update_pictures() -> void:
	var gone := _t < IRIS or _t >= DARK
	var pop := 0.0 if _t < IRIS else _ease_out_back(clampf((_t - IRIS) / (BACKDROP - IRIS), 0.0, 1.0))
	var old_shows := not gone and _t < WHITEN
	var silhouette := not gone and _t >= BACKDROP and _t < MORPH
	var swelling := 1.0
	var show_new_shape := false
	if _t >= WHITEN and _t < MORPH:
		var p := (_t - WHITEN) / (MORPH - WHITEN)
		show_new_shape = int(_flick) % 2 == 1 or p > 0.92
		swelling = 1.0 + 0.28 * p + 0.04 * p * sin(_t * 40.0)
	var arrived := not gone and _t >= MORPH
	var settle := 1.0 + 0.28 * (1.0 - _ease_out_back(clampf((_t - MORPH) / 0.35, 0.0, 1.0))) if arrived else 1.0

	_old.visible = old_shows
	_place(_old, _old_id, pop)
	_old_white.visible = silhouette and not show_new_shape
	_place(_old_white, _old_id, pop * swelling)
	_old_white.self_modulate.a = 1.0 if _t >= WHITEN else clampf((_t - BACKDROP) / (WHITEN - BACKDROP), 0.0, 1.0)
	_new_white.visible = (silhouette and show_new_shape) or (arrived and _t < REVEAL)
	_place(_new_white, _new_id, swelling if _t < MORPH else settle)
	_new_white.self_modulate.a = 1.0 if _t < MORPH + 0.2 else clampf(1.0 - (_t - MORPH - 0.2) / (REVEAL - MORPH - 0.2), 0.0, 1.0)
	_new.visible = arrived
	_place(_new, _new_id, settle)


## Stands a picture on the stage at a multiple of its size.
func _place(picture: Sprite2D, id: String, mult: float) -> void:
	# The egg stands on the third row from the bottom of its picture, in the middle.
	var egg := id == ""
	var base: float = (PX if egg else SpriteData.SHEETS[id]["scale"]) * ZOOM
	var feet := Vector2.ZERO
	if egg:
		feet = Vector2(picture.texture.get_width() / 2, picture.texture.get_height() - 3)
	else:
		feet = SpriteData.SHEETS[id]["feet"]
	picture.scale = Vector2.ONE * base * maxf(mult, 0.001)
	picture.position = (_feet - feet * base * maxf(mult, 0.001)).round()


## The egg and its spots as one picture.
func _egg(spots: Color) -> ImageTexture:
	var image := RanchArt.texture("items/egg").get_image()
	image.convert(Image.FORMAT_RGBA8)
	var dots := RanchArt.texture("items/egg_spots").get_image()
	dots.convert(Image.FORMAT_RGBA8)
	for y in dots.get_height():
		for x in dots.get_width():
			var dot := dots.get_pixel(x, y) * spots
			if dot.a > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(dot))
	return ImageTexture.create_from_image(image)


func _ease_out_back(x: float) -> float:
	var c := 2.2
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


# --- Sparkles ---------------------------------------------------------------

func _update_motes(delta: float) -> void:
	var middle := _feet + Vector2(0.0, -130.0)
	# Lights gather on the monster while it changes.
	if _t >= WHITEN and _t < MORPH:
		_spawn += delta * 55.0
		while _spawn >= 1.0:
			_spawn -= 1.0
			_motes.append({
				"at": middle + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(300.0, 520.0),
				"to": middle, "age": 0.0, "life": 3.0, "size": 2 if _rng.randf() < 0.7 else 3,
				"color": [Color("fbf236"), Color.WHITE, Color("8fe8ff")][_rng.randi() % 3],
				"falls": false, "push": Vector2.ZERO,
			})
	# And fall like glitter once the new form is there.
	if _t >= MORPH and not _burst_done:
		_burst_done = true
		covered.emit()
		for i in 70:
			_motes.append({
				"at": middle + Vector2(_rng.randf_range(-230.0, 230.0), _rng.randf_range(-260.0, 60.0)),
				"to": Vector2.ZERO, "age": 0.0, "life": _rng.randf_range(1.2, 2.4), "size": 2 if i % 3 else 3,
				"color": [Color("8fe8ff"), Color.WHITE, Color("fbf236")][i % 3],
				"falls": true, "push": Vector2(_rng.randf_range(-25.0, 25.0), _rng.randf_range(40.0, 130.0)),
			})
	for mote in _motes:
		mote["age"] += delta
		if mote["falls"]:
			mote["at"] += mote["push"] * delta
		else:
			mote["at"] = mote["at"].move_toward(mote["to"], (240.0 + mote["age"] * 520.0) * delta)
			if mote["at"].distance_to(mote["to"]) < 12.0:
				mote["age"] = mote["life"]
	_motes = _motes.filter(func(m: Dictionary) -> bool: return m["age"] < m["life"])


# --- Drawing ----------------------------------------------------------------

## The dark blue stage, and the word crossing it in bands.
func _draw_back() -> void:
	if _t < IRIS or _t >= DARK:
		return
	var fade := clampf((_t - IRIS) / (BACKDROP - IRIS), 0.0, 1.0)
	_back.draw_rect(Rect2(Vector2.ZERO, _size), Color.BLACK)
	var band := 48.0
	for i in int(_size.y / band) + 1:
		var shade := 0.5 + 0.5 * sin(i * 0.9 + 1.0)
		_back.draw_rect(Rect2(0.0, i * band, _size.x, band),
				Color(Color("0a1c5e").lerp(Color("123a9c"), shade), fade))
	# The word, in bands that move one way and the other, faster and faster.
	var mirrored := ""
	for letter in _title:
		mirrored = letter + mirrored
	var rows := [
		[96.0, 54, -1.0, false, 0.55], [168.0, 27, 1.0, true, 0.35], [226.0, 27, -1.4, false, 0.35],
		[290.0, 27, 1.2, true, 0.3], [560.0, 27, -1.2, false, 0.3], [620.0, 27, 1.5, true, 0.35],
		[684.0, 54, 1.0, true, 0.55],
	]
	for row in rows:
		var words: String = mirrored if row[3] else _title
		var period := RanchArt.text_width(words, row[1]) + 150.0
		var shift := fposmod(_scroll * row[2], period)
		var x := shift - period
		while x < _size.x + period:
			RanchArt.text(_back, words, Vector2(x, row[0]), row[1], Color(0.25, 0.55, 1.0, row[4] * fade))
			x += period
	# The platform it stands on.
	var cx := _size.x / 2.0
	var rx := 200.0
	var ry := 40.0
	var y := -ry
	while y <= ry:
		var half := rx * sqrt(maxf(0.0, 1.0 - pow(y / ry, 2.0)))
		var outer := Rect2(cx - half, _feet.y + 10.0 + y, half * 2.0, PX)
		_back.draw_rect(outer, Color(0.15, 0.4, 1.0, 0.6 * fade))
		_back.draw_rect(outer.grow_individual(-half * 0.45, 0.0, -half * 0.45, 0.0), Color(0.45, 0.75, 1.0, 0.5 * fade))
		y += PX


## The iris, the sparkles, the flash and the name.
func _draw_front() -> void:
	for mote in _motes:
		var fade := clampf((1.0 - mote["age"] / mote["life"]) * 3.0, 0.0, 1.0)
		var size: float = mote["size"] * PX
		var spot: Vector2 = RanchArt.snap(mote["at"])
		_front.draw_rect(Rect2(spot - Vector2.ONE * size / 2.0, Vector2.ONE * size), Color(mote["color"], fade))
	if _t >= MORPH and _t < MORPH + 0.5:
		_front.draw_rect(Rect2(Vector2.ZERO, _size), Color(1.0, 1.0, 1.0, 1.0 - (_t - MORPH) / 0.5))
	if _t >= MORPH + 0.6 and _t < DARK:
		var width := RanchArt.text_width(_caption, 54) + 60.0
		RanchArt.panel(_front, Rect2((_size.x - width) / 2.0, _size.y - 150.0, width, 84.0), Color("0a1c5e"), Color("8fe8ff"), 0.9)
		RanchArt.text(_front, _caption, Vector2(_size.x / 2.0, _size.y - 90.0), 54, Color.WHITE, Color("0a1c5e"))
	if _t >= HOLD and _t < DARK:
		_front.draw_rect(Rect2(Vector2.ZERO, _size), Color(0.0, 0.0, 0.0, (_t - HOLD) / (DARK - HOLD)))
	# Closing in on the monster, and opening again on the ranch.
	if _t < IRIS:
		_iris(1.0 - _t / IRIS)
	elif _t >= DARK:
		_iris((_t - DARK) / (END - DARK))


## Black everywhere except a square round the monster; `open` 0 is shut, 1 is wide.
func _iris(open: float) -> void:
	var half := pow(open, 1.6) * _size.length()
	var hole := Rect2(_focus - Vector2.ONE * half, Vector2.ONE * half * 2.0).intersection(Rect2(Vector2.ZERO, _size))
	if hole.size.x <= 0.0 or hole.size.y <= 0.0:
		_front.draw_rect(Rect2(Vector2.ZERO, _size), Color.BLACK)
		return
	_front.draw_rect(Rect2(0.0, 0.0, _size.x, hole.position.y), Color.BLACK)
	_front.draw_rect(Rect2(0.0, hole.end.y, _size.x, _size.y - hole.end.y), Color.BLACK)
	_front.draw_rect(Rect2(0.0, hole.position.y, hole.position.x, hole.size.y), Color.BLACK)
	_front.draw_rect(Rect2(hole.end.x, hole.position.y, _size.x - hole.end.x, hole.size.y), Color.BLACK)

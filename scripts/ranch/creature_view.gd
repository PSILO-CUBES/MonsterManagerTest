extends Node2D
## The look of a raised monster, animated from its sheet in sprite_data.gd.

## Frames per second of each pose.
const FPS := {"idle": 2.0, "walk": 6.0, "train": 4.0, "tired": 1.0, "hurt": 1.0, "happy": 5.0, "cast": 4.0}
## Where the feet stand, below the monster's position.
const GROUND := 27.0
const Embers := preload("res://scripts/ranch/embers.gd")
const MonsterShade := preload("res://scripts/visuals/monster_shade.gd")

var pose := "idle"
## How many times as fast as usual its frames change.
var tempo := 1.0
## Outlined, to show that a click would act on it.
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			_update()

## How far below the top of its frame each pose's head is, measured once.
static var _head_rows := {}
## The outline of each frame that has been highlighted.
static var _rims := {}

var _sprite := ""
var _sheet := {}
var _embers := Embers.new()
## How white it is, 0 to 1: it flashes white while it changes form.
var glow := 0.0:
	set(value):
		glow = value
		_update()

## The highlight, drawn over everything so it shows even behind something.
var _rim := Sprite2D.new()
## The body again in plain white, faded in by `glow`.
var _glow := Sprite2D.new()
var _facing_left := false
var _time := 0.0

@onready var body: Sprite2D = $Body


func _ready() -> void:
	# Out of step with each other.
	_time = randf() * 10.0
	body.centered = false
	body.region_enabled = true
	# In front of the body.
	add_child(_embers)
	_rim.centered = false
	_rim.z_index = 1
	_rim.visible = false
	add_child(_rim)
	_glow.centered = false
	_glow.region_enabled = true
	_glow.visible = false
	var white := ShaderMaterial.new()
	white.shader = load("res://scripts/visuals/white_glow.gdshader")
	_glow.material = white
	add_child(_glow)
	_update()


func show_monster(monster: RaisedMonster) -> void:
	show_sprite(monster.sprite, monster.color())


## `sprite` is a sheet in sprite_data.gd, `dye` as in MonsterShade.material_for().
func show_sprite(sprite: String, dye := Color.TRANSPARENT) -> void:
	if _sprite != sprite:
		_embers.clear()
	_sprite = sprite
	_sheet = SpriteData.SHEETS[sprite]
	body.texture = RanchArt.texture("sprites/" + sprite)
	body.scale = Vector2.ONE * _sheet["scale"]
	body.material = MonsterShade.material_for(sprite, dye)
	_update()


## `new_pose` is one of the keys of FPS.
func set_pose(new_pose: String, facing_left: bool) -> void:
	pose = "train" if new_pose == "cast" and not _sheet.has("cast") else new_pose
	_facing_left = facing_left
	_update()


## Where the top of its head is in the current pose, measured from the
## monster's position.
func head_height() -> float:
	var key := "%s %s" % [body.texture.resource_path, pose]
	if not _head_rows.has(key):
		var image := body.texture.get_image()
		var cell := Vector2i(_sheet["cell"], _sheet["cell"])
		var row: int = cell.y
		for frame in SpriteData.cells_of(_sprite, pose):
			var used := image.get_region(Rect2i(frame * cell, cell)).get_used_rect()
			row = mini(row, used.position.y)
		_head_rows[key] = row
	return GROUND + (_head_rows[key] + body.offset.y) * body.scale.y


## A little jump for joy.
func pop_in() -> void:
	var tween := create_tween()
	for height: float in [-24.0, -36.0, -24.0, 0.0, -12.0, 0.0]:
		tween.tween_property(self, "position:y", height, 0.07)


func _process(delta: float) -> void:
	_time += delta * tempo
	_update()


func _update() -> void:
	if _sheet.is_empty():
		return
	var frames: Array = _sheet[pose]
	var frame: Vector2i = frames[int(_time * FPS[pose]) % frames.size()]
	if _sheet.has("flame"):
		frame.x += int(_time * _sheet["flame"]["fps"]) % int(_sheet["flame"]["frames"])
	var cell: int = _sheet["cell"]
	body.region_rect = Rect2(Vector2(frame) * cell, Vector2(cell, cell))
	body.flip_h = _facing_left
	# Keep the feet on the same spot whichever way it faces.
	var feet: Vector2 = _sheet["feet"]
	var x := cell - feet.x if _facing_left else feet.x
	var lower: float = _sheet.get("lower", {}).get(pose, 0)
	body.offset = Vector2(-x, -feet.y - lower)
	body.position = Vector2(0.0, GROUND)
	# The floaters bob up and down, and settle when hurt.
	if _sheet.get("float", false) and pose != "hurt":
		body.position.y -= (sin(_time * 3.0) * 0.5 + 0.5) * (8.0 if pose == "walk" else 5.0)
	_update_rim()
	_update_glow()
	_embers.emitting = pose == "walk" and _sheet.has("embers")
	if _embers.emitting:
		var area: Rect2 = _sheet["embers"]
		var start := area.position - feet
		if _facing_left:
			start.x = -start.x - area.size.x
		_embers.source = Rect2(body.position + start * body.scale.x, area.size * body.scale.x)


## Lays the white copy over the frame the body is showing.
func _update_glow() -> void:
	_glow.visible = glow > 0.0
	if not _glow.visible:
		return
	_glow.texture = body.texture
	_glow.region_rect = body.region_rect
	_glow.flip_h = body.flip_h
	_glow.scale = body.scale
	_glow.position = body.position
	_glow.offset = body.offset
	_glow.modulate.a = glow


## Fits the outline to the frame the body is showing.
func _update_rim() -> void:
	_rim.visible = highlighted
	if not highlighted:
		return
	var key := "%s %s" % [body.texture.resource_path, body.region_rect]
	if not _rims.has(key):
		_rims[key] = RanchArt.rim_of(body.texture.get_image().get_region(Rect2i(body.region_rect)))
	_rim.texture = _rims[key]
	_rim.scale = body.scale
	_rim.flip_h = body.flip_h
	_rim.position = body.position
	_rim.offset = body.offset - Vector2.ONE

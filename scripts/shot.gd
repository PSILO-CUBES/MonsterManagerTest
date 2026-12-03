extends Node2D
## A projectile. It flies straight and hits the first opponent it touches, or is
## gone at the end of its range or at a wall. Its attack is in monster_data.gd.
## One on a vine holds on to who it hits and drags them back.

## Screen pixels per art pixel.
const ART_PIXEL := 2.0
## How near to the attacker, centre to centre, a vine drags.
const DRAG_GAP := 46.0
## The vine: pixels between its pieces, how many to a leaf, and how it waves.
const STEM_STEP := 5.0
const LEAF_EVERY := 6
const LEAF_AT := Vector2(6.0, -6.0)
const WAVE := 5.0
const WAVE_RATE := 0.09

var arena: Arena
var attacker: Monster
var attack := {}
var direction := Vector2.RIGHT
## How far it can still fly, in pixels.
var left := 0.0

## Who the vine is dragging.
var _held: Monster
## Who dodged it. It does not hit them after all when the dodge ends.
var _passed: Array[Monster] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	left = attack["range"]


## The line it has yet to fly along, as an attack for AttackShape.
func path() -> Dictionary:
	return {"shape": "line", "range": left, "width": attack["width"]}


func _physics_process(delta: float) -> void:
	if attack.has("vine"):
		queue_redraw()
	if _held != null:
		position = _held.position
		if not _held.is_dragged():
			_end()
		return
	var step := minf(float(attack["speed"]) * delta, left)
	position += direction * step
	left -= step
	for target in arena.opponents_of(attacker):
		if target.is_down() or target in _passed:
			continue
		if position.distance_to(target.position) > attack["width"] * 0.5 + arena.hit_pad(target):
			continue
		var hp_before := target.hp
		if arena.land_hit(attacker, attack, target):
			arena.reward_hit(attacker, attack, target)
			if attack.has("vine"):
				_grab(target, hp_before - target.hp)
				return
			_end()
			return
		_passed.append(target)
	if left <= 0.0 or arena.battle_over or ArenaFloor.depth(position - ArenaFloor.CENTER) <= 0.0:
		_end()


func _grab(target: Monster, damage: float) -> void:
	if not attacker.is_down():
		var healed: float = damage * attack["vine"]
		attacker.heal(healed)
		arena.popup(attacker.position, "+" + MonsterData.shown(healed), Color.LIGHT_GREEN)
	target.drag(attacker.position
			+ (target.position - attacker.position).limit_length(DRAG_GAP))
	if not target.is_dragged():
		_end()
		return
	_held = target
	# Nobody has to dodge it any more.
	arena.shots.erase(self)


func _end() -> void:
	arena.shots.erase(self)
	queue_free()


func _draw() -> void:
	if attack.has("vine"):
		_draw_vine()
	_draw_piece(attack["shot"], Vector2.ZERO)


## From the attacker to the tip.
func _draw_vine() -> void:
	var from := attacker.position - position
	var length := from.length()
	var along := -from.normalized()
	var pieces := int((length - Monster.RADIUS) / STEM_STEP)
	for i in pieces:
		var far := Monster.RADIUS + i * STEM_STEP
		var at := from + along * far + along.orthogonal() * sin(far * WAVE_RATE) * WAVE
		_draw_piece("vine_stem", at)
		if i % LEAF_EVERY == LEAF_EVERY / 2:
			_draw_piece("vine_leaf", at + LEAF_AT)


func _draw_piece(picture_name: String, at: Vector2) -> void:
	var picture := RanchArt.texture("shots/" + picture_name)
	var span := picture.get_size() * ART_PIXEL
	draw_texture_rect(picture, Rect2((at / ART_PIXEL).round() * ART_PIXEL - span / 2.0, span), false)

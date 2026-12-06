extends Node2D
## A projectile. It flies straight and hits the first opponent it touches, or is
## gone at the end of its range or at a wall. Its attack is in monster_data.gd.
## One on a vine stays on who it hits, pulling them in and draining them.

## Screen pixels per art pixel.
const ART_PIXEL := 2.0
const ShotImpact := preload("res://scripts/shot_impact.gd")
## The colours it breaks into, by its picture.
const COLORS := {
	"bubble": ["5fcde4", "a9e4f0", "4192ab"], "bubble_small": ["5fcde4", "a9e4f0", "4192ab"],
	"mind": ["d77bba", "f0a8d8", "8f4a7e"], "needle": ["c93355", "f0a0b0", "84133a"],
	"vine_tip": ["6abe30", "81d140", "4b692f"],
}
## How near to the attacker, centre to centre, a vine pulls.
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

## Where a weaving one set off, and how far along its line it is.
var _start := Vector2.ZERO
var _flown := 0.0
## Who the vine is on, how much longer, and the seconds until it next drains.
var _held: Monster
var _hold_left := 0.0
var _tick_wait := 0.0
## Who it is done with: they dodged it, or it went through them.
## Who dodged it. It does not hit them after all when the dodge ends.
var _passed: Array[Monster] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	left = attack["range"]
	_start = position


## The line it has yet to fly along, as an attack for AttackShape.
func path() -> Dictionary:
	return {"shape": "line", "range": left, "width": attack["width"]}


func _physics_process(delta: float) -> void:
	if attack.has("vine"):
		queue_redraw()
	if _held != null:
		_drain(delta)
		return
	var step := minf(float(attack["speed"]) * delta, left)
	left -= step
	_flown += step
	var swing := 0.0
	if attack.has("weave"):
		swing = sin(_flown / attack["weave_length"] * TAU) * attack["weave"]
	position = _start + direction * _flown + direction.orthogonal() * swing
	for target in arena.opponents_of(attacker):
		if target.is_down() or target in _passed:
			continue
		if position.distance_to(target.position) > attack["width"] * 0.5 + arena.hit_pad(target):
			continue
		if target.has_passive("mirror") and not target.is_invulnerable() and randf() < MonsterData.MIRROR_CHANCE:
			reflect(target)
			return
		var hp_before := target.hp
		if arena.land_hit(attacker, attack, target):
			_burst()
			arena.reward_hit(attacker, attack, target)
			if attack.has("vine"):
				_grab(target, hp_before - target.hp)
				return
			if not attack.has("pierce"):
				_end()
				return
		_passed.append(target)
	if left <= 0.0 or arena.battle_over or ArenaFloor.depth(_start + direction * _flown - ArenaFloor.CENTER) <= 0.0:
		_burst()
		_end()


## Sent back by `by`, at whoever shot it. It is that one's shot from here on.
func reflect(by: Monster) -> void:
	var back := attacker.position - position
	direction = back.normalized() if back != Vector2.ZERO else -direction
	attack = attack.duplicate()
	attack["speed"] = attack["speed"] * MonsterData.MIRROR_SPEED
	# Far enough to get there.
	left = maxf(float(attack["range"]), back.length() + Monster.RADIUS * 2.0)
	_start = position
	_flown = 0.0
	_passed.clear()
	_passed.append(by)
	attacker = by
	arena.popup(by.position, "REFLECT", Color.SKY_BLUE)
	queue_redraw()


func _grab(target: Monster, damage: float) -> void:
	_leech(damage)
	if target.is_down():
		_end()
		return
	_held = target
	_hold_left = attack["lasts"]
	_tick_wait = attack["tick"]
	position = target.position
	# Nobody has to dodge it any more.
	arena.shots.erase(self)


## While it is on someone: pulls them in and drains them every tick.
func _drain(delta: float) -> void:
	if _held.is_down() or attacker.is_down() or arena.battle_over:
		_end()
		return
	position = _held.position
	var gap := attacker.position - _held.position
	var speed := minf(float(attack["pull"]), maxf(0.0, gap.length() - DRAG_GAP) / delta)
	_held.pull = gap.normalized() * speed
	_hold_left -= delta
	_tick_wait -= delta
	# A hair of slack, so that rounding does not lose the last tick.
	if _tick_wait <= 0.001:
		_tick_wait += attack["tick"]
		var damage := MonsterData.damage_for(attacker.stats["wis"], attack["dot"], _held.stats["wis"])
		arena.popup(_held.position, MonsterData.shown(damage),
				Color.YELLOW if attacker.team == Monster.PLAYER_TEAM else Color.TOMATO)
		var taken := minf(damage, _held.hp)
		_held.drain(damage, attacker)
		_leech(taken)
	if _hold_left <= 0.001:
		_end()


func _leech(damage: float) -> void:
	if attacker.is_down():
		return
	var healed: float = damage * attack["vine"]
	attacker.heal(healed)
	arena.popup(attacker.position, "+" + MonsterData.shown(healed), Color.LIGHT_GREEN)


## Specks thrown back the way it came.
func _burst() -> void:
	var impact := ShotImpact.new()
	impact.position = position
	impact.back = -direction
	impact.colors = COLORS.get(attack["shot"], ["ffffff"])
	arena.popups.add_child(impact)


func _end() -> void:
	arena.shots.erase(self)
	queue_free()


func _draw() -> void:
	if attack.has("vine"):
		_draw_vine()
	# A charged blast is a ball of fire as wide as it hits.
	if attack.has("charge"):
		var radius: float = attack["width"] * 0.5
		draw_circle(Vector2.ZERO, radius, Color("d95a20"))
		draw_circle(Vector2.ZERO, radius * 0.65, Color("f5a030"))
		draw_circle(Vector2.ZERO, radius * 0.3, Color("fbf236"))
		return
	_draw_piece(attack["shot"], Vector2.ZERO)
	# A wave is drawn across its whole width.
	if attack.has("weave"):
		var side: Vector2 = direction.orthogonal() * attack["width"] * 0.35
		_draw_piece(attack["shot"], side - direction * 8.0)
		_draw_piece(attack["shot"], -side - direction * 8.0)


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

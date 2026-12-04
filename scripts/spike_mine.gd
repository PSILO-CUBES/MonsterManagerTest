extends Node2D
## A spiky mine left on the floor. Once armed, an opponent touching it sets it off.

const RADIUS := 18.0
## Screen pixels per art pixel.
const ART_PIXEL := 2.0
## The little hop it makes as it is dropped, in pixels.
const HOP := 18.0
## Seconds before it can go off.
const ARM_TIME := 0.5

var arena: Arena
var caster: Monster
var attack := {}

var _age := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= attack["mine"] or arena.battle_over:
		queue_free()
		return
	if _age < ARM_TIME:
		return
	for target in arena.opponents_of(caster):
		if target.is_down() or target.is_invulnerable():
			continue
		if position.distance_to(target.position) <= RADIUS + arena.hit_pad(target):
			queue_free()
			arena.explode(caster, attack, position)
			return


## It hops down, lies dim until it is armed, then glints now and then.
func _draw() -> void:
	var picture := RanchArt.texture("shots/spike_mine")
	var span := picture.get_size() * ART_PIXEL
	var lift := sin(minf(_age / ARM_TIME, 1.0) * PI) * HOP
	var armed := _age >= ARM_TIME
	var tint := Color.WHITE if armed else Color(0.65, 0.65, 0.65)
	if armed and fmod(_age, 0.8) < 0.15:
		tint = Color(1.6, 1.6, 1.6)
	draw_circle(Vector2(0.0, 12.0), 12.0, Color(0.0, 0.0, 0.0, 0.2))
	draw_texture_rect(picture, Rect2(-span / 2.0 - Vector2(0.0, lift), span), false, tint)

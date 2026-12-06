extends Node2D
## One bubble of a bubble field. It floats in place until someone touches it: it heals
## a hurt teammate, or the caster, and damages an opponent. Either way it pops.

const ART_PIXEL := 2.0
const RADIUS := 10.0
## How far it bobs up and down, in pixels, and how fast.
const BOB := 4.0
const BOB_RATE := 3.0

var arena: Arena
var caster: Monster
var attack := {}
## Seconds until it is gone.
var left := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	left = attack["lasts"]


func _physics_process(delta: float) -> void:
	left -= delta
	queue_redraw()
	if left <= 0.0 or arena.battle_over:
		queue_free()
		return
	for monster in arena.team + arena.enemies:
		if not monster.is_down() and _touch(monster):
			queue_free()
			return


## Returns true if it popped.
func _touch(monster: Monster) -> bool:
	var friend := monster.team == caster.team
	var pad := Monster.RADIUS if friend else arena.hit_pad(monster)
	if position.distance_to(monster.position) > RADIUS + pad:
		return false
	if not friend:
		return not monster.is_invulnerable() and arena.land_hit(caster, attack, monster)
	if monster.hp >= monster.max_hp:
		return false
	var amount := MonsterData.heal_for(caster.stats["wis"], attack["heal"])
	monster.heal(amount, caster)
	arena.popup(monster.position, "+" + MonsterData.shown(amount), Color.LIGHT_GREEN)
	return true


func _draw() -> void:
	var picture := RanchArt.texture("shots/bubble")
	var span := picture.get_size() * ART_PIXEL
	var bob := roundf(sin(left * BOB_RATE + position.x) * BOB / ART_PIXEL) * ART_PIXEL
	draw_texture_rect(picture, Rect2(Vector2(0.0, bob) - span / 2.0, span), false)

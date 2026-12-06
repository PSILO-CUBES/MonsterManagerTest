extends Node2D
## Mermaid's wave: it runs to a hurt teammate, pushing the opponents it meets, and
## heals the teammate when it gets there.

var arena: Arena
var caster: Monster
var ally: Monster

var _pushed: Array[Monster] = []
var _way := Vector2.RIGHT


func _physics_process(delta: float) -> void:
	if arena.battle_over or not is_instance_valid(ally) or ally.is_down():
		queue_free()
		return
	var to := ally.position - position
	if to.length() > 0.0:
		_way = to.normalized()
	var step := MonsterData.TIDE_SPEED * delta
	position += _way * minf(step, to.length())
	queue_redraw()
	for target in arena.opponents_of(caster):
		if not target.is_down() and not target in _pushed \
				and position.distance_to(target.position) <= MonsterData.TIDE_WIDTH / 2.0 + Monster.RADIUS:
			_pushed.append(target)
			var away := target.position - position
			target.knock_back(away if away != Vector2.ZERO else _way,
					MonsterData.TIDE_PUSH, MonsterData.TIDE_STAGGER)
	if to.length() <= maxf(step, Monster.RADIUS):
		var healed := MonsterData.heal_for(caster.stats["wis"], MonsterData.TIDE_HEAL)
		ally.heal(healed, caster)
		arena._bear(caster, healed)
		arena.popup(ally.position, "+" + MonsterData.shown(healed), Color.LIGHT_GREEN)
		queue_free()


func _draw() -> void:
	var angle := _way.angle()
	var radius := MonsterData.TIDE_WIDTH / 2.0
	for i in 3:
		draw_arc(-_way * i * 10.0, radius - i * 5.0, angle - 1.2, angle + 1.2, 20,
				Color(0.45, 0.75, 1.0, 0.9 - i * 0.25), 7.0 - i * 2.0)

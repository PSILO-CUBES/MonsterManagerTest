class_name EnemyBrain
extends Brain
## Enemy AI: pick a target, walk into range, telegraph an attack, then wait.

var target: Monster

var _retarget_left := 0.0
var _cooldown := randf_range(0.6, 1.8)
var _strafe := 1.0 if randf() < 0.5 else -1.0


func think(me: Monster, delta: float) -> void:
	me.move_intent = Vector2.ZERO
	if me.is_stalking() and target != null and not target.is_down():
		me.move_intent = me.position.direction_to(target.position)
	if me.state != Monster.State.FREE:
		return
	_retarget_left -= delta
	_cooldown -= delta
	if target == null or not is_instance_valid(target) or target.is_down() or _retarget_left <= 0.0:
		_pick_target(me)
	if target == null:
		return

	var to := target.position - me.position
	var distance := to.length()
	var direction := to.normalized()
	# How far away it can hit: a thrown cloud goes further than it is wide.
	var reach: float = AttackShape.reach(me.basic_attack())

	if me.is_guarding():
		me.move_intent = direction if distance > Monster.RADIUS * 2.0 else Vector2.ZERO
		me.try_attack(direction)
		return
	if me.tired:
		me.move_intent = -direction * 0.4
		return
	if me.ultimate_ready() and distance <= AttackShape.reach(me.ultimate_attack()) * 0.8:
		if me.try_ultimate(to):
			return
	if me.special_ready() and distance <= AttackShape.reach(me.special_attack()) * 0.8:
		if me.try_special(to):
			print("[%s] uses %s on %s" % [me.display_name, me.attack["id"], target.display_name])
			return
	if _cooldown <= 0.0 and me.attack_ready() and distance <= reach * 0.85:
		if me.try_attack(direction):
			_cooldown = randf_range(0.5, 1.1) * minf(me.recovery_scale, 1.0)
			_strafe = -_strafe
			print("[%s] winds up %s at %s" % [me.display_name, me.attack["id"], target.display_name])
		return
	if distance > reach * 0.7:
		me.move_intent = direction
	elif me.is_ranged() and distance < reach * KEEP_AWAY:
		me.move_intent = retreat(me, target.position)
	else:
		me.move_intent = direction.orthogonal() * _strafe * 0.35


## Usually the nearest monster, sometimes a random one.
func _pick_target(me: Monster) -> void:
	_retarget_left = randf_range(2.5, 4.5)
	var living := arena.opponents_of(me).filter(func(m: Monster) -> bool: return not m.is_down())
	if living.is_empty():
		target = null
		return
	var choice: Monster = arena.nearest_opponent(me) if randf() < 0.7 else living.pick_random()
	if choice != target:
		target = choice
		print("[%s] targets %s" % [me.display_name, target.display_name])

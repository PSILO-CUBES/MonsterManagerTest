class_name AllyBrain
extends Brain
## AI for your monsters that you are not controlling.
## Bond sets the delay before they obey orders, follow your target,
## attack, or get out of a telegraphed attack.

const FALL_BACK_DISTANCE := 280.0
const DANGER_PAD := 18.0

var order := Arena.ORDER_ATTACK  # the order currently being obeyed
var target: Monster

var _order_wait := 0.0
var _target_wait := 0.0
var _attack_wait := 0.0
var _aware := {}  # enemy -> seconds since this ally started noticing its attack
var _waiting := false
var _threat_pending := false


func status_text() -> String:
	if _waiting:
		return "..."
	return "retreating" if order == Arena.ORDER_FALL_BACK else ""


func think(me: Monster, delta: float) -> void:
	var delay := MonsterData.bond_delay_for(me.traits["bond"])
	_waiting = false
	me.move_intent = Vector2.ZERO
	_obey_order(me, delay, delta)
	_follow_target(me, delay, delta)

	if _avoid_danger(me, delay, delta):
		return
	if me.state != Monster.State.FREE:
		return
	if order == Arena.ORDER_FALL_BACK or me.tired:
		_back_away(me)
		return
	# Do not commit to an attack while one is coming that it has yet to react to.
	if target == null or _threat_pending:
		return

	var to := target.position - me.position
	var distance := to.length()
	var direction := to.normalized()

	var use_special: bool = me.special_ready() and distance <= me.special_attack()["range"] * 0.8
	if use_special or distance <= me.basic_attack()["range"] * 0.95:
		_attack_wait += delta
		_waiting = true
		if _attack_wait >= delay * 0.6:
			# Allies keep one stamina point back so they can still dodge.
			var acted := me.try_special(direction) if use_special \
					else (me.stamina >= 2.0 and me.try_attack(direction))
			if acted:
				_attack_wait = 0.0
	else:
		_attack_wait = 0.0
		me.move_intent = direction


func _obey_order(me: Monster, delay: float, delta: float) -> void:
	if arena.ally_order == order:
		_order_wait = 0.0
		return
	_order_wait += delta
	_waiting = true
	if _order_wait >= delay:
		order = arena.ally_order
		_order_wait = 0.0
		print("[%s] obeys '%s' after %.2fs (bond %.0f)" % [me.display_name, order, delay, me.traits["bond"]])


func _follow_target(me: Monster, delay: float, delta: float) -> void:
	var wanted := arena.wanted_target(me)
	if target == null or not is_instance_valid(target) or target.is_down():
		target = wanted
		_target_wait = 0.0
		return
	# Only your own target choice counts as a command to switch.
	if arena.focus_target == null or wanted == target:
		_target_wait = 0.0
		return
	_target_wait += delta
	if _target_wait >= delay:
		target = wanted
		_target_wait = 0.0
		print("[%s] switches to %s after %.2fs" % [me.display_name, target.display_name, delay])


## Returns true while it is busy getting out of the way.
func _avoid_danger(me: Monster, delay: float, delta: float) -> bool:
	var threat: Monster = null
	_threat_pending = false
	for enemy in arena.opponents_of(me):
		var dangerous: bool = (not enemy.is_down() and enemy.state == Monster.State.WINDUP
				and AttackShape.contains(enemy.attack, enemy.position, enemy.aim, me.position, DANGER_PAD))
		if not dangerous:
			# Forget attacks that ended; keep awareness while the windup lasts.
			if enemy.state != Monster.State.WINDUP:
				_aware.erase(enemy)
			continue
		_aware[enemy] = _aware.get(enemy, 0.0) + delta
		if _aware[enemy] >= delay:
			threat = enemy
		else:
			_waiting = true
			_threat_pending = true
	if threat == null:
		return false
	var away := AttackShape.escape_direction(threat.attack, threat.position, threat.aim, me.position)
	me.move_intent = away
	if threat.state_time < 0.3:
		me.try_dodge(away)
	return true


func _back_away(me: Monster) -> void:
	var nearest := arena.nearest_opponent(me)
	if nearest == null or me.position.distance_to(nearest.position) >= FALL_BACK_DISTANCE:
		return
	var away := (me.position - nearest.position).normalized()
	# Slide towards the middle so it does not get pinned against a wall.
	var to_center := (arena.ARENA_CENTER - me.position) / 400.0
	me.move_intent = (away + to_center).normalized()

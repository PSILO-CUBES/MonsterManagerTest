class_name AllyBrain
extends Brain
## AI for your monsters that you are not controlling.
## Bond sets the delay before they obey orders, follow your target,
## attack, or get out of a telegraphed attack.

const FALL_BACK_DISTANCE := 280.0
const DANGER_PAD := 18.0
## A teammate with less than this share of its HP is hurt enough for a bubble field.
const HURT := 0.6

var order := Arena.ORDER_ATTACK  # the order currently being obeyed
var target: Monster

var _order_wait := 0.0
var _target_wait := 0.0
var _attack_wait := 0.0
var _aware := {}  # enemy, or id of a shot -> seconds since this ally started noticing it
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
	if me.is_stalking() and target != null:
		me.move_intent = me.position.direction_to(target.position)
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
	if me.is_guarding():
		me.move_intent = direction if distance > Monster.RADIUS * 2.0 else Vector2.ZERO
		if me.stamina >= 2.0:
			me.try_attack(direction)
		return

	if me.ultimate_ready() and distance <= AttackShape.reach(me.ultimate_attack()) * 0.8:
		if me.try_ultimate(to):
			return

	var special_to := to
	if me.special_attack().has("mines"):
		special_to = _field_spot(me, to)
	var use_special: bool = me.special_ready() and special_to.length() <= AttackShape.reach(me.special_attack()) * 0.8
	# A healing pulse is also worth it for a hurt teammate close by.
	if me.special_ready() and me.special_attack().has("heal") and not me.special_attack().has("mines"):
		use_special = use_special or _hurt_friend_near(me)
	if use_special or distance <= AttackShape.reach(me.basic_attack()) * 0.95:
		_attack_wait += delta
		_waiting = true
		if _attack_wait >= delay * 0.6:
			# Allies keep one stamina point back so they can still dodge.
			var acted := me.try_special(special_to) if use_special \
					else (me.stamina >= 2.0 and me.try_attack(direction))
			if acted:
				_attack_wait = 0.0
				return
		if me.is_ranged() and distance < AttackShape.reach(me.basic_attack()) * KEEP_AWAY:
			me.move_intent = retreat(me, target.position)
	else:
		_attack_wait = 0.0
		me.move_intent = direction


func _hurt_friend_near(me: Monster) -> bool:
	var reach := AttackShape.reach(me.special_attack()) * 0.8
	for friend in (arena.team if me.team == Monster.PLAYER_TEAM else arena.enemies):
		if not friend.is_down() and friend.hp / friend.max_hp < HURT 				and me.position.distance_to(friend.position) <= reach:
			return true
	return false


## Where to put a bubble field, from itself: on the most hurt teammate in reach (or
## itself), otherwise on the enemy.
func _field_spot(me: Monster, to_enemy: Vector2) -> Vector2:
	var reach := AttackShape.reach(me.special_attack()) * 0.8
	var worst := HURT
	var spot := to_enemy
	for friend in (arena.team if me.team == Monster.PLAYER_TEAM else arena.enemies):
		var share := friend.hp / friend.max_hp
		if not friend.is_down() and share < worst and me.position.distance_to(friend.position) <= reach:
			worst = share
			spot = friend.position - me.position
	return spot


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
	if _avoid_shots(me, delay, delta):
		return true
	for enemy in arena.opponents_of(me):
		var dangerous: bool = (not enemy.is_down() and enemy.state == Monster.State.WINDUP
				and not enemy.attack.has("mine") and AttackShape.contains(enemy.attack, enemy.strike_point(), enemy.aim, me.position, DANGER_PAD))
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
	var away := AttackShape.escape_direction(threat.attack, threat.strike_point(), threat.aim, me.position)
	me.move_intent = away
	# A shot still has to fly here, so walking may do.
	if threat.state_time < 0.3 and not threat.attack.has("shot"):
		me.try_dodge(away)
	return true


## Steps out of the way of projectiles in the air. One it saw being wound up is not
## a surprise any more.
func _avoid_shots(me: Monster, delay: float, delta: float) -> bool:
	for shot in arena.shots:
		if shot.attacker.team == me.team \
				or not AttackShape.contains(shot.path(), shot.position, shot.direction, me.position, DANGER_PAD):
			continue
		var id := shot.get_instance_id()
		_aware[id] = _aware.get(id, _aware.get(shot.attacker, 0.0)) + delta
		if _aware[id] < delay:
			_waiting = true
			_threat_pending = true
			continue
		var away := AttackShape.escape_direction(shot.path(), shot.position, shot.direction, me.position)
		me.move_intent = away
		if shot.position.distance_to(me.position) / shot.attack["speed"] < 0.2:
			me.try_dodge(away)
		return true
	return false


func _back_away(me: Monster) -> void:
	var nearest := arena.nearest_opponent(me)
	if nearest == null or me.position.distance_to(nearest.position) >= FALL_BACK_DISTANCE:
		return
	me.move_intent = retreat(me, nearest.position)

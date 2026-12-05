class_name PlayerBrain
extends Brain
## The MOBA controls. Right-click to walk somewhere, or hold the button to keep
## walking to the cursor. Q attacks, W uses the special and Space
## or Shift dashes, all towards the cursor. A dash drops the walk order. A key
## pressed a moment before you are able to act still works, as does one pressed
## during an attack.

const BUFFER_TIME := 0.18
## Near enough to where you clicked, in pixels.
const ARRIVED := 3.0
## A walk is given up after this long without getting any nearer, so it does not
## push against a wall or another monster for ever.
const STALL_TIME := 0.35

## Where you are walking to, INF when nowhere.
var destination := Vector2.INF

var _dragging := false  # the button is still held since the click
var _closest := INF
var _stalled := 0.0
var _buffered := ""
var _buffer_left := 0.0


func think(me: Monster, delta: float) -> void:
	_take_orders(me)
	me.move_intent = Vector2.ZERO
	if me.is_charging():
		var at := arena.cursor() - me.position
		if at != Vector2.ZERO:
			me.aim = at.normalized()
			me.facing = me.aim
		if not Input.is_action_pressed("ability_q"):
			me.let_go = true
	_use_keys(me, delta)
	if destination != Vector2.INF:
		_walk(me, delta)


func _take_orders(me: Monster) -> void:
	if Input.is_action_just_pressed("move_order"):
		_dragging = true
		arena.show_click(arena.cursor())
		_walk_to(me, arena.cursor())
	if _dragging:
		if Input.is_action_pressed("move_order"):
			_walk_to(me, arena.cursor())
		else:
			_dragging = false


## Heads for where its feet will be on `point`.
func _walk_to(me: Monster, point: Vector2) -> void:
	var spot := point - me.feet()
	if destination == Vector2.INF or spot.distance_to(destination) > 1.0:
		_closest = INF
		_stalled = 0.0
	destination = spot


func _walk(me: Monster, delta: float) -> void:
	var to := destination - me.position
	var distance := to.length()
	if distance <= ARRIVED:
		destination = Vector2.INF
		return
	if distance < _closest - 1.0:
		_closest = distance
		_stalled = 0.0
	elif me.state == Monster.State.FREE:
		_stalled += delta
	if _stalled >= STALL_TIME and not _dragging:
		destination = Vector2.INF
		return
	# Slower on the last step, so it does not overshoot.
	me.move_intent = (to / (me.move_speed * delta)).limit_length(1.0)


func _use_keys(me: Monster, delta: float) -> void:
	for action in ["ability_q", "ability_w", "ability_e", "dodge"]:
		if Input.is_action_just_pressed(action):
			_buffered = action
			_buffer_left = BUFFER_TIME
			if action == "ability_w" and not me.special_ready():
				print("[Player] special not ready (MP %.0f/%.0f)" % [me.mp, me.max_mp])
				arena.popup(me.position, me.special_problem(), Color.GRAY)
			elif action in ["ability_q", "dodge"] and me.tired:
				arena.popup(me.position, "tired!", Color.GRAY)

	if _buffered == "":
		return
	var toward := arena.cursor() - me.position
	var done := false
	match _buffered:
		"ability_q":
			done = me.try_attack(toward.normalized())
		"ability_w":
			done = me.try_special(toward)
		"ability_e":
			done = me.try_ultimate(toward)
		"dodge":
			done = me.try_dodge(toward)
			if done:
				destination = Vector2.INF
	# The time does not run out in the middle of your own attack.
	if not me.state in [Monster.State.WINDUP, Monster.State.STRIKE, Monster.State.RECOVER]:
		_buffer_left -= delta
	if done or _buffer_left <= 0.0:
		_buffered = ""

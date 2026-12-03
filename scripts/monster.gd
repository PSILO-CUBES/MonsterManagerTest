class_name Monster
extends CharacterBody2D
## One monster on the field: body, stats and actions.
## A "brain" (player, ally AI or enemy AI) decides what it does.
## All numbers come from data/monster_data.gd.

signal struck(attacker: Monster, attack: Dictionary, direction: Vector2)
signal went_down(monster: Monster)

enum State { FREE, WINDUP, STRIKE, RECOVER, DODGE, STAGGER, DOWN }

const PLAYER_TEAM := 0
const ENEMY_TEAM := 1
const RADIUS := 20.0
## How high a leap goes, in pixels.
const LEAP_HEIGHT := 70.0
const LAYER_WALLS := 1
const LAYER_MONSTERS := 2

const CREATURE_SCENE := preload("res://scenes/creature_view.tscn")
const CreatureView := preload("res://scripts/ranch/creature_view.gd")
const GroundMarks := preload("res://scripts/visuals/ground_marks.gd")
## Shows a sprite at two screen pixels per art pixel, as on the ranch.
const ART_SCALE := 2.0 / 3.0
## Where a sprite's feet stand, below the monster's position.
const ART_FEET := CreatureView.GROUND * ART_SCALE

## Turn off when you swap in sprites that should not spin.
@export var rotate_visual := true

var monster_id := ""
var display_name := ""
var team := PLAYER_TEAM
var data := {}
var base_stats := {}  # before debug scaling
var stats := {}       # what is used in combat
var traits := {}      # "stamina" and "bond", which are never shown
var max_hp := 1.0
var hp := 1.0
var max_mp := 0.0
var mp := 0.0         # starts empty, basic hits fill it
var max_stamina := 1
var stamina := 1.0
var tired := false
var move_speed := 0.0
var recovery_scale := 1.0

var state := State.FREE
var state_time := 0.0    # seconds left in this state
var state_length := 0.0
var attack := {}         # the attack being performed
var aim := Vector2.RIGHT
var landing := Vector2.ZERO  # where a leap comes down, or a throw
var facing := Vector2.RIGHT
var move_intent := Vector2.ZERO
var brain: Brain
var is_player_controlled := false
## The sprite shown instead of the placeholder shape, null without one.
var art: CreatureView
## How far the name and bars move up to clear a sprite's head (zero or less).
var overhead := 0.0

var _facing_left := false
var _dodge_direction := Vector2.ZERO
var _dodge_cooldown := 0.0
var _attack_cooldown := 0.0
var _special_cooldown := 0.0
var _drag_to := Vector2.INF  # where it is being dragged, INF when it is not
var _regen_wait := 0.0
var _invulnerable := 0.0
var _flash := 0.0

@onready var visual: Node2D = $Visual
@onready var body_shape: Polygon2D = $Visual/Body
@onready var name_label: Label = $NameLabel


## Call after adding to the scene tree. Pass `stat_override` to use a raised
## monster's stats, stamina and bond instead of the ones in the data file.
func setup(id: String, team_id: int, scale_factor := 1.0, stat_override := {}) -> void:
	if not MonsterData.MONSTERS.has(id):
		push_error("[Monster] Unknown monster id: '%s'" % id)
		return
	data = MonsterData.MONSTERS[id]
	monster_id = id
	team = team_id
	display_name = data["name"]
	base_stats = data["stats"].duplicate()
	traits = {"stamina": data["stamina"], "bond": data["bond"]}
	for key in stat_override:
		if traits.has(key):
			traits[key] = stat_override[key]
		else:
			base_stats[key] = stat_override[key]

	name = display_name
	name_label.text = display_name
	body_shape.color = data["color"]
	set_strength(scale_factor)
	hp = max_hp
	stamina = max_stamina
	print("[%s] spawned | team %d | stats %s | speed %.0f px/s | %d attacks before tired"
			% [display_name, team, stats, move_speed, max_stamina])


## Replaces the placeholder shape with a sheet from sprite_data.gd. Call once,
## after setup(). `dye` as in MonsterShade.material_for().
func show_art(sprite: String, dye := Color.TRANSPARENT) -> void:
	body_shape.hide()
	$Visual/Nose.hide()
	rotate_visual = false
	art = CREATURE_SCENE.instantiate()
	art.scale = Vector2.ONE * ART_SCALE
	visual.add_child(art)
	art.show_sprite(sprite, dye)
	add_child(GroundMarks.new())
	_pose_art()
	overhead = minf(0.0, art.head_height() * ART_SCALE + 24.0)
	name_label.position.y += overhead


## Multiplies hp, atk, special, speed and stamina. Keeps the current hp
## percentage.
func set_strength(factor: float) -> void:
	var hp_fraction := hp / max_hp
	for key in base_stats:
		var scale_by := factor if key in MonsterData.SCALED_STATS else 1.0
		stats[key] = base_stats[key] * scale_by
	max_hp = roundf(stats["hp"])
	hp = max_hp * hp_fraction
	max_mp = stats["mp"]
	mp = minf(mp, max_mp)
	move_speed = MonsterData.move_speed_for(stats["speed"]) * float(data.get("move_scale", 1.0))
	recovery_scale = MonsterData.recovery_scale_for(stats["speed"])
	max_stamina = MonsterData.max_stamina_for(traits["stamina"] * factor)
	stamina = minf(stamina, max_stamina)


func is_down() -> bool:
	return state == State.DOWN


func is_invulnerable() -> bool:
	return _invulnerable > 0.0


## Where it stands on the ground, from its position.
func feet() -> Vector2:
	return Vector2(0.0, ART_FEET) if art != null else Vector2.ZERO


## 0 at the start of the current state, 1 at its end.
func state_progress() -> float:
	if state_length <= 0.0:
		return 1.0
	return clampf(1.0 - state_time / state_length, 0.0, 1.0)


func basic_attack() -> Dictionary:
	return MonsterData.ATTACKS[data["attack"]]


func attack_ready() -> bool:
	return state == State.FREE and not tired and _attack_cooldown <= 0.0


## Whether its basic attack is a projectile.
func is_ranged() -> bool:
	return basic_attack().has("shot")


func special_attack() -> Dictionary:
	if data["special"] == "":
		return {}
	return MonsterData.ATTACKS[data["special"]]


func special_ready() -> bool:
	return special_problem() == ""


## Why the special cannot be used now, "" if it can.
func special_problem() -> String:
	if data["special"] == "":
		return "no ability"
	if _special_cooldown > 0.0:
		return "%d s" % ceili(_special_cooldown)
	return "" if mp >= MonsterData.SPECIAL_COST else "not charged"


func is_leaping() -> bool:
	return state == State.WINDUP and attack.has("leap")


## Where the attack being performed hits from.
func strike_point() -> Vector2:
	var throwing: bool = attack.has("throw") and state in [State.WINDUP, State.STRIKE]
	return landing if is_leaping() or throwing else position


func can_dodge() -> bool:
	return state == State.FREE and not tired and _dodge_cooldown <= 0.0


# --- Actions -----------------------------------------------------------------

func try_attack(direction: Vector2) -> bool:
	if not attack_ready():
		return false
	_start_attack(data["attack"], false, direction)
	_attack_cooldown = attack.get("cooldown", 0.0)
	_spend_stamina()
	return true


## A leap or a throw goes as far as `direction` is long.
func try_special(direction: Vector2) -> bool:
	if state != State.FREE or not special_ready():
		return false
	mp -= MonsterData.SPECIAL_COST
	_start_attack(data["special"], true, direction)
	_special_cooldown = attack.get("cooldown", 0.0)
	print("[%s] SPECIAL: %s" % [display_name, data["special"]])
	return true


func try_dodge(direction: Vector2) -> bool:
	if not can_dodge():
		return false
	_dodge_direction = direction.normalized() if direction != Vector2.ZERO else -facing
	_invulnerable = maxf(_invulnerable, MonsterData.DODGE_INVULNERABLE)
	_dodge_cooldown = MonsterData.DODGE_TIME + MonsterData.DODGE_COOLDOWN * recovery_scale
	_enter(State.DODGE, MonsterData.DODGE_TIME)
	_spend_stamina()
	print("[%s] dodge" % display_name)
	return true


func gain_mp(amount: float) -> void:
	if data["special"] == "" or mp >= max_mp:
		return
	var was_ready := special_ready()
	mp = minf(max_mp, mp + amount)
	if special_ready() and not was_ready:
		print("[%s] special is ready" % display_name)


## Returns true if the hit landed. `stagger` replaces the usual stagger time.
func receive_hit(damage: float, from_special: bool, stagger := 0.0) -> bool:
	if is_down() or is_invulnerable():
		return false
	hp = maxf(0.0, hp - damage)
	_flash = 0.12
	print("[%s] hit for %.0f | hp %.0f/%.0f" % [display_name, damage, hp, max_hp])
	if hp <= 0.0:
		_go_down()
	elif team == PLAYER_TEAM:
		_invulnerable = MonsterData.HURT_INVULNERABLE
		if not is_leaping():
			_enter(State.STAGGER, stagger if stagger > 0.0 else MonsterData.STAGGER_TIME)
	elif from_special and not is_leaping():
		# Enemies shrug off basic hits but a special interrupts them.
		_enter(State.STAGGER, stagger if stagger > 0.0 else MonsterData.STAGGER_TIME * 3.0)
	return true


## Pulls it to `point` for as long as it is staggered.
func drag(point: Vector2) -> void:
	if state == State.STAGGER:
		_drag_to = point


func is_dragged() -> bool:
	return _drag_to != Vector2.INF


func heal(amount: float) -> void:
	if not is_down():
		hp = minf(max_hp, hp + amount)


## Stops all actions, used when the battle ends.
func stand_down() -> void:
	brain = null
	move_intent = Vector2.ZERO
	if not is_down():
		_enter(State.FREE, 0.0)


# --- Internals ---------------------------------------------------------------

func _start_attack(attack_id: String, is_special: bool, direction: Vector2) -> void:
	attack = MonsterData.ATTACKS[attack_id].duplicate()
	attack["id"] = attack_id
	attack["special"] = is_special
	aim = direction.normalized() if direction != Vector2.ZERO else facing
	facing = aim
	if attack.has("leap") or attack.has("throw"):
		landing = _landing_for(direction.limit_length(AttackShape.reach(attack)))
	_enter(State.WINDUP, attack["windup"])


## Where a leap or a throw of `jump` comes down: short of the wall if it would go past it.
func _landing_for(jump: Vector2) -> Vector2:
	for step in 20:
		var spot := position + jump * (1.0 - step / 20.0)
		if ArenaFloor.depth(spot - ArenaFloor.CENTER) >= RADIUS:
			return spot
	return position


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	state_time = duration
	state_length = duration
	_drag_to = Vector2.INF


func _advance_state() -> void:
	match state:
		State.WINDUP:
			_enter(State.STRIKE, attack["strike"])
			struck.emit(self, attack, aim)
		State.STRIKE:
			_enter(State.RECOVER, attack["recover"] * recovery_scale)
		State.RECOVER, State.DODGE, State.STAGGER:
			_enter(State.FREE, 0.0)


func _spend_stamina() -> void:
	stamina = maxf(0.0, stamina - 1.0)
	_regen_wait = MonsterData.STAMINA_REGEN_DELAY
	if stamina < 1.0 and not tired:
		tired = true
		print("[%s] is tired" % display_name)


func _update_timers(delta: float) -> void:
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_flash = maxf(0.0, _flash - delta)

	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif state == State.FREE or state == State.STAGGER:
		stamina = minf(max_stamina, stamina + MonsterData.STAMINA_REGEN_PER_SECOND / recovery_scale * delta)
	if tired and stamina >= max_stamina * MonsterData.TIRED_RECOVER_FRACTION:
		tired = false
		print("[%s] recovered" % display_name)

	if state != State.FREE and state != State.DOWN:
		state_time -= delta
		if state_time <= 0.0:
			_advance_state()


func _physics_process(delta: float) -> void:
	if is_down():
		return
	_update_timers(delta)
	if brain != null:
		brain.think(self, delta)

	velocity = Vector2.ZERO
	collision_mask = LAYER_WALLS | LAYER_MONSTERS
	match state:
		State.FREE:
			var speed := move_speed * (MonsterData.TIRED_MOVE_SCALE if tired else 1.0)
			velocity = move_intent.limit_length(1.0) * speed
			if move_intent != Vector2.ZERO:
				facing = move_intent.normalized()
		State.DODGE:
			velocity = _dodge_direction * MonsterData.DODGE_SPEED
			collision_mask = LAYER_WALLS  # dodge through other monsters
		State.WINDUP:
			if is_leaping():
				# Evenly, so that it arrives as the windup ends.
				velocity = (landing - position) / maxf(state_time, delta)
				collision_mask = LAYER_WALLS
		State.STAGGER:
			if is_dragged():
				velocity = (_drag_to - position) / maxf(state_time, delta)
				collision_mask = LAYER_WALLS
		State.STRIKE:
			if attack.get("lunge", false):
				velocity = aim * (attack["range"] / attack["strike"])
				collision_mask = LAYER_WALLS
	move_and_slide()
	_update_visual()


## All placeholder feedback goes through Visual, so sprites inherit it.
func _update_visual() -> void:
	if rotate_visual:
		visual.rotation = facing.angle()
	var tint := Color.WHITE
	if _flash > 0.0:
		tint = Color(3, 3, 3)
	elif tired:
		tint = Color(0.5, 0.5, 0.55)
	elif state == State.RECOVER and team == ENEMY_TEAM:
		tint = Color(0.7, 0.7, 0.7)  # punish window
	if state == State.DODGE:
		tint.a = 0.4
	visual.modulate = tint
	visual.scale = Vector2.ONE * (1.2 if state == State.WINDUP else 1.0)
	visual.position.y = -sin(state_progress() * PI) * LEAP_HEIGHT if is_leaping() else 0.0
	_pose_art()


## Animates the sprite, if there is one. Sheets only face left or right.
func _pose_art() -> void:
	if art == null:
		return
	# Straight up or down keeps the side it last faced.
	if absf(facing.x) > 0.2:
		_facing_left = facing.x < 0.0
	var pose := "idle"
	if state == State.DOWN or state == State.STAGGER:
		pose = "hurt"
	elif state == State.WINDUP or state == State.STRIKE:
		pose = "cast" if attack["special"] else "train"
	elif velocity != Vector2.ZERO:
		pose = "walk"
	elif tired:
		pose = "tired"
	art.set_pose(pose, _facing_left)


func _go_down() -> void:
	_enter(State.DOWN, 0.0)
	brain = null
	velocity = Vector2.ZERO
	move_intent = Vector2.ZERO
	is_player_controlled = false
	collision_layer = 0
	collision_mask = 0
	# A sprite fades less, so its beaten drawing can still be made out.
	visual.modulate = Color(0.4, 0.4, 0.4, 0.3) if art == null else Color(0.6, 0.6, 0.6, 0.7)
	visual.scale = Vector2.ONE
	visual.position.y = 0.0
	name_label.modulate.a = 0.4
	_pose_art()
	print("[%s] is down" % display_name)
	went_down.emit(self)

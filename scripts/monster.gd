class_name Monster
extends CharacterBody2D
## One monster on the field: body, stats and actions.
## A "brain" (player, ally AI or enemy AI) decides what it does.
## All numbers come from data/monster_data.gd.

signal struck(attacker: Monster, attack: Dictionary, direction: Vector2)
signal went_down(monster: Monster)
signal revived(monster: Monster)
signal burned(monster: Monster, damage: float)

enum State { FREE, WINDUP, STRIKE, RECOVER, DODGE, STAGGER, DOWN }

const PLAYER_TEAM := 0
const ENEMY_TEAM := 1
const RADIUS := 20.0
## How high a leap goes, in pixels.
const LEAP_HEIGHT := 70.0
## The knock a dash or a leap gives on hitting: how far the picture jumps, in pixels,
## and how long it takes to settle. Only the picture moves, not the monster.
const JOLT := 14.0
const JOLT_TIME := 0.18
## Seconds a knockback slides for, and how far the picture leans back, in radians.
const KNOCK_SLIDE := 0.15
const KNOCK_LEAN := 0.3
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
## Added to its movement for one frame: a vine pulling it.
var pull := Vector2.ZERO
var move_intent := Vector2.ZERO
var brain: Brain
var is_player_controlled := false
## The sprite shown instead of the placeholder shape, null without one.
var art: CreatureView
## The sheet it shows, "" without one.
var art_sprite := ""
## How far the name and bars move up to clear a sprite's head (zero or less).
var overhead := 0.0

var _facing_left := false
var _dodge_direction := Vector2.ZERO
var _dodge_cooldown := 0.0
## What it has lost since the wind-up it is in began.
var _windup_taken := 0.0
var _attack_cooldown := 0.0
var _special_cooldown := 0.0
var _ultimate_cooldown := 0.0
var _regen_wait := 0.0
## The spore it carries, as the arena left it ({} without one), and its seconds left.
var spore := {}
var _spore_left := 0.0
var _burn_left := 0.0
var _burn_tick := 0.0     # seconds between its damage
var _burn_wait := 0.0
var _burn_damage := 0.0
var stored := 0.0        # damage it has taken while biding
var _bristling := false  # thorns for as long as the boost lasts
var _pace := 1.0          # how a trail underfoot changes its walk
var _pace_left := 0.0
## Frostbite: the basic hits it has taken while slowed, and how long the slow and
## the freeze still last.
var chill_hits := 0
var _chill_left := 0.0
var _frozen_left := 0.0
## Charging an attack: seconds so far, and when it lets go. A brain that holds a button
## sets "let_go" itself; others let go at "_goal".
var charged := 0.0
var let_go := false
var _goal := 0.0
var _uncharged := {}
## Seconds since it last attacked, for Deep Roots, and hits towards Static's next jump.
var calm := 0.0
var static_hits := 0
## Which of an alternating attack's two comes next.
var _second_head := false
## For the legends' passives: its age this battle, its ice and its saved plating.
var age := 0.0
## What it did this battle, for the summary: HP it took off the other side, damage thrown
## at it (what guards and shields stopped included), and HP it gave back to its own side.
var dealt := 0.0
var tanked := 0.0
var healed := 0.0
var _burned_by: Monster
var ice := 0.0
var plating := 0.0
## From ultimates: a share taken off what hurts it, a shield, and not going down.
var _guard_share := 0.0
var _guard_left := 0.0
var shield := 0.0
var _shield_left := 0.0
var _veil_left := 0.0
## Who has hit it this battle, and how many takedowns it has had a part in.
var hit_by: Array[Monster] = []
var takedowns := 0
## Seconds left running in fear, and which way.
var _fear_left := 0.0
var _fear_way := Vector2.ZERO
var _lived_again := false  # its second life is spent
var _rising_left := 0.0
var _boost := {}          # what its stats are multiplied by for now
var _boost_left := 0.0
var _haste_left := 0.0
var _haste_scale := 1.0
var _invulnerable := 0.0
var _flash := 0.0
var _knock := Vector2.ZERO      # velocity of a knockback
var _knock_length := 0.0        # how long its stagger lasts, 0 with none under way
var _knock_stagger := 0.0       # the same, while it has yet to come
var _knock_wait := 0.0
var _knock_immune := 0.0
var _jolt := Vector2.ZERO
var _jolt_age := JOLT_TIME  # below zero while it has yet to come

@onready var visual: Node2D = $Visual
@onready var body_shape: Polygon2D = $Visual/Body
@onready var name_label: Label = $NameLabel


## Call after adding to the scene tree. Pass `stat_override` to use a raised
## monster's stats, stamina and bond instead of the ones in the data file.
func setup(id: String, team_id: int, scale_factor := 1.0, stat_override := {},
		grew_from := "", older_forms: Array = []) -> void:
	if not MonsterData.MONSTERS.has(id):
		push_error("[Monster] Unknown monster id: '%s'" % id)
		return
	data = MonsterData.MONSTERS[id].duplicate()
	data.merge(MonsterData.kit_for(id, grew_from, older_forms), true)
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
	art_sprite = sprite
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
	max_hp = roundf(MonsterData.effective_hp(stats["hp"])
			* (MonsterData.BABY_HP if monster_id in MonsterData.BABIES else 1.0))
	hp = max_hp * hp_fraction
	max_mp = stats["mp"]
	mp = minf(mp, max_mp)
	_boost = {}
	_boost_left = 0.0
	_update_pace()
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


## The basic attack it would use next.
func basic_attack() -> Dictionary:
	return _sized(_basic_id(), false)


## An attack as this monster does it: its hit area grows with the stage.
func _sized(id: String, is_special: bool) -> Dictionary:
	if id == data["ultimate"]:
		return MonsterData.ATTACKS[id].duplicate()
	var stage := "baby" if monster_id in MonsterData.BABIES else EvolutionData.stage_of(monster_id)
	var sizes: Dictionary = MonsterData.ABILITY_SIZE if is_special else MonsterData.AUTO_SIZE
	return MonsterData.sized(MonsterData.ATTACKS[id], sizes[stage])


func _basic_id() -> String:
	var id: String = data["attack"]
	return MonsterData.ATTACKS[id]["alternate"] if _second_head else id


## Seconds a move still has to wait: 0 the basic attack, 1 the ability, 2 the ultimate,
## 3 the dash.
func cooldown_left(slot: int) -> float:
	return [_attack_cooldown, _special_cooldown, _ultimate_cooldown, _dodge_cooldown][slot]


func attack_ready() -> bool:
	return state == State.FREE and not tired and _attack_cooldown <= 0.0


## Whether its basic attack is a projectile.
func is_ranged() -> bool:
	return basic_attack().has("shot")


func special_attack() -> Dictionary:
	if data["special"] == "":
		return {}
	return _sized(data["special"], true)


func special_ready() -> bool:
	return special_problem() == ""


## Why the special cannot be used now, "" if it can.
func special_problem() -> String:
	if data["special"] == "":
		return "no ability"
	if is_boosted() and special_attack().has("buff"):
		return "active"
	if _special_cooldown > 0.0:
		return "%d s" % ceili(_special_cooldown)
	return "" if mp >= special_cost() else "not charged"


## What its ability costs: what it is worth, or the whole pool if that is less.
func special_cost() -> float:
	return minf(MonsterData.cost_of(data["special"], false), max_mp)


func ultimate_cost() -> float:
	return minf(MonsterData.cost_of(data["ultimate"], true), max_mp)


## What a basic hit of this attack fills.
func hit_mp(hit: Dictionary) -> float:
	return max_mp * MonsterData.MP_SHARE_PER_HIT * hit.get("mp", 5.0) / 5.0


func ultimate_attack() -> Dictionary:
	if data["ultimate"] == "":
		return {}
	return MonsterData.ATTACKS[data["ultimate"]]


func ultimate_ready() -> bool:
	return data["ultimate"] != "" and mp >= ultimate_cost() and _ultimate_cooldown <= 0.0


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
	_start_attack(_basic_id(), false, direction)
	if attack.has("alternate"):
		_second_head = not _second_head
	_attack_cooldown = MonsterData.auto_wait_for(attack, recovery_scale)
	_spend_stamina()
	return true


## A leap or a throw goes as far as `direction` is long.
func try_special(direction: Vector2) -> bool:
	if state != State.FREE or not special_ready():
		return false
	mp -= special_cost()
	var id: String = data["special"]
	if special_attack().has("random"):
		id = MonsterData.random_abilities().pick_random()
	_start_attack(id, true, direction)
	_special_cooldown = attack.get("cooldown", 0.0)
	print("[%s] SPECIAL: %s" % [display_name, id])
	return true


func try_ultimate(direction: Vector2) -> bool:
	if state != State.FREE or not ultimate_ready():
		return false
	mp -= ultimate_cost()
	_start_attack(data["ultimate"], true, direction)
	_special_cooldown = maxf(_special_cooldown, 1.0)
	_ultimate_cooldown = attack.get("cooldown", 0.0)
	print("[%s] ULTIMATE: %s" % [display_name, data["ultimate"]])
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
	if (data["special"] == "" and data["ultimate"] == "") or mp >= max_mp:
		return
	var was_ready := special_ready()
	mp = minf(max_mp, mp + amount)
	if special_ready() and not was_ready:
		print("[%s] special is ready" % display_name)


## Returns true if the hit landed. `stagger` replaces the usual stagger time.
func receive_hit(damage: float, from_special: bool, stagger := 0.0) -> bool:
	if is_down() or is_invulnerable():
		return false
	damage = _shatter(damage)
	var taken := _lose(damage)
	if state == State.WINDUP:
		_windup_taken += taken
	_store(taken)
	_flash = 0.12
	print("[%s] hit for %.0f | hp %.0f/%.0f" % [display_name, damage, hp, max_hp])
	if hp <= 0.0:
		_go_down()
	elif team == PLAYER_TEAM:
		_invulnerable = MonsterData.HURT_INVULNERABLE
		if not _is_steady() and not is_feared() and not _holds_on():
			_enter(State.STAGGER, stagger if stagger > 0.0 else MonsterData.STAGGER_TIME)
	elif from_special and not _is_steady() and not is_feared() and not _holds_on():
		# Enemies shrug off basic hits but a special interrupts them.
		_enter(State.STAGGER, stagger if stagger > 0.0 else MonsterData.STAGGER_TIME * 3.0)
	return true


## Staggers it whatever the hit was, unless it is doing something hits leave alone.
func stagger_for(seconds: float) -> void:
	if not is_down() and not _is_steady() and not _holds_on() and (state != State.STAGGER or state_time < seconds):
		_enter(State.STAGGER, seconds)


## A hit of Frostbite: slows, and freezes on the last of the count.
func chill() -> void:
	if is_down() or is_frozen():
		return
	_chill_left = MonsterData.FROST_SLOW_TIME
	chill_hits += 1
	if chill_hits >= MonsterData.FROST_HITS:
		chill_hits = 0
		_chill_left = 0.0
		_frozen_left = MonsterData.FREEZE_TIME
		_enter(State.STAGGER, MonsterData.FREEZE_TIME)
		print("[%s] is frozen" % display_name)


func is_chilled() -> bool:
	return _chill_left > 0.0


func is_frozen() -> bool:
	return _frozen_left > 0.0


## What `damage` comes to: more if it breaks the ice, which frees it.
func _shatter(damage: float) -> float:
	if not is_frozen():
		return damage
	_frozen_left = 0.0
	_enter(State.FREE, 0.0)
	return damage * MonsterData.FREEZE_BREAK


## Cannot act, and runs from `from` for a while.
func frighten(from: Vector2, seconds: float) -> void:
	if is_down():
		return
	_fear_way = (position - from).normalized() if position != from else Vector2.RIGHT
	_fear_left = seconds
	_enter(State.STAGGER, seconds)


func is_feared() -> bool:
	return _fear_left > 0.0 and state == State.STAGGER


## Charging on until it runs into something.
func is_rampaging() -> bool:
	return state == State.STRIKE and attack.has("rampage")


## The charge is over: it has run into something.
func end_rampage() -> void:
	if is_rampaging():
		_enter(State.RECOVER, attack["recover"] * recovery_scale)


## Damage over time: it neither staggers nor can be dodged.
func drain(damage: float, by: Monster = null) -> void:
	if is_down() or _rising_left > 0.0:
		return
	damage = _shatter(damage)
	var taken := _lose(damage)
	if by != null:
		by.dealt += taken
	_store(taken)
	_flash = 0.06
	if hp <= 0.0:
		_go_down()


## Whether the sun is up for Sun and Moon: it turns about with the moon.
func is_sunlit() -> bool:
	return int(age / MonsterData.SKY_TIME) % 2 == 0


## Takes `damage` off its HP, less what guard and shield stop. Returns what it lost.
func _lose(damage: float) -> float:
	tanked += damage
	if _guard_left > 0.0:
		damage *= 1.0 - _guard_share
	var frozen := minf(ice, damage)
	ice -= frozen
	damage -= frozen
	var stopped := minf(shield, damage)
	shield -= stopped
	damage -= stopped
	var before := hp
	hp = maxf(minf(hp, 1.0) if _veil_left > 0.0 else 0.0, hp - damage)
	return before - hp


func guard_for(share: float, seconds: float) -> void:
	_guard_share = share
	_guard_left = seconds


func shield_for(amount: float, seconds: float) -> void:
	shield = amount
	_shield_left = seconds


func veil_for(seconds: float) -> void:
	_veil_left = seconds


func is_slowed() -> bool:
	return _pace_left > 0.0 and _pace < 1.0


## Gives HP back. `by` is who gets the credit in the summary, itself if left out.
func heal(amount: float, by: Monster = null) -> void:
	if not is_down():
		var gained := minf(max_hp - hp, amount)
		hp += gained
		(by if by != null else self).healed += gained


## Pushes it `distance` pixels towards `direction` and staggers it, `delay` seconds from now.
func knock_back(direction: Vector2, distance: float, stagger: float, delay := 0.0,
		follow_up := false) -> void:
	if is_down() or (_knock_immune > 0.0 and not follow_up) or is_biding() \
			or is_rampaging() or _holds_on():
		return
	_knock = direction.normalized() * distance / KNOCK_SLIDE
	_knock_stagger = stagger
	_knock_wait = delay
	_knock_immune = delay + MonsterData.KNOCK_IMMUNITY


func is_knocked() -> bool:
	return state == State.STAGGER and _knock_length > 0.0


## Knocks the picture towards `direction`, `delay` seconds from now.
func jolt(direction: Vector2, delay := 0.0) -> void:
	_jolt = direction.normalized() * JOLT
	_jolt_age = -delay


## Where the knock has the picture now.
func jolt_offset() -> Vector2:
	if _jolt_age < 0.0 or _jolt_age >= JOLT_TIME:
		return Vector2.ZERO
	return _jolt * (1.0 - _jolt_age / JOLT_TIME)


func has_passive(which: String) -> bool:
	return which in data["passives"]


func add_spore(from: Dictionary, seconds: float) -> void:
	if not is_down():
		spore = from
		_spore_left = seconds


func make_untouchable(seconds: float) -> void:
	_invulnerable = maxf(_invulnerable, seconds)


## Lets a quick run of hits reach it, though it was only just hit.
func take_hit_window() -> void:
	if state != State.DODGE:
		_invulnerable = 0.0


## Takes the spore off and lets the burst reach it, though it was only just hit.
func take_spore() -> Dictionary:
	var taken := spore
	spore = {}
	_invulnerable = 0.0
	return taken


## Winding up an attack it can walk with.
func is_stalking() -> bool:
	return state == State.WINDUP and attack.has("walk")


## Whether hits leave what it is doing alone.
func _is_steady() -> bool:
	return is_leaping() or is_biding() or is_stalking() or is_rampaging() \
			or (state == State.STRIKE and attack.has("hold"))


## Whether it is winding up something that it has not yet been hurt enough to lose.
func _holds_on() -> bool:
	return state == State.WINDUP and _windup_taken < max_hp * MonsterData.POISE_SHARE \
			and (attack["special"] or attack.has("charge") or attack["windup"] >= MonsterData.POISE_WINDUP)


func is_biding() -> bool:
	return state == State.WINDUP and attack.has("bide")


func _store(damage: float) -> void:
	if is_biding():
		stored = minf(stored + damage, max_hp * float(attack["cap"]))
		# A knockout is not undone.
		if hp > 0.0:
			hp = minf(max_hp, hp + damage * float(attack["mend"]))


## Multiplies the stats named in `by` for a while.
func boost(by: Dictionary, seconds: float) -> void:
	_end_boost()
	_boost = by
	_boost_left = seconds
	for key: String in by:
		stats[key] *= by[key]
	_update_pace()


## Gives the boost it is under thorns.
func bristle() -> void:
	_bristling = true


func is_thorny() -> bool:
	return has_passive("thorns") or has_passive("thorns_2") or (is_boosted() and _bristling)


func is_guarding() -> bool:
	return is_boosted() and _bristling


func is_boosted() -> bool:
	return _boost_left > 0.0


func _end_boost() -> void:
	for key: String in _boost:
		stats[key] /= _boost[key]
	_boost = {}
	_boost_left = 0.0
	_bristling = false
	_update_pace()


## What follows from the speed stat.
func _update_pace() -> void:
	move_speed = MonsterData.move_speed_for(stats["speed"])
	recovery_scale = MonsterData.recovery_scale_for(stats["speed"])


## Walks `scale_by` times as fast for a moment, while on a trail.
func set_pace(scale_by: float) -> void:
	_pace = scale_by
	_pace_left = 0.1


## What its walk is multiplied by: haste and a trail that quickens do not add up.
func _walk_scale() -> float:
	var quick := _haste_scale if is_hasted() else 1.0
	var trail := _pace if _pace_left > 0.0 else 1.0
	var chilled := MonsterData.FROST_SLOW if is_chilled() else 1.0
	return (maxf(quick, trail) if trail >= 1.0 else quick * trail) * chilled


## Gets back up instead of going down, once.
func _live_again() -> void:
	_lived_again = true
	hp = max_hp * (MonsterData.SECOND_LIFE_2_HEAL if has_passive("second_life_2")
			else MonsterData.SECOND_LIFE_HEAL)
	_burn_left = 0.0
	spore = {}
	_rising_left = MonsterData.SECOND_LIFE_TIME
	_invulnerable = MonsterData.SECOND_LIFE_TIME
	_enter(State.STAGGER, MonsterData.SECOND_LIFE_TIME)
	print("[%s] comes back to life" % display_name)
	revived.emit(self)


## Moves `scale_by` times as fast for a while.
func haste(scale_by: float, seconds: float) -> void:
	_haste_scale = scale_by
	_haste_left = seconds


func is_hasted() -> bool:
	return _haste_left > 0.0


## Sets it on fire, or starts the burn over without putting off its next damage.
func ignite(damage: float, seconds: float, tick: float, by: Monster = null) -> void:
	if is_down():
		return
	_burned_by = by
	if _burn_left <= 0.0:
		_burn_wait = tick
	_burn_left = seconds
	_burn_tick = tick
	_burn_damage = damage


func is_burning() -> bool:
	return _burn_left > 0.0


## Stops all actions, used when the battle ends. A dash under way is finished first.
func stand_down() -> void:
	brain = null
	move_intent = Vector2.ZERO
	_burn_left = 0.0
	_haste_left = 0.0
	_end_boost()
	var dashing: bool = state == State.STRIKE and attack.get("lunge", false) and not attack.has("rampage")
	if not is_down() and not dashing:
		_enter(State.FREE, 0.0)


# --- Internals ---------------------------------------------------------------

func _start_attack(attack_id: String, is_special: bool, direction: Vector2) -> void:
	attack = _sized(attack_id, is_special)
	attack["id"] = attack_id
	attack["special"] = is_special
	calm = 0.0
	aim = direction.normalized() if direction != Vector2.ZERO else facing
	facing = aim
	if attack.has("cloud"):
		landing = _landing_for(aim * float(attack["throw"]))
	elif attack.has("leap") or attack.has("throw"):
		landing = _landing_for(direction.limit_length(AttackShape.reach(attack)))
	_windup_taken = 0.0
	stored = 0.0
	charged = 0.0
	let_go = false
	if attack.has("charge"):
		_uncharged = attack.duplicate()
		_goal = INF if is_player_controlled else randf_range(0.2, 1.0) * float(attack["charge"])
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
	_knock_length = 0.0


func is_charging() -> bool:
	return state == State.WINDUP and attack.has("charge")


## Holds the windup while it charges, growing the attack.
func _charge(delta: float) -> void:
	charged = minf(charged + delta, attack["charge"])
	var share := charged / float(attack["charge"])
	var full: Dictionary = attack["full"]
	for key: String in full:
		attack[key] = lerpf(_uncharged[key], full[key], share)
	if share >= attack["ignite_at"]:
		attack["ignites"] = true
	if let_go or charged >= _goal or share >= 1.0:
		# What is left of the windup, then it fires.
		_goal = -1.0
		let_go = true
	else:
		state_time = state_length


func _advance_state() -> void:
	match state:
		State.WINDUP:
			_enter(State.STRIKE, attack["strike"])
			struck.emit(self, attack, aim)
		State.STRIKE:
			if attack.has("then"):
				_start_attack(attack["then"], attack["special"], aim)
			else:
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
	_ultimate_cooldown = maxf(0.0, _ultimate_cooldown - delta)
	calm += delta
	age += delta
	if has_passive("melting_ice"):
		ice = minf(max_hp * MonsterData.ICE_MOST, ice + max_hp * MonsterData.ICE_GROWS * delta)
	_guard_left = maxf(0.0, _guard_left - delta)
	_veil_left = maxf(0.0, _veil_left - delta)
	_shield_left = maxf(0.0, _shield_left - delta)
	if _shield_left <= 0.0:
		shield = 0.0
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_flash = maxf(0.0, _flash - delta)
	_jolt_age = minf(JOLT_TIME, _jolt_age + delta)

	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif state == State.FREE or state == State.STAGGER:
		stamina = minf(max_stamina, stamina + MonsterData.STAMINA_REGEN_PER_SECOND / minf(recovery_scale, 1.0) * delta)
	if tired and stamina >= max_stamina * MonsterData.TIRED_RECOVER_FRACTION:
		tired = false
		print("[%s] recovered" % display_name)

	_haste_left = maxf(0.0, _haste_left - delta)
	_pace_left = maxf(0.0, _pace_left - delta)
	_fear_left = maxf(0.0, _fear_left - delta)
	_frozen_left = maxf(0.0, _frozen_left - delta)
	_chill_left = maxf(0.0, _chill_left - delta)
	if _chill_left <= 0.0:
		chill_hits = 0
	_rising_left = maxf(0.0, _rising_left - delta)
	if _boost_left > 0.0:
		_boost_left -= delta
		if _boost_left <= 0.0:
			_end_boost()
	_spore_left = maxf(0.0, _spore_left - delta)
	if _spore_left <= 0.0:
		spore = {}
	if _burn_left > 0.0:
		_burn_left -= delta
		_burn_wait -= delta
		# A hair of slack, so that rounding does not lose the last one.
		if _burn_wait <= 0.001:
			_burn_wait += _burn_tick
			burned.emit(self, _burn_damage)
			drain(_burn_damage, _burned_by)

	_knock_immune = maxf(0.0, _knock_immune - delta)
	if _knock_stagger > 0.0:
		_knock_wait -= delta
		if _knock_wait <= 0.0:
			if not is_leaping() and not is_biding() and state != State.DODGE and state != State.DOWN:
				_enter(State.STAGGER, _knock_stagger)
				_knock_length = _knock_stagger
			_knock_stagger = 0.0

	if is_charging() and _goal >= 0.0:
		_charge(delta)
	if state != State.FREE and state != State.DOWN:
		state_time -= delta
		if state_time <= 0.0:
			_advance_state()


func _physics_process(delta: float) -> void:
	if is_down():
		return
	_update_timers(delta)
	if is_down():  # burned down
		return
	if brain != null:
		brain.think(self, delta)

	velocity = Vector2.ZERO
	collision_mask = LAYER_WALLS | LAYER_MONSTERS
	match state:
		State.FREE:
			var speed := move_speed * (MonsterData.TIRED_MOVE_SCALE if tired else 1.0)
			speed *= _walk_scale()
			velocity = move_intent.limit_length(1.0) * speed
			if move_intent != Vector2.ZERO:
				facing = move_intent.normalized()
		State.DODGE:
			velocity = _dodge_direction * MonsterData.DODGE_SPEED
			collision_mask = LAYER_WALLS  # dodge through other monsters
		State.WINDUP:
			if attack.has("walk"):
				velocity = move_intent.limit_length(1.0) * move_speed * float(attack["walk"])
				if move_intent.length() > 0.1:
					aim = move_intent.normalized()
					facing = aim
			elif is_leaping():
				# Evenly, so that it arrives as the windup ends.
				velocity = (landing - position) / maxf(state_time, delta)
				collision_mask = LAYER_WALLS
		State.STAGGER:
			if is_feared():
				velocity = _fear_way * move_speed * MonsterData.FEAR_PACE
				facing = _fear_way
		State.STRIKE:
			if attack.has("accel"):
				attack["rampage"] = minf(attack["top"], attack["rampage"] + attack["accel"] * delta)
			if attack.get("lunge", false):
				velocity = aim * float(attack.get("rampage", attack["range"] / attack["strike"]))
				if attack.has("back"):
					velocity = -velocity
				if not attack.get("stops", false):
					collision_mask = LAYER_WALLS
	# Not in the air or mid-dodge.
	if not is_leaping() and state != State.DODGE:
		velocity += pull
	pull = Vector2.ZERO
	if is_knocked() and state_length - state_time < KNOCK_SLIDE:
		velocity = _knock
		collision_mask = LAYER_WALLS
	# Nobody is shoved aside by a dash going through them.
	var dashing: bool = state == State.STRIKE and attack.get("lunge", false)
	collision_layer = 0 if dashing else LAYER_MONSTERS
	move_and_slide()
	_update_visual()


## All placeholder feedback goes through Visual, so sprites inherit it.
func _update_visual() -> void:
	if rotate_visual:
		visual.rotation = facing.angle()
	var tint := Color.WHITE
	if _flash > 0.0:
		tint = Color(3, 3, 3)
	elif is_frozen():
		tint = Color(0.5, 1.2, 2.2)
	elif is_chilled():
		tint = Color(0.75, 0.95, 1.5)
	elif is_burning():
		tint = Color(1.5, 0.8, 0.5)
	elif is_biding():
		# Redder the more it has stored.
		var full := stored / (max_hp * float(attack["cap"]))
		tint = Color(1.0 + full, 1.0, 1.0 - full * 0.5)
	elif is_boosted():
		tint = Color(1.35, 1.1, 0.8)
	elif not spore.is_empty():
		tint = Color(0.75, 1.25, 0.6)
	elif tired:
		tint = Color(0.5, 0.5, 0.55)
	elif state == State.RECOVER and team == ENEMY_TEAM:
		tint = Color(0.7, 0.7, 0.7)  # punish window
	if state == State.DODGE:
		tint.a = 0.4
	visual.modulate = tint
	visual.scale = Vector2.ONE * (1.2 if state == State.WINDUP else 1.0)
	if attack.has("mine") and (state == State.WINDUP or state == State.STRIKE):
		visual.scale = Vector2(1.15, 0.8)
	var lift := -sin(state_progress() * PI) * LEAP_HEIGHT if is_leaping() else 0.0
	visual.position = jolt_offset() + Vector2(0.0, lift)
	# Reeling: leaning back from the knock, then straightening.
	if not rotate_visual:
		visual.rotation = signf(_knock.x) * KNOCK_LEAN * (1.0 - state_progress()) if is_knocked() else 0.0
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
	elif attack.has("walk") and (state == State.WINDUP or state == State.STRIKE):
		# Jaws wide while it winds up, snapped shut as it bites.
		pose = "train" if state == State.WINDUP else "idle"
	elif state == State.WINDUP or state == State.STRIKE:
		pose = "cast" if attack["special"] and not attack.has("mine") else "train"
	elif velocity != Vector2.ZERO:
		pose = "walk"
	elif tired:
		pose = "tired"
	art.set_pose(pose, _facing_left)


func _go_down() -> void:
	if (has_passive("second_life") or has_passive("second_life_2") or has_passive("rebirth")) \
			and not _lived_again:
		_live_again()
		return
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

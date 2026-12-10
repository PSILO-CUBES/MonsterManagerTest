class_name Arena
extends Node2D
## Runs one battle: spawns both sides, resolves hits, handles swapping,
## win/lose and the debug keys.
##
## Run on its own it is the combat demo. With `challengers` and `wild` set before
## it is added, it is a Free Battle between those ranch monsters and that wild
## team: no debug keys, and a button back to the ranch at the end.

signal battle_ended(player_won: bool)
## The button back to the ranch was pressed.
signal return_requested(player_won: bool)

const MONSTER_SCENE := preload("res://scenes/monster.tscn")
const UltimateEffect := preload("res://scripts/ultimate_effect.gd")
const ClickSparks := preload("res://scripts/visuals/click_sparks.gd")
const FieldBubble := preload("res://scripts/field_bubble.gd")
const TideWave := preload("res://scripts/tide_wave.gd")
const Shot := preload("res://scripts/shot.gd")
const FireTrail := preload("res://scripts/fire_trail.gd")
const Burst := preload("res://scripts/spore_burst.gd")
const TearAura := preload("res://scripts/tear_aura.gd")
const GasCloud := preload("res://scripts/gas_cloud.gd")
const SpikeMine := preload("res://scripts/spike_mine.gd")
const ControlsGhost := preload("res://scripts/visuals/controls_ghost.gd")
## What a battle is fought on, in the look of any theme. It is drawn round the floor
## in arena_floor.gd and does not change how a battle goes.
const Backdrop := preload("res://scripts/arena_themes/sky_garden.gd")
## Screen pixels per art pixel of the backdrops.
const ART_PIXEL := 2.0
const ORDER_ATTACK := "attack"
const ORDER_FALL_BACK := "fall back"
const ARENA_CENTER := ArenaFloor.CENTER
const WALL_THICKNESS := 40.0
## How far past the floor the view may look: left and right, above, and below,
## where the cliff hangs.
const VIEW_PAST_SIDES := 170.0
const VIEW_PAST_TOP := 160.0
const VIEW_PAST_BOTTOM := 230.0
## The view follows your monster, leaning this far at most towards the nearest
## opponent so you can see it coming.
const VIEW_LEAN := Vector2(240.0, 130.0)
const VIEW_SPEED := 7.0
## The shake of the view on such an impact, in pixels and seconds.
const SHAKE := 6.0
const SHAKE_TIME := 0.15
const TEAM_SPAWNS: Array[Vector2] = [Vector2(300, 370), Vector2(220, 210), Vector2(220, 530)]
const ENEMY_SPAWNS: Array[Vector2] = [Vector2(960, 370), Vector2(1080, 180), Vector2(1080, 560)]

# Debug settings. Static, so they survive a restart.
static var enemy_scale := 1.0
static var enemy_count := 3

var team: Array[Monster] = []
var enemies: Array[Monster] = []
var shots: Array[Shot] = []  # the projectiles in the air
var controlled: Monster
var focus_target: Monster  # the enemy you last hit; allies follow it
var ally_order := ORDER_ATTACK
var battle_over := false
## The ranch monsters fighting, none in the combat demo. You start in control of
## the first. `team` is in the same order.
var challengers: Array[RaisedMonster] = []
## The team they fight: ids from RanchData.FREE_BATTLE_ENEMIES.
var wild: Array = []
## How much of its training the wild team has had, 0 to 1 (challenge battles).
var wild_training := 0.0
## Stats for the wild team in place of trained ones, one entry for each (balance tests).
var wild_override: Array = []
## Names for the wild team in place of their own (balance tests).
var wild_labels: Array = []
## Credits a win pays, and what you had before, for the summary to count up.
var reward := 0
var money_before := 0
## The medal this win gives for the first time, by challenge id and name, and the ones you had.
var medal_id := ""
var medal_name := ""
var medals_before: Array = []
## How many medals the next rank asks for (the row in the case), and for a title match
## the rank you reach and what it opens.
var medals_needed := 0
var rank_up_to := 0
## Winning this one makes you champion.
var champion := false
## What the button on the result sheet says if you win.
var next_text := ""
## One line for each thing it opens, such as "Fights: A, B", and the next goal.
var rank_up_lines: Array[String] = []
## A key of ThemeData.THEMES. Set it before the arena is added.
var theme_id := "sky_garden"

## Where the view is, before rounding to whole pixels.
var _view := ARENA_CENTER
var _shake_left := 0.0
## Where the mouse last was on screen.
var _pointer := Vector2.ZERO

@onready var backdrop: Node2D = $Backdrop
@onready var walls: StaticBody2D = $Walls
@onready var camera: Camera2D = $Camera
@onready var units: Node2D = $Units
@onready var popups: Node2D = $Popups
@onready var hud: CanvasLayer = $HUD


## Gets a backdrop ready ahead of a battle, while the loading bar runs.
static func prepare(which := "sky_garden") -> void:
	await Backdrop.prepare(which)


## Pre-paints a battle backdrop silently in the background.
static func warm(which := "sky_garden") -> void:
	Backdrop.warm(which)


func _ready() -> void:
	backdrop.add_child(Backdrop.new(theme_id))
	var weather := Weather.new(theme_id)
	# An art pixel is smaller here than on the ranch.
	weather.scale = Vector2.ONE * ART_PIXEL / RanchArt.PX
	add_child(weather)
	add_child(Daylight.new())
	_build_walls()
	if is_free_battle():
		_start_free_battle()
	else:
		_start_demo()
	camera.make_current()
	_follow(1.0)
	_pointer = get_viewport().get_mouse_position()
	var ghost := ControlsGhost.new()
	ghost.arena = self
	hud.add_child(ghost)
	hud.move_child(ghost, 0)


func _start_demo() -> void:
	var count := clampi(enemy_count, 1, MonsterData.ENEMIES.size())
	print("[Arena] battle start | %d enemies at x%.2f strength" % [count, enemy_scale])
	for i in mini(MonsterData.TEAM.size(), TEAM_SPAWNS.size()):
		team.append(_spawn_monster(MonsterData.TEAM[i], Monster.PLAYER_TEAM, TEAM_SPAWNS[i], 1.0))
	for i in count:
		var enemy := _spawn_monster(MonsterData.ENEMIES[i], Monster.ENEMY_TEAM, ENEMY_SPAWNS[i], enemy_scale)
		enemy.facing = Vector2.LEFT
		enemy.brain = EnemyBrain.new(self)
		enemies.append(enemy)
	for monster in team:
		monster.brain = AllyBrain.new(self)
	set_controlled(team[0])


func is_free_battle() -> bool:
	return not challengers.is_empty()


func _start_free_battle() -> void:
	var names := challengers.map(func(m: RaisedMonster) -> String: return m.display_name())
	print("[Arena] free battle | %s against %s" % [", ".join(names), ", ".join(wild)])
	for i in challengers.size():
		var challenger := challengers[i]
		var fighter := _spawn_monster(challenger.species_id, Monster.PLAYER_TEAM, TEAM_SPAWNS[i],
				1.0, challenger.combat_stats(), challenger.grew_from, challenger.older_forms)
		# It goes by its own name and looks.
		fighter.display_name = challenger.display_name()
		fighter.name_label.text = fighter.display_name
		# It starts as hurt as it is on the ranch.
		fighter.hp = maxf(1.0, fighter.max_hp * challenger.hp_ratio())
		fighter.show_art(challenger.sprite, challenger.color())
		team.append(fighter)
	for i in wild.size():
		var looks: String = RanchData.FREE_BATTLE_ENEMIES[wild[i]]
		var enemy := _spawn_monster(wild[i], Monster.ENEMY_TEAM, ENEMY_SPAWNS[i], 1.0,
				wild_override[i] if i < wild_override.size() else RanchData.trained_stats(wild[i], EvolutionData.stage_of(looks), wild_training))
		enemy.facing = Vector2.LEFT
		if i < wild_labels.size():
			enemy.display_name = wild_labels[i]
			enemy.name_label.text = wild_labels[i]
		enemy.show_art(looks, SpriteData.roll_color(looks, Color.TRANSPARENT))
		Game.spot(looks)
		enemy.brain = EnemyBrain.new(self)
		enemies.append(enemy)
	for fighter in team:
		fighter.brain = AllyBrain.new(self)
	set_controlled(team[0])


func _process(_delta: float) -> void:
	hud.refresh(self)


func _physics_process(delta: float) -> void:
	_shake_left = maxf(0.0, _shake_left - delta)
	_follow(1.0 - exp(-VIEW_SPEED * delta))
	if not battle_over:
		_shine(team, delta)
		_shine(enemies, delta)
		_take_root(team, delta)
		_take_root(enemies, delta)
		_melt(team, delta)
		_melt(enemies, delta)
		for monster in team + enemies:
			_charge_into(monster)


## Whoever has Radiance feeds MP to its side nearby, not to itself.
func _shine(group: Array[Monster], delta: float) -> void:
	for source in group:
		if source.is_down() or not source.has_passive("radiance"):
			continue
		for other in group:
			var near := other.position.distance_to(source.position) <= MonsterData.RADIANCE_RANGE
			if near and other != source and not other.is_down():
				other.gain_mp(MonsterData.RADIANCE_MP * delta)


## Whoever has Deep Roots and has not attacked for a while heals its side nearby, more
## the longer it has been.
func _take_root(group: Array[Monster], delta: float) -> void:
	for source in group:
		if source.is_down() or not source.has_passive("deep_roots") or source.calm < MonsterData.ROOTS_WAIT:
			continue
		var grown := clampf((source.calm - MonsterData.ROOTS_WAIT) / MonsterData.ROOTS_RAMP, 0.0, 1.0)
		var amount := MonsterData.heal_for(source.stats["wis"],
				lerpf(MonsterData.ROOTS_HEAL, MonsterData.ROOTS_MOST, grown)) * delta
		for other in group:
			if other.position.distance_to(source.position) <= MonsterData.ROOTS_RANGE:
				other.heal(amount, source)


## Melting Ice: while there is ice, it waters its side nearby.
func _melt(group: Array[Monster], delta: float) -> void:
	for source in group:
		if source.is_down() or source.ice <= 0.0 or not source.has_passive("melting_ice"):
			continue
		var amount := MonsterData.heal_for(source.stats["wis"], MonsterData.ICE_HEAL) * delta
		for other in group:
			if other.position.distance_to(source.position) <= MonsterData.ICE_RANGE:
				other.heal(amount, source)


## Rebirth: the flare as it gets back up.
func _on_revived(monster: Monster) -> void:
	if not monster.has_passive("rebirth"):
		return
	_show_burst(monster.position, MonsterData.REBIRTH_RANGE, Color("ff7020"), 0.6)
	for target in opponents_of(monster):
		if not target.is_down() and target.position.distance_to(monster.position) <= MonsterData.REBIRTH_RANGE + hit_pad(target):
			target.drain(MonsterData.damage_for(monster.stats["int"], MonsterData.REBIRTH_DAMAGE, target.stats["wis"]), monster)
			target.ignite(MonsterData.damage_for(monster.stats["int"], MonsterData.KINDLING_DOT, target.stats["wis"]),
					MonsterData.KINDLING_BURN, MonsterData.KINDLING_TICK, monster)


## Mirror Plating: what its defence stops is saved, then blasts out round it.
func _plate(target: Monster, stopped: float) -> void:
	target.plating += stopped * MonsterData.PLATING_SHARE
	if target.is_down() or target.plating < target.max_hp * MonsterData.PLATING_AT:
		return
	var blast := target.plating
	target.plating = 0.0
	_show_burst(target.position, MonsterData.PLATING_RANGE, Color("90a0ff"), 0.4)
	for other in opponents_of(target):
		if not other.is_down() and other.position.distance_to(target.position) <= MonsterData.PLATING_RANGE + hit_pad(other):
			popup(other.position, MonsterData.shown(blast), Color.SKY_BLUE)
			other.drain(blast, target)


## A rampage ends on the first opponent in its way, or at the wall.
func _charge_into(runner: Monster) -> void:
	if not runner.is_rampaging():
		return
	var attack := runner.attack
	for target in opponents_of(runner):
		if target.is_down() or target.is_invulnerable() or runner.position.distance_to(target.position) \
				> attack["width"] * 0.5 + hit_pad(target):
			continue
		if attack.has("burst"):
			_drill_burst(runner)
			return
		if land_hit(runner, attack, target):
			target.knock_back(runner.aim, attack["knockback"], attack["stagger"])
			reward_hit(runner, attack, target)
			_shake_left = SHAKE_TIME
			runner.end_rampage()
			return
	if ArenaFloor.depth(runner.position + runner.aim * Monster.RADIUS - ArenaFloor.CENTER) <= Monster.RADIUS * 0.5:
		if attack.has("burst"):
			_drill_burst(runner)
		else:
			runner.end_rampage()


## The end of a Drill Run: everyone round it, harder the faster it was going.
func _drill_burst(runner: Monster) -> void:
	var attack := runner.attack.duplicate()
	attack["damage"] *= 1.0 + inverse_lerp(MonsterData.ATTACKS[attack["id"]]["rampage"], attack["top"], attack["rampage"])
	_show_burst(runner.position, attack["burst"], Color("d8c090"), 0.5)
	_shake_left = SHAKE_TIME
	for target in opponents_of(runner):
		if not target.is_down() and runner.position.distance_to(target.position) <= attack["burst"] + hit_pad(target):
			if land_hit(runner, attack, target):
				target.knock_back(target.position - runner.position, attack["knockback"], attack["stagger"], 0.0, true)
	runner.end_rampage()


## Moves the view towards your monster, `weight` of the way there.
func _follow(weight: float) -> void:
	if controlled == null:
		return
	var wanted := controlled.position
	var foe := nearest_opponent(controlled)
	if foe != null:
		wanted += ((foe.position - controlled.position) * 0.5).clamp(-VIEW_LEAN, VIEW_LEAN)
	var area := ArenaFloor.bounds().grow_individual(
			VIEW_PAST_SIDES, VIEW_PAST_TOP, VIEW_PAST_SIDES, VIEW_PAST_BOTTOM)
	var half := get_viewport_rect().size / 2.0
	_view = _view.lerp(wanted.clamp(area.position + half, area.end - half), weight)
	var shake := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE * _shake_left / SHAKE_TIME
	camera.position = (_view + shake).round()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = event.position


func _unhandled_input(event: InputEvent) -> void:
	# No restarting or debug keys in a Free Battle.
	if not is_free_battle() and Game.dev:
		if event.is_action_pressed("demo_restart"):
			_restart()
		elif event.is_action_pressed("debug_enemy_up"):
			_change_enemy_scale(MonsterData.ENEMY_SCALE_STEP)
		elif event.is_action_pressed("debug_enemy_down"):
			_change_enemy_scale(-MonsterData.ENEMY_SCALE_STEP)
		elif event.is_action_pressed("debug_enemy_count"):
			enemy_count = enemy_count % MonsterData.ENEMIES.size() + 1
			_restart()
	if battle_over:
		return
	# Q is a second Tab with WASD; with MOBA controls it attacks.
	if event.is_action_pressed("swap_next") \
			or (Game.wasd_controls and event.is_action_pressed("swap_next_wasd")):
		swap_next()
	elif event.is_action_pressed("swap_1"):
		swap_to(0)
	elif event.is_action_pressed("swap_2"):
		swap_to(1)
	elif event.is_action_pressed("swap_3"):
		swap_to(2)
	elif event.is_action_pressed("ally_order"):
		ally_order = ORDER_FALL_BACK if ally_order == ORDER_ATTACK else ORDER_ATTACK
		print("[Arena] order to allies: %s" % ally_order)


# --- Queries used by the brains ----------------------------------------------

## The point on the field under the mouse.
func cursor() -> Vector2:
	return get_canvas_transform().affine_inverse() * _pointer


func opponents_of(monster: Monster) -> Array[Monster]:
	return enemies if monster.team == Monster.PLAYER_TEAM else team


func nearest_opponent(monster: Monster) -> Monster:
	var best: Monster = null
	var best_distance := INF
	for other in opponents_of(monster):
		var distance := monster.position.distance_squared_to(other.position)
		if not other.is_down() and distance < best_distance:
			best = other
			best_distance = distance
	return best


## Who an ally should be fighting: your target, otherwise the nearest enemy.
func wanted_target(monster: Monster) -> Monster:
	if focus_target != null and not focus_target.is_down():
		return focus_target
	return nearest_opponent(monster)


# --- Swapping ----------------------------------------------------------------

func set_controlled(monster: Monster) -> void:
	if monster == null or monster.is_down() or monster == controlled:
		return
	if controlled != null and not controlled.is_down():
		controlled.is_player_controlled = false
		controlled.brain = AllyBrain.new(self)
	controlled = monster
	controlled.is_player_controlled = true
	if Game.wasd_controls:
		controlled.brain = WasdBrain.new(self)
	else:
		controlled.brain = PlayerBrain.new(self)
	print("[Arena] you control %s" % controlled.display_name)


func swap_to(index: int) -> void:
	if index < team.size():
		set_controlled(team[index])


func swap_next() -> void:
	set_controlled(next_in_line())


## Who Tab would switch to, null when nobody else can fight.
func next_in_line() -> Monster:
	var start := team.find(controlled)
	for step in range(1, team.size()):
		var candidate := team[(start + step) % team.size()]
		if not candidate.is_down():
			return candidate
	return null


# --- Combat ------------------------------------------------------------------

## Sparks on a point of the field you clicked.
func show_click(at: Vector2) -> void:
	var sparks := ClickSparks.new()
	sparks.position = at
	popups.add_child(sparks)


func popup(at: Vector2, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.position = at + Vector2(randf_range(-30.0, 10.0), -70.0)
	label.add_theme_font_size_override("font_size", 18)
	popups.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 30.0, 0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _on_struck(attacker: Monster, attack: Dictionary, direction: Vector2) -> void:
	if battle_over:
		return
	# A great weight coming down: dust well past where it hits.
	if attack.has("crater"):
		_show_burst(attacker.landing, attack["range"] * 1.35, Color("a8a090"), 0.6)
		_show_burst(attacker.landing, attack["range"], Color("e8e0d0"), 0.35)
	# A rampage hits only what it runs into, as it goes (_charge_into()).
	if attack.has("rampage"):
		return
	if attack.has("ult"):
		_start_ultimate(attacker, attack)
		return
	if attack.has("shot"):
		fire_shot(attacker, attack, direction, attacker.position)
		return
	if attack.has("mines"):
		_lay_bubbles(attacker, attack)
		return
	if attack.has("bide"):
		_release_bide(attacker, attack)
		return
	if attack.has("buff"):
		attacker.boost(attack["boost"], attack["buff"])
		popup(attacker.position, "POWER UP", Color.ORANGE)
		if attack.has("thorns"):
			attacker.bristle()
		return
	if attack.has("mine"):
		_drop_mine(attacker, attack)
		return
	if attack.has("cloud"):
		var cloud := GasCloud.new()
		cloud.arena = self
		cloud.caster = attacker
		cloud.attack = attack
		cloud.position = attacker.landing
		units.add_child(cloud)
		units.move_child(cloud, 0)  # under the monsters
		return
	if attack.has("aura"):
		var aura := TearAura.new()
		aura.arena = self
		aura.caster = attacker
		aura.attack = attack
		units.add_child(aura)
		units.move_child(aura, 0)  # under the monsters
		return
	if attack.has("haste"):
		attacker.haste(attack["haste_speed"], attack["haste"])
		var trail := FireTrail.new()
		trail.arena = self
		trail.caster = attacker
		trail.attack = attack
		units.add_child(trail)
		units.move_child(trail, 0)  # under the monsters
		return
	# A thrown one hits round where it comes down.
	var origin := attacker.landing if attack.has("throw") else attacker.position
	if attack.has("spores"):
		_show_burst(origin, attack["range"])
	if attack.has("flash"):
		_show_burst(origin, attack["range"], Color("fff27a"), 0.3)
	if attack.has("heal"):
		_show_burst(origin, attack["range"], Color("c9b8ff"), 1.1)
		_heal_side(attacker, attack, origin, direction)
	var first_hit: Monster = null
	for target in opponents_of(attacker):
		if target.is_down():
			continue
		if not AttackShape.contains(attack, origin, direction, target.position, hit_pad(target)):
			continue
		if land_hit(attacker, attack, target):
			if attack.get("lunge", false) or attack.has("leap"):
				_impact(attacker, attack, direction, target, first_hit == null)
			elif attack.has("knockback"):
				target.knock_back(target.position - attacker.position, attack["knockback"],
						attack["stagger"])
			if first_hit == null:
				first_hit = target
	if first_hit != null:
		reward_hit(attacker, attack, first_hit)


func fire_shot(attacker: Monster, attack: Dictionary, direction: Vector2, from: Vector2) -> void:
	var shot := Shot.new()
	shot.arena = self
	shot.attacker = attacker
	shot.attack = attack
	shot.direction = direction
	shot.position = from
	shots.append(shot)
	units.add_child(shot)


func allies_of(monster: Monster) -> Array[Monster]:
	return team if monster.team == Monster.PLAYER_TEAM else enemies


func _start_ultimate(caster: Monster, attack: Dictionary) -> void:
	match attack["ult"]:
		"toll":
			_show_burst(caster.position, attack["range"], Color("f0c860"), 0.6)
			for target in opponents_of(caster):
				if not target.is_down() and AttackShape.contains(attack, caster.position, Vector2.RIGHT,
						target.position, hit_pad(target)):
					if land_hit(caster, attack, target):
						target.stagger_for(attack["stagger"])
			for friend in allies_of(caster):
				if not friend.is_down() and friend.position.distance_to(caster.position) <= attack["range"]:
					friend.shield_for(friend.max_hp * attack["shield"], attack["shield_time"])
					popup(friend.position, "SHIELD", Color.GOLD)
		"veil":
			_show_burst(caster.position, attack["range"], Color("90e8e0"), 0.8)
			for friend in allies_of(caster):
				if not friend.is_down() and friend.position.distance_to(caster.position) <= attack["range"]:
					friend.veil_for(attack["veil"])
					popup(friend.position, "VEILED", Color.AQUAMARINE)
		_:
			if attack["ult"] == "palms":
				caster.guard_for(attack["guard"], attack["strike"])
			if attack["ult"] == "quake":
				caster.guard_for(attack["guard"], attack["guard_time"])
			var effect := UltimateEffect.new()
			effect.arena = self
			effect.caster = caster
			effect.attack = attack.duplicate()
			effect.position = caster.position
			units.add_child(effect)
			units.move_child(effect, 0)  # under the monsters


## Gives back HP to the caster's side within the attack, the caster too.
func _heal_side(caster: Monster, attack: Dictionary, origin: Vector2, direction: Vector2) -> void:
	var amount := MonsterData.heal_for(caster.stats["wis"], attack["heal"])
	for friend in (team if caster.team == Monster.PLAYER_TEAM else enemies):
		if friend.is_down() or friend.hp >= friend.max_hp:
			continue
		if AttackShape.contains(attack, origin, direction, friend.position, Monster.RADIUS):
			friend.heal(amount, caster)
			popup(friend.position, "+" + MonsterData.shown(amount), Color.LIGHT_GREEN)


## The feel of a dash or a leap hitting: the one hit is knocked away and the attacker
## back, and the view shakes. A dash does so when it gets there.
func _impact(attacker: Monster, attack: Dictionary, direction: Vector2, target: Monster,
		first: bool) -> void:
	var away := target.position - attacker.position
	var delay := 0.0
	if attack.get("lunge", false):
		delay = clampf(away.dot(direction) / attack["range"], 0.0, 1.0) * attack["strike"]
		away = direction
	target.jolt(away, delay)
	if attack.has("knockback"):
		target.knock_back(direction, attack["knockback"], attack["stagger"], delay,
				attack.get("follow_up", false))
	if first:
		attacker.jolt(-away, delay)
		if attacker == controlled and not attack.get("light", false):
			_shake_left = SHAKE_TIME


func _release_bide(caster: Monster, attack: Dictionary) -> void:
	var damage := caster.stored * float(attack["bide"])
	caster.stored = 0.0
	_show_burst(caster.position, attack["range"], Color("ff8a50"), 0.4)
	for target in opponents_of(caster):
		if target.is_down() or not AttackShape.contains(attack, caster.position, Vector2.RIGHT,
				target.position, hit_pad(target)):
			continue
		if damage > 0.0:
			if not target.receive_hit(damage, true, attack["stagger"]):
				continue
			popup(target.position, MonsterData.shown(damage),
					Color.YELLOW if caster.team == Monster.PLAYER_TEAM else Color.TOMATO)
		target.knock_back(target.position - caster.position, attack["push"], attack["stagger"])


func _drop_mine(caster: Monster, attack: Dictionary) -> void:
	for child in units.get_children():
		if child is SpikeMine and child.caster == caster:
			child.queue_free()
	var mine := SpikeMine.new()
	mine.arena = self
	mine.caster = caster
	mine.attack = attack
	mine.position = caster.position
	units.add_child(mine)
	units.move_child(mine, 0)  # under the monsters


## A mine going off: it hits every opponent of the caster within its range.
func explode(caster: Monster, attack: Dictionary, at: Vector2) -> void:
	_show_burst(at, attack["range"], Color("e0603a"))
	for target in opponents_of(caster):
		if not target.is_down() and AttackShape.contains(attack, at, Vector2.RIGHT, target.position, hit_pad(target)):
			land_hit(caster, attack, target)


## Spreads a bubble field evenly round where it was thrown.
func _lay_bubbles(caster: Monster, attack: Dictionary) -> void:
	var count: int = attack["mines"]
	# Turned and jittered each cast, one bubble to a ring, so that casts differ.
	var turn := randf() * TAU
	for i in count:
		var bubble := FieldBubble.new()
		bubble.arena = self
		bubble.caster = caster
		bubble.attack = attack.duplicate()
		# So that a field does not stagger an enemy over and over.
		bubble.attack["special"] = false
		var at := Vector2.from_angle(turn + i * 2.4 + randf_range(-0.5, 0.5)) 				* float(attack["range"]) * sqrt((i + randf()) / count)
		# Nearer the middle when it would be outside the floor.
		for step in 10:
			if ArenaFloor.depth(caster.landing + at - ArenaFloor.CENTER) >= Monster.RADIUS:
				break
			at *= 0.8
		bubble.position = caster.landing + at
		units.add_child(bubble)


## How much a target's body widens an attack: generous for your attacks, forgiving
## for enemy attacks.
func hit_pad(target: Monster) -> float:
	return Monster.RADIUS if target.team == Monster.ENEMY_TEAM else Monster.RADIUS * 0.4


## Deals the damage. Returns false if the target could not be hit.
func land_hit(attacker: Monster, attack: Dictionary, target: Monster) -> bool:
	# A special attack hits with int against wis, others with atk against def.
	var by_int: bool = attack.get("uses_int", false)
	var by_wis: bool = attack.get("uses_wis", false)
	var strength: float = attacker.stats["wis" if by_wis else ("int" if by_int else "atk")]
	var defence: float = target.stats["wis" if by_int or by_wis else "def"]
	var damage := MonsterData.damage_for(strength, attack["damage"], defence)
	var unguarded := MonsterData.damage_for(strength, attack["damage"], 0.0)
	var stopped := maxf(0.0, unguarded - damage)
	var at := target.position
	var spored := not target.spore.is_empty()
	var hp_before := target.hp
	if attacker.has_passive("kindling") and target.is_burning():
		damage *= MonsterData.KINDLING_BONUS
	if attacker.has_passive("takedown"):
		damage *= 1.0 + MonsterData.TAKEDOWN_BONUS * attacker.takedowns
	# Before the hit, so that the one that downs it counts.
	if not target.is_down() and not target.is_invulnerable() and not attacker in target.hit_by:
		target.hit_by.append(attacker)
	if attacker.has_passive("dread") and (target.state == Monster.State.STAGGER or target.is_chilled()
			or target.is_slowed()):
		damage *= 1.0 + MonsterData.DREAD_BONUS
	if attacker.has_passive("judgement") and target.hp < target.max_hp * MonsterData.JUDGEMENT_UNDER:
		damage *= MonsterData.JUDGEMENT_BONUS
	if attacker.has_passive("sun_and_moon") and attacker.is_sunlit():
		damage *= MonsterData.SUN_BONUS
	if attacker.has_passive("grief"):
		damage *= 1.0 + MonsterData.GRIEF_BONUS * (1.0 - attacker.hp / attacker.max_hp)
	var shelter := _shelter_of(target)
	var saved := 0.0
	if shelter != null:
		saved = damage * MonsterData.SANCTUARY_SHARE
		damage -= saved
	var guard := _guard_of(target)
	var covered := damage * MonsterData.BODYGUARD_SHARE if guard != null else 0.0
	damage -= covered
	var shatter := MonsterData.FREEZE_BREAK if target.is_frozen() else 1.0
	if target.receive_hit(damage, attack["special"], attack.get("stagger", 0.0)):
		attacker.dealt += hp_before - target.hp
		if shelter != null:
			_bear(shelter, saved)
		if guard != null:
			_bear(guard, covered)
			popup(guard.position, MonsterData.shown(covered), Color.SKY_BLUE)
			guard.drain(covered)
		popup(at, MonsterData.shown(damage * shatter), Color.YELLOW if attacker.team == Monster.PLAYER_TEAM else Color.TOMATO)
		_after_hit(attacker, attack, target, minf(damage, hp_before))
		_call_tide(target)
		if target.has_passive("mirror_plating"):
			_plate(target, stopped)
		if attacker.has_passive("sun_and_moon") and not attacker.is_sunlit():
			attacker.heal(minf(damage, hp_before) * MonsterData.MOON_LEECH)
		if spored:
			_burst_spore(target)
		elif attack.has("spores"):
			target.add_spore({"caster": attacker, "attack": attack}, attack["spores"])
		return true
	if target.state == Monster.State.DODGE:
		popup(at, "dodged", Color.SKY_BLUE)
	return false


## Burden: what it saves or heals a teammate heals it.
func _bear(bearer: Monster, saved: float) -> void:
	if bearer.has_passive("burden"):
		bearer.heal(saved * MonsterData.BURDEN_SHARE)


## The teammate near `target` with Sanctuary, null without one. Several do not add up.
func _shelter_of(target: Monster) -> Monster:
	for other in (team if target.team == Monster.PLAYER_TEAM else enemies):
		if other != target and not other.is_down() and other.has_passive("sanctuary") 				and other.position.distance_to(target.position) <= MonsterData.SANCTUARY_RANGE:
			return other
	return null


## The teammate near `target` that takes part of its hits, null without one.
func _guard_of(target: Monster) -> Monster:
	if target.is_invulnerable():
		return null
	for other in (team if target.team == Monster.PLAYER_TEAM else enemies):
		if other != target and not other.is_down() and other.has_passive("bodyguard") \
				and other.position.distance_to(target.position) <= MonsterData.BODYGUARD_RANGE:
			return other
	return null


## Whoever on `target`'s side has Tidecall may send it a wave.
func _call_tide(target: Monster) -> void:
	if target.is_down():
		return
	for other in (team if target.team == Monster.PLAYER_TEAM else enemies):
		if other != target and not other.is_down() and other.has_passive("tidecall") 				and randf() < MonsterData.TIDE_CHANCE:
			send_tide(other, target)


func send_tide(caster: Monster, ally: Monster) -> void:
	var wave := TideWave.new()
	wave.arena = self
	wave.caster = caster
	wave.ally = ally
	wave.position = caster.position
	units.add_child(wave)


## Static: every so many hits, one jumps on to the nearest other opponent.
func _spark_on(attacker: Monster, from: Monster) -> void:
	attacker.static_hits += 1
	if attacker.static_hits < MonsterData.STATIC_HITS:
		return
	var best: Monster = null
	for other in opponents_of(attacker):
		if other != from and not other.is_down() \
				and other.position.distance_to(from.position) <= MonsterData.STATIC_RANGE \
				and (best == null or other.position.distance_to(from.position) < best.position.distance_to(from.position)):
			best = other
	if best == null:
		return
	attacker.static_hits = 0
	var damage := MonsterData.damage_for(attacker.stats["int"], MonsterData.STATIC_DAMAGE, best.stats["wis"])
	_show_burst(best.position, 30.0, Color("a0d8ff"), 0.2)
	popup(best.position, MonsterData.shown(damage), Color.SKY_BLUE)
	best.drain(damage, attacker)


## What the passives of the two do about a hit that landed.
func _after_hit(attacker: Monster, attack: Dictionary, target: Monster, damage: float) -> void:
	# Melee: a physical hit that is not a projectile.
	if target.is_thorny() and not attack.get("uses_int", false) and not attack.has("shot"):
		var share := MonsterData.THORNS_2_SHARE if target.has_passive("thorns_2") else MonsterData.THORNS_SHARE
		var back := damage * share
		popup(attacker.position, MonsterData.shown(back), Color.ORCHID)
		attacker.drain(back, target)
	# After the hit, so the one that lights the fire is not itself raised.
	if attacker.has_passive("kindling") and not attack["special"] and randf() < MonsterData.KINDLING_CHANCE:
		target.ignite(MonsterData.damage_for(attacker.stats["int"], MonsterData.KINDLING_DOT, target.stats["wis"]),
				MonsterData.KINDLING_BURN, MonsterData.KINDLING_TICK, attacker)
	if attacker.has_passive("heavy_hits") and randf() < MonsterData.HEAVY_HITS_CHANCE:
		target.stagger_for(MonsterData.HEAVY_HITS_STAGGER)
	# A field of bubbles is an ability, though its bubbles hit like basic ones.
	if attacker.has_passive("frostbite") and not attack["special"] and not attack.has("mines"):
		target.chill()
	if attacker.has_passive("static"):
		_spark_on(attacker, target)
	if attack.has("fear"):
		target.frighten(attacker.position, attack["fear"])
	if attack.has("ignites"):
		target.ignite(MonsterData.damage_for(attacker.stats["int"], attack["dot"], target.stats["wis"]),
				attack["burn"], attack["tick"], attacker)
	if attack.has("leech") and not attacker.is_down():
		var drunk := damage * float(attack["leech"])
		attacker.heal(drunk)
		popup(attacker.position, "+" + MonsterData.shown(drunk), Color.LIGHT_GREEN)
	var better := target.has_passive("mitosis_2")
	if (better or target.has_passive("mitosis")) and not target.is_down() 			and randf() < (MonsterData.MITOSIS_2_CHANCE if better else MonsterData.MITOSIS_CHANCE):
		var healed := target.max_hp * (MonsterData.MITOSIS_2_HEAL if better else MonsterData.MITOSIS_HEAL)
		target.heal(healed)
		popup(target.position, "+" + MonsterData.shown(healed), Color.LIGHT_GREEN)


## The spore on `carrier` goes off: the shower's hit again on its side round it.
func _burst_spore(carrier: Monster) -> void:
	var at := carrier.position
	var spore := carrier.take_spore()
	var caster: Monster = spore["caster"]
	var attack: Dictionary = spore["attack"].duplicate()
	attack.erase("spores")
	attack["special"] = true
	attack["stagger"] = MonsterData.SPORE_BURST_STAGGER
	_show_burst(at, attack["range"])
	for target in opponents_of(caster):
		if not target.is_down() and AttackShape.contains(attack, at, Vector2.RIGHT, target.position, hit_pad(target)):
			land_hit(caster, attack, target)


func _show_burst(at: Vector2, radius: float, color := Color("8fbf4a"), seconds := 0.35) -> void:
	var burst := Burst.new()
	burst.color = color
	burst.seconds = seconds
	burst.position = at
	burst.radius = radius
	popups.add_child(burst)


## MP for a basic hit, and your allies follow who you hit.
func reward_hit(attacker: Monster, attack: Dictionary, first_hit: Monster) -> void:
	if not attack["special"]:
		attacker.gain_mp(attacker.hit_mp(attack))
	if attacker.team != Monster.PLAYER_TEAM:
		return
	if attacker == controlled and not first_hit.is_down() and focus_target != first_hit:
		focus_target = first_hit
		print("[Arena] allies are asked to focus %s" % focus_target.display_name)


func _on_went_down(monster: Monster) -> void:
	# A takedown: whoever had a hand in it, not only the last hit.
	for other in monster.hit_by:
		if is_instance_valid(other) and not other.is_down() and other.has_passive("judgement"):
			other.heal(other.max_hp * MonsterData.JUDGEMENT_HEAL)
		if is_instance_valid(other) and not other.is_down() and other.has_passive("takedown"):
			other.takedowns += 1
			popup(other.position, "POWER UP", Color.GOLD)
	if monster == focus_target:
		focus_target = null
	if _all_down(enemies):
		_end_battle(true)
	elif _all_down(team):
		_end_battle(false)
	elif monster == controlled:
		controlled = null
		for candidate in team:
			if not candidate.is_down():
				set_controlled(candidate)
				return


func _all_down(group: Array[Monster]) -> bool:
	return group.all(func(m: Monster) -> bool: return m.is_down())


func _end_battle(player_won: bool) -> void:
	if battle_over:
		return
	battle_over = true
	for monster in team + enemies:
		monster.stand_down()
	var result := "VICTORY" if player_won else "DEFEAT"
	if not is_free_battle():
		print("[Arena] %s at x%.2f enemy strength" % [result, enemy_scale])
		hud.show_banner("%s\nPress Backspace to fight again" % result)
	else:
		print("[Arena] free battle %s" % result)
		# Whoever was knocked out is hurt, whichever side won.
		var hurt: Array[String] = []
		for challenger in challengers:
			challenger.battles += 1
		for i in challengers.size():
			# What it lost in the fight it is still missing on the ranch.
			challengers[i].hp = clampf(challengers[i].stats["hp"] * team[i].hp / team[i].max_hp,
					1.0, challengers[i].stats["hp"])
			if team[i].is_down():
				challengers[i].lose_battle()
				hurt.append(challengers[i].display_name())
		var notes := ""
		if hurt.size() == 1:
			notes = "%s is hurt" % hurt[0]
		elif hurt.size() > 1:
			notes = "%d of yours are hurt" % hurt.size()
		hud.show_summary(self, player_won, notes, money_before, reward)
		hud.offer_return(func() -> void: return_requested.emit(player_won),
				next_text if player_won else "")
	battle_ended.emit(player_won)


# --- Setup and debug ---------------------------------------------------------

## A thick wall along each side of the floor, outside it.
func _build_walls() -> void:
	var corners := ArenaFloor.outline()
	for i in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		# Past both ends, so there is no gap at the corners.
		var along := (to - from).normalized() * WALL_THICKNESS
		var out := along.orthogonal()
		var shape := ConvexPolygonShape2D.new()
		shape.points = PackedVector2Array(
				[from - along, to + along, to + along + out, from - along + out])
		var wall := CollisionShape2D.new()
		wall.shape = shape
		walls.add_child(wall)


func _spawn_monster(id: String, team_id: int, at: Vector2, scale_factor: float,
		stat_override := {}, grew_from := "", older_forms: Array = []) -> Monster:
	var monster: Monster = MONSTER_SCENE.instantiate()
	monster.position = at
	units.add_child(monster)
	monster.setup(id, team_id, scale_factor, stat_override, grew_from, older_forms)
	monster.struck.connect(_on_struck)
	monster.went_down.connect(_on_went_down)
	monster.revived.connect(_on_revived)
	monster.revived.connect(func(m: Monster) -> void: popup(m.position, "REVIVED", Color.GOLD))
	monster.burned.connect(func(m: Monster, damage: float) -> void:
		popup(m.position, MonsterData.shown(damage), Color.ORANGE))
	return monster


func _change_enemy_scale(step: float) -> void:
	enemy_scale = clampf(snappedf(enemy_scale + step, 0.05),
			MonsterData.ENEMY_SCALE_MIN, MonsterData.ENEMY_SCALE_MAX)
	for enemy in enemies:
		enemy.set_strength(enemy_scale)
	print("[Debug] enemy strength x%.2f" % enemy_scale)


func _restart() -> void:
	print("[Arena] restart")
	get_tree().reload_current_scene()

class_name MonsterData
extends RefCounted
## THE data file. Monster stats, attacks and every tuning number live here.
##
## The seven stats, the ones you see and train:
## hp      - health
## mp      - a special costs SPECIAL_COST of it; basic hits give MP back
## atk     - damage of physical attacks
## def     - softens physical hits taken (10 takes normal damage)
## int     - damage of special attacks
## wis     - softens special hits taken, as def does physical ones
## speed   - movement and recovery (attack cooldown, dodge cooldown, stamina regen)
##
## Two traits that are never shown or trained. These are the species values;
## a ranch monster slowly gains on them by itself (ranch_data.gd):
## stamina - attacks before tiring
## bond    - how quickly an AI ally obeys and reacts (player team only)

# Who fights. Team: up to 3. Enemies: the first 1-3 are used (N key in game).
const TEAM := ["ember", "moss", "zip"]
const ENEMIES := ["gablino", "slimie", "horn"]

const STAT_NAMES: Array[String] = ["hp", "mp", "atk", "def", "int", "wis", "speed"]
const STAT_LABELS := {
	"hp": "HP", "mp": "MP", "atk": "ATK", "def": "DEF", "int": "INT", "wis": "WIS",
	"speed": "SPEED",
}

const MONSTERS := {
	# --- Raised at the ranch (hatches from the egg) ---
	"pip": {
		"name": "Pip", "color": Color(0.96, 0.86, 0.55),
		"stats": {"hp": 70, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "flare",
	},
	# --- Zygot's evolutions, stats in the order of what each is good at ---
	# ATK and INT first, then MP and HP, then DEF.
	"embereen": {
		"name": "Embereen", "color": Color("d95763"),
		"stats": {"hp": 100, "mp": 20, "atk": 14, "def": 6, "int": 14, "wis": 5, "speed": 13},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# HP, DEF, ATK, WIS, MP, INT.
	"keewee": {
		"name": "Keewee", "color": Color("6abe30"),
		"stats": {"hp": 150, "mp": 15, "atk": 11, "def": 14, "int": 5, "wis": 9, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# WIS, MP, INT, HP, DEF, ATK.
	"sealeon": {
		"name": "Sealeon", "color": Color("5fcde4"),
		"stats": {"hp": 95, "mp": 25, "atk": 5, "def": 8, "int": 11, "wis": 14, "speed": 9},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# The balanced one: even stats, a little chubby like Chubby.
	"lopper": {
		"name": "Lopper", "color": Color("b9c1d2"),
		"stats": {"hp": 130, "mp": 20, "atk": 8, "def": 8, "int": 8, "wis": 8, "speed": 6},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# The seahorse baby. Stats are placeholders.
	"tidlet": {
		"name": "Tidlet", "color": Color("44609a"),
		"stats": {"hp": 65, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "flare",
	},
	# One of Tidlet's evolutions. Stats are placeholders.
	"jadkin": {
		"name": "Jadkin", "color": Color("67efd3"),
		"stats": {"hp": 110, "mp": 20, "atk": 11, "def": 9, "int": 8, "wis": 7, "speed": 9},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# --- Player monsters ---
	"ember": {
		"name": "Ember", "color": Color(0.95, 0.55, 0.15),
		"stats": {"hp": 100, "mp": 10, "atk": 10, "def": 10, "int": 10, "wis": 10, "speed": 10},
		"stamina": 10, "bond": 10, "attack": "swipe", "special": "flare",
	},
	"moss": {
		"name": "Moss", "color": Color(0.35, 0.75, 0.35),
		"stats": {"hp": 135, "mp": 10, "atk": 12, "def": 10, "int": 12, "wis": 10, "speed": 7},
		"stamina": 14, "bond": 8, "attack": "swipe", "special": "quake",
	},
	"zip": {
		"name": "Zip", "color": Color(0.35, 0.6, 0.95),
		"stats": {"hp": 80, "mp": 10, "atk": 8, "def": 10, "int": 8, "wis": 10, "speed": 14},
		"stamina": 8, "bond": 13, "attack": "swipe", "special": "rush",
	},
	# --- Enemies ---  move_scale slows their walk so you can read and outrun them.
	"gablino": {
		"name": "Gablino", "color": Color(0.75, 0.2, 0.35),
		"stats": {"hp": 120, "mp": 10, "atk": 13, "def": 11, "int": 1, "wis": 2, "speed": 9},
		"stamina": 8, "bond": 0, "attack": "bite", "special": "", "move_scale": 0.7,
	},
	"slimie": {
		"name": "Slimie", "color": Color(0.55, 0.45, 0.4),
		"stats": {"hp": 60, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 4},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "move_scale": 0.75,
	},
	"shroomie": {
		"name": "Shroomie", "color": Color(0.5, 0.35, 0.23),
		"stats": {"hp": 110, "mp": 20, "atk": 3, "def": 9, "int": 5, "wis": 14, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "charge", "special": "", "move_scale": 0.7,
	},
	# Slimie's neglect evolution: big HP and MP, everything else evenly low.
	"chubby": {
		"name": "Chubby", "color": Color(0.41, 0.42, 0.42),
		"stats": {"hp": 150, "mp": 30, "atk": 6, "def": 6, "int": 6, "wis": 6, "speed": 5},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "move_scale": 0.75,
	},
	# Slimie's INT evolution: the brain glob.
	"brainy": {
		"name": "Brainy", "color": Color(0.84, 0.48, 0.73),
		"stats": {"hp": 90, "mp": 20, "atk": 3, "def": 7, "int": 14, "wis": 9, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "move_scale": 0.75,
	},
	"horn": {
		"name": "Horn", "color": Color(0.6, 0.3, 0.7),
		"stats": {"hp": 135, "mp": 0, "atk": 10, "def": 10, "int": 0, "wis": 10, "speed": 9},
		"stamina": 8, "bond": 0, "attack": "charge", "special": "", "move_scale": 0.7,
	},
}

# shape:  "arc" (in front), "circle" (around self), "line" (straight ahead)
# range:  reach in pixels.  angle: arc width in degrees.  width: line width.
# windup: telegraph time.   strike: active time.          recover: punish window.
# damage: multiplied by the attacker's atk, or int      lunge: move along the line.
# uses_int: a special attack: it hits with int and the target's wis softens it,
#         in place of atk and def. Your specials are, and so is the slam.
const ATTACKS := {
	"swipe": {"shape": "arc", "range": 62.0, "angle": 110.0,
			"windup": 0.12, "strike": 0.10, "recover": 0.26, "damage": 1.0},
	"flare": {"shape": "circle", "range": 120.0, "uses_int": true,
			"windup": 0.25, "strike": 0.15, "recover": 0.35, "damage": 3.0},
	"quake": {"shape": "circle", "range": 145.0, "uses_int": true,
			"windup": 0.40, "strike": 0.15, "recover": 0.45, "damage": 2.6},
	"rush": {"shape": "line", "range": 230.0, "width": 64.0, "lunge": true, "uses_int": true,
			"windup": 0.18, "strike": 0.18, "recover": 0.30, "damage": 3.2},
	"bite": {"shape": "arc", "range": 85.0, "angle": 110.0,
			"windup": 0.65, "strike": 0.12, "recover": 0.80, "damage": 3.3},
	"slam": {"shape": "circle", "range": 115.0, "uses_int": true,
			"windup": 0.95, "strike": 0.15, "recover": 1.00, "damage": 3.8},
	"charge": {"shape": "line", "range": 250.0, "width": 64.0, "lunge": true,
			"windup": 0.80, "strike": 0.22, "recover": 0.90, "damage": 3.6},
}

# Movement speed in pixels per second = base + speed stat * per point.
const MOVE_SPEED_BASE := 120.0
const MOVE_SPEED_PER_POINT := 10.0

# Stamina: attacks before tiring = stamina stat * this. A dodge costs 1 too.
const ATTACKS_PER_STAMINA_POINT := 0.5
const STAMINA_REGEN_DELAY := 0.7      # seconds after spending before it refills
const STAMINA_REGEN_PER_SECOND := 2.8  # at speed 10
const TIRED_RECOVER_FRACTION := 0.6   # tired ends when refilled this far
const TIRED_MOVE_SCALE := 0.6

# Dodge.
const DODGE_SPEED := 620.0
const DODGE_TIME := 0.22
const DODGE_INVULNERABLE := 0.30
const DODGE_COOLDOWN := 0.35

# Getting hit (player team). Enemies only flinch from specials.
const STAGGER_TIME := 0.20
const HURT_INVULNERABLE := 0.45

# Specials. MP starts empty and fills when a basic attack hits, three hits to a
# special, up to the mp stat, so 20 MP holds two specials.
const SPECIAL_COST := 10.0
const MP_PER_HIT := 3.4

# Defence: damage taken is multiplied by (NEUTRAL * 2) / (NEUTRAL + def).
const DEF_NEUTRAL := 10.0

# Debug enemy scaling multiplies these stats and the stamina trait.
const SCALED_STATS: Array[String] = ["hp", "atk", "int", "speed"]

# Bond: ally delay in seconds = max(min, base - bond * per point).
const BOND_DELAY_BASE := 1.4
const BOND_DELAY_PER_POINT := 0.08
const BOND_DELAY_MIN := 0.15

# Debug enemy scaling ([ and ] in game).
const ENEMY_SCALE_STEP := 0.1
const ENEMY_SCALE_MIN := 0.5
const ENEMY_SCALE_MAX := 2.0


static func move_speed_for(speed_stat: float) -> float:
	return MOVE_SPEED_BASE + speed_stat * MOVE_SPEED_PER_POINT


## Multiplier on cooldowns: speed 10 = 1.0, faster monsters get less than 1.
static func recovery_scale_for(speed_stat: float) -> float:
	return 20.0 / (10.0 + speed_stat)


static func max_stamina_for(stamina_stat: float) -> int:
	return maxi(2, roundi(stamina_stat * ATTACKS_PER_STAMINA_POINT))


static func bond_delay_for(bond_stat: float) -> float:
	return maxf(BOND_DELAY_MIN, BOND_DELAY_BASE - bond_stat * BOND_DELAY_PER_POINT)


## What one hit takes off: the attacker's stat, the attack's multiplier and the
## target's defence.
static func damage_for(attack_stat: float, multiplier: float, defence: float) -> float:
	return roundf(attack_stat * multiplier * (DEF_NEUTRAL * 2.0 / (DEF_NEUTRAL + defence)))

class_name MonsterData
extends RefCounted
## THE data file. Monster stats, attacks and every tuning number live here.
##
## The seven stats, the ones you see and train:
## hp      - health
## mp      - a special costs SPECIAL_COST of it; basic hits give MP back
## atk     - damage of physical attacks
## def     - softens physical hits taken (as much as the attacker's atk: normal damage)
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
		"name": "Zygot", "color": Color(0.96, 0.86, 0.55),
		"stats": {"hp": 23, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# --- Zygot's evolutions, stats in the order of what each is good at ---
	# ATK and INT first, then MP and HP, then DEF.
	"embereen": {
		"name": "Embereen", "color": Color("d95763"),
		"stats": {"hp": 33, "mp": 20, "atk": 10, "def": 6, "int": 10, "wis": 5, "speed": 9},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "rush",
	},
	# HP, DEF, ATK, WIS, MP, INT.
	"keewee": {
		"name": "Keewee", "color": Color("6abe30"),
		"stats": {"hp": 50, "mp": 15, "atk": 8, "def": 10, "int": 5, "wis": 7, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "vine",
	},
	# WIS, MP, INT, HP, DEF, ATK.
	"sealeon": {
		"name": "Sealeon", "color": Color("5fcde4"),
		"stats": {"hp": 32, "mp": 25, "atk": 5, "def": 7, "int": 8, "wis": 10, "speed": 7},
		"stamina": 8, "bond": 8, "attack": "bubble", "special": "bubble_field",
	},
	# The balanced one: even stats, a little chubby like Chubby.
	"lopper": {
		"name": "Lopper", "color": Color("b9c1d2"),
		"stats": {"hp": 43, "mp": 20, "atk": 7, "def": 7, "int": 7, "wis": 7, "speed": 6},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "body_slam",
	},
	# The seahorse baby. Stats are placeholders.
	"tidlet": {
		"name": "Tidlet", "color": Color("44609a"),
		"stats": {"hp": 22, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "small_bubble", "special": "",
	},
	# One of Tidlet's evolutions. Stats are placeholders.
	"jadkin": {
		"name": "Jadkin", "color": Color("67efd3"),
		"stats": {"hp": 37, "mp": 20, "atk": 8, "def": 7, "int": 7, "wis": 6, "speed": 7},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "flare",
	},
	# The one-eyed gas baby. Its stats are placeholders.
	"puff": {
		"name": "Puff", "color": Color("4884b6"),
		"stats": {"hp": 20, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 6},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# The glowing baby and its three evolutions. The stats are placeholders.
	"glow": {
		"name": "Glow", "color": Color("fbe88c"),
		"stats": {"hp": 21, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# INT and MP, then WIS and SPEED.
	"maaph": {
		"name": "Maaph", "color": Color("a31cf0"),
		"stats": {"hp": 28, "mp": 30, "atk": 3, "def": 5, "int": 10, "wis": 8, "speed": 8},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "flare",
	},
	# DEF and HP, then ATK.
	"steeli": {
		"name": "Steeli", "color": Color("545456"),
		"stats": {"hp": 50, "mp": 15, "atk": 8, "def": 10, "int": 4, "wis": 5, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "body_slam",
	},
	# ATK and SPEED, then HP.
	"loko": {
		"name": "Loko", "color": Color("e2be00"),
		"stats": {"hp": 40, "mp": 15, "atk": 10, "def": 5, "int": 4, "wis": 5, "speed": 10},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "body_slam",
	},
	# Tidlet's shell sniper: DEF and INT, weak in WIS. Stats are placeholders.
	"shellter": {
		"name": "Shellter", "color": Color("aa173f"),
		"stats": {"hp": 32, "mp": 20, "atk": 4, "def": 10, "int": 10, "wis": 4, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "snipe", "special": "flare",
	},
	# The lizard baby and the croc it can become. Names and stats are placeholders.
	"lizard": {
		"name": "Lizard", "color": Color("4b692f"),
		"stats": {"hp": 21, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# ATK and SPEED, then HP.
	"croc": {
		"name": "Croc", "color": Color("e5ef86"),
		"stats": {"hp": 42, "mp": 15, "atk": 10, "def": 7, "int": 4, "wis": 4, "speed": 8},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "body_slam",
	},
	# The red horned baby. Its name and stats are placeholders.
	"redhorn": {
		"name": "Redhorn", "color": Color("a23131"),
		"stats": {"hp": 22, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# The pebble baby. Its stats are placeholders.
	"pibble": {
		"name": "Pibble", "color": Color("8a6f30"),
		"stats": {"hp": 23, "mp": 10, "atk": 5, "def": 6, "int": 5, "wis": 5, "speed": 4},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# The fluff ball and the hatching egg. Names and stats are placeholders.
	"fluff": {
		"name": "Fluff", "color": Color("f3f0f2"),
		"stats": {"hp": 24, "mp": 12, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 4},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	"egg": {
		"name": "Egg", "color": Color("aeba8d"),
		"stats": {"hp": 22, "mp": 10, "atk": 5, "def": 6, "int": 5, "wis": 5, "speed": 4},
		"stamina": 5, "bond": 5, "attack": "swipe", "special": "",
	},
	# Helmer, Teddy, Luna and Meggstic: the names are final, stats and attacks are placeholders.
	"helmer": {
		"name": "Helmer", "color": Color("8c2219"),
		"stats": {"hp": 48, "mp": 18, "atk": 5, "def": 9, "int": 4, "wis": 6, "speed": 3},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "quake",
	},
	"teddy": {
		"name": "Teddy", "color": Color("00a2c6"),
		"stats": {"hp": 34, "mp": 16, "atk": 9, "def": 4, "int": 5, "wis": 4, "speed": 10},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "rush",
	},
	"luna": {
		"name": "Luna", "color": Color("a864b6"),
		"stats": {"hp": 36, "mp": 22, "atk": 4, "def": 8, "int": 5, "wis": 10, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "vine",
	},
	"meggstic": {
		"name": "Meggstic", "color": Color("48448e"),
		"stats": {"hp": 30, "mp": 29, "atk": 3, "def": 4, "int": 7, "wis": 10, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "flare",
	},
	# Neglect evolutions: weak apart from one thing each. Stats and attacks are placeholders.
	"sob": {
		"name": "Sob", "color": Color("1e1e1e"),
		"stats": {"hp": 30, "mp": 30, "atk": 3, "def": 4, "int": 4, "wis": 6, "speed": 3},
		"stamina": 8, "bond": 8, "attack": "bubble", "special": "bubble_field",
	},
	"skopt": {
		"name": "Skopt", "color": Color("730044"),
		"stats": {"hp": 30, "mp": 16, "atk": 4, "def": 3, "int": 9, "wis": 3, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "flare",
	},
	# --- Player monsters ---
	"ember": {
		"name": "Ember", "color": Color(0.95, 0.55, 0.15),
		"stats": {"hp": 33, "mp": 10, "atk": 10, "def": 10, "int": 10, "wis": 10, "speed": 10},
		"stamina": 10, "bond": 10, "attack": "swipe", "special": "flare",
	},
	"moss": {
		"name": "Moss", "color": Color(0.35, 0.75, 0.35),
		"stats": {"hp": 45, "mp": 10, "atk": 12, "def": 10, "int": 12, "wis": 10, "speed": 7},
		"stamina": 14, "bond": 8, "attack": "swipe", "special": "quake",
	},
	"zip": {
		"name": "Zip", "color": Color(0.35, 0.6, 0.95),
		"stats": {"hp": 27, "mp": 10, "atk": 8, "def": 10, "int": 8, "wis": 10, "speed": 14},
		"stamina": 8, "bond": 13, "attack": "swipe", "special": "rush",
	},
	# --- Enemies ---  move_scale slows their walk so you can read and outrun them.
	"gablino": {
		"name": "Gablino", "color": Color(0.75, 0.2, 0.35),
		"stats": {"hp": 40, "mp": 10, "atk": 9, "def": 8, "int": 1, "wis": 2, "speed": 7},
		"stamina": 8, "bond": 0, "attack": "bite", "special": "", "move_scale": 0.7,
	},
	"slimie": {
		"name": "Slimie", "color": Color(0.55, 0.45, 0.4),
		"stats": {"hp": 20, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 4},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "move_scale": 0.75,
	},
	"shroomie": {
		"name": "Shroomie", "color": Color(0.5, 0.35, 0.23),
		"stats": {"hp": 46, "mp": 20, "atk": 3, "def": 4, "int": 5, "wis": 10, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "charge", "special": "", "move_scale": 0.7,
	},
	# Slimie's neglect evolution: big HP and MP, everything else evenly low.
	"chubby": {
		"name": "Chubby", "color": Color(0.41, 0.42, 0.42),
		"stats": {"hp": 50, "mp": 30, "atk": 6, "def": 6, "int": 6, "wis": 6, "speed": 5},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "move_scale": 0.75,
	},
	# Slimie's INT evolution: the brain glob.
	"brainy": {
		"name": "Brainy", "color": Color(0.84, 0.48, 0.73),
		"stats": {"hp": 30, "mp": 20, "atk": 3, "def": 6, "int": 10, "wis": 7, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "mind_shot", "special": "", "move_scale": 0.75,
	},
	"horn": {
		"name": "Horn", "color": Color(0.6, 0.3, 0.7),
		"stats": {"hp": 45, "mp": 0, "atk": 10, "def": 10, "int": 0, "wis": 10, "speed": 9},
		"stamina": 8, "bond": 0, "attack": "charge", "special": "", "move_scale": 0.7,
	},
}

# shape:  "arc" (in front), "circle" (around self), "line" (straight ahead)
# range:  reach in pixels.  angle: arc width in degrees.  width: line width.
# windup: telegraph time.   strike: active time.          recover: punish window.
# damage: multiplied by the attacker's atk, or int      lunge: move along the line.
# uses_int: a special attack: it hits with int and the target's wis softens it,
#         in place of atk and def. Most specials are, and so is the slam.
# leap:   jumps up to this far to the cursor during the windup and hits on landing.
#         It can be hit in the air, but not staggered.
# stagger: how long whoever is hit staggers, in place of the usual time.
# cooldown: seconds before this attack can be used again, however much MP there is.
# shot:   a projectile with this picture from art/shots. It flies at "speed" along the
#         line, and "width" is its own size.
# mines:  leaves this many bubbles, spread over "range" round a spot up to "throw" away.
#         They last "lasts" seconds. Each damages an opponent, or heals a teammate by
#         the caster's wis times "heal".
# vine:   a shot on a vine: it drags whoever it hits to the attacker during the stagger,
#         and heals the attacker by this share of the damage.
# mp:     what a basic hit gives, in place of MP_PER_HIT.
const ATTACKS := {
	"swipe": {"shape": "arc", "range": 62.0, "angle": 110.0,
			"windup": 0.12, "strike": 0.10, "recover": 0.26, "damage": 1.0},
	"flare": {"shape": "circle", "range": 120.0, "uses_int": true,
			"windup": 0.25, "strike": 0.15, "recover": 0.35, "damage": 3.0},
	"quake": {"shape": "circle", "range": 145.0, "uses_int": true,
			"windup": 0.40, "strike": 0.15, "recover": 0.45, "damage": 2.6},
	"rush": {"shape": "line", "range": 230.0, "width": 64.0, "lunge": true, "uses_int": true,
			"windup": 0.18, "strike": 0.18, "recover": 0.30, "damage": 3.2},
	"body_slam": {"shape": "circle", "range": 90.0, "leap": 260.0, "stagger": 0.5, "cooldown": 30.0,
			"windup": 0.80, "strike": 0.15, "recover": 0.45, "damage": 4.0},
	"vine": {"shape": "line", "range": 350.0, "width": 16.0, "shot": "vine_tip", "speed": 600.0,
			"vine": 1.0, "stagger": 0.4,
			"windup": 0.50, "strike": 0.05, "recover": 0.45, "damage": 1.5},
	"bubble": {"shape": "line", "range": 400.0, "width": 20.0, "shot": "bubble", "speed": 420.0,
			"uses_int": true, "cooldown": 0.9,
			"windup": 0.20, "strike": 0.05, "recover": 0.20, "damage": 1.0},
	"bubble_field": {"shape": "circle", "range": 110.0, "throw": 350.0, "mines": 8, "lasts": 8.0,
			"uses_int": true, "heal": 0.33,
			"windup": 0.40, "strike": 0.10, "recover": 0.35, "damage": 1.0},
	"small_bubble": {"shape": "line", "range": 220.0, "width": 12.0, "shot": "bubble_small", "speed": 380.0,
			"uses_int": true, "cooldown": 0.8,
			"windup": 0.20, "strike": 0.05, "recover": 0.20, "damage": 0.7},
	"mind_shot": {"shape": "line", "range": 600.0, "width": 22.0, "shot": "mind", "speed": 700.0,
			"uses_int": true, "cooldown": 2.2, "mp": 8.0,
			"windup": 0.60, "strike": 0.05, "recover": 0.30, "damage": 2.5},
	"snipe": {"shape": "line", "range": 850.0, "width": 14.0, "shot": "needle", "speed": 1100.0,
			"uses_int": true, "cooldown": 2.6, "mp": 8.0,
			"windup": 0.60, "strike": 0.05, "recover": 0.35, "damage": 2.7},
	"bite": {"shape": "arc", "range": 85.0, "angle": 110.0,
			"windup": 0.65, "strike": 0.12, "recover": 0.80, "damage": 3.3},
	"slam": {"shape": "circle", "range": 115.0, "uses_int": true,
			"windup": 0.95, "strike": 0.15, "recover": 1.00, "damage": 3.8},
	"charge": {"shape": "line", "range": 250.0, "width": 64.0, "lunge": true,
			"windup": 0.80, "strike": 0.22, "recover": 0.90, "damage": 3.6},
}

# Movement speed in pixels per second = base + square root of the speed stat * this, so
# that speed 120 is twice as fast as 10 and not six times.
const MOVE_SPEED_BASE := 120.0
const MOVE_SPEED_ROOT := 31.6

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

# Specials. MP starts empty and fills when a basic attack hits, two hits to a
# special, up to the mp stat, so 20 MP holds two specials.
const SPECIAL_COST := 10.0
const MP_PER_HIT := 5.0

# Every hit is multiplied by this: lower makes all battles longer. Damage and HP have
# decimals, so that every point of a stat counts; the screen shows whole numbers.
const DAMAGE_SCALE := 0.27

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
	return MOVE_SPEED_BASE + sqrt(speed_stat) * MOVE_SPEED_ROOT


## Multiplier on cooldowns: speed 10 = 1.0, speed 120 = 0.54.
static func recovery_scale_for(speed_stat: float) -> float:
	return pow(10.0 / maxf(speed_stat, 1.0), 0.25)


static func max_stamina_for(stamina_stat: float) -> int:
	return maxi(2, roundi(stamina_stat * ATTACKS_PER_STAMINA_POINT))


static func bond_delay_for(bond_stat: float) -> float:
	return maxf(BOND_DELAY_MIN, BOND_DELAY_BASE - bond_stat * BOND_DELAY_PER_POINT)


## What one hit takes off: the attacker's stat, the attack's multiplier and the
## target's defence. Only how the two compare matters, so the same fight lasts as long
## at every stage: an equal defence takes normal damage, none at all twice that.
static func damage_for(attack_stat: float, multiplier: float, defence: float) -> float:
	var against := 2.0 * attack_stat / maxf(attack_stat + defence, 1.0)
	return attack_stat * multiplier * against * DAMAGE_SCALE


## What a heal gives back.
static func heal_for(wis: float, multiplier: float) -> float:
	return wis * multiplier * DAMAGE_SCALE


## Damage or healing as the screen shows it.
static func shown(amount: float) -> String:
	return str(maxi(1, roundi(amount)))

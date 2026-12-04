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
	# --- Zygot, which hatches from the egg ---
	"pip": {
		"name": "Zygot", "color": Color(0.96, 0.86, 0.55),
		"stats": {"hp": 23, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "zip_tap", "special": "",
	},
	# --- Zygot's evolutions, stats in the order of what each is good at ---
	# ATK and INT first, then MP and HP, then DEF.
	"embereen": {
		"name": "Embereen", "color": Color("d95763"),
		"stats": {"hp": 33, "mp": 20, "atk": 10, "def": 6, "int": 10, "wis": 5, "speed": 9},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "fire_rush",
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
		"stamina": 8, "bond": 8, "attack": "charge", "special": "body_slam",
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
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "surge",
	},
	# The one-eyed gas baby. Its stats are placeholders.
	"puff": {
		"name": "Puff", "color": Color("4884b6"),
		"stats": {"hp": 20, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 6},
		"stamina": 5, "bond": 5, "attack": "gas_puff", "special": "",
	},
	# The glowing baby and its three evolutions. The stats are placeholders.
	"glow": {
		"name": "Glow", "color": Color("fbe88c"),
		"stats": {"hp": 21, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "spark", "special": "",
	},
	# INT and MP, then WIS and SPEED.
	"maaph": {
		"name": "Maaph", "color": Color("a31cf0"),
		"stats": {"hp": 28, "mp": 30, "atk": 3, "def": 5, "int": 10, "wis": 8, "speed": 8},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "haste_trail",
	},
	# DEF and HP, then ATK.
	"steeli": {
		"name": "Steeli", "color": Color("545456"),
		"stats": {"hp": 50, "mp": 15, "atk": 8, "def": 10, "int": 4, "wis": 5, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "bolt", "special": "iron_guard",
	},
	# ATK and SPEED, then HP.
	"loko": {
		"name": "Loko", "color": Color("e2be00"),
		"stats": {"hp": 40, "mp": 15, "atk": 10, "def": 5, "int": 4, "wis": 5, "speed": 10},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "double_kick",
	},
	# Tidlet's shell sniper: DEF and INT, weak in WIS. Stats are placeholders.
	"shellter": {
		"name": "Shellter", "color": Color("aa173f"),
		"stats": {"hp": 32, "mp": 20, "atk": 4, "def": 10, "int": 10, "wis": 4, "speed": 4},
		"stamina": 8, "bond": 8, "attack": "snipe", "special": "spike_mine",
	},
	# The lizard baby and the croc it can become. Names and stats are placeholders.
	"lizard": {
		"name": "Lizard", "color": Color("4b692f"),
		"stats": {"hp": 21, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "nip", "special": "",
	},
	# ATK and SPEED, then HP.
	"croc": {
		"name": "Croc", "color": Color("e5ef86"),
		"stats": {"hp": 42, "mp": 15, "atk": 10, "def": 7, "int": 4, "wis": 4, "speed": 8},
		"stamina": 8, "bond": 8, "attack": "swipe", "special": "big_bite",
	},
	# The red horned baby. Its name and stats are placeholders.
	"redhorn": {
		"name": "Redhorn", "color": Color("a23131"),
		"stats": {"hp": 22, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 5},
		"stamina": 5, "bond": 5, "attack": "headbutt", "special": "",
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
		"stamina": 5, "bond": 5, "attack": "zip_tap", "special": "",
	},
	"egg": {
		"name": "Egg", "color": Color("aeba8d"),
		"stats": {"hp": 22, "mp": 10, "atk": 5, "def": 6, "int": 5, "wis": 5, "speed": 4},
		"stamina": 5, "bond": 5, "attack": "headbutt", "special": "",
	},
	# Helmer, Teddy, Luna and Meggstic: the names are final, stats and attacks are placeholders.
	"helmer": {
		"name": "Helmer", "color": Color("8c2219"),
		"stats": {"hp": 48, "mp": 18, "atk": 5, "def": 9, "int": 4, "wis": 6, "speed": 3},
		"stamina": 8, "bond": 8, "attack": "stomp", "special": "bide",
	},
	"teddy": {
		"name": "Teddy", "color": Color("00a2c6"),
		"stats": {"hp": 34, "mp": 16, "atk": 9, "def": 4, "int": 5, "wis": 4, "speed": 10},
		"stamina": 8, "bond": 8, "attack": "claw", "special": "rush",
	},
	"luna": {
		"name": "Luna", "color": Color("a864b6"),
		"stats": {"hp": 36, "mp": 22, "atk": 4, "def": 8, "int": 5, "wis": 10, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "charge", "special": "moonlight",
	},
	"meggstic": {
		"name": "Meggstic", "color": Color("48448e"),
		"stats": {"hp": 30, "mp": 29, "atk": 3, "def": 4, "int": 7, "wis": 10, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "", "passive": "second_life",
	},
	# Neglect evolutions: weak apart from one thing each. Stats and attacks are placeholders.
	"sob": {
		"name": "Sob", "color": Color("1e1e1e"),
		"stats": {"hp": 34, "mp": 30, "atk": 3, "def": 4, "int": 5, "wis": 6, "speed": 3},
		"stamina": 8, "bond": 8, "attack": "sob_flare", "special": "tears",
	},
	"skopt": {
		"name": "Skopt", "color": Color("730044"),
		"stats": {"hp": 30, "mp": 16, "atk": 4, "def": 3, "int": 9, "wis": 3, "speed": 5},
		"stamina": 8, "bond": 8, "attack": "mind_shot", "special": "light_burst",
	},
	# --- Challengers ---
	# The dead ends of the neglect rookies. Their moves are their rookie's for now.
	"mourner": {
		"name": "Mourner", "color": Color("1e1e1e"),
		"stats": {"hp": 52, "mp": 45, "atk": 8, "def": 6, "int": 4, "wis": 10, "speed": 4},
		"stamina": 10, "bond": 8, "attack": "wail_slam", "special": "tears",
	},
	"snoobb": {
		"name": "Snoobb", "color": Color(0.41, 0.42, 0.42),
		"stats": {"hp": 80, "mp": 40, "atk": 9, "def": 9, "int": 7, "wis": 7, "speed": 4},
		"stamina": 10, "bond": 0, "attack": "slam", "special": "", "passive": "mitosis",
	},
	"crasher": {
		"name": "Crasher", "color": Color("6abe30"),
		"stats": {"hp": 62, "mp": 10, "atk": 15, "def": 12, "int": 1, "wis": 2, "speed": 7},
		"stamina": 10, "bond": 0, "attack": "bite", "special": "", "passive": "thorns",
	},
	"abomination": {
		"name": "Abomination", "color": Color("8a1155"),
		"stats": {"hp": 44, "mp": 26, "atk": 6, "def": 4, "int": 14, "wis": 4, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "light_burst",
	},
	# The common ones. Names but Seraph are working names, and moves are borrowed.
	"bird_knight": {
		"name": "Bird Knight", "color": Color("4a9b6e"),
		"stats": {"hp": 66, "mp": 20, "atk": 9, "def": 14, "int": 5, "wis": 9, "speed": 5},
		"stamina": 10, "bond": 8, "attack": "stomp", "special": "iron_guard",
	},
	"fire_dog": {
		"name": "Fire Dog", "color": Color("ac3232"),
		"stats": {"hp": 48, "mp": 18, "atk": 14, "def": 6, "int": 8, "wis": 6, "speed": 14},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "fire_rush",
	},
	"seraph": {
		"name": "Seraph", "color": Color("fbd96b"),
		"stats": {"hp": 44, "mp": 38, "atk": 6, "def": 6, "int": 10, "wis": 14, "speed": 8},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "moonlight",
	},
	"drillop": {
		"name": "Drillop", "color": Color("e8e8ee"),
		"stats": {"hp": 70, "mp": 18, "atk": 14, "def": 8, "int": 4, "wis": 5, "speed": 6},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "double_kick",
	},
	"ice_mage": {
		"name": "Ice Mage", "color": Color("1b35e0"),
		"stats": {"hp": 44, "mp": 40, "atk": 4, "def": 6, "int": 14, "wis": 9, "speed": 7},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "mind_wave",
	},
	"mermaid": {
		"name": "Mermaid", "color": Color("d98a3a"),
		"stats": {"hp": 68, "mp": 30, "atk": 5, "def": 8, "int": 7, "wis": 14, "speed": 6},
		"stamina": 10, "bond": 8, "attack": "bubble", "special": "moonlight",
	},
	"fire_cannonier": {
		"name": "Fire Cannonier", "color": Color("c0301c"),
		"stats": {"hp": 42, "mp": 28, "atk": 8, "def": 5, "int": 13, "wis": 6, "speed": 13},
		"stamina": 10, "bond": 8, "attack": "bolt", "special": "flare",
	},
	"holy_snake": {
		"name": "Holy Snake", "color": Color("bf98d0"),
		"stats": {"hp": 52, "mp": 38, "atk": 5, "def": 9, "int": 11, "wis": 13, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "light_burst",
	},
	"mach": {
		"name": "Mach", "color": Color("639bff"),
		"stats": {"hp": 48, "mp": 20, "atk": 11, "def": 6, "int": 6, "wis": 7, "speed": 18},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "rush",
	},
	"brainoscope": {
		"name": "Brainoscope", "color": Color("b8c4c0"),
		"stats": {"hp": 54, "mp": 32, "atk": 4, "def": 14, "int": 13, "wis": 7, "speed": 5},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "iron_guard",
	},
	"prophecy": {
		"name": "Prophecy", "color": Color("26224a"),
		"stats": {"hp": 55, "mp": 30, "atk": 9, "def": 9, "int": 9, "wis": 9, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "light_burst",
	},
	# --- The combat demo's team ---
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
	# --- More monsters ---
	"gablino": {
		"name": "Gablino", "color": Color(0.75, 0.2, 0.35),
		"stats": {"hp": 40, "mp": 10, "atk": 9, "def": 8, "int": 1, "wis": 2, "speed": 7},
		"stamina": 8, "bond": 0, "attack": "bite", "special": "", "passive": "thorns",
	},
	"slimie": {
		"name": "Slimie", "color": Color(0.55, 0.45, 0.4),
		"stats": {"hp": 20, "mp": 10, "atk": 5, "def": 5, "int": 5, "wis": 5, "speed": 4},
		"stamina": 8, "bond": 0, "attack": "swipe", "special": "",
	},
	"shroomie": {
		"name": "Shroomie", "color": Color(0.5, 0.35, 0.23),
		"stats": {"hp": 46, "mp": 20, "atk": 3, "def": 4, "int": 5, "wis": 10, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "spore_cloud", "special": "spore_shower",
	},
	# Slimie's neglect evolution: big HP and MP, everything else evenly low.
	"chubby": {
		"name": "Chubby", "color": Color(0.41, 0.42, 0.42),
		"stats": {"hp": 50, "mp": 30, "atk": 6, "def": 6, "int": 6, "wis": 6, "speed": 5},
		"stamina": 8, "bond": 0, "attack": "slam", "special": "", "passive": "mitosis",
	},
	# Slimie's INT evolution: the brain glob.
	"brainy": {
		"name": "Braindy", "color": Color(0.84, 0.48, 0.73),
		"stats": {"hp": 30, "mp": 20, "atk": 3, "def": 6, "int": 10, "wis": 7, "speed": 6},
		"stamina": 8, "bond": 0, "attack": "mind_shot", "special": "mind_wave",
	},
	"horn": {
		"name": "Horn", "color": Color(0.6, 0.3, 0.7),
		"stats": {"hp": 45, "mp": 0, "atk": 10, "def": 10, "int": 0, "wis": 10, "speed": 9},
		"stamina": 8, "bond": 0, "attack": "charge", "special": "",
	},
}

# shape:  "arc" (in front), "circle" (around self), "line" (straight ahead), "slash" (a
#         rectangle "length" by "width", "offset" ahead, turned "angle" degrees from the aim). It is drawn going out, or coming back if "inward"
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
# vine:   a shot on a vine: it stays on whoever it hits for "lasts" seconds, pulling them
#         in at "pull" pixels per second. Every "tick" seconds it damages them by "dot".
#         The attacker heals this share of all the vine's damage.
# uses_wis: it hits with wis, and the target's wis softens it.
# heal:   without "mines", the caster and teammates in the shape get wis times this back.
# haste:  no hit: the attacker moves "haste_speed" times as fast for this many seconds,
#         leaving fire wherever it goes. Each bit of fire stays "trail" seconds, "width"
#         wide. "range" is only how near the AI gets before using it. An opponent
#         touching the fire burns for "burn" seconds, damaged every "tick" seconds by "dot".
#         Touching it again starts the burn over; burns do not stack.
# knockback: pushes whoever it hits this many pixels along the dash, or else away from
#         the attacker, and staggers them
#         for "stagger" seconds. Not again for a while (KNOCK_IMMUNITY).
# throw:  without "mines", it hits round a spot up to this far away.
# spores: whoever it hits carries a spore this many seconds. The next hit on them bursts
#         it: the same hit again on all of their side in "range", leaving no new spores.
# weave:  a shot that swings this far to either side of its line, once per "weave_length"
#         pixels flown. pierce: it goes on through whoever it hits, hitting each once.
# then:   the attack that follows straight on, aimed the same way, as one with this one.
# aura:   no hit at once: for this many seconds, opponents within "range" of the attacker
#         are damaged by "dot" every "tick" seconds, wherever it goes.
# mine:   no hit at once: leaves a mine where the attacker stands for this many seconds.
#         An opponent touching it sets it off, hitting all of them within "range". Each
#         attacker has one: a new one takes the old one's place. "use" is how near the
#         AI gets before using it.
# buff:   no hit: for this many seconds the attacker's stats are multiplied as in "boost".
#         With "thorns" it also has the thorns passive, and the AI closes in meanwhile.
#         It cannot be used again while it lasts. "range" is how near the AI uses it.
# bide:   during the windup the attacker cannot be staggered, and the damage it takes is
#         stored, up to "cap" of its max HP. The strike gives that times "bide" to every
#         opponent in range, whatever their defence, and pushes them "push" pixels. While
#         biding it also heals "mend" of the damage it takes.
# walk:   the attacker can move during the windup, at this share of its speed. It turns
#         to where it walks, and hits do not stagger it, though a knockback does.
# leech:  the attacker heals this share of the damage.
# follow_up: its knockback takes hold even right after the one before it.
# stops:  a lunge that is stopped by a monster in the way, in place of going through.
# quicken, slow: such a trail does not burn. The attacker's side moves "quicken" times
#         as fast on it, the other side "slow" times.
# back:   a lunge backwards, away from the aim. It hits nobody.
# cloud:  a cloud left "throw" ahead for this many seconds. It hits those in it once by
#         "damage" as it appears, then drains them by "dot" every "tick" seconds.
# light:  a small dash: no shake of the view when it hits.
# mp:     what a basic hit gives, in place of MP_PER_HIT.
const ATTACKS := {
	"swipe": {"shape": "arc", "range": 62.0, "angle": 110.0,
			"windup": 0.12, "strike": 0.10, "recover": 0.26, "damage": 1.0},
	# Teddy's: a quick weak claw, then a slower, harder one, harder to land.
	"claw": {"shape": "slash", "range": 70.0, "offset": 45.0, "length": 70.0, "width": 26.0,
			"angle": -55.0, "then": "claw_second", "mp": 2.0,
			"windup": 0.08, "strike": 0.08, "recover": 0.20, "damage": 0.9},
	"claw_second": {"shape": "slash", "range": 90.0, "offset": 52.0, "length": 110.0, "width": 44.0,
			"angle": 55.0, "inward": true, "mp": 3.0,
			"windup": 0.35, "strike": 0.10, "recover": 0.35, "damage": 1.5},
	"flare": {"shape": "circle", "range": 120.0, "uses_int": true,
			"windup": 0.25, "strike": 0.15, "recover": 0.35, "damage": 3.0},
	"quake": {"shape": "circle", "range": 145.0, "uses_int": true,
			"windup": 0.40, "strike": 0.15, "recover": 0.45, "damage": 2.6},
	"rush": {"shape": "line", "range": 230.0, "width": 64.0, "lunge": true,
			"windup": 0.18, "strike": 0.18, "recover": 0.30, "damage": 1.25},
	"fire_rush": {"shape": "circle", "range": 200.0, "width": 44.0, "uses_int": true,
			"haste": 3.0, "haste_speed": 1.7, "trail": 4.0, "burn": 3.0, "tick": 0.5, "dot": 0.4,
			"windup": 0.12, "strike": 0.05, "recover": 0.10, "damage": 0.0},
	"body_slam": {"shape": "circle", "range": 90.0, "leap": 260.0, "stagger": 0.5, "cooldown": 15.0,
			"windup": 0.80, "strike": 0.15, "recover": 0.45, "damage": 4.0},
	"vine": {"shape": "line", "range": 350.0, "width": 16.0, "shot": "vine_tip", "speed": 600.0,
			"vine": 1.0, "lasts": 2.0, "tick": 0.5, "dot": 0.6, "pull": 70.0, "uses_wis": true,
			"windup": 0.50, "strike": 0.05, "recover": 0.45, "damage": 0.8},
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
	# Luna's: a wide pulse round itself that hurts opponents and heals its own side.
	"moonlight": {"shape": "circle", "range": 220.0, "uses_wis": true, "heal": 2.5,
			"windup": 1.00, "strike": 0.20, "recover": 0.50, "damage": 1.5},
	# Sob's: a small burst for a basic attack, and tears that follow it round.
	"sob_flare": {"shape": "circle", "range": 105.0, "uses_int": true,
			"windup": 0.30, "strike": 0.12, "recover": 0.50, "damage": 2.0},
	# Mourner's: the same burst, as a physical hit.
	"wail_slam": {"shape": "circle", "range": 105.0,
			"windup": 0.30, "strike": 0.12, "recover": 0.50, "damage": 2.0},
	"tears": {"shape": "circle", "range": 120.0, "uses_wis": true, "aura": 3.0, "tick": 0.5, "dot": 0.7,
			"windup": 0.40, "strike": 0.10, "recover": 0.25, "damage": 0.0},
	# Shellter's: one big mine left where it stands.
	"spike_mine": {"shape": "circle", "range": 100.0, "use": 300.0, "uses_int": true, "mine": 12.0,
			"windup": 0.30, "strike": 0.10, "recover": 0.30, "damage": 2.2},
	# Jadkin's: no hit, just stronger and quicker for a while.
	"surge": {"shape": "circle", "range": 200.0, "buff": 6.0, "boost": {"atk": 1.4, "speed": 1.6},
			"windup": 0.25, "strike": 0.10, "recover": 0.15, "damage": 0.0},
	# Skopt's: a flash round itself that throws opponents back.
	"light_burst": {"shape": "circle", "range": 125.0, "uses_int": true, "flash": true,
			"knockback": 90.0, "stagger": 0.4,
			"windup": 0.30, "strike": 0.12, "recover": 0.35, "damage": 2.2},
	# Helmer's: a small stomp round itself, and storing up the damage it takes to give back.
	"stomp": {"shape": "circle", "range": 85.0,
			"windup": 0.30, "strike": 0.10, "recover": 0.45, "damage": 1.6},
	"bide": {"shape": "circle", "range": 140.0, "bide": 2.5, "cap": 0.35, "mend": 0.35, "push": 60.0, "stagger": 0.3,
			"windup": 2.00, "strike": 0.15, "recover": 0.40, "damage": 0.0},
	# Croc's: jaws held open while it closes in, then one big bite.
	"big_bite": {"shape": "arc", "range": 95.0, "angle": 100.0, "walk": 0.45, "leech": 0.3,
			"windup": 1.00, "strike": 0.12, "recover": 0.45, "damage": 3.8},
	# Loko's: two kicks, each stepping in and knocking back, the second harder.
	"double_kick": {"shape": "line", "range": 70.0, "width": 56.0, "lunge": true, "use": 110.0, "stops": true,
			"knockback": 45.0, "stagger": 0.35, "then": "second_kick",
			"windup": 0.15, "strike": 0.12, "recover": 0.20, "damage": 1.0},
	"second_kick": {"shape": "line", "range": 80.0, "width": 60.0, "lunge": true,
			"knockback": 75.0, "stagger": 0.4, "follow_up": true, "stops": true,
			"windup": 0.20, "strike": 0.12, "recover": 0.40, "damage": 1.5},
	# Steeli's: a bolt to keep its distance with, and a guard to close in with.
	"bolt": {"shape": "line", "range": 340.0, "width": 14.0, "shot": "needle", "speed": 600.0,
			"cooldown": 1.0, "windup": 0.25, "strike": 0.05, "recover": 0.25, "damage": 1.0},
	"iron_guard": {"shape": "circle", "range": 200.0, "buff": 5.0, "boost": {"def": 1.6},
			"thorns": true,
			"windup": 0.25, "strike": 0.10, "recover": 0.15, "damage": 0.0},
	# Maaph's: a quick run leaving a trail that speeds its side and slows the other.
	"haste_trail": {"shape": "circle", "range": 200.0, "width": 44.0,
			"haste": 3.0, "haste_speed": 1.5, "trail": 4.0, "quicken": 1.3, "slow": 0.65,
			"windup": 0.12, "strike": 0.05, "recover": 0.10, "damage": 0.0},
	# The babies' own: simple and small.
	"zip_tap": {"shape": "line", "range": 60.0, "width": 40.0, "lunge": true, "stops": true, "light": true, "then": "hop_back",
			"windup": 0.12, "strike": 0.08, "recover": 0.0, "damage": 1.0},
	"hop_back": {"shape": "line", "range": 55.0, "width": 40.0, "lunge": true, "back": true,
			"windup": 0.02, "strike": 0.10, "recover": 0.22, "damage": 0.0},
	"nip": {"shape": "arc", "range": 48.0, "angle": 90.0,
			"windup": 0.06, "strike": 0.06, "recover": 0.16, "damage": 0.6},
	"headbutt": {"shape": "line", "range": 80.0, "width": 40.0, "lunge": true, "stops": true,
			"knockback": 25.0, "stagger": 0.2, "windup": 0.35, "strike": 0.12, "recover": 0.40, "damage": 1.4},
	"spark": {"shape": "line", "range": 260.0, "width": 18.0, "shot": "mind", "speed": 220.0,
			"uses_int": true, "cooldown": 0.9,
			"windup": 0.20, "strike": 0.05, "recover": 0.20, "damage": 0.8},
	# Puff's cloud, and the bigger one of Shroomie.
	"gas_puff": {"shape": "circle", "range": 30.0, "throw": 48.0, "uses_int": true,
			"cloud": 1.0, "tick": 0.4, "dot": 0.4, "tint": "26324a", "cooldown": 1.2,
			"windup": 0.06, "strike": 0.05, "recover": 0.25, "damage": 0.4},
	"spore_cloud": {"shape": "circle", "range": 45.0, "throw": 62.0, "uses_int": true,
			"cloud": 1.5, "tick": 0.5, "dot": 0.4, "tint": "2e2418", "cooldown": 1.4,
			"windup": 0.08, "strike": 0.05, "recover": 0.30, "damage": 0.6},
	"spore_shower": {"shape": "circle", "range": 100.0, "throw": 300.0, "uses_int": true,
			"spores": 8.0, "windup": 1.10, "strike": 0.15, "recover": 0.80, "damage": 2.0},
	"mind_wave": {"shape": "line", "range": 550.0, "width": 70.0, "shot": "mind", "speed": 300.0,
			"uses_int": true, "weave": 90.0, "weave_length": 260.0, "pierce": true,
			"windup": 0.40, "strike": 0.05, "recover": 0.40, "damage": 2.4},
	"bite": {"shape": "arc", "range": 85.0, "angle": 110.0,
			"windup": 0.65, "strike": 0.12, "recover": 0.80, "damage": 3.3},
	"slam": {"shape": "circle", "range": 115.0, "uses_int": true,
			"windup": 0.95, "strike": 0.15, "recover": 1.00, "damage": 3.8},
	"charge": {"shape": "line", "range": 250.0, "width": 64.0, "lunge": true,
			"knockback": 50.0, "stagger": 0.5,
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
# Seconds after a knockback before the next one can take hold, so nobody is kept from acting.
const KNOCK_IMMUNITY := 2.0

# Passives, always on.
const THORNS_SHARE := 0.25      # of a melee hit's damage, sent back to who dealt it
const MITOSIS_CHANCE := 0.25    # on being hit
const MITOSIS_HEAL := 0.05      # of max HP
const SPORE_BURST_STAGGER := 0.3
const SECOND_LIFE_HEAL := 0.5   # of max HP, once a battle
const SECOND_LIFE_TIME := 1.0   # seconds it takes to get up, out of harm's way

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

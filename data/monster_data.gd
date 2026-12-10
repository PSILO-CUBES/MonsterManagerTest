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
	# The golden rat baby. Its name and stats are placeholders.
	"gold_rat": {
		"name": "Goldie", "color": Color("e2b43a"),
		"stats": {"hp": 21, "mp": 10, "atk": 5, "def": 4, "int": 5, "wis": 5, "speed": 7},
		"stamina": 5, "bond": 5, "attack": "nip", "special": "",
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
		"passive": "grief", "own_attack": true, "heir_of": "sob",
	},
	"snoobb": {
		"name": "Snoobb", "color": Color(0.41, 0.42, 0.42),
		"stats": {"hp": 80, "mp": 40, "atk": 9, "def": 9, "int": 7, "wis": 7, "speed": 4},
		"stamina": 10, "bond": 0, "attack": "slam", "special": "body_impact",
		"own_special": true, "heir_of": "chubby",
	},
	"crasher": {
		"name": "Crasher", "color": Color("6abe30"),
		"stats": {"hp": 62, "mp": 10, "atk": 15, "def": 12, "int": 1, "wis": 2, "speed": 7},
		"stamina": 10, "bond": 0, "attack": "bite", "special": "rampage",
		"own_special": true, "heir_of": "gablino",
	},
	"abomination": {
		"name": "Abomination", "color": Color("8a1155"),
		"stats": {"hp": 44, "mp": 26, "atk": 6, "def": 4, "int": 14, "wis": 4, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "fright",
		"own_special": true, "heir_of": "skopt",
	},
	# The first veteran, from Abomination. Stats are placeholders.
	"yaldabaoth": {
		"name": "Yaldabaoth", "color": Color("8a1155"),
		"stats": {"hp": 54, "mp": 32, "atk": 8, "def": 6, "int": 18, "wis": 6, "speed": 10},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "fright",
		"heir_of": "abomination", "passive": "dread",
	},
	# The first legend. A working name, placeholder stats.
	"temple_cat": {
		"name": "Temple Cat", "color": Color("7e3d76"),
		"stats": {"hp": 76, "mp": 40, "atk": 16, "def": 10, "int": 20, "wis": 16, "speed": 20},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "rush", "heir_of": "ferret", "ultimate": "nine_lives",
	},
	# A legend, a metal ghost fox. Placeholder stats.
	"spirit_fox": {
		"name": "Spirit Fox", "color": Color("5050cc"),
		"stats": {"hp": 70, "mp": 36, "atk": 10, "def": 21, "int": 19, "wis": 12, "speed": 17},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "iron_guard", "heir_of": "gold_ox", "passive": "mirror_plating",
	},
	# A legend, a seed spirit shielded by ice. Placeholder stats and moves.
	"leaf_guardian": {
		"name": "Leaf Guardian", "color": Color("418703"),
		"stats": {"hp": 90, "mp": 48, "atk": 8, "def": 20, "int": 12, "wis": 20, "speed": 8},
		"stamina": 12, "bond": 8, "attack": "stomp", "special": "iron_guard", "heir_of": "bell_warden", "passive": "melting_ice",
	},
	# A legend, rising from a blood cloud. Placeholder stats and moves.
	"jackal_beast": {
		"name": "Jackal Beast", "color": Color("524034"),
		"stats": {"hp": 90, "mp": 24, "atk": 22, "def": 18, "int": 8, "wis": 8, "speed": 10},
		"stamina": 12, "bond": 8, "attack": "stomp", "special": "rush", "heir_of": "sand_bear", "passive": "judgement",
	},
	# A legend, a firebird. Placeholder stats and moves; its flare revive is not built.
	"phoenix": {
		"name": "Phoenix", "color": Color("e60000"),
		"stats": {"hp": 60, "mp": 36, "atk": 18, "def": 8, "int": 22, "wis": 10, "speed": 17},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "rush", "heir_of": "orrery", "passive": "rebirth",
	},
	# A legend, a scholar healer. A working name, placeholder stats and moves.
	"baboon": {
		"name": "Baboon", "color": Color("009cff"),
		"stats": {"hp": 66, "mp": 50, "atk": 7, "def": 10, "int": 18, "wis": 22, "speed": 10},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "iron_guard", "heir_of": "sleeping_guardian", "ultimate": "scripture",
	},
	"serpent": {
		"name": "Serpent", "color": Color("1ca893"),
		"stats": {"hp": 84, "mp": 30, "atk": 14, "def": 12, "int": 10, "wis": 10, "speed": 20},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "iron_guard", "heir_of": "yaldabaoth", "ultimate": "constrict",
	},
	"spirit_monk": {
		"name": "Spirit Monk", "color": Color("93cfa6"),
		"stats": {"hp": 66, "mp": 52, "atk": 22, "def": 10, "int": 9, "wis": 14, "speed": 11},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "iron_guard", "heir_of": "sand_bear", "ultimate": "thousand_palms",
	},
	"falcon_god": {
		"name": "Falcon God", "color": Color("a86414"),
		"stats": {"hp": 64, "mp": 30, "atk": 19, "def": 10, "int": 9, "wis": 10, "speed": 23},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "iron_guard", "heir_of": "veil_spirit", "passive": "sun_and_moon",
	},
	# From Fire Dog or Mach. A working name, and the stats are placeholders.
	"twin_dog": {
		"name": "Twin Dog", "color": Color("2a2ac0"),
		"stats": {"hp": 54, "mp": 24, "atk": 18, "def": 7, "int": 9, "wis": 7, "speed": 19},
		"stamina": 12, "bond": 8, "attack": "water_bite", "special": "fire_rush",
		"heir_of": "fire_dog", "own_attack": true,
	},
	# From Drillop or Fire Dog. The stats are placeholders.
	"sand_bear": {
		"name": "Sand Bear", "color": Color("9a6a48"),
		"stats": {"hp": 84, "mp": 20, "atk": 19, "def": 10, "int": 5, "wis": 7, "speed": 7},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "rush",
		"heir_of": "drillop", "ultimate": "drill_run",
	},
	# From Bird Knight or Drillop. A working name, and the stats are placeholders.
	"gold_ox": {
		"name": "Gold Ox", "color": Color("c8952a"),
		"stats": {"hp": 70, "mp": 20, "atk": 18, "def": 18, "int": 5, "wis": 8, "speed": 6},
		"stamina": 12, "bond": 8, "attack": "stomp", "special": "iron_guard",
		"heir_of": "bird_knight", "ultimate": "earthshaker",
	},
	# A veteran, from Fire Cannonier, Mach or Ice Mage. The stats are placeholders.
	"ferret": {
		"name": "Ferret", "color": Color("848ba8"),
		"stats": {"hp": 52, "mp": 32, "atk": 10, "def": 7, "int": 18, "wis": 8, "speed": 19},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "rush",
		"heir_of": "mach", "passive": "static",
	},
	# From Seraph, Ice Mage or Holy Snake. The stats are placeholders.
	"snow_fox": {
		"name": "Snow Fox", "color": Color("dd00bb"),
		"stats": {"hp": 54, "mp": 44, "atk": 6, "def": 8, "int": 13, "wis": 19, "speed": 12},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "moonlight",
		"heir_of": "seraph", "ultimate": "whiteout",
	},
	# From Mermaid, Holy Snake or Bird Knight. A working name, placeholder stats.
	"birdman": {
		"name": "Birdman", "color": Color("5a4a28"),
		"stats": {"hp": 68, "mp": 32, "atk": 9, "def": 18, "int": 7, "wis": 17, "speed": 7},
		"stamina": 12, "bond": 8, "attack": "stomp", "special": "iron_guard",
		"heir_of": "bird_knight", "passive": "burden",
	},
	# A veteran. A working name, and the stats are placeholders.
	"bell_warden": {
		"name": "Bell Warden", "color": Color("b78438"),
		"stats": {"hp": 90, "mp": 22, "atk": 8, "def": 19, "int": 6, "wis": 9, "speed": 5},
		"stamina": 12, "bond": 8, "attack": "stomp", "special": "iron_guard",
		"heir_of": "bird_knight", "ultimate": "toll",
	},
	# A veteran. A working name, and the stats are placeholders.
	"orrery": {
		"name": "Orrery", "color": Color("5a43b0"),
		"stats": {"hp": 54, "mp": 48, "atk": 5, "def": 8, "int": 20, "wis": 11, "speed": 9},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "moonlight",
		"heir_of": "ice_mage", "ultimate": "alignment",
	},
	# A veteran. A working name, and the stats are placeholders.
	"veil_spirit": {
		"name": "Veil Spirit", "color": Color("4a9a94"),
		"stats": {"hp": 82, "mp": 36, "atk": 5, "def": 9, "int": 9, "wis": 19, "speed": 8},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "moonlight",
		"heir_of": "seraph", "ultimate": "veil",
	},
	# The rare veteran, from a Holy Snake that never fought. Placeholder stats.
	"sleeping_guardian": {
		"name": "Sleeping Guardian", "color": Color("d68ae0"),
		"stats": {"hp": 76, "mp": 44, "atk": 4, "def": 14, "int": 11, "wis": 21, "speed": 4},
		"stamina": 12, "bond": 8, "attack": "mind_shot", "special": "moonlight",
		"heir_of": "holy_snake", "passive": "deep_roots",
	},
	# From Mach with pure speed. A working name, and the stats are placeholders.
	"needle_wyrm": {
		"name": "Needle Wyrm", "color": Color("329fe2"),
		"stats": {"hp": 48, "mp": 24, "atk": 13, "def": 5, "int": 7, "wis": 7, "speed": 26},
		"stamina": 12, "bond": 8, "attack": "swipe", "special": "rush",
		"heir_of": "mach", "ultimate": "needle_flurry",
	},
	# The common ones. Names but Seraph are working names, and moves are borrowed.
	"bird_knight": {
		"name": "Bird Knight", "color": Color("4a9b6e"),
		"stats": {"hp": 66, "mp": 20, "atk": 9, "def": 14, "int": 5, "wis": 9, "speed": 5},
		"stamina": 10, "bond": 8, "attack": "stomp", "special": "iron_guard",
		"passive": "bodyguard", "heir_of": "keewee",
	},
	"fire_dog": {
		"name": "Fire Dog", "color": Color("ac3232"),
		"stats": {"hp": 48, "mp": 18, "atk": 14, "def": 6, "int": 8, "wis": 6, "speed": 14},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "fire_rush",
		"passive": "kindling", "heir_of": "loko",
	},
	"seraph": {
		"name": "Seraph", "color": Color("fbd96b"),
		"stats": {"hp": 44, "mp": 38, "atk": 6, "def": 6, "int": 10, "wis": 14, "speed": 8},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "moonlight",
		"passive": "radiance", "heir_of": "sealeon",
	},
	"drillop": {
		"name": "Drillop", "color": Color("e8e8ee"),
		"stats": {"hp": 70, "mp": 18, "atk": 14, "def": 8, "int": 4, "wis": 5, "speed": 6},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "double_kick",
		"passive": "heavy_hits", "heir_of": "croc",
	},
	"ice_mage": {
		"name": "Ice Mage", "color": Color("1b35e0"),
		"stats": {"hp": 44, "mp": 40, "atk": 4, "def": 6, "int": 14, "wis": 9, "speed": 7},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "mind_wave",
		"passive": "frostbite", "heir_of": "maaph",
	},
	"mermaid": {
		"name": "Mermaid", "color": Color("d98a3a"),
		"stats": {"hp": 68, "mp": 30, "atk": 5, "def": 8, "int": 7, "wis": 14, "speed": 6},
		"stamina": 10, "bond": 8, "attack": "bubble", "special": "moonlight",
		"passive": "tidecall", "heir_of": "sealeon",
	},
	"fire_cannonier": {
		"name": "Fire Cannonier", "color": Color("c0301c"),
		"stats": {"hp": 42, "mp": 28, "atk": 8, "def": 5, "int": 13, "wis": 6, "speed": 13},
		"stamina": 10, "bond": 8, "attack": "charge_cannon", "special": "flare",
		"own_attack": true, "heir_of": "embereen",
	},
	"holy_snake": {
		"name": "Holy Snake", "color": Color("bf98d0"),
		"stats": {"hp": 52, "mp": 38, "atk": 5, "def": 9, "int": 11, "wis": 13, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "light_burst",
		"passive": "sanctuary", "heir_of": "luna",
	},
	"mach": {
		"name": "Mach", "color": Color("639bff"),
		"stats": {"hp": 48, "mp": 20, "atk": 11, "def": 6, "int": 6, "wis": 7, "speed": 18},
		"stamina": 10, "bond": 8, "attack": "swipe", "special": "rush",
		"passive": "takedown", "heir_of": "teddy",
	},
	"brainoscope": {
		"name": "Brainoscope", "color": Color("b8c4c0"),
		"stats": {"hp": 54, "mp": 32, "atk": 4, "def": 14, "int": 13, "wis": 7, "speed": 5},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "iron_guard",
		"passive": "mirror", "heir_of": "sob",
	},
	"prophecy": {
		"name": "Calamdy", "color": Color("26224a"),
		"stats": {"hp": 55, "mp": 30, "atk": 9, "def": 9, "int": 9, "wis": 9, "speed": 9},
		"stamina": 10, "bond": 8, "attack": "mind_shot", "special": "foretell",
		"own_special": true, "heir_of": "lopper",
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
# mp:     what a basic hit gives, as the share of the usual MP_SHARE_PER_HIT it gives times
#         this over 5 (so 2.0 gives two fifths of it).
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
	# The better forms of rookie abilities, for whoever inherits them (UPGRADES).
	"vine_2": {"shape": "line", "range": 350.0, "width": 16.0, "shot": "vine_tip", "speed": 600.0,
			"vine": 1.0, "lasts": 2.5, "tick": 0.5, "dot": 0.8, "pull": 90.0, "uses_wis": true,
			"windup": 0.45, "strike": 0.05, "recover": 0.40, "damage": 1.0},
	"bide_2": {"shape": "circle", "range": 160.0, "bide": 3.0, "cap": 0.45, "mend": 0.45, "push": 75.0, "stagger": 0.4,
			"windup": 2.00, "strike": 0.15, "recover": 0.35, "damage": 0.0},
	"iron_guard_2": {"shape": "circle", "range": 200.0, "buff": 6.0, "boost": {"def": 1.8},
			"thorns": true,
			"windup": 0.25, "strike": 0.10, "recover": 0.15, "damage": 0.0},
	"double_kick_2": {"shape": "line", "range": 80.0, "width": 60.0, "lunge": true, "use": 120.0, "stops": true,
			"knockback": 55.0, "stagger": 0.4, "then": "second_kick_2",
			"windup": 0.13, "strike": 0.12, "recover": 0.18, "damage": 1.2},
	"second_kick_2": {"shape": "line", "range": 90.0, "width": 66.0, "lunge": true,
			"knockback": 90.0, "stagger": 0.5, "follow_up": true, "stops": true,
			"windup": 0.18, "strike": 0.12, "recover": 0.35, "damage": 1.8},
	"rush_2": {"shape": "line", "range": 270.0, "width": 72.0, "lunge": true,
			"windup": 0.15, "strike": 0.18, "recover": 0.25, "damage": 1.6},
	"big_bite_2": {"shape": "arc", "range": 105.0, "angle": 110.0, "walk": 0.55, "leech": 0.4,
			"windup": 0.90, "strike": 0.12, "recover": 0.40, "damage": 4.3},
	"fire_rush_2": {"shape": "circle", "range": 200.0, "width": 52.0, "uses_int": true,
			"haste": 4.0, "haste_speed": 1.8, "trail": 5.0, "burn": 3.5, "tick": 0.5, "dot": 0.5,
			"windup": 0.12, "strike": 0.05, "recover": 0.10, "damage": 0.0},
	"bubble_field_2": {"shape": "circle", "range": 125.0, "throw": 380.0, "mines": 10, "lasts": 10.0,
			"uses_int": true, "heal": 0.45,
			"windup": 0.35, "strike": 0.10, "recover": 0.30, "damage": 1.15},
	"haste_trail_2": {"shape": "circle", "range": 200.0, "width": 52.0,
			"haste": 4.0, "haste_speed": 1.6, "trail": 5.0, "quicken": 1.4, "slow": 0.55,
			"windup": 0.12, "strike": 0.05, "recover": 0.10, "damage": 0.0},
	"spore_shower_2": {"shape": "circle", "range": 115.0, "throw": 330.0, "uses_int": true,
			"spores": 10.0, "windup": 0.95, "strike": 0.15, "recover": 0.70, "damage": 2.3},
	"moonlight_2": {"shape": "circle", "range": 250.0, "uses_wis": true, "heal": 3.0,
			"windup": 0.85, "strike": 0.20, "recover": 0.45, "damage": 1.8},
	"body_slam_2": {"shape": "circle", "range": 105.0, "leap": 290.0, "stagger": 0.7, "cooldown": 13.0,
			"windup": 0.75, "strike": 0.15, "recover": 0.40, "damage": 4.5},
	"surge_2": {"shape": "circle", "range": 200.0, "buff": 7.0, "boost": {"atk": 1.5, "speed": 1.7},
			"windup": 0.25, "strike": 0.10, "recover": 0.15, "damage": 0.0},
	"mind_wave_2": {"shape": "line", "range": 600.0, "width": 82.0, "shot": "mind", "speed": 330.0,
			"uses_int": true, "weave": 100.0, "weave_length": 260.0, "pierce": true,
			"windup": 0.35, "strike": 0.05, "recover": 0.35, "damage": 2.8},
	# Fire Cannonier's: held to charge. Everything under "full" goes from its value here
	# to that one over "charge" seconds. From "ignite_at" of a full charge it also burns.
	"charge_cannon": {"shape": "line", "range": 350.0, "width": 18.0, "shot": "needle", "speed": 650.0,
			"uses_int": true, "cooldown": 0.8, "charge": 1.5,
			"full": {"range": 550.0, "width": 90.0, "damage": 2.8}, "ignite_at": 0.65,
			"burn": 3.0, "tick": 0.5, "dot": 0.4,
			"windup": 0.20, "strike": 0.05, "recover": 0.30, "damage": 0.9},
	"tears_2": {"shape": "circle", "range": 140.0, "uses_wis": true, "aura": 4.0, "tick": 0.5, "dot": 0.8,
			"windup": 0.35, "strike": 0.10, "recover": 0.20, "damage": 0.0},
	"spike_mine_2": {"shape": "circle", "range": 120.0, "use": 300.0, "uses_int": true, "mine": 15.0,
			"windup": 0.25, "strike": 0.10, "recover": 0.25, "damage": 2.6},
	# Prophecy's: whichever ability comes up (random_abilities()). The numbers here are
	# only for the AI and for aiming before it is rolled.
	"foretell": {"shape": "circle", "range": 250.0, "random": true,
			"windup": 0.3, "strike": 0.1, "recover": 0.3, "damage": 0.0},
	# Snoobb's: the body slam, bigger in every way.
	"body_impact": {"shape": "circle", "range": 140.0, "leap": 280.0, "stagger": 1.0, "cooldown": 15.0,
			"knockback": 140.0, "crater": true,
			"windup": 0.95, "strike": 0.18, "recover": 0.55, "damage": 5.5},
	# Crasher's: a charge that goes on until it runs into an opponent or a wall. "range"
	# is only how far the AI uses it from and what the windup shows.
	"rampage": {"shape": "line", "range": 400.0, "width": 60.0, "lunge": true, "rampage": 560.0,
			"knockback": 110.0, "stagger": 0.9,
			"windup": 0.55, "strike": 10.0, "recover": 0.50, "damage": 3.2},
	# Abomination's: a flash that leaves opponents running from it, unable to act.
	"fright": {"shape": "circle", "range": 160.0, "uses_int": true, "flash": true, "fear": 2.0,
			"windup": 0.40, "strike": 0.12, "recover": 0.35, "damage": 1.8},
	# Twin Dog's two heads, one after the other: a bite that heals, then fire.
	"water_bite": {"shape": "arc", "range": 85.0, "angle": 100.0, "leech": 0.5, "alternate": "fire_breath",
			"windup": 0.14, "strike": 0.10, "recover": 0.22, "damage": 1.6},
	"fire_breath": {"shape": "arc", "range": 150.0, "angle": 75.0, "alternate": "water_bite",
			"ignites": true, "burn": 3.0, "tick": 0.5, "dot": 0.4,
			"windup": 0.22, "strike": 0.14, "recover": 0.28, "damage": 1.5},
	# The veterans' ultimates. "ult" names what arena.gd does; numbers are placeholders.
	# Drill Run: a charge that speeds up from "rampage" to "top", then bursts round itself
	# for more the faster it was going.
	"drill_run": {"shape": "line", "range": 450.0, "width": 70.0, "lunge": true, "rampage": 220.0,
			"accel": 420.0, "top": 760.0, "burst": 130.0, "stagger": 1.0, "knockback": 90.0,
			"cooldown": 30.0, "windup": 0.40, "strike": 4.0, "recover": 0.50, "damage": 2.4},
	"earthshaker": {"shape": "circle", "range": 260.0, "ult": "quake", "waves": 3, "every": 0.7,
			"guard": 0.7, "guard_time": 3.0, "stagger": 0.3,
			"windup": 0.50, "strike": 0.15, "recover": 0.35, "damage": 1.2},
	"toll": {"shape": "circle", "range": 280.0, "ult": "toll", "stagger": 1.4,
			"shield": 0.25, "shield_time": 6.0,
			"windup": 0.70, "strike": 0.15, "recover": 0.45, "damage": 2.0},
	"veil": {"shape": "circle", "range": 300.0, "ult": "veil", "friendly": true, "veil": 3.0,
			"windup": 0.20, "strike": 0.10, "recover": 0.25, "damage": 0.0},
	"whiteout": {"shape": "circle", "range": 260.0, "ult": "blizzard", "uses_wis": true,
			"lasts": 4.0, "every": 0.5, "slow": 0.5, "heal": 0.6,
			"windup": 0.50, "strike": 0.15, "recover": 0.35, "damage": 0.5},
	"alignment": {"shape": "circle", "range": 500.0, "ult": "orbit", "orbs": 8, "after": 1.2,
			"windup": 0.30, "strike": 0.10, "recover": 0.25, "damage": 0.0},
	"alignment_orb": {"shape": "line", "range": 700.0, "width": 24.0, "shot": "mind", "speed": 620.0,
			"uses_int": true, "windup": 0.0, "strike": 0.05, "recover": 0.0, "damage": 1.3},
	"needle_flurry": {"shape": "circle", "range": 350.0, "ult": "flurry", "hits": 6, "every": 0.14,
			"windup": 0.20, "strike": 0.90, "recover": 0.30, "damage": 1.3},
	# The legends' ultimates. "hold": the user cannot be staggered out of it.
	"constrict": {"shape": "circle", "range": 150.0, "ult": "constrict", "hold": true, "every": 0.5,
			"windup": 0.25, "strike": 4.0, "recover": 0.30, "damage": 0.9},
	"nine_lives": {"shape": "circle", "range": 350.0, "ult": "lives", "apart": 80.0,
			"windup": 0.30, "strike": 0.10, "recover": 0.30, "damage": 0.0},
	"scripture": {"shape": "circle", "range": 500.0, "ult": "scripture", "friendly": true, "lasts": 5.0,
			"every": 0.5, "hold": true, "windup": 0.30, "strike": 5.0, "recover": 0.30, "damage": 0.0},
	"thousand_palms": {"shape": "arc", "range": 140.0, "angle": 90.0, "ult": "palms", "hold": true,
			"hits": 12, "every": 0.18, "guard": 0.6,
			"windup": 0.30, "strike": 2.2, "recover": 0.40, "damage": 0.7},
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
const MOVE_SPEED_BASE := 70.0
const MOVE_SPEED_ROOT := 24.0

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
## An ability, or a slow wind-up, is only broken off once it has cost this share of its max
## HP while winding up: one big hit, or a couple of small ones.
const POISE_SHARE := 0.1
## A wind-up this long counts as slow.
const POISE_WINDUP := 0.35
const HURT_INVULNERABLE := 0.45
# Seconds after a knockback before the next one can take hold, so nobody is kept from acting.
const KNOCK_IMMUNITY := 2.0

# Passives, always on.
const THORNS_SHARE := 0.25      # of a melee hit's damage, sent back to who dealt it
const THORNS_2_SHARE := 0.35    # the better thorns
const KINDLING_BONUS := 1.25    # damage dealt to whoever is burning
const KINDLING_CHANCE := 0.25   # of a basic hit setting its target on fire
const KINDLING_BURN := 3.0      # seconds, damaged every KINDLING_TICK by KINDLING_DOT of INT
const KINDLING_TICK := 0.5
const KINDLING_DOT := 0.4
const MITOSIS_CHANCE := 0.25    # on being hit
const MITOSIS_HEAL := 0.05      # of max HP
const BODYGUARD_RANGE := 150.0  # how near a teammate has to be to be covered
const BODYGUARD_SHARE := 0.3    # of their hit, taken in their place
const SPORE_BURST_STAGGER := 0.3
const SECOND_LIFE_HEAL := 0.5   # of max HP, once a battle
const SECOND_LIFE_2_HEAL := 0.7  # the better second life
const RADIANCE_RANGE := 200.0   # how near a teammate has to be
const RADIANCE_MP := 1.0        # MP a second it gives each
const HEAVY_HITS_CHANCE := 0.25   # of any hit staggering
const HEAVY_HITS_STAGGER := 0.4   # seconds
# Frostbite: each basic hit slows, and every FROST_HITS-th one freezes. Damage breaks the
# ice and counts for more.
const FROST_SLOW := 0.65          # times its walk
const FROST_SLOW_TIME := 4.0      # the count of hits is lost with it
const FROST_HITS := 5
const FREEZE_TIME := 1.5
const FREEZE_BREAK := 1.5         # times the damage that breaks the ice
# Tidecall: a teammate being hit may call a wave to them from whoever has it.
const TIDE_CHANCE := 0.15
const TIDE_SPEED := 520.0
const TIDE_WIDTH := 70.0
const TIDE_HEAL := 1.5            # times WIS
const TIDE_PUSH := 80.0
const TIDE_STAGGER := 0.3
const SANCTUARY_RANGE := 150.0   # how near a teammate has to be
const SANCTUARY_SHARE := 0.2     # of a hit that it takes off
const TAKEDOWN_BONUS := 0.25     # more damage for each takedown, for the battle
const MIRROR_CHANCE := 0.5       # of a shot being sent back
const MIRROR_SPEED := 2.0        # times as fast on the way back
const MITOSIS_2_CHANCE := 0.3     # the better mitosis
const MITOSIS_2_HEAL := 0.07
const GRIEF_BONUS := 0.6          # more damage with no HP left, in proportion above it
const FEAR_PACE := 0.6           # times its walk, while running in fear
const SECOND_LIFE_TIME := 1.0   # seconds it takes to get up, out of harm's way

# The veterans' passives.
const BURDEN_SHARE := 0.5         # of what it saves a teammate, given back to itself
const ROOTS_WAIT := 3.0           # seconds without attacking before they take hold
const ROOTS_RANGE := 180.0
const ROOTS_HEAL := 0.15          # times WIS a second, growing over ROOTS_RAMP seconds
const ROOTS_MOST := 0.6
const ROOTS_RAMP := 6.0
const STATIC_HITS := 4            # every such hit jumps on to another opponent
const STATIC_RANGE := 200.0
const STATIC_DAMAGE := 0.9        # times INT
const DREAD_BONUS := 0.3          # on the staggered, slowed or frightened

# The legends' passives.
const REBIRTH_RANGE := 170.0      # the flare round it as it gets back up
const REBIRTH_DAMAGE := 3.0       # times INT, and it sets alight
const JUDGEMENT_UNDER := 0.3      # share of HP under which a target is judged
const JUDGEMENT_BONUS := 2.0
const JUDGEMENT_HEAL := 0.25      # of max HP for each takedown
const SKY_TIME := 8.0             # seconds of sun, then of moon
const SUN_BONUS := 1.4
const MOON_LEECH := 0.35
const ICE_MOST := 0.2             # of max HP the ice can hold off
const ICE_GROWS := 0.03           # of max HP a second
const ICE_RANGE := 180.0
const ICE_HEAL := 0.2             # times WIS a second, while there is ice
const PLATING_SHARE := 0.5        # of what its defence stops, saved up
const PLATING_AT := 0.12          # of max HP saved sets off the blast
const PLATING_RANGE := 130.0

# Specials. MP starts empty and a basic hit that lands fills a share of the mp stat, up to
# the stat: the bigger the pool, the more often it can cast. An ability costs what it is
# worth, but never more than the whole pool. SPECIAL_COST is the cheapest an ability gets.
const SPECIAL_COST := 10.0
const MP_SHARE_PER_HIT := 0.3
const DEFAULT_SPECIAL_COST := 16.0
const DEFAULT_ULTIMATE_COST := 30.0
const ABILITY_COSTS := {
	# Quick or small.
	"double_kick": 12.0, "rush": 12.0, "iron_guard": 12.0, "tears": 12.0, "vine": 12.0,
	"fire_rush": 12.0, "haste_trail": 12.0, "foretell": 12.0,
	# Heavy hitters and big effects.
	"bide": 18.0, "moonlight": 20.0, "big_bite": 22.0, "rampage": 22.0, "flare": 22.0,
	"mind_wave": 22.0, "body_slam": 24.0, "body_impact": 28.0,
}


## What an ability costs in MP, before the pool caps it.
static func cost_of(ability: String, ultimate: bool) -> float:
	return ABILITY_COSTS.get(ability, DEFAULT_ULTIMATE_COST if ultimate else DEFAULT_SPECIAL_COST)

# What an inherited ability becomes.
const UPGRADES := {"vine": "vine_2", "bide": "bide_2", "iron_guard": "iron_guard_2",
		"thorns": "thorns_2",
		"double_kick": "double_kick_2", "rush": "rush_2", "big_bite": "big_bite_2",
		"fire_rush": "fire_rush_2",
		"bubble_field": "bubble_field_2", "haste_trail": "haste_trail_2",
		"spore_shower": "spore_shower_2", "moonlight": "moonlight_2", "second_life": "second_life_2",
		"body_slam": "body_slam_2", "surge": "surge_2",
		"mind_wave": "mind_wave_2",
		"tears": "tears_2", "spike_mine": "spike_mine_2",
		"mitosis": "mitosis_2"}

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


## What a species fights with: {"attack", "special", "ultimate", "passives"}. One with
## "heir_of" keeps the kit of the species it grew from (`from`, or "heir_of" when that is
## not known), with the ability and passives improved, and adds its own pieces. `older`
## is what `from` grew from in turn, oldest first. There are at most two passives: past
## that the newest are kept, until there is a screen to choose on.
static func kit_for(id: String, from := "", older: Array = []) -> Dictionary:
	var own: Dictionary = MONSTERS[id]
	var kit := {"attack": own["attack"], "special": own["special"],
			"ultimate": own.get("ultimate", ""), "passives": []}
	if own.has("heir_of"):
		var before: String = from if MONSTERS.has(from) else own["heir_of"]
		var past := kit_for(before, "" if older.is_empty() else older.back(), older.slice(0, -1))
		kit["ultimate"] = own.get("ultimate", past["ultimate"])
		# Unless it has a basic attack of its own.
		if not own.has("own_attack"):
			kit["attack"] = past["attack"]
		if not own.has("own_special"):
			kit["special"] = UPGRADES.get(past["special"], past["special"])
		for passive: String in past["passives"]:
			kit["passives"].append(UPGRADES.get(passive, passive))
	if own.has("passive"):
		kit["passives"].append(own["passive"])
	while kit["passives"].size() > 2:
		kit["passives"].pop_front()
	return kit


## Every ability some species has, for "random".
static func random_abilities() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in MONSTERS.values():
		var id: String = entry["special"]
		if id != "" and not ATTACKS[id].has("random") and not id in found:
			found.append(id)
	return found


## Past this a stat counts for less in a fight, so a monster with everything in one stat
## fights worse than its number says. The stat itself is not changed.
const STAT_KNEE := 80.0
const PAST_KNEE := 0.5


## What a stat is worth in a fight: all of it up to the knee, half of the rest.
static func effective(stat: float) -> float:
	return stat if stat <= STAT_KNEE else STAT_KNEE + (stat - STAT_KNEE) * PAST_KNEE


## The same for HP, which counts in threes: its knee is three times as high.
## HP is also damped, a little, so a stat with no other limit is not worth more than the
## rest. The size of a fight's HP is kept around HP_REF.
const HP_POWER := 0.6
const HP_REF := 40.0


## Babies go into a fight with this share of the HP their stat would give, so that their
## fights do not drag.
const BABY_HP := 0.75
const BABIES: Array[String] = ["pip", "tidlet", "slimie", "puff", "glow", "lizard", "redhorn", "pibble",
		"gold_rat", "fluff", "egg"]


static func effective_hp(hp: float) -> float:
	var scale: float = RanchData.POTENTIAL_SCALE["hp"]
	var points := effective(hp / scale) * scale
	return pow(points, HP_POWER) * pow(HP_REF, 1.0 - HP_POWER)


## How much bigger the hit areas of a basic attack and of an ability are at each stage.
## Ultimates are the same at every stage.
const AUTO_SIZE := {"baby": 1.0, "rookie": 1.15, "challenger": 1.3, "master": 1.45, "legend": 1.6}
const ABILITY_SIZE := {"baby": 1.0, "rookie": 1.1, "challenger": 1.2, "master": 1.3, "legend": 1.4}


## A copy of an attack with its hit area that many times the size. A lunge goes no further
## and a shot flies no further, they only get wider.
static func sized(attack: Dictionary, factor: float) -> Dictionary:
	var result := attack.duplicate()
	var keys := ["width", "length", "offset"]
	if not (attack.has("lunge") or attack.has("shot")):
		keys.append("range")
	for key: String in keys:
		if result.has(key):
			result[key] = float(result[key]) * factor
	# What it grows to when charged.
	if result.has("full"):
		var full: Dictionary = result["full"].duplicate()
		for key: String in keys:
			if full.has(key):
				full[key] = float(full[key]) * factor
		result["full"] = full
	return result


static func move_speed_for(speed_stat: float) -> float:
	return MOVE_SPEED_BASE + sqrt(effective(speed_stat)) * MOVE_SPEED_ROOT


const SPEED_COOLDOWN := 0.8
## Multiplier on cooldowns: speed 10 = 1.0, speed 100 = 0.16.
static func recovery_scale_for(speed_stat: float) -> float:
	return pow(10.0 / maxf(effective(speed_stat), 1.0), SPEED_COOLDOWN)


## At speed 10 the rest after a basic attack, on top of the time it takes to do.
const AUTO_GAP := 0.7


## Seconds from the start of a basic attack to the next: longer for a slower attack,
## follow-ups included, and shorter the more speed. Around speed 40 there is next to no
## rest left.
static func auto_wait_for(attack: Dictionary, recovery_scale: float) -> float:
	var takes := 0.0
	var part := attack
	while not part.is_empty():
		takes += part["windup"] + part["strike"] + part["recover"]
		part = ATTACKS.get(part.get("then", ""), {})
	# Below speed 10 it waits no longer, so that baby fights do not drag.
	return maxf(attack.get("cooldown", 0.0), takes + AUTO_GAP) * minf(recovery_scale, 1.0)


static func max_stamina_for(stamina_stat: float) -> int:
	return maxi(2, roundi(stamina_stat * ATTACKS_PER_STAMINA_POINT))


static func bond_delay_for(bond_stat: float) -> float:
	return maxf(BOND_DELAY_MIN, BOND_DELAY_BASE - bond_stat * BOND_DELAY_PER_POINT)


## Defence works as in League: a hit is cut to K / (K + defence), so defence equal to K
## halves it, and a point of defence is worth a steady slice of HP.
const DEFENCE_K := 40.0
## Attack counts a little less than point for point, so a stat of its own is not worth
## far more than the others. Damage is kept the same size around ATTACK_REF.
const ATTACK_POWER := 0.8
const ATTACK_REF := 10.0
## Every attack stat counts this many points higher in a hit: a lot to a baby with 5,
## next to nothing to a grown monster with 80.
const EARLY_ATTACK := 8.0
## Hits are harder than heals by this much, to keep a fight with equal stats of 10 as it was,
## and then HIT_SHARE of that: a squishy monster takes six to eight hits, not three.
const HIT_SHARE := 0.416
const HIT_SCALE := DAMAGE_SCALE * (DEFENCE_K + ATTACK_REF) / DEFENCE_K * HIT_SHARE


## What one hit takes off: the attacker's stat, the attack's multiplier and the
## target's defence.
static func damage_for(attack_stat: float, multiplier: float, defence: float) -> float:
	var power := pow(effective(attack_stat) + EARLY_ATTACK, ATTACK_POWER) * pow(ATTACK_REF, 1.0 - ATTACK_POWER)
	return power * multiplier * HIT_SCALE * DEFENCE_K / (DEFENCE_K + effective(defence))


## What a heal gives back.
static func heal_for(wis: float, multiplier: float) -> float:
	return effective(wis) * multiplier * DAMAGE_SCALE


## Damage or healing as the screen shows it.
static func shown(amount: float) -> String:
	return str(maxi(1, roundi(amount)))

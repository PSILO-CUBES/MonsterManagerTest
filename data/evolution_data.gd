class_name EvolutionData
extends RefCounted
## What each baby, and some rookies, can grow into, shown in the Monstropedia and used to evolve.
## Keyed by the baby's sheet in sprite_data.gd. "species" is what the baby is in
## monster_data.gd. Each branch has the sheet and name of what it becomes (its
## species has the same id as its sheet) and two tiers of how to get it: "hint",
## something vague to aim towards, and "needs", the exact conditions in words.
## The rules themselves are the keys beside them, tried in order:
##   "top"      the stat it trained most (clearly ahead of the rest) is one of these
##   "iv"       with "top": that stat's individual value is at least this, or no luck:
##              it gets the branch for when no other fits
##   "pure"         this stat leads every other by CLEAR_LEAD
##   "max_battles"  it has fought no more than this
##   "min"      stats it has at least this much of. With it, these may also be set:
##              "battles" fought at least, "max_battles" at most, "petted" seconds
##              petted at least, "max_petted" at most, "min_iv" a dictionary of
##              stat: individual value it needs at least
## A branch with neither is what it grows into when no other fits. A tree without one
## takes the best "top" branch even without a clear lead (the first of equals).
## Branches may merge: more than one baby can grow into the same monster, each with its
## own hint and conditions. Give it the same "sprite" and "name" in each.
## What the player has found out is kept in Game.evolution_seen, evolution_hinted
## and evolution_known (by sheet) and evolution_routes (by route_key): an unseen branch shows as a black shape, and its
## hint and conditions stay "???" until found out. All the hints and numbers are
## placeholders.

const TREES := {
	"zygot": {"name": "Zygot", "species": "pip", "into": [
		{"sprite": "embereen", "name": "Embereen", "hint": "Burns brightest when it fights",
				"needs": "Top stat: ATK/INT", "top": ["atk", "int"]},
		{"sprite": "keewee", "name": "Keewee", "hint": "Grows sturdy on good food",
				"needs": "Top stat: HP", "top": ["hp"]},
		{"sprite": "sealeon", "name": "Sealeon", "hint": "Calm, and wise beyond its years",
				"needs": "Top stat: WIS", "top": ["wis"]},
		{"sprite": "lopper", "name": "Lopper", "hint": "Even-tempered, nothing stands out",
				"needs": "Top stat lead < 2"},
	]},
	"tidlet": {"name": "Tidlet", "species": "tidlet", "into": [
		{"sprite": "sealeon", "name": "Sealeon", "hint": "Drawn to deep, still water",
				"needs": "WIS >= 9, WIS IV >= 8, Battles <= 2", "min": {"wis": 9}, "min_iv": {"wis": 8}, "max_battles": 2},
		{"sprite": "shellter", "name": "Shellter", "hint": "Takes cover and takes aim",
				"needs": "INT >= 8, DEF >= 8", "min": {"int": 8, "def": 8}},
		{"sprite": "teddy", "name": "Teddy", "hint": "Races the current",
				"needs": "SPEED >= 9, ATK >= 6, Battles >= 3", "min": {"speed": 9, "atk": 6}, "battles": 3},
		{"sprite": "jadkin", "name": "Jadkin", "hint": "Finds its feet on dry land",
				"needs": "HP >= 30, Petted >= 20 s", "min": {"hp": 30}, "petted": 20.0},
		{"sprite": "skopt", "name": "Skopt", "hint": "Something else answered",
				"needs": "None of the others"},
	]},
	"slimie": {"name": "Slimie", "species": "slimie", "into": [
		{"sprite": "gablino", "name": "Gablino", "hint": "Likes a good scrap",
				"needs": "ATK >= 7, DEF >= 7, Battles >= 3", "min": {"atk": 7, "def": 7}, "battles": 3},
		{"sprite": "shroomie", "name": "Shroomie", "hint": "Soaks up the quiet",
				"needs": "WIS >= 9, Battles >= 2", "min": {"wis": 9}, "battles": 2},
		{"sprite": "brainy", "name": "Braindy", "hint": "Always thinking",
				"needs": "INT >= 10, Battles >= 1", "min": {"int": 10}, "battles": 1},
		{"sprite": "chubby", "name": "Chubby", "hint": "Left alone for too long",
				"needs": "None of the others"},
	]},
	"puff": {"name": "Puff", "species": "puff", "into": [
		{"sprite": "embereen", "name": "Embereen", "hint": "One spark is all it takes",
				"needs": "ATK >= 9, SPEED >= 9, INT >= 7, ATK IV >= 6, Battles >= 2", "min": {"atk": 9, "speed": 9, "int": 7}, "min_iv": {"atk": 8}, "battles": 2},
		{"sprite": "brainy", "name": "Braindy", "hint": "A cloud full of thoughts",
				"needs": "INT >= 10, Battles <= 1", "min": {"int": 10}, "max_battles": 1},
		{"sprite": "shroomie", "name": "Shroomie", "hint": "Settles somewhere damp and quiet",
				"needs": "WIS >= 9, Petted >= 15 s", "min": {"wis": 9}, "petted": 15.0},
		{"sprite": "helmer", "name": "Helmer", "hint": "Wraps itself in something solid",
				"needs": "HP >= 30, DEF >= 8", "min": {"hp": 30, "def": 8}},
		{"sprite": "sob", "name": "Sob", "hint": "A cloud with nothing left but rain",
				"needs": "None of the others"},
	]},
	"glow": {"name": "Glow", "species": "glow", "into": [
		{"sprite": "maaph", "name": "Maaph", "hint": "Hums with stored-up power",
				"needs": "INT >= 9, MP >= 16, INT IV >= 8", "min": {"int": 9, "mp": 16}, "min_iv": {"int": 8}},
		{"sprite": "steeli", "name": "Steeli", "hint": "Hardens under pressure",
				"needs": "DEF >= 9, HP >= 30", "min": {"def": 9, "hp": 30}},
		{"sprite": "loko", "name": "Loko", "hint": "Never sits still, always swinging",
				"needs": "ATK >= 8, SPEED >= 8, Battles >= 3", "min": {"atk": 8, "speed": 8}, "battles": 3},
		{"sprite": "meggstic", "name": "Meggstic", "hint": "Its light turns inward",
				"needs": "None of the others"},
	]},
	"lizard": {"name": "Lizard", "species": "lizard", "into": [
		{"sprite": "keewee", "name": "Keewee", "hint": "Eats well and stands its ground",
				"needs": "HP >= 30, DEF >= 8, HP IV >= 8", "min": {"hp": 30, "def": 8}, "min_iv": {"hp": 8}},
		{"sprite": "croc", "name": "Croc", "hint": "All bite",
				"needs": "ATK >= 9, Battles >= 3", "min": {"atk": 9}, "battles": 3},
		{"sprite": "loko", "name": "Loko", "hint": "Can't keep its feet still",
				"needs": "SPEED >= 10", "min": {"speed": 10}},
		{"sprite": "jadkin", "name": "Jadkin", "hint": "Takes its time growing up",
				"needs": "INT >= 8, WIS >= 8", "min": {"int": 8, "wis": 8}},
		{"sprite": "gablino", "name": "Gablino", "hint": "Fell in with a bad crowd",
				"needs": "None of the others"},
	]},
	"redhorn": {"name": "Redhorn", "species": "redhorn", "into": [
		{"sprite": "maaph", "name": "Maaph", "hint": "Something hums in its horn",
				"needs": "INT >= 9, MP >= 14", "min": {"int": 9, "mp": 14}},
		{"sprite": "croc", "name": "Croc", "hint": "Charges first, bites second",
				"needs": "ATK >= 8, SPEED >= 8, Battles >= 2", "min": {"atk": 8, "speed": 8}, "battles": 2},
		{"sprite": "helmer", "name": "Helmer", "hint": "Its horn grows into armour",
				"needs": "HP >= 32, DEF >= 9", "min": {"hp": 32, "def": 9}},
		{"sprite": "luna", "name": "Luna", "hint": "Calms down under the moon",
				"needs": "WIS >= 10, Battles <= 2", "min": {"wis": 10}, "max_battles": 2},
		{"sprite": "skopt", "name": "Skopt", "hint": "Left alone, it coiled up",
				"needs": "None of the others"},
	]},
	"pibble": {"name": "Pibble", "species": "pibble", "into": [
		{"sprite": "steeli", "name": "Steeli", "hint": "Packs itself tighter",
				"needs": "HP >= 32, DEF >= 9", "min": {"hp": 32, "def": 9}},
		{"sprite": "shellter", "name": "Shellter", "hint": "Builds itself a wall",
				"needs": "DEF >= 10, INT >= 8", "min": {"def": 10, "int": 8}},
		{"sprite": "shroomie", "name": "Shroomie", "hint": "Gathers moss",
				"needs": "WIS >= 9, MP >= 14", "min": {"wis": 9, "mp": 14}},
		{"sprite": "gablino", "name": "Gablino", "hint": "Left at the side of the road",
				"needs": "None of the others"},
	]},
	"fluff": {"name": "Fluff", "species": "fluff", "into": [
		{"sprite": "luna", "name": "Luna", "hint": "Sleeps by day, glows by night",
				"needs": "WIS >= 9, MP >= 16, Petted >= 15 s", "min": {"wis": 9, "mp": 16}, "petted": 15.0},
		{"sprite": "teddy", "name": "Teddy", "hint": "Small, soft and quick to swing",
				"needs": "SPEED >= 9, ATK >= 7, Battles >= 2", "min": {"speed": 9, "atk": 7}, "battles": 2},
		{"sprite": "lopper", "name": "Lopper", "hint": "Keeps a level head",
				"needs": "HP >= 32, DEF >= 8", "min": {"hp": 32, "def": 8}},
		{"sprite": "sob", "name": "Sob", "hint": "Nobody came to play",
				"needs": "None of the others"},
	]},
	"egg": {"name": "Egg", "species": "egg", "into": [
		{"sprite": "meggstic", "name": "Meggstic", "hint": "Something in there is dreaming",
				"needs": "WIS >= 10, WIS IV >= 8, Battles <= 1", "min": {"wis": 10}, "min_iv": {"wis": 8}, "max_battles": 1},
		{"sprite": "croc", "name": "Croc", "hint": "Something in there bites",
				"needs": "ATK >= 8, SPEED >= 8, Battles >= 2", "min": {"atk": 8, "speed": 8}, "battles": 2},
		{"sprite": "helmer", "name": "Helmer", "hint": "Never quite leaves its shell",
				"needs": "HP >= 32, DEF >= 10", "min": {"hp": 32, "def": 10}},
		{"sprite": "gablino", "name": "Gablino", "hint": "Left to hatch alone",
				"needs": "None of the others"},
	]},
}


## What rookies grow into, keyed and laid out like TREES. A rookie with no tree is
## reincarnated instead. The neglect rookies have
## their dead end, and some others a common challenger that several of them share.
const ROOKIE_TREES := {
	"keewee": {"name": "Keewee", "species": "keewee", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 64, DEF >= 16", "min": {"hp": 64, "def": 16}},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 14, Battles >= 4", "min": {"atk": 14}, "battles": 4},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"helmer": {"name": "Helmer", "species": "helmer", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 62, DEF >= 15", "min": {"hp": 62, "def": 15}},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 10, DEF >= 15", "min": {"int": 10, "def": 15}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"steeli": {"name": "Steeli", "species": "steeli", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 64, DEF >= 16", "min": {"hp": 64, "def": 16}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"loko": {"name": "Loko", "species": "loko", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 16, SPEED >= 16, Battles >= 4", "min": {"atk": 16, "speed": 16}, "battles": 4},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "HP >= 54", "min": {"hp": 54}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"teddy": {"name": "Teddy", "species": "teddy", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 15, Battles >= 3", "min": {"atk": 15}, "battles": 3},
		{"sprite": "mach", "name": "Mach", "hint": "Faster than its shadow",
				"needs": "SPEED >= 17, SPEED IV >= 8", "min": {"speed": 17}, "min_iv": {"speed": 8}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"croc": {"name": "Croc", "species": "croc", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 16, SPEED >= 14, Battles >= 4", "min": {"atk": 16, "speed": 14}, "battles": 4},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "HP >= 56, DEF >= 13", "min": {"hp": 56, "def": 13}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"embereen": {"name": "Embereen", "species": "embereen", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 16, SPEED >= 15, Battles >= 3", "min": {"atk": 16, "speed": 15}, "battles": 3},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 17, INT IV >= 8", "min": {"int": 17}, "min_iv": {"int": 8}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"sealeon": {"name": "Sealeon", "species": "sealeon", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 16, MP >= 31", "min": {"wis": 16, "mp": 31}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 14, WIS >= 16", "min": {"int": 14, "wis": 16}},
		{"sprite": "mermaid", "name": "Mermaid", "hint": "Answers the tide",
				"needs": "HP >= 47, WIS >= 16, HP IV >= 8", "min": {"hp": 47, "wis": 16}, "min_iv": {"hp": 8}},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"meggstic": {"name": "Meggstic", "species": "meggstic", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 16, MP >= 35", "min": {"wis": 16, "mp": 35}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 13, Petted >= 15 s", "min": {"int": 13}, "petted": 15.0},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"maaph": {"name": "Maaph", "species": "maaph", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 14, MP >= 36", "min": {"wis": 14, "mp": 36}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 16, MP >= 36", "min": {"int": 16, "mp": 36}},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 17, SPEED >= 14, INT IV >= 8", "min": {"int": 17, "speed": 14}, "min_iv": {"int": 8}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"shroomie": {"name": "Shroomie", "species": "shroomie", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 16, MP >= 26", "min": {"wis": 16, "mp": 26}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 11, Battles >= 2", "min": {"int": 11}, "battles": 2},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"luna": {"name": "Luna", "species": "luna", "into": [
		{"sprite": "holy_snake", "name": "Holy Snake", "hint": "Has never raised a fang",
				"needs": "WIS >= 13, Never fought", "min": {"wis": 13}, "max_battles": 0},
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 16, MP >= 28", "min": {"wis": 16, "mp": 28}},
		{"sprite": "mermaid", "name": "Mermaid", "hint": "Answers the tide",
				"needs": "HP >= 50, DEF >= 14", "min": {"hp": 50, "def": 14}},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"sob": {"name": "Sob", "species": "sob", "into": [
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 11, DEF >= 10", "min": {"int": 11, "def": 10}},
	]},
	"chubby": {"name": "Chubby", "species": "chubby", "into": [
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"gablino": {"name": "Gablino", "species": "gablino", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 54, DEF >= 14", "min": {"hp": 54, "def": 14}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"skopt": {"name": "Skopt", "species": "skopt", "into": [
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"jadkin": {"name": "Jadkin", "species": "jadkin", "into": [
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 14, HP >= 51", "min": {"atk": 14, "hp": 51}},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 14, SPEED >= 13, INT IV >= 8", "min": {"int": 14, "speed": 13}, "min_iv": {"int": 8}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"lopper": {"name": "Lopper", "species": "lopper", "into": [
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 13, HP >= 57", "min": {"atk": 13, "hp": 57}},
		{"sprite": "prophecy", "name": "Calamdy", "hint": "Everything in equal measure",
				"needs": "ATK >= 11, DEF >= 11, INT >= 11, WIS >= 11, SPEED >= 10", "min": {"atk": 11, "def": 11, "int": 11, "wis": 11, "speed": 10}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"brainy": {"name": "Braindy", "species": "brainy", "into": [
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 16, MP >= 26", "min": {"int": 16, "mp": 26}},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "DEF >= 12, INT >= 16", "min": {"def": 12, "int": 16}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"shellter": {"name": "Shellter", "species": "shellter", "into": [
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 16, DEF >= 16", "min": {"int": 16, "def": 16}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
}


## What challengers grow into, the veterans (their stage is "master"). A challenger
## with no tree is reincarnated instead.
const CHALLENGER_TREES := {
	"bird_knight": {"name": "Bird Knight", "species": "bird_knight", "into": [
		{"sprite": "gold_ox", "name": "Gold Ox", "hint": "Heavy as a treasury",
				"needs": "ATK >= 16, DEF >= 21, Battles >= 5", "min": {"atk": 16, "def": 21}, "battles": 5},
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 16, DEF >= 21", "min": {"wis": 16, "def": 21}},
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 82, DEF >= 21", "min": {"hp": 82, "def": 21}},
	]},
	"drillop": {"name": "Drillop", "species": "drillop", "into": [
		{"sprite": "sand_bear", "name": "Sand Bear", "hint": "Rises from the dunes",
				"needs": "ATK >= 21, HP >= 86", "min": {"atk": 21, "hp": 86}},
		{"sprite": "gold_ox", "name": "Gold Ox", "hint": "Heavy as a treasury",
				"needs": "ATK >= 21, DEF >= 15", "min": {"atk": 21, "def": 15}},
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 86, DEF >= 15", "min": {"hp": 86, "def": 15}},
	]},
	"fire_dog": {"name": "Fire Dog", "species": "fire_dog", "into": [
		{"sprite": "twin_dog", "name": "Twin Dog", "hint": "Two heads run faster",
				"needs": "ATK >= 21, SPEED >= 21, Battles >= 5", "min": {"atk": 21, "speed": 21}, "battles": 5},
		{"sprite": "sand_bear", "name": "Sand Bear", "hint": "Rises from the dunes",
				"needs": "ATK >= 21, HP >= 64, Battles >= 4", "min": {"atk": 21, "hp": 64}, "battles": 4},
	]},
	"mach": {"name": "Mach", "species": "mach", "into": [
		{"sprite": "twin_dog", "name": "Twin Dog", "hint": "Two heads run faster",
				"needs": "ATK >= 18, SPEED >= 25, Battles >= 5", "min": {"atk": 18, "speed": 25}, "battles": 5},
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 13, SPEED >= 25", "min": {"int": 13, "speed": 25}},
		{"sprite": "needle_wyrm", "name": "Needle Wyrm", "hint": "Nothing but speed",
				"needs": "SPEED >= 26, SPEED IV >= 9", "min": {"speed": 26}, "min_iv": {"speed": 9}},
	]},
	"fire_cannonier": {"name": "Fire Cannonier", "species": "fire_cannonier", "into": [
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 20, SPEED >= 20", "min": {"int": 20, "speed": 20}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 21, MP >= 35, INT IV >= 9", "min": {"int": 21, "mp": 35}, "min_iv": {"int": 9}},
	]},
	"ice_mage": {"name": "Ice Mage", "species": "ice_mage", "into": [
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 21, SPEED >= 14", "min": {"int": 21, "speed": 14}},
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 16, MP >= 47", "min": {"wis": 16, "mp": 47}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 21, MP >= 47", "min": {"int": 21, "mp": 47}},
	]},
	"seraph": {"name": "Seraph", "species": "seraph", "into": [
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 21, MP >= 45", "min": {"wis": 21, "mp": 45}},
		{"sprite": "veil_spirit", "name": "Veil Spirit", "hint": "Cradles a quiet light",
				"needs": "WIS >= 22, HP >= 60, WIS IV >= 9", "min": {"wis": 22, "hp": 60}, "min_iv": {"wis": 9}},
	]},
	"holy_snake": {"name": "Holy Snake", "species": "holy_snake", "into": [
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 20, MP >= 45, Petted >= 20 s", "min": {"wis": 20, "mp": 45}, "petted": 20.0},
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 20, DEF >= 16", "min": {"wis": 20, "def": 16}},
		{"sprite": "sleeping_guardian", "name": "Sleeping Guardian", "hint": "So still that things grow on it",
				"needs": "WIS >= 19, Never fought", "min": {"wis": 19}, "max_battles": 0},
	]},
	"mermaid": {"name": "Mermaid", "species": "mermaid", "into": [
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 21, DEF >= 15", "min": {"wis": 21, "def": 15}},
		{"sprite": "veil_spirit", "name": "Veil Spirit", "hint": "Cradles a quiet light",
				"needs": "WIS >= 21, HP >= 84", "min": {"wis": 21, "hp": 84}},
	]},
	"brainoscope": {"name": "Brainoscope", "species": "brainoscope", "into": [
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 70, DEF >= 21", "min": {"hp": 70, "def": 21}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 20, MP >= 39", "min": {"int": 20, "mp": 39}},
	]},
	"abomination": {"name": "Abomination", "species": "abomination", "into": [
		{"sprite": "yaldabaoth", "name": "Yaldabaoth", "hint": "Nobody ever came for it",
				"needs": "None of the others"},
	]},
}


## What veterans grow into, the legends. Yaldabaoth grows into nothing.
const VETERAN_TREES := {
	"ferret": {"name": "Ferret", "species": "ferret", "into": [
		{"sprite": "temple_cat", "name": "Temple Cat", "hint": "The shrine has a keeper",
				"needs": "INT >= 38, SPEED >= 33, MP >= 40, INT IV >= 10, SPEED IV >= 8", "min": {"int": 38, "speed": 33, "mp": 40}, "min_iv": {"int": 10, "speed": 8}},
	]},
	"orrery": {"name": "Orrery", "species": "orrery", "into": [
		{"sprite": "temple_cat", "name": "Temple Cat", "hint": "The shrine has a keeper",
				"needs": "SPEED >= 29, MP >= 62, INT >= 28, SPEED IV >= 10, MP IV >= 8", "min": {"speed": 29, "mp": 62, "int": 28}, "min_iv": {"speed": 10, "mp": 8}},
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "INT >= 40, ATK >= 19, SPEED >= 17, INT IV >= 10, ATK IV >= 8", "min": {"int": 40, "atk": 19, "speed": 17}, "min_iv": {"int": 10, "atk": 8}},
	]},
	"gold_ox": {"name": "Gold Ox", "species": "gold_ox", "into": [
		{"sprite": "spirit_fox", "name": "Spirit Fox", "hint": "Metal that moves like mist",
				"needs": "DEF >= 38, INT >= 19, WIS >= 16, DEF IV >= 10, INT IV >= 8", "min": {"def": 38, "int": 19, "wis": 16}, "min_iv": {"def": 10, "int": 8}},
		{"sprite": "jackal_beast", "name": "Jackal Beast", "hint": "Rises in a red cloud",
				"needs": "ATK >= 38, HP >= 102, DEF >= 26, ATK IV >= 10, HP IV >= 8", "min": {"atk": 38, "hp": 102, "def": 26}, "min_iv": {"atk": 10, "hp": 8}},
	]},
	"bell_warden": {"name": "Bell Warden", "species": "bell_warden", "into": [
		{"sprite": "leaf_guardian", "name": "Leaf Guardian", "hint": "Sprouts beneath the ice",
				"needs": "WIS >= 29, HP >= 122, DEF >= 27, WIS IV >= 10, HP IV >= 8", "min": {"wis": 29, "hp": 122, "def": 27}, "min_iv": {"wis": 10, "hp": 8}},
		{"sprite": "spirit_fox", "name": "Spirit Fox", "hint": "Metal that moves like mist",
				"needs": "DEF >= 39, SPEED >= 19, INT >= 14, DEF IV >= 10, SPEED IV >= 8", "min": {"def": 39, "speed": 19, "int": 14}, "min_iv": {"def": 10, "speed": 8}},
	]},
	"veil_spirit": {"name": "Veil Spirit", "species": "veil_spirit", "into": [
		{"sprite": "leaf_guardian", "name": "Leaf Guardian", "hint": "Sprouts beneath the ice",
				"needs": "WIS >= 39, DEF >= 23, HP >= 102, WIS IV >= 10, DEF IV >= 8", "min": {"wis": 39, "def": 23, "hp": 102}, "min_iv": {"wis": 10, "def": 8}},
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "SPEED >= 28, HP >= 114, WIS >= 27, SPEED IV >= 10, HP IV >= 8", "min": {"speed": 28, "hp": 114, "wis": 27}, "min_iv": {"speed": 10, "hp": 8}},
	]},
	"sand_bear": {"name": "Sand Bear", "species": "sand_bear", "into": [
		{"sprite": "jackal_beast", "name": "Jackal Beast", "hint": "Rises in a red cloud",
				"needs": "HP >= 129, DEF >= 24, ATK >= 27, HP IV >= 10, DEF IV >= 8", "min": {"hp": 129, "def": 24, "atk": 27}, "min_iv": {"hp": 10, "def": 8}},
		{"sprite": "spirit_monk", "name": "Spirit Monk", "hint": "A thousand hands, one calm",
				"needs": "ATK >= 39, MP >= 34, WIS >= 15, ATK IV >= 10, MP IV >= 8", "min": {"atk": 39, "mp": 34, "wis": 15}, "min_iv": {"atk": 10, "mp": 8}},
	]},
	"twin_dog": {"name": "Twin Dog", "species": "twin_dog", "into": [
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "INT >= 29, ATK >= 32, SPEED >= 27, INT IV >= 10, ATK IV >= 8", "min": {"int": 29, "atk": 32, "speed": 27}, "min_iv": {"int": 10, "atk": 8}},
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "SPEED >= 39, WIS >= 21, HP >= 74, SPEED IV >= 10, WIS IV >= 8", "min": {"speed": 39, "wis": 21, "hp": 74}, "min_iv": {"speed": 10, "wis": 8}},
	]},
	"sleeping_guardian": {"name": "Sleeping Guardian", "species": "sleeping_guardian", "into": [
		{"sprite": "baboon", "name": "Baboon", "hint": "Old and wise, it mends",
				"needs": "WIS >= 41, DEF >= 28, MP >= 52, WIS IV >= 10, DEF IV >= 8, Never fought", "min": {"wis": 41, "def": 28, "mp": 52}, "min_iv": {"wis": 10, "def": 8}, "max_battles": 0},
	]},
	"snow_fox": {"name": "Snow Fox", "species": "snow_fox", "into": [
		{"sprite": "baboon", "name": "Baboon", "hint": "Old and wise, it mends",
				"needs": "WIS >= 39, MP >= 58, DEF >= 16, WIS IV >= 10, MP IV >= 8, Petted >= 30 s", "min": {"wis": 39, "mp": 58, "def": 16}, "min_iv": {"wis": 10, "mp": 8}, "petted": 30.0},
	]},
	"birdman": {"name": "Birdman", "species": "birdman", "into": [
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "WIS >= 37, HP >= 100, SPEED >= 15, WIS IV >= 10, HP IV >= 8", "min": {"wis": 37, "hp": 100, "speed": 15}, "min_iv": {"wis": 10, "hp": 8}},
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "DEF >= 38, INT >= 21, ATK >= 17, DEF IV >= 10, INT IV >= 8", "min": {"def": 38, "int": 21, "atk": 17}, "min_iv": {"def": 10, "int": 8}},
	]},
	"needle_wyrm": {"name": "Needle Wyrm", "species": "needle_wyrm", "into": [
		{"sprite": "serpent", "name": "Serpent", "hint": "Coils and will not let go",
				"needs": "SPEED >= 46, ATK >= 27, INT >= 15, SPEED IV >= 10, ATK IV >= 8", "min": {"speed": 46, "atk": 27, "int": 15}, "min_iv": {"speed": 10, "atk": 8}},
	]},
	"yaldabaoth": {"name": "Yaldabaoth", "species": "yaldabaoth", "into": [
		{"sprite": "serpent", "name": "Serpent", "hint": "Coils and will not let go",
				"needs": "INT >= 38, ATK >= 22, SPEED >= 18, INT IV >= 10, ATK IV >= 8", "min": {"int": 38, "atk": 22, "speed": 18}, "min_iv": {"int": 10, "atk": 8}},
	]},
}


## How Game.evolution_routes names growing from one monster into another.
static func route_key(from: String, to: String) -> String:
	return "%s>%s" % [from, to]


## Every tree there is, the babies' first.
static func all_trees() -> Dictionary:
	return TREES.merged(ROOKIE_TREES).merged(CHALLENGER_TREES).merged(VETERAN_TREES)


## What a sheet is and can grow into, {} if it grows into nothing.
static func tree_of(sprite: String) -> Dictionary:
	return TREES.get(sprite, ROOKIE_TREES.get(sprite, CHALLENGER_TREES.get(sprite,
			VETERAN_TREES.get(sprite, {}))))


## The baby a sheet belongs to: itself if it is one, or the one whose line leads to
## it. "" if it is in no tree. Of several babies it is the first in TREES, which is
## only a guess for a monster you did not raise: one you did keeps its own root.
static func root_of(sprite: String) -> String:
	if TREES.has(sprite):
		return sprite
	for root: String in TREES:
		for branch: Dictionary in TREES[root]["into"]:
			if branch["sprite"] == sprite:
				return root
	for rookie: String in ROOKIE_TREES:
		for branch: Dictionary in ROOKIE_TREES[rookie]["into"]:
			if branch["sprite"] == sprite:
				return root_of(rookie)
	for challenger: String in CHALLENGER_TREES:
		for branch: Dictionary in CHALLENGER_TREES[challenger]["into"]:
			if branch["sprite"] == sprite:
				return root_of(challenger)
	for veteran: String in VETERAN_TREES:
		for branch: Dictionary in VETERAN_TREES[veteran]["into"]:
			if branch["sprite"] == sprite:
				return root_of(veteran)
	return ""


## Whether this sheet grows into anything.
static func grows(sprite: String) -> bool:
	return not tree_of(sprite).is_empty()


## The legends, grown from veterans.
const LEGENDS: Array[String] = ["temple_cat", "spirit_fox", "leaf_guardian", "jackal_beast", "phoenix", "baboon", "serpent", "spirit_monk", "falcon_god"]


## The stage a sheet is at.
static func stage_of(sprite: String) -> String:
	if LEGENDS.has(sprite):
		return "legend"
	if TREES.has(sprite):
		return "baby"
	for entry: Dictionary in CHALLENGER_TREES.values():
		for branch: Dictionary in entry["into"]:
			if branch["sprite"] == sprite:
				return "master"
	for entry: Dictionary in ROOKIE_TREES.values():
		for branch: Dictionary in entry["into"]:
			if branch["sprite"] == sprite:
				return "challenger"
	return "rookie"


## The branch of a sheet's tree that this monster grows into now.
static func pick(sprite: String, monster: RaisedMonster) -> Dictionary:
	var branches: Array = tree_of(sprite)["into"]
	var fallback: Dictionary = {}
	var best_branch: Dictionary = {}
	var best_value := -INF
	var best_rest := 0.0
	var best_stat := ""
	var gains := monster.trained_gains()
	for branch: Dictionary in branches:
		if branch.has("max_battles") and not branch.has("min"):
			if monster.battles <= branch["max_battles"]:
				return branch
		elif branch.has("pure"):
			var next := -INF
			for stat: String in gains:
				if stat != branch["pure"]:
					next = maxf(next, gains[stat])
			if gains[branch["pure"]] - next >= RanchData.CLEAR_LEAD:
				return branch
		elif branch.has("min"):
			var ok: bool = monster.battles >= branch.get("battles", 0) and monster.battles <= branch.get("max_battles", 999999)
			ok = ok and monster.petted >= branch.get("petted", 0.0) and monster.petted <= branch.get("max_petted", INF)
			for stat: String in branch["min"]:
				ok = ok and monster.stats[stat] >= branch["min"][stat]
			for stat: String in branch.get("min_iv", {}):
				ok = ok and monster.iv.get(stat, 0) >= branch["min_iv"][stat]
			if ok:
				return branch
		elif branch.has("top"):
			var value := -INF
			var top_stat := ""
			for stat: String in branch["top"]:
				if gains[stat] > value:
					value = gains[stat]
					top_stat = stat
			if value > best_value:
				best_value = value
				best_branch = branch
				best_stat = top_stat
				best_rest = -INF
				for stat: String in gains:
					if not branch["top"].has(stat):
						best_rest = maxf(best_rest, gains[stat])
		else:
			fallback = branch
	if not fallback.is_empty() and best_branch.has("iv") and monster.iv.get(best_stat, 0) < best_branch["iv"]:
		return fallback
	if fallback.is_empty() or (not best_branch.is_empty() and best_value - best_rest >= RanchData.CLEAR_LEAD):
		return best_branch
	return fallback

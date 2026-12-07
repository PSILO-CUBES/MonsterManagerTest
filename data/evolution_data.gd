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
				"needs": "HP >= 70, DEF >= 19", "min": {"hp": 70, "def": 19}},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 17, Battles >= 4", "min": {"atk": 17}, "battles": 4},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"helmer": {"name": "Helmer", "species": "helmer", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 68, DEF >= 18", "min": {"hp": 68, "def": 18}},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 13, DEF >= 18", "min": {"int": 13, "def": 18}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"steeli": {"name": "Steeli", "species": "steeli", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 70, DEF >= 19", "min": {"hp": 70, "def": 19}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"loko": {"name": "Loko", "species": "loko", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 19, SPEED >= 19, Battles >= 4", "min": {"atk": 19, "speed": 19}, "battles": 4},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "HP >= 60", "min": {"hp": 60}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"teddy": {"name": "Teddy", "species": "teddy", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 18, Battles >= 3", "min": {"atk": 18}, "battles": 3},
		{"sprite": "mach", "name": "Mach", "hint": "Faster than its shadow",
				"needs": "SPEED >= 20, SPEED IV >= 8", "min": {"speed": 20}, "min_iv": {"speed": 8}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"croc": {"name": "Croc", "species": "croc", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 19, SPEED >= 17, Battles >= 4", "min": {"atk": 19, "speed": 17}, "battles": 4},
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "HP >= 62, DEF >= 16", "min": {"hp": 62, "def": 16}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"embereen": {"name": "Embereen", "species": "embereen", "into": [
		{"sprite": "fire_dog", "name": "Fire Dog", "hint": "Runs hot",
				"needs": "ATK >= 19, SPEED >= 18, Battles >= 3", "min": {"atk": 19, "speed": 18}, "battles": 3},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 20, INT IV >= 8", "min": {"int": 20}, "min_iv": {"int": 8}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"sealeon": {"name": "Sealeon", "species": "sealeon", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 19, MP >= 34", "min": {"wis": 19, "mp": 34}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 17, WIS >= 19", "min": {"int": 17, "wis": 19}},
		{"sprite": "mermaid", "name": "Mermaid", "hint": "Answers the tide",
				"needs": "HP >= 53, WIS >= 19, HP IV >= 8", "min": {"hp": 53, "wis": 19}, "min_iv": {"hp": 8}},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"meggstic": {"name": "Meggstic", "species": "meggstic", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 19, MP >= 38", "min": {"wis": 19, "mp": 38}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 16, Petted >= 15 s", "min": {"int": 16}, "petted": 15.0},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"maaph": {"name": "Maaph", "species": "maaph", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 17, MP >= 39", "min": {"wis": 17, "mp": 39}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 19, MP >= 39", "min": {"int": 19, "mp": 39}},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 20, SPEED >= 17, INT IV >= 8", "min": {"int": 20, "speed": 17}, "min_iv": {"int": 8}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"shroomie": {"name": "Shroomie", "species": "shroomie", "into": [
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 19, MP >= 29", "min": {"wis": 19, "mp": 29}},
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 14, Battles >= 2", "min": {"int": 14}, "battles": 2},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"luna": {"name": "Luna", "species": "luna", "into": [
		{"sprite": "holy_snake", "name": "Holy Snake", "hint": "Has never raised a fang",
				"needs": "WIS >= 15, Never fought", "min": {"wis": 15}, "max_battles": 0},
		{"sprite": "seraph", "name": "Seraph", "hint": "Looks up and sees further",
				"needs": "WIS >= 19, MP >= 31", "min": {"wis": 19, "mp": 31}},
		{"sprite": "mermaid", "name": "Mermaid", "hint": "Answers the tide",
				"needs": "HP >= 56, DEF >= 17", "min": {"hp": 56, "def": 17}},
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
	]},
	"sob": {"name": "Sob", "species": "sob", "into": [
		{"sprite": "mourner", "name": "Mourner", "hint": "The crying never stopped",
				"needs": "None of the others"},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 14, DEF >= 13", "min": {"int": 14, "def": 13}},
	]},
	"chubby": {"name": "Chubby", "species": "chubby", "into": [
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"gablino": {"name": "Gablino", "species": "gablino", "into": [
		{"sprite": "bird_knight", "name": "Bird Knight", "hint": "Stands guard",
				"needs": "HP >= 60, DEF >= 17", "min": {"hp": 60, "def": 17}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"skopt": {"name": "Skopt", "species": "skopt", "into": [
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"jadkin": {"name": "Jadkin", "species": "jadkin", "into": [
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 17, HP >= 57", "min": {"atk": 17, "hp": 57}},
		{"sprite": "fire_cannonier", "name": "Fire Cannonier", "hint": "Takes aim and ignites",
				"needs": "INT >= 17, SPEED >= 16, INT IV >= 8", "min": {"int": 17, "speed": 16}, "min_iv": {"int": 8}},
		{"sprite": "crasher", "name": "Crasher", "hint": "Nobody taught it better",
				"needs": "None of the others"},
	]},
	"lopper": {"name": "Lopper", "species": "lopper", "into": [
		{"sprite": "drillop", "name": "Drillop", "hint": "Digs in and keeps going",
				"needs": "ATK >= 16, HP >= 63", "min": {"atk": 16, "hp": 63}},
		{"sprite": "prophecy", "name": "Calamdy", "hint": "Everything in equal measure",
				"needs": "ATK >= 13, DEF >= 13, INT >= 13, WIS >= 13, SPEED >= 12", "min": {"atk": 13, "def": 13, "int": 13, "wis": 13, "speed": 12}},
		{"sprite": "snoobb", "name": "Snoobb", "hint": "Still waiting, still eating",
				"needs": "None of the others"},
	]},
	"brainy": {"name": "Braindy", "species": "brainy", "into": [
		{"sprite": "ice_mage", "name": "Ice Mage", "hint": "Studies something cold",
				"needs": "INT >= 19, MP >= 29", "min": {"int": 19, "mp": 29}},
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "DEF >= 15, INT >= 19", "min": {"def": 15, "int": 19}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
	"shellter": {"name": "Shellter", "species": "shellter", "into": [
		{"sprite": "brainoscope", "name": "Brainoscope", "hint": "Walls itself in thought",
				"needs": "INT >= 19, DEF >= 19", "min": {"int": 19, "def": 19}},
		{"sprite": "abomination", "name": "Abomination", "hint": "Left to twist further",
				"needs": "None of the others"},
	]},
}


## What challengers grow into, the veterans (their stage is "master"). A challenger
## with no tree is reincarnated instead.
const CHALLENGER_TREES := {
	"bird_knight": {"name": "Bird Knight", "species": "bird_knight", "into": [
		{"sprite": "gold_ox", "name": "Gold Ox", "hint": "Heavy as a treasury",
				"needs": "ATK >= 20, DEF >= 25, Battles >= 5", "min": {"atk": 20, "def": 25}, "battles": 5},
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 20, DEF >= 25", "min": {"wis": 20, "def": 25}},
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 91, DEF >= 25", "min": {"hp": 91, "def": 25}},
	]},
	"drillop": {"name": "Drillop", "species": "drillop", "into": [
		{"sprite": "sand_bear", "name": "Sand Bear", "hint": "Rises from the dunes",
				"needs": "ATK >= 25, HP >= 95", "min": {"atk": 25, "hp": 95}},
		{"sprite": "gold_ox", "name": "Gold Ox", "hint": "Heavy as a treasury",
				"needs": "ATK >= 25, DEF >= 19", "min": {"atk": 25, "def": 19}},
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 95, DEF >= 19", "min": {"hp": 95, "def": 19}},
	]},
	"fire_dog": {"name": "Fire Dog", "species": "fire_dog", "into": [
		{"sprite": "twin_dog", "name": "Twin Dog", "hint": "Two heads run faster",
				"needs": "ATK >= 25, SPEED >= 25, Battles >= 5", "min": {"atk": 25, "speed": 25}, "battles": 5},
		{"sprite": "sand_bear", "name": "Sand Bear", "hint": "Rises from the dunes",
				"needs": "ATK >= 25, HP >= 73, Battles >= 4", "min": {"atk": 25, "hp": 73}, "battles": 4},
	]},
	"mach": {"name": "Mach", "species": "mach", "into": [
		{"sprite": "twin_dog", "name": "Twin Dog", "hint": "Two heads run faster",
				"needs": "ATK >= 22, SPEED >= 29, Battles >= 5", "min": {"atk": 22, "speed": 29}, "battles": 5},
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 17, SPEED >= 29", "min": {"int": 17, "speed": 29}},
		{"sprite": "needle_wyrm", "name": "Needle Wyrm", "hint": "Nothing but speed",
				"needs": "SPEED >= 30, SPEED IV >= 9", "min": {"speed": 30}, "min_iv": {"speed": 9}},
	]},
	"fire_cannonier": {"name": "Fire Cannonier", "species": "fire_cannonier", "into": [
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 24, SPEED >= 24", "min": {"int": 24, "speed": 24}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 25, MP >= 39, INT IV >= 9", "min": {"int": 25, "mp": 39}, "min_iv": {"int": 9}},
	]},
	"ice_mage": {"name": "Ice Mage", "species": "ice_mage", "into": [
		{"sprite": "ferret", "name": "Ferret", "hint": "Crackles when it thinks",
				"needs": "INT >= 25, SPEED >= 18", "min": {"int": 25, "speed": 18}},
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 20, MP >= 51", "min": {"wis": 20, "mp": 51}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 25, MP >= 51", "min": {"int": 25, "mp": 51}},
	]},
	"seraph": {"name": "Seraph", "species": "seraph", "into": [
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 25, MP >= 49", "min": {"wis": 25, "mp": 49}},
		{"sprite": "veil_spirit", "name": "Veil Spirit", "hint": "Cradles a quiet light",
				"needs": "WIS >= 26, HP >= 69, WIS IV >= 9", "min": {"wis": 26, "hp": 69}, "min_iv": {"wis": 9}},
	]},
	"holy_snake": {"name": "Holy Snake", "species": "holy_snake", "into": [
		{"sprite": "snow_fox", "name": "Snow Fox", "hint": "Frost gathers around it",
				"needs": "WIS >= 24, MP >= 49, Petted >= 20 s", "min": {"wis": 24, "mp": 49}, "petted": 20.0},
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 24, DEF >= 20", "min": {"wis": 24, "def": 20}},
		{"sprite": "sleeping_guardian", "name": "Sleeping Guardian", "hint": "So still that things grow on it",
				"needs": "WIS >= 22, Never fought", "min": {"wis": 22}, "max_battles": 0},
	]},
	"mermaid": {"name": "Mermaid", "species": "mermaid", "into": [
		{"sprite": "birdman", "name": "Birdman", "hint": "Carries a weight with care",
				"needs": "WIS >= 25, DEF >= 19", "min": {"wis": 25, "def": 19}},
		{"sprite": "veil_spirit", "name": "Veil Spirit", "hint": "Cradles a quiet light",
				"needs": "WIS >= 25, HP >= 93", "min": {"wis": 25, "hp": 93}},
	]},
	"brainoscope": {"name": "Brainoscope", "species": "brainoscope", "into": [
		{"sprite": "bell_warden", "name": "Bell Warden", "hint": "Tolls, and does not budge",
				"needs": "HP >= 79, DEF >= 25", "min": {"hp": 79, "def": 25}},
		{"sprite": "orrery", "name": "Orrery", "hint": "Thoughts in orbit",
				"needs": "INT >= 24, MP >= 43", "min": {"int": 24, "mp": 43}},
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
				"needs": "INT >= 48, SPEED >= 41, MP >= 46, INT IV >= 12, SPEED IV >= 10", "min": {"int": 48, "speed": 41, "mp": 46}, "min_iv": {"int": 12, "speed": 10}},
	]},
	"orrery": {"name": "Orrery", "species": "orrery", "into": [
		{"sprite": "temple_cat", "name": "Temple Cat", "hint": "The shrine has a keeper",
				"needs": "SPEED >= 39, MP >= 70, INT >= 34, SPEED IV >= 12, MP IV >= 10", "min": {"speed": 39, "mp": 70, "int": 34}, "min_iv": {"speed": 12, "mp": 10}},
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "INT >= 50, ATK >= 27, SPEED >= 23, INT IV >= 12, ATK IV >= 10", "min": {"int": 50, "atk": 27, "speed": 23}, "min_iv": {"int": 12, "atk": 10}},
	]},
	"gold_ox": {"name": "Gold Ox", "species": "gold_ox", "into": [
		{"sprite": "spirit_fox", "name": "Spirit Fox", "hint": "Metal that moves like mist",
				"needs": "DEF >= 48, INT >= 27, WIS >= 22, DEF IV >= 12, INT IV >= 10", "min": {"def": 48, "int": 27, "wis": 22}, "min_iv": {"def": 12, "int": 10}},
		{"sprite": "jackal_beast", "name": "Jackal Beast", "hint": "Rises in a red cloud",
				"needs": "ATK >= 48, HP >= 120, DEF >= 32, ATK IV >= 12, HP IV >= 10", "min": {"atk": 48, "hp": 120, "def": 32}, "min_iv": {"atk": 12, "hp": 10}},
	]},
	"bell_warden": {"name": "Bell Warden", "species": "bell_warden", "into": [
		{"sprite": "leaf_guardian", "name": "Leaf Guardian", "hint": "Sprouts beneath the ice",
				"needs": "WIS >= 39, HP >= 140, DEF >= 33, WIS IV >= 12, HP IV >= 10", "min": {"wis": 39, "hp": 140, "def": 33}, "min_iv": {"wis": 12, "hp": 10}},
		{"sprite": "spirit_fox", "name": "Spirit Fox", "hint": "Metal that moves like mist",
				"needs": "DEF >= 49, SPEED >= 27, INT >= 20, DEF IV >= 12, SPEED IV >= 10", "min": {"def": 49, "speed": 27, "int": 20}, "min_iv": {"def": 12, "speed": 10}},
	]},
	"veil_spirit": {"name": "Veil Spirit", "species": "veil_spirit", "into": [
		{"sprite": "leaf_guardian", "name": "Leaf Guardian", "hint": "Sprouts beneath the ice",
				"needs": "WIS >= 49, DEF >= 31, HP >= 114, WIS IV >= 12, DEF IV >= 10", "min": {"wis": 49, "def": 31, "hp": 114}, "min_iv": {"wis": 12, "def": 10}},
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "SPEED >= 38, HP >= 132, WIS >= 33, SPEED IV >= 12, HP IV >= 10", "min": {"speed": 38, "hp": 132, "wis": 33}, "min_iv": {"speed": 12, "hp": 10}},
	]},
	"sand_bear": {"name": "Sand Bear", "species": "sand_bear", "into": [
		{"sprite": "jackal_beast", "name": "Jackal Beast", "hint": "Rises in a red cloud",
				"needs": "HP >= 149, DEF >= 32, ATK >= 33, HP IV >= 12, DEF IV >= 10", "min": {"hp": 149, "def": 32, "atk": 33}, "min_iv": {"hp": 12, "def": 10}},
		{"sprite": "spirit_monk", "name": "Spirit Monk", "hint": "A thousand hands, one calm",
				"needs": "ATK >= 49, MP >= 42, WIS >= 21, ATK IV >= 12, MP IV >= 10", "min": {"atk": 49, "mp": 42, "wis": 21}, "min_iv": {"atk": 12, "mp": 10}},
	]},
	"twin_dog": {"name": "Twin Dog", "species": "twin_dog", "into": [
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "INT >= 39, ATK >= 40, SPEED >= 33, INT IV >= 12, ATK IV >= 10", "min": {"int": 39, "atk": 40, "speed": 33}, "min_iv": {"int": 12, "atk": 10}},
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "SPEED >= 49, WIS >= 29, HP >= 86, SPEED IV >= 12, WIS IV >= 10", "min": {"speed": 49, "wis": 29, "hp": 86}, "min_iv": {"speed": 12, "wis": 10}},
	]},
	"sleeping_guardian": {"name": "Sleeping Guardian", "species": "sleeping_guardian", "into": [
		{"sprite": "baboon", "name": "Baboon", "hint": "Old and wise, it mends",
				"needs": "WIS >= 51, DEF >= 36, MP >= 58, WIS IV >= 12, DEF IV >= 10, Never fought", "min": {"wis": 51, "def": 36, "mp": 58}, "min_iv": {"wis": 12, "def": 10}, "max_battles": 0},
	]},
	"snow_fox": {"name": "Snow Fox", "species": "snow_fox", "into": [
		{"sprite": "baboon", "name": "Baboon", "hint": "Old and wise, it mends",
				"needs": "WIS >= 49, MP >= 66, DEF >= 22, WIS IV >= 12, MP IV >= 10, Petted >= 30 s", "min": {"wis": 49, "mp": 66, "def": 22}, "min_iv": {"wis": 12, "mp": 10}, "petted": 30.0},
	]},
	"birdman": {"name": "Birdman", "species": "birdman", "into": [
		{"sprite": "falcon_god", "name": "Falcon God", "hint": "The sky bows to it",
				"needs": "WIS >= 47, HP >= 118, SPEED >= 21, WIS IV >= 12, HP IV >= 10", "min": {"wis": 47, "hp": 118, "speed": 21}, "min_iv": {"wis": 12, "hp": 10}},
		{"sprite": "phoenix", "name": "Phoenix", "hint": "Too hot to stay down",
				"needs": "DEF >= 48, INT >= 29, ATK >= 23, DEF IV >= 12, INT IV >= 10", "min": {"def": 48, "int": 29, "atk": 23}, "min_iv": {"def": 12, "int": 10}},
	]},
	"needle_wyrm": {"name": "Needle Wyrm", "species": "needle_wyrm", "into": [
		{"sprite": "serpent", "name": "Serpent", "hint": "Coils and will not let go",
				"needs": "SPEED >= 56, ATK >= 35, INT >= 21, SPEED IV >= 12, ATK IV >= 10", "min": {"speed": 56, "atk": 35, "int": 21}, "min_iv": {"speed": 12, "atk": 10}},
	]},
	"yaldabaoth": {"name": "Yaldabaoth", "species": "yaldabaoth", "into": [
		{"sprite": "serpent", "name": "Serpent", "hint": "Coils and will not let go",
				"needs": "INT >= 48, ATK >= 30, SPEED >= 24, INT IV >= 12, ATK IV >= 10", "min": {"int": 48, "atk": 30, "speed": 24}, "min_iv": {"int": 12, "atk": 10}},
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

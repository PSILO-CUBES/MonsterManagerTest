class_name ThemeData
extends RefCounted
## What a kind of place is like, whoever uses it: a hunting ground (the "biome" of
## its entry in HuntData), a battle arena or the hub island.

## One entry = one theme.
##   look     the colours of its ground and its props, a key of ThemeLooks.LOOKS.
##   wind     how hard it blows there, times Wind.GUST and Wind.BREEZE
##   weather  what is in the air, a key of Wind.WEATHER
##   amount   how many of those are on screen at the ranch's normal zoom
##   sky      the colour at the top of the sky and at the bottom
##   stars    whether they show by day too
##   paving   the colour of the hub's platform, grey stone without it
##   fairies  the colours of the little lights that wander about, if it has them
const THEMES := {
	"sky_garden": {"look": "grass", "wind": 1.0, "weather": "leaves", "amount": 14,
			"sky": ["4a9ee0", "c8ecf8"]},
	"plains": {"look": "plains", "wind": 1.1, "weather": "leaves", "amount": 10,
			"sky": ["5ab4e8", "f8ecc0"], "paving": "d2b878"},
	"forest": {"look": "forest", "wind": 0.6, "weather": "green_leaves", "amount": 22,
			"sky": ["2f6f6a", "b8dcae"], "paving": "8a9a72"},
	"desert": {"look": "sand", "wind": 1.4, "weather": "sand", "amount": 70,
			"sky": ["d8885a", "fbe3b0"], "paving": "d89c6c"},
	"volcano": {"look": "volcano", "wind": 0.5, "weather": "embers", "amount": 30,
			"sky": ["2a1018", "c8542a"], "paving": "5c4c54"},
	"swamp": {"look": "swamp", "wind": 1.1, "weather": "rain", "amount": 110,
			"sky": ["3c4a44", "98a882"], "paving": "7a7450"},
	"snow": {"look": "snow", "wind": 1.4, "weather": "snow", "amount": 80,
			"sky": ["7c9cc8", "eaf2fc"], "paving": "c4d8f0"},
	"caverns": {"look": "caverns", "wind": 0.1, "weather": "dust", "amount": 12,
			"sky": ["0c0a18", "2c2648"], "stars": true, "paving": "5a6a8c"},
	"canyon": {"look": "canyon", "wind": 1.6, "weather": "sand", "amount": 40,
			"sky": ["3f86c8", "f4c090"], "paving": "c07858"},
	"mountain": {"look": "mountain", "wind": 1.3, "weather": "snow", "amount": 24,
			"sky": ["3868a8", "c0d4e4"], "paving": "908878"},
	"spring": {"look": "spring", "wind": 0.9, "weather": "motes", "amount": 36,
			"sky": ["101440", "485ca0"], "stars": true, "paving": "7c8cc4",
			"fairies": ["c8fff4", "7cf0e0", "fbf2a0"]},
	"logging": {"look": "logging", "wind": 0.7, "weather": "green_leaves", "amount": 18,
			"sky": ["62a8d0", "e4ecc8"], "paving": "a8784e"},
	"pass": {"look": "pass", "wind": 0.9, "weather": "sand", "amount": 22,
			"sky": ["606878", "bcc0c4"], "paving": "7c7c84"},
	"library": {"look": "library", "wind": 0.1, "weather": "pages", "amount": 14,
			"sky": ["120c20", "443458"], "stars": true, "paving": "6a5474",
			"fairies": ["d08cff", "a8e0ff", "ffeaa0"]},
	"shrine": {"look": "shrine", "wind": 0.8, "weather": "petals", "amount": 34,
			"sky": ["b06a98", "fbd8c8"], "paving": "b87068",
			"fairies": ["fcdce8", "ffeaa0", "f4b8d0"]},
}

## The themes the hub island and the battle arena can be dressed in, and their names.
const SKINS := {"sky_garden": "Garden", "plains": "Plains", "forest": "Forest", "desert": "Desert",
		"swamp": "Swamp", "caverns": "Caverns", "volcano": "Volcano", "snow": "Snow",
		"canyon": "Canyon", "mountain": "Mountain", "spring": "Moon Spring", "logging": "Logging",
		"pass": "Rockfall", "library": "Library", "shrine": "Shrine"}
## What the hub island's skins cost in gems. The free ones are yours from the start.
const SKIN_PRICES := {"sky_garden": 0, "plains": 100, "forest": 100, "desert": 100,
		"swamp": 100, "caverns": 100, "volcano": 100, "snow": 100,
		"canyon": 150, "mountain": 150, "spring": 150, "logging": 150,
		"pass": 150, "library": 150, "shrine": 150}


## The next skin after one, going round.
static func next_skin(theme_id: String) -> String:
	var ids := SKINS.keys()
	return ids[(ids.find(theme_id) + 1) % ids.size()]

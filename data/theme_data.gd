class_name ThemeData
extends RefCounted
## What a kind of place is like, whoever uses it: a hunting ground (the "biome" of
## its entry in HuntData), a battle arena or the hub island.

## One entry = one theme.
##   look     the colours of its ground and its props, a key of ThemeLooks.LOOKS.
##            Forest, volcano, swamp and snow borrow the grass until they have theirs
##   wind     how hard it blows there, times Wind.GUST and Wind.BREEZE
##   weather  what is in the air, a key of Wind.WEATHER
##   amount   how many of those are on screen at the ranch's normal zoom
const THEMES := {
	"sky_garden": {"look": "grass", "wind": 1.0, "weather": "leaves", "amount": 14},
	"plains": {"look": "grass", "wind": 1.1, "weather": "leaves", "amount": 10},
	"forest": {"look": "grass", "wind": 0.6, "weather": "green_leaves", "amount": 22},
	"desert": {"look": "sand", "wind": 1.4, "weather": "sand", "amount": 70},
	"volcano": {"look": "grass", "wind": 0.5, "weather": "embers", "amount": 30},
	"swamp": {"look": "grass", "wind": 0.4, "weather": "rain", "amount": 110},
	"snow": {"look": "grass", "wind": 0.8, "weather": "snow", "amount": 80},
}

## The themes the hub island and the battle arena can be dressed in, and their names.
const SKINS := {"sky_garden": "Garden", "desert": "Desert"}
## What the hub island's skins cost in gems. The free ones are yours from the start.
const SKIN_PRICES := {"sky_garden": 0, "desert": 100}


## The next skin after one, going round.
static func next_skin(theme_id: String) -> String:
	var ids := SKINS.keys()
	return ids[(ids.find(theme_id) + 1) % ids.size()]

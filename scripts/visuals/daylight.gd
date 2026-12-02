class_name Daylight
extends CanvasModulate
## Colours a place by the time of day. Add one to every place; the sky and the
## lamps go by the same clock. What is on a layer of its own, such as the buttons,
## keeps its colours.

## How far through the day (0 to 1) and the colour everything is tinted with then.
## It blends from one to the next, and from the last back to the first. Lower
## numbers at night make it darker.
const SHADES := [
	[0.0, Color(0.95, 0.85, 0.86)],
	[0.08, Color(1.0, 1.0, 1.0)],
	[0.5, Color(1.0, 1.0, 1.0)],
	[0.62, Color(1.0, 0.88, 0.76)],
	[0.7, Color(0.83, 0.68, 0.76)],
	[0.78, Color(0.62, 0.64, 0.82)],
	[0.94, Color(0.62, 0.64, 0.82)],
]
## When it gets dark, from the first sign to full night, and light again.
const DUSK := Vector2(0.64, 0.78)
const DAWN := Vector2(0.94, 1.0)


func _ready() -> void:
	color = shade()


func _process(_delta: float) -> void:
	color = shade()


## How far through the day it is, 0 to 1.
static func time() -> float:
	return fposmod(Game.ranch_seconds / RanchData.DAY_SECONDS, 1.0)


## The colour everything is tinted with now.
static func shade() -> Color:
	var now := time()
	for i in SHADES.size():
		var next: Array = SHADES[(i + 1) % SHADES.size()]
		var until: float = next[0] if i + 1 < SHADES.size() else 1.0
		if now <= until:
			var from: float = SHADES[i][0]
			return SHADES[i][1].lerp(next[1], (now - from) / (until - from))
	return SHADES[0][1]


## 0 by day, 1 in the middle of the night.
static func darkness() -> float:
	return smoothstep(DUSK.x, DUSK.y, time()) * (1.0 - smoothstep(DAWN.x, DAWN.y, time()))

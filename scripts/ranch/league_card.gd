extends Button
## One of the league's two choices: a medal for the qualification, a trophy for the
## championship, its name, and whether there is a fight to take.

## How big a square of the icon is on screen.
const BLOCK := 10.0
const COLORS := {
	"r": Color("c0392b"), "b": Color("3767b0"),
	"g": Color("f0c030"), "d": Color("c08a1c"), "l": Color("ffe58a"),
	"w": Color("8a5a34"),
}
const MEDAL: Array[String] = [
	"..rrr....bbb..",
	"..rrr....bbb..",
	"...rrr..bbb...",
	"....rrrbbb....",
	".....rrbb.....",
	"....gggggg....",
	"...gllggggd...",
	"..glggllgggd..",
	"..glgllllggd..",
	"..gggllllggd..",
	"..ggglgglggd..",
	"...gggggggd...",
	"....dddddd....",
]
const TROPHY: Array[String] = [
	"..gggggggggg..",
	"ggglgggggggddd",
	"g.glgggggggd.d",
	"g.glgggggggd.d",
	"gg.lggggggd.dd",
	".ggglgggggddd.",
	"....lggggd....",
	".....gggd.....",
	"......gd......",
	"......gd......",
	"....ggggdd....",
	"...wwwwwwww...",
	"...wwwwwwww...",
]

var title := ""
var icon_rows: Array[String] = []
## Why there is no fight to take, "" if there is one.
var refusal := ""


func _init(name_of := "", rows: Array[String] = [], why := "") -> void:
	title = name_of
	icon_rows = rows
	refusal = why
	disabled = why != ""
	custom_minimum_size = Vector2(420.0, 330.0)
	focus_mode = Control.FOCUS_NONE
	theme_type_variation = "StationCard"


func _draw() -> void:
	var middle := size.x / 2.0
	var corner := Vector2(middle - icon_rows[0].length() * BLOCK / 2.0, 40.0)
	for y in icon_rows.size():
		for x in icon_rows[y].length():
			if not COLORS.has(icon_rows[y][x]):
				continue
			var color: Color = COLORS[icon_rows[y][x]]
			# Drained of colour while there is nothing to take.
			if disabled:
				color = Color(color.get_luminance(), color.get_luminance(), color.get_luminance(), 0.75)
			draw_rect(Rect2(corner + Vector2(x, y) * BLOCK, Vector2(BLOCK, BLOCK)), color)
	RanchArt.text(self, title, Vector2(middle, 222.0), RanchArt.BIG, RanchArt.INK)
	RanchArt.text(self, "Ready!" if refusal == "" else refusal, Vector2(middle, 266.0),
			RanchArt.SMALL, RanchArt.ACCENT if refusal == "" else RanchArt.INK)

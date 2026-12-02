class_name ModuleKey
extends RefCounted
## Draws a module: a key with a metal plug on its left end and a little screen.

## In art pixels, plug and all; the plug is the first PLUG of them.
const SIZE := Vector2(54.0, 18.0)
const PLUG := 11.0
const METAL := Color("cbdbfc")
const METAL_DARK := Color("847e87")
const SCREEN := Color("1f2a38")


## Its top left corner goes at `at`, each art pixel `px` wide.
static func paint(canvas: CanvasItem, id: String, at: Vector2, px: int) -> void:
	var module: Dictionary = ModuleData.MODULES[id]
	var color: Color = ModuleData.TYPES[module["type"]]["color"]
	var dot := func(x: float, y: float, w: float, h: float, fill: Color) -> void:
		canvas.draw_rect(Rect2(at + Vector2(x, y) * px, Vector2(w, h) * px), fill)
	# The plug, with its two holes.
	dot.call(0, 4, PLUG, 10, METAL_DARK)
	dot.call(0, 4, PLUG, 8, METAL)
	dot.call(0, 4, PLUG, 1, Color.WHITE)
	dot.call(4, 6, 2, 2, RanchArt.INK)
	dot.call(4, 10, 2, 2, RanchArt.INK)
	# The body, its corners clipped, lit from above.
	dot.call(PLUG, 1, SIZE.x - PLUG - 1, 16, color.darkened(0.45))
	dot.call(PLUG + 1, 0, SIZE.x - PLUG - 3, 18, color.darkened(0.45))
	dot.call(PLUG + 1, 1, SIZE.x - PLUG - 3, 13, color)
	dot.call(PLUG + 1, 1, SIZE.x - PLUG - 3, 2, color.lightened(0.4))
	# The grip at the far end.
	for i in 3:
		dot.call(SIZE.x - 11 + i * 3, 5, 1, 7, color.darkened(0.45))
	# The screen and what is on it.
	dot.call(PLUG + 5, 3, 21, 11, color.darkened(0.45))
	dot.call(PLUG + 6, 4, 19, 9, SCREEN)
	for y in module["picture"].size():
		var row: String = module["picture"][y]
		for x in row.length():
			if row[x] == "#":
				dot.call(PLUG + 11 + x, 5 + y, 1, 1, color.lightened(0.6))

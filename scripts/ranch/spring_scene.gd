class_name SpringScene
extends RefCounted
## Moonlit Spring: a glade at night, a moon over the trees, ponds that hold its light, and
## drifting lights and glowing standing stones over the path. See TripArt for `s`.

const TOP := 262.0
const GLOW := Color("7ad8ff")


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	TripArt.gradient(canvas, Rect2(f.position.x, f.position.y, f.size.x, TOP - f.position.y), Color("080c2a"), Color("2c3070"), 18)
	for i in 70:
		var star := Vector2(f.position.x + (i * 173) % int(f.size.x), f.position.y + 8.0 + (i * 71) % 130)
		var twinkle := 0.5 + 0.5 * sin(t * 2.0 + i * 1.7)
		canvas.draw_rect(Rect2(snappedf(star.x, 3.0), snappedf(star.y, 3.0), 3.0 if i % 4 else 6.0, 3.0), Color(1.0, 1.0, 0.9, 0.35 + 0.55 * twinkle))
	TripArt.glow(canvas, Vector2(930.0, 178.0), 90.0, Color(0.9, 0.9, 0.7, 0.7))
	canvas.draw_circle(Vector2(930.0, 178.0), 36.0, Color("f6f2d2"))
	canvas.draw_circle(Vector2(918.0, 170.0), 9.0, Color("dcd8b4"))
	canvas.draw_circle(Vector2(944.0, 190.0), 6.0, Color("dcd8b4"))
	TripArt.gradient(canvas, Rect2(f.position.x, TOP, f.size.x, f.end.y - TOP), Color("1f4256"), Color("0f2c3c"), 14)
	TripArt.specks(canvas, Rect2(f.position.x, TOP + 6.0, f.size.x, f.end.y - TOP - 6.0), [Color("2c6a62"), Color("3a8a78"), Color("15354a"), Color("5a9ac0")], 300, 8)
	# A dark line of trees.
	for i in 20:
		TripArt.prop(canvas, "props/tree", Vector2(f.position.x + 20.0 + i * 62.0, 268.0 + (i % 3) * 8.0), Color(0.26, 0.32, 0.52), Color(0.0, 0.0, 0.1, 0.3))
	_pond(canvas, Vector2(215.0, 340.0), 100.0, 30.0, t)
	_pond(canvas, Vector2(1055.0, 350.0), 90.0, 28.0, t)
	TripArt.trail(canvas, Color("2f6272"), Color("1e4656"))
	for flower: Array in [[140.0, 298.0], [330.0, 306.0], [300.0, 470.0], [110.0, 476.0], [1000.0, 300.0], [1150.0, 470.0], [905.0, 478.0]]:
		TripArt.prop(canvas, "props/flowers", Vector2(flower[0], flower[1]), Color(0.6, 0.8, 1.2))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"runes":
				for k in 3:
					TripArt.rune_stone(canvas, Vector2(x - 66.0 + k * 66.0, 386.0), t, GLOW, k + i)
			"orbs":
				TripArt.orbs(canvas, x, t, Color("8af0ff"), s["passed"][i])
	TripArt.flag(canvas, s["goal"], t, Color("8a6af0"))
	TripArt.monster_shadow(canvas, s, Color(0.0, 0.0, 0.1, 0.4))
	TripArt.vignette(canvas, Color(0.0, 0.0, 0.1))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	# Fireflies.
	for i in 22:
		var x := 90.0 + fposmod(i * 97.0 + sin(t * 0.6 + i) * 40.0, 1100.0)
		var y := 260.0 + fposmod(i * 53.0 + cos(t * 0.5 + i * 2.0) * 30.0, 220.0)
		var blink := 0.4 + 0.6 * sin(t * 2.5 + i * 1.3)
		TripArt.glow(canvas, Vector2(x, y), 9.0, Color(0.9, 1.0, 0.5, blink))
		canvas.draw_rect(Rect2(snappedf(x, 3.0), snappedf(y, 3.0), 3.0, 3.0), Color(1.0, 1.0, 0.8, blink))
	# Mist along the ground.
	for i in 3:
		var drift := fposmod(t * 12.0 + i * 400.0, 1500.0) - 200.0
		TripArt.ellipse(canvas, Vector2(drift, 452.0 + i * 8.0), 240.0, 14.0, Color(0.6, 0.8, 1.0, 0.07))


static func _pond(canvas: CanvasItem, c: Vector2, rx: float, ry: float, t: float) -> void:
	TripArt.ellipse(canvas, c, rx + 8.0, ry + 4.0, Color("2a6a8a"))
	TripArt.ellipse(canvas, c, rx, ry, Color("183c78"))
	TripArt.ellipse(canvas, c + Vector2(0.0, 3.0), rx * 0.8, ry * 0.7, Color("21488e"))
	for k in 6:
		var w := 14.0 + (k % 3) * 8.0 + sin(t * 2.0 + k) * 3.0
		canvas.draw_rect(Rect2(snappedf(c.x + 40.0 + sin(k) * 14.0 - w / 2.0, 3.0), snappedf(c.y - 14.0 + k * 5.0, 3.0), w, 3.0), Color(0.95, 0.95, 0.75, 0.5))
	TripArt.prop(canvas, "props/lilypad", c + Vector2(-50.0, 10.0), Color(0.7, 1.0, 0.9), Color(0.0, 0.0, 0.0, 0.0))
	TripArt.prop(canvas, "props/lilypad", c + Vector2(10.0, 16.0), Color(0.7, 1.0, 0.9), Color(0.0, 0.0, 0.0, 0.0))
	TripArt.prop(canvas, "props/reeds", c + Vector2(rx - 6.0, 4.0), Color(0.6, 0.9, 1.0))

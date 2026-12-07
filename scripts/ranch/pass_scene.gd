class_name PassScene
extends RefCounted
## Rockfall Pass: a narrow gap between grey cliffs where boulders and timbers come down onto
## the path. See TripArt for `s`.

const TOP := 244.0
const TONES: Array[Color] = [Color("8a8a98"), Color("7a7a8a"), Color("6a6a7c"), Color("9a9aa8")]


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	TripArt.gradient(canvas, f, Color("a8b8d0"), Color("d8e0ec"), 10)
	# The cliff, in blocky bands of grey rock, higher at the sides.
	for i in int(f.size.x / 12.0) + 1:
		var x := f.position.x + i * 12.0
		var edge := absf(float(i) - 48.0) / 48.0
		var top := snappedf(122.0 + (1.0 - edge) * 26.0 + sin(i * 0.9) * 6.0, 3.0)
		var y := top
		var row := 0
		while y < TOP:
			var tone := (row + (i / 4) * 2) % TONES.size()
			var height := minf(6.0 + ((i + row) % 3) * 3.0, TOP - y)
			canvas.draw_rect(Rect2(x, y, minf(12.0, f.end.x - x), height), TONES[tone])
			y += height
			row += 1
		canvas.draw_rect(Rect2(x, top, minf(12.0, f.end.x - x), 3.0), Color("c8c8d6"))
		if i % 6 == 2:
			canvas.draw_rect(Rect2(x + 3.0, top + 6.0, 3.0, TOP - top - 12.0), Color(0.15, 0.15, 0.25, 0.35))
	for i in 6:
		canvas.draw_rect(Rect2(f.position.x, TOP - (i + 1) * 4.0, f.size.x, 4.0), Color(0.1, 0.1, 0.2, 0.07 * (6 - i)))
	canvas.draw_rect(Rect2(f.position.x, TOP - 3.0, f.size.x, 6.0), Color("45455a"))
	TripArt.gradient(canvas, Rect2(f.position.x, TOP + 3.0, f.size.x, f.end.y - TOP - 3.0), Color("8e8e96"), Color("6e6e78"), 12)
	TripArt.specks(canvas, Rect2(f.position.x, TOP + 6.0, f.size.x, f.end.y - TOP - 6.0), [Color("5a5a66"), Color("a8a8b4"), Color("7a6a5a")], 340, 21)
	TripArt.trail(canvas, Color("a8a8b0"), Color("808090"))
	for item: Array in [["props/boulder", 120.0, 318.0], ["props/rocks", 250.0, 300.0], ["props/boulder", 350.0, 480.0], ["props/rocks", 170.0, 472.0],
			["props/boulder", 1030.0, 322.0], ["props/rocks", 1150.0, 300.0], ["props/rocks", 960.0, 476.0], ["props/boulder", 1120.0, 482.0]]:
		TripArt.prop(canvas, item[0], Vector2(item[1], item[2]))
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"boulders":
				TripArt.falling(canvas, x, t, s["passed"][i], "boulder", 140.0)
			"branches":
				TripArt.falling(canvas, x, t, s["passed"][i], "timber", 140.0)
	TripArt.flag(canvas, s["goal"], t, Color("5a8ad8"))
	TripArt.monster_shadow(canvas, s)
	TripArt.vignette(canvas, Color(0.05, 0.05, 0.12))


static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	# Dust shaking loose from the cliff.
	TripArt.drift(canvas, t, Color(0.8, 0.78, 0.7, 0.8), 30, 40.0, 14.0)
	TripArt.wind(canvas, t, Color(0.9, 0.9, 0.95, 0.22), Color(0.8, 0.78, 0.7, 0.6), 0.7)

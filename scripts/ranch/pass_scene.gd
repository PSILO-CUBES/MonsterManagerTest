class_name PassScene
extends RefCounted
## Rockfall Pass: a narrow gap between grey cliffs where boulders and timbers come down onto
## the path. See TripArt for `s`.

const TOP := 244.0
const TONES: Array[Color] = [Color("8a8a98"), Color("7a7a8a"), Color("6a6a7c"), Color("9a9aa8")]


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	TripArt.iso_floor(canvas, Color("8e8e96"), [Color("9a9aa2"), Color("8e8e96")], Color("6e6e78"), [Color("808090"), Color("a8a8b0"), Color("5a5a6a")], Color("6a6a76"))
	TripArt.iso_wall(canvas, "rock", [TONES[0], TONES[1], TONES[2], TONES[3], Color("c8c8d6"), Color("45455a")], Color("a8b8d0"), Color("d8e0ec"))
	TripArt.scatter(canvas, [["props/boulder", 120.0, -70.0], ["props/rocks", 250.0, -85.0], ["props/boulder", 350.0, 84.0], ["props/rocks", 170.0, 90.0],
			["props/boulder", 1030.0, -58.0], ["props/rocks", 1150.0, -60.0], ["props/rocks", 960.0, 90.0], ["props/boulder", 1120.0, 84.0]], s)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var x: float = xs[i]
		match kinds[i]:
			"boulders":
				TripArt.falling(canvas, x, t, s["passed"][i], "boulder", TripArt.wall_bottom(x) + 20.0, s, i)
			"branches":
				var ledge := Vector2(x - 68.0, TripArt.ground(x - 68.0)) - TripArt.B * 22.0
				TripArt.put(canvas, s, ledge.y, func(c: CanvasItem) -> void: TripArt.prop(c, "props/boulder", ledge))
				TripArt.falling(canvas, x, t, s["passed"][i], "timber", TripArt.wall_bottom(x) + 20.0, s, i)
	TripArt.flag(canvas, s["goal"], t, Color("5a8ad8"), s)
	TripArt.harsh_props(canvas, s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s)
	TripArt.mood(canvas, s, false)

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	TripArt.mood(canvas, s, true)
	var t: float = s["t"]
	# Dust shaking loose from the cliff.
	TripArt.drift(canvas, t, Color(0.8, 0.78, 0.7, 0.8), 30, 40.0, 14.0)
	TripArt.wind(canvas, t, Color(0.9, 0.9, 0.95, 0.22), Color(0.8, 0.78, 0.7, 0.6), 0.7)
	TripArt.vignette(canvas, Color(0.05, 0.05, 0.12))

extends SceneTree
# Recolours the apple of art/items/food (and its bitten pictures) for each other bait. Run:
#   Godot --headless --path . --script tools/make_bait_apples.gd

## Bait -> the hue of its skin, and how rich and bright to make it.
const APPLES := {
	"tasty_bait": [0.08, 1.0, 1.1],
	"rare_lure": [0.78, 0.8, 1.0],
	"prime_lure": [0.14, 0.95, 1.2],
}


func _initialize() -> void:
	for id: String in APPLES:
		for bitten: String in ["", "_1", "_2"]:
			var img := Image.load_from_file("res://art/items/food%s.png" % bitten)
			img.convert(Image.FORMAT_RGBA8)
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					# Only the red and pink of its skin: not the leaf, stalk, flesh or shadow.
					if c.a == 1.0 and (c.h > 0.88 or c.h < 0.025) and c.s > 0.3:
						img.set_pixel(x, y, Color.from_hsv(APPLES[id][0], minf(1.0, c.s * APPLES[id][1]),
								minf(1.0, c.v * APPLES[id][2])))
			img.save_png("res://art/items/%s%s.png" % [id, bitten])
	quit()

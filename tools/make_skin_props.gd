extends SceneTree
# Draws the scenery of the cave, library and shrine skins into art/props. Run:
#   Godot --headless --path . --script tools/make_skin_props.gd
# No outlines; standing props keep 3 rows under their feet for the painted shadow.

const SH := Color8(0x21, 0x1e, 0x33, 0x51)
const ST_L := Color("b8acce")
const ST := Color("9a8eb0")
const ST_D := Color("665c78")
const ST_DD := Color("4a4258")
const RUNE := Color("d08cff")
const RUNE_L := Color("f0d0ff")
const GLASS := Color("7cf0e0")
const GLASS_L := Color("d4fff8")
const GLASS_D := Color("2f9a9c")

var img: Image


func _initialize() -> void:
	_rune_stone()
	_magic_door()
	_crystal()
	_cherry_tree()
	quit()


func _new(w: int, h: int) -> void:
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)


func _p(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _r(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_p(x, y, c)


## A block lit from the top left: light top row and left column, dark right column and bottom row.
func _blk(x0: int, y0: int, x1: int, y1: int, light: Color, c: Color, dark: Color) -> void:
	_r(x0, y0, x1, y1, c)
	_r(x0, y0, x1 - 1, y0, light)
	_r(x0, y0, x0, y1 - 1, light)
	_r(x1, y0 + 1, x1, y1, dark)
	_r(x0 + 1, y1, x1, y1, dark)


## The painted shadow under the feet: a little wider than the feet.
func _shadow(x0: int, x1: int, feet: int) -> void:
	for x in range(x0 - 2, x1 + 3):
		for y in [feet - 1, feet, feet + 1, feet + 2]:
			if y == feet + 2 and (x < x0 or x > x1):
				continue
			if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height() and img.get_pixel(x, y).a == 0:
				img.set_pixel(x, y, SH)


func _save(name: String) -> void:
	img.save_png("res://art/props/%s.png" % name)


## A squat standing stone with a glowing mark cut into it.
func _rune_stone() -> void:
	_new(18, 24)
	_blk(4, 7, 13, 20, ST_L, ST, ST_D)
	_r(5, 5, 12, 6, ST)
	_r(7, 4, 10, 4, ST_L)
	_r(2, 18, 15, 20, ST_D)
	_r(3, 18, 8, 18, ST)
	for at: Array in [[8, 8], [9, 8], [7, 9], [10, 9], [8, 10], [9, 10], [8, 12], [9, 12], [8, 13], [6, 14], [11, 14], [7, 15], [10, 15], [8, 16], [9, 16]]:
		_p(at[0], at[1], RUNE)
	_p(8, 9, RUNE_L)
	_p(9, 9, RUNE_L)
	_p(2, 6, RUNE)
	_p(15, 10, RUNE_L)
	_shadow(2, 15, 20)
	_save("rune_stone")


## A stone arch standing on its own, with a swirling light in it.
func _magic_door() -> void:
	_new(30, 40)
	for y in range(6, 36):
		for x in range(8, 22):
			if y < 14 and Vector2(x - 14.5, y - 14).length() > 7.2:
				continue
			var swirl := fmod(Vector2(x - 14.5, (y - 21) * 0.6).length() + atan2(y - 21, x - 14.5) * 1.6 + 20.0, 5.0)
			_p(x, y, RUNE_L if swirl < 1.0 else RUNE if swirl < 2.8 else Color("5a2c8c"))
	for y in range(4, 36):
		for x in range(3, 27):
			var out := Vector2(x - 14.5, y - 15).length() if y < 15 else absf(x - 14.5)
			if out > 7.2 and out <= 11.2:
				var seam := y % 6 == 0 and y >= 15
				_p(x, y, ST_DD if seam else ST_L if x < 9 else ST_D if x > 20 else ST)
	_blk(2, 34, 10, 36, ST_L, ST, ST_D)
	_blk(19, 34, 27, 36, ST_L, ST, ST_D)
	_p(14, 5, RUNE_L)
	_p(15, 5, RUNE)
	_p(2, 12, RUNE)
	_p(27, 20, RUNE_L)
	_shadow(3, 26, 36)
	_save("magic_door")


## A cluster of pale blue crystals growing out of a stone.
func _crystal() -> void:
	_new(24, 26)
	for shard: Array in [[10, 4, 4], [5, 10, 3], [16, 9, 3], [2, 15, 2], [20, 15, 2]]:
		var x: int = shard[0]
		var top: int = shard[1]
		var w: int = shard[2]
		for y in range(top, 21):
			var in_by := maxi(0, top + 3 - y)
			for dx in range(in_by / 2, w - in_by / 2):
				_p(x + dx, y, GLASS_L if dx == 0 else GLASS_D if dx >= w - 1 else GLASS)
	_blk(3, 19, 21, 22, ST, ST_D, ST_DD)
	_shadow(3, 21, 22)
	_save("crystal")


## The tree, in blossom.
func _cherry_tree() -> void:
	img = Image.load_from_file("res://art/props/tree.png")
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0.0 or c == SH:
				continue
			if c.h > 0.16 and c.h < 0.48 and c.s > 0.2:
				var v := c.v
				var pink := Color("8a3c68") if v < 0.4 else Color("c86498") if v < 0.55 \
						else Color("e88cb4") if v < 0.72 else Color("fcc4dc")
				if hash(Vector2i(x, y)) % 19 == 0:
					pink = Color("fff0f6")
				img.set_pixel(x, y, pink)
			elif c.h < 0.04 or c.h > 0.94:
				# Its fruit.
				if c.s > 0.5 and c.v > 0.5:
					img.set_pixel(x, y, Color("fff0f6"))
	_save("cherry_tree")

extends SceneTree
# Draws the props of the punching post's training yard into art/props. Run:
#   Godot --headless --path . --script tools/make_post_yard.gd
# No outlines: shapes are made by their own light top/left and dark right/bottom.
# Standing props keep 3 rows under their feet for the painted shadow.

const SH := Color8(0x21, 0x1e, 0x33, 0x51)
const W_L := Color("d9a066")
const W_M := Color("b57a50")
const W := Color("9a6040")
const W_2 := Color("8f563b")
const W_D := Color("663931")
const W_DD := Color("4e2a24")
const R_L := Color("d95763")
const R := Color("ac3232")
const R_D := Color("8a2626")
const C_L := Color("f0d9b4")
const C := Color("e0c49a")
const C_D := Color("c9a870")
const C_DD := Color("a8704a")
const WH := Color("f4f8ff")
const WH_D := Color("cbdbfc")
const ST_L := Color("cbdbfc")
const ST := Color("9badb7")
const ST_D := Color("6f7882")
const ST_DD := Color("595652")
const TY_L := Color("6a6a74")
const TY := Color("4a4a52")
const TY_D := Color("38383e")
const HAY_L := Color("f2d57a")
const HAY := Color("e8c366")
const HAY_D := Color("bf9040")
const HAY_DD := Color("8a6f30")
const SAND := Color("cf955c")
const SAND_D := Color("a8704a")
const WATER := Color("5fcde4")
const WATER_L := Color("cbdbfc")

var img: Image


func _initialize() -> void:
	_dummy()
	_fence()
	_glove_rack()
	_tyres()
	_hay()
	_barbell()
	_barrel()
	_bench()
	_scuffs()
	quit()


func _new(w: int, h: int) -> void:
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)


func _r(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, c)


func _p(x: int, y: int, c: Color) -> void:
	_r(x, y, x, y, c)


## A block lit from the top left: light top row and left column, dark right column and bottom row.
func _blk(x0: int, y0: int, x1: int, y1: int, light: Color, c: Color, dark: Color) -> void:
	_r(x0, y0, x1, y1, c)
	_r(x0, y0, x1 - 1, y0, light)
	_r(x0, y0, x0, y1 - 1, light)
	_r(x1, y0 + 1, x1, y1, dark)
	_r(x0 + 1, y1, x1, y1, dark)


## The painted shadow under the feet: two rows on the floor, a little wider than the feet.
func _shadow(x0: int, x1: int, feet: int) -> void:
	for x in range(x0 - 2, x1 + 3):
		for y in [feet - 1, feet, feet + 1, feet + 2]:
			if y == feet + 2 and (x < x0 or x > x1):
				continue
			if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height() and img.get_pixel(x, y).a == 0:
				img.set_pixel(x, y, SH)


func _save(name: String) -> void:
	img.save_png("res://art/props/%s.png" % name)


## The straw training dummy, same shape as before but without the dark outline.
func _dummy() -> void:
	_new(26, 38)
	# Feet: a wooden base plank.
	_blk(3, 32, 22, 34, W_L, W, W_D)
	_shadow(3, 22, 34)
	# The pole.
	_blk(11, 12, 14, 33, W_L, W, W_D)
	# Arms, with a wrap of red cloth on each end.
	_blk(1, 14, 24, 17, W_L, W, W_D)
	_blk(0, 13, 5, 18, R_L, R, R_D)
	_blk(20, 13, 25, 18, R_L, R, R_D)
	# The body: a sack of straw with a target band.
	_blk(6, 8, 19, 26, C_L, C, C_D)
	_r(18, 9, 18, 25, C_D)
	_r(7, 15, 18, 19, R)
	_r(7, 15, 18, 15, R_L)
	_r(18, 16, 18, 19, R_D)
	_r(11, 14, 14, 20, WH)
	_r(14, 15, 14, 20, WH_D)
	_r(12, 16, 13, 18, R)
	_r(7, 22, 18, 22, C_DD)
	_r(7, 23, 18, 23, C_D)
	# The head.
	_blk(8, 1, 17, 8, C_L, C, C_D)
	_r(10, 4, 11, 4, W_D)
	_r(14, 4, 15, 4, W_D)
	_save("dummy")


## A plank fence along a back edge of the cage, rising 1 row every 2 columns.
## Drawn rising to the right; fence_r is the same picture mirrored.
func _fence() -> void:
	var w := 80
	var tall := 13
	var rise := w / 2
	var h := tall + rise + 6
	_new(w, h)
	var base := func(x: int) -> int: return h - 4 - x / 2
	for x in w:
		var b: int = base.call(x)
		# Boards, a seam every 4 rows.
		for k in range(1, tall):
			var y := b - k
			var c := W if (k / 4) % 2 == 0 else W_2
			if k % 4 == 0:
				c = W_D
			_p(x, y, c)
		_p(x, b - tall, W_L)
		_p(x, b - tall + 1, W_M)
		_p(x, b, W_D)
		# The shadow it throws on the floor.
		_p(x, b + 1, SH)
		_p(x, b + 2, SH)
	# Posts, a little taller than the boards.
	for px in [0, 26, 52, 77]:
		var b: int = base.call(px + 1)
		_blk(px, b - tall - 3, px + 2, b, W_L, W_2, W_D)
		_p(px + 1, b - tall - 4, W_L)
	img.save_png("res://art/props/fence_l.png")
	img.flip_x()
	img.save_png("res://art/props/fence_r.png")


## A stand with two boxing gloves and a towel hung on it.
func _glove_rack() -> void:
	_new(22, 30)
	var feet := 26
	_shadow(2, 19, feet)
	_blk(2, 4, 4, feet, W_L, W, W_D)
	_blk(17, 4, 19, feet, W_L, W, W_D)
	_blk(0, 3, 21, 5, W_L, W, W_D)
	# Gloves on strings.
	for gx in [5, 11]:
		_r(gx + 2, 6, gx + 2, 8, ST_D)
		_blk(gx, 9, gx + 5, 15, R_L, R, R_D)
		_r(gx + 1, 16, gx + 4, 17, WH)
		_r(gx + 4, 17, gx + 4, 17, WH_D)
		_p(gx, 12, R_D)
	# A towel over the bar on the right.
	_r(16, 3, 20, 12, WH)
	_r(19, 4, 20, 12, WH_D)
	_r(16, 9, 20, 9, ST)
	_save("glove_rack")


## A stack of three old tyres.
func _tyres() -> void:
	_new(20, 20)
	var feet := 16
	_shadow(0, 19, feet)
	for i in 3:
		var y0 := feet - 4 - i * 5
		_r(1, y0, 18, y0 + 4, TY)
		_r(0, y0 + 1, 19, y0 + 3, TY)
		_r(1, y0, 17, y0, TY_L)
		_r(0, y0 + 1, 0, y0 + 2, TY_L)
		_r(19, y0 + 2, 19, y0 + 3, TY_D)
		_r(2, y0 + 4, 18, y0 + 4, TY_D)
	# The hole of the top tyre.
	var top := feet - 4 - 10
	_r(5, top + 1, 14, top + 2, TY_D)
	_r(6, top + 3, 13, top + 3, TY_D)
	_r(6, top + 1, 13, top + 1, Color("2a2a30"))
	_save("tyres")


## A hay bale tied with two strings.
func _hay() -> void:
	_new(24, 17)
	var feet := 13
	_shadow(1, 22, feet)
	_blk(1, 2, 22, feet, HAY_L, HAY, HAY_D)
	_r(2, feet, 22, feet, HAY_DD)
	_r(22, 3, 22, feet, HAY_DD)
	_r(21, 3, 21, feet - 1, HAY_D)
	# Straw lines and stray tufts.
	for x in [4, 9, 13, 18]:
		_p(x, 5, HAY_D)
		_p(x + 1, 9, HAY_D)
	_p(0, 6, HAY)
	_p(23, 9, HAY_D)
	_p(6, 1, HAY)
	# Strings.
	for x in [6, 16]:
		_r(x, 2, x, feet, W_D)
	_save("hay")


## A barbell resting on a steel rack.
func _barbell() -> void:
	_new(30, 24)
	var feet := 20
	_shadow(3, 26, feet)
	for x in [5, 23]:
		_blk(x, 6, x + 1, feet, ST_L, ST, ST_D)
		_blk(x - 2, feet - 1, x + 3, feet, ST, ST_D, ST_DD)
	# The bar.
	_r(0, 6, 29, 6, ST_L)
	_r(0, 7, 29, 7, ST)
	# Plates.
	for x in [1, 26]:
		_blk(x, 2, x + 2, 11, R_L, R, R_D)
	_blk(4, 4, 4, 9, R_L, R, R_D)
	_blk(25, 4, 25, 9, R_L, R, R_D)
	_save("barbell")


## A water barrel with a ladle.
func _barrel() -> void:
	_new(16, 22)
	var feet := 18
	_shadow(1, 14, feet)
	_r(2, 4, 13, feet, W)
	_r(1, 6, 14, feet - 2, W)
	_r(2, 4, 3, feet - 1, W_L)
	_r(1, 6, 1, feet - 3, W_L)
	_r(12, 5, 13, feet, W_D)
	_r(14, 7, 14, feet - 3, W_D)
	_r(3, feet, 12, feet, W_D)
	for y in [7, 15]:
		_r(1, y, 14, y, ST)
		_r(12, y, 14, y, ST_D)
	# The water on top, and a ladle leaning out.
	_r(3, 3, 12, 5, W_D)
	_r(4, 4, 11, 4, WATER)
	_r(5, 4, 7, 4, WATER_L)
	_r(10, 0, 10, 4, W_L)
	_r(11, 0, 12, 0, W_L)
	_save("barrel")


## A wooden bench with a folded towel.
func _bench() -> void:
	_new(28, 14)
	var feet := 10
	_shadow(2, 25, feet)
	_blk(0, 3, 27, 5, W_L, W, W_D)
	_blk(3, 6, 4, feet, W, W_2, W_D)
	_blk(23, 6, 24, feet, W, W_2, W_D)
	# Towel.
	_r(16, 0, 23, 3, WH)
	_r(16, 0, 23, 0, WH)
	_r(23, 1, 23, 3, WH_D)
	_r(16, 2, 23, 2, ST_L)
	_save("bench")


## The ring of trodden sand round the dummy. It lies flat on the floor.
func _scuffs() -> void:
	var w := 70
	var h := 30
	_new(w, h)
	var cx := (w - 1) / 2.0
	var cy := (h - 1) / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in h:
		for x in w:
			var dx := (x - cx) / cx
			var dy := (y - cy) / cy
			var d := sqrt(dx * dx + dy * dy)
			# A ragged band; patchy inside, worn darker on the ring itself.
			var edge := 0.06 * sin(atan2(dy, dx) * 5.0) + rng.randf_range(-0.04, 0.04)
			if d > 0.68 + edge and d < 0.98 + edge:
				img.set_pixel(x, y, SAND)
				if d > 0.76 + edge and d < 0.9 + edge and rng.randf() < 0.7:
					img.set_pixel(x, y, SAND_D)
			elif d < 0.68 + edge and rng.randf() < 0.05:
				img.set_pixel(x, y, SAND)
	# Keep it on the 1 pixel grid but clean single strays at the rim.
	_save("scuffs")

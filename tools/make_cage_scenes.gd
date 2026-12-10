extends SceneTree
# Draws the walls, floor marks and furniture of the track, clinic, shrine, garden,
# sparring ring, log haul and nest cages into art/props. Run:
#   Godot --headless --path . --script tools/make_cage_scenes.gd
# No outlines: shapes are made by their own light top/left and dark right/bottom.
# Standing props keep 3 rows under their feet for the painted shadow.
# Walls are as long as one back edge of a tile (80 art pixels, rising 1 row
# every 2 columns); RanchArt.WALLS lists them and RoomView places them.

const SH := Color8(0x21, 0x1e, 0x33, 0x51)
const CLEAR := Color(0, 0, 0, 0)
const W_L := Color("d9a066")
const W_M := Color("b57a50")
const W := Color("9a6040")
const W_2 := Color("8f563b")
const W_D := Color("663931")
const W_DD := Color("4e2a24")
const CUT := Color("e0c49a")
const CUT_D := Color("c9a870")
const R_L := Color("d95763")
const R := Color("ac3232")
const R_D := Color("8a2626")
const WH := Color("f4f8ff")
const WH_2 := Color("dbe6f2")
const WH_D := Color("c4d3e6")
const ST_L := Color("c9d4dc")
const ST := Color("a9b4bd")
const ST_M := Color("98a4af")
const ST_D := Color("6f7882")
const ST_DD := Color("595652")
const BL_L := Color("8fa6f5")
const BL := Color("5b6ee1")
const BL_D := Color("3f3f74")
const G_LL := Color("b9d965")
const G_L := Color("99e550")
const G := Color("6abe30")
const G_M := Color("5a9e2f")
const G_D := Color("4b692f")
const G_DD := Color("3a5229")
const HEDGE := Color("6f9636")
const HEDGE_L := Color("8fb443")
const YEL := Color("fbf236")
const YEL_D := Color("f5c468")
const NAVY := Color("3f3f74")
const STRAW_L := Color("e8c366")
const STRAW := Color("bf9040")
const STRAW_D := Color("8a6f30")
const POT := Color("b45a3c")
const POT_L := Color("d27a55")
const POT_D := Color("8a3f2c")

var img: Image


func _initialize() -> void:
	_rail()
	_tile_wall()
	_bamboo()
	_hedge()
	_log_wall()
	_twig_wall()
	_start_line()
	_finish_line()
	_rug()
	_cabinet()
	_plant()
	_stepping_stones()
	_torii()
	_stone_lantern()
	_garden_path()
	_ring_paint()
	_corner_stool()
	_sawdust()
	_chopping_block()
	_feathers()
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


## A wall along an edge: `column` paints one column, given x, its base row and
## the height; then the floor shadow goes under it. Saved as <name>_l (rising to
## the right) and <name>_r (the same, mirrored).
func _wall(name: String, tall: int, column: Callable) -> void:
	var w := 80
	var h := tall + w / 2 + 6
	_new(w, h)
	for x in w:
		var b := h - 4 - x / 2
		column.call(x, b, tall)
		for y in [b + 1, b + 2]:
			if img.get_pixel(x, y).a == 0:
				img.set_pixel(x, y, SH)
	_save(name + "_l")
	img.flip_x()
	_save(name + "_r")


# --- Walls ---------------------------------------------------------------

## Track: a white railing on posts.
func _rail() -> void:
	_wall("rail", 11, func(x: int, b: int, tall: int) -> void:
		var post := x % 10
		if post < 2:
			for k in range(0, tall + 1):
				_p(x, b - k, WH if post == 0 else WH_D)
			_p(x, b - tall - 1, WH)
			return
		for k in [tall - 1, tall - 6]:
			_p(x, b - k, WH)
			_p(x, b - k + 1, WH_D)
		_p(x, b, ST_D))


## Clinic: a wall of white tiles with a blue stripe and a grey skirting.
func _tile_wall() -> void:
	_wall("tile_wall", 20, func(x: int, b: int, tall: int) -> void:
		for k in range(0, tall):
			var c := WH_2
			if k < 3:
				c = ST if k > 0 else ST_D
			elif k == 9 or k == 10:
				c = BL if k == 9 else BL_L
			elif x % 7 == 0 or (k - 3) % 6 == 0:
				c = WH_D
			_p(x, b - k, c)
		_p(x, b - tall, WH)
		_p(x, b - tall + 1, WH))


## Shrine: a grove of bamboo, tall stalks with leaves on top.
func _bamboo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tops := []
	for i in 20:
		tops.append(rng.randi_range(22, 30))
	_wall("bamboo", 32, func(x: int, b: int, tall: int) -> void:
		# Dense dark green behind the stalks.
		for k in range(0, 14):
			_p(x, b - k, G_DD if k < 10 else G_D)
		var stalk := x % 4
		var top: int = tops[x / 4]
		if stalk < 2:
			for k in range(0, top):
				var c := G if stalk == 0 else G_M
				if (k + x / 4 * 2) % 7 == 0:
					c = G_LL
				_p(x, b - k, c)
		# Leaves round the top of each stalk.
		var leaf_top: int = top
		for k in range(leaf_top - 4, leaf_top + 2):
			var roll := absi((x * 7 + k * 13) % 9)
			if roll < 4:
				_p(x, b - k, G_L if roll == 0 else G))


## Garden: a trimmed hedge with a bumpy top.
func _hedge() -> void:
	_wall("hedge", 15, func(x: int, b: int, tall: int) -> void:
		var top := tall - 2 + int(round(1.6 * sin(x * 0.55)))
		for k in range(0, top):
			var c := HEDGE
			if k == top - 1:
				c = G_LL
			elif k >= top - 3:
				c = HEDGE_L
			elif k < 2:
				c = G_D
			elif (x * 5 + k * 3) % 11 == 0:
				c = HEDGE_L
			elif (x * 3 + k * 7) % 13 == 0:
				c = G_D
			_p(x, b - k, c))


## Log haul: logs stacked three high, their cut ends showing between lengths.
func _log_wall() -> void:
	_wall("log_wall", 13, func(x: int, b: int, tall: int) -> void:
		for row in 3:
			var shift := row * 9
			var along := (x + shift) % 27
			for t in 4:
				var k := row * 4 + t
				var c: Color = [W_DD, W, W_M, W_L][t]
				if along < 4:
					# The cut end: pale rings.
					c = CUT if (along == 1 or along == 2) and (t == 1 or t == 2) else CUT_D
				_p(x, b - k, c)
		_p(x, b - 12, W_L))


## Nest: a low woven fence of twigs.
func _twig_wall() -> void:
	_wall("twig_wall", 14, func(x: int, b: int, tall: int) -> void:
		for k in range(0, tall):
			var weave := (x + k * 2) % 6 < 3
			var c := STRAW_D if weave else W_2
			if (x - k * 2 + 60) % 6 == 0:
				c = STRAW_L
			if k == 0:
				c = W_D
			_p(x, b - k, c)
		_p(x, b - tall, W_L if x % 3 != 0 else W)
		_p(x, b - tall + 1, W_2)
		if x % 13 == 0:
			for k in range(0, tall + 3):
				_p(x, b - k, W_2)
			_p(x, b - tall - 3, W_L))


# --- Track -------------------------------------------------------------------

## The start line across the lanes, flat.
func _start_line() -> void:
	_new(4, 84)
	_r(0, 0, 2, 83, WH)
	_r(3, 0, 3, 83, WH_D)
	_save("start_line")


## The chequered finish line, flat.
func _finish_line() -> void:
	_new(6, 84)
	for y in 84:
		for x in 6:
			_p(x, y, WH if (x / 3 + y / 3) % 2 == 0 else NAVY)
	_save("finish_line")


# --- Clinic ------------------------------------------------------------------

## A blue rug, flat.
func _rug() -> void:
	_new(40, 22)
	_r(0, 0, 39, 21, BL)
	_r(2, 2, 37, 19, BL_L)
	_r(4, 4, 35, 17, Color("cbdbfc"))
	for y in [7, 11, 14]:
		_r(6, y, 33, y, BL_L)
	_r(0, 21, 39, 21, BL_D)
	_r(39, 0, 39, 21, BL_D)
	_save("rug")


## A white cabinet with a red cross.
func _cabinet() -> void:
	_new(22, 34)
	var feet := 30
	_shadow(1, 20, feet)
	_blk(1, 2, 20, feet - 1, WH, WH_2, WH_D)
	_r(1, 2, 20, 2, WH)
	_r(19, 3, 20, feet - 1, WH_D)
	# Two doors, handles.
	_r(10, 5, 10, feet - 3, WH_D)
	_p(8, 17, ST_D)
	_p(12, 17, ST_D)
	# The red cross on the left door.
	_r(4, 8, 7, 9, R)
	_r(5, 7, 6, 10, R)
	# Feet.
	_r(2, feet, 3, feet, ST_D)
	_r(18, feet, 19, feet, ST_D)
	_save("cabinet")


## A potted plant.
func _plant() -> void:
	_new(16, 24)
	var feet := 20
	_shadow(3, 12, feet)
	_blk(3, 13, 12, feet, POT_L, POT, POT_D)
	_r(2, 12, 13, 13, POT_L)
	_r(13, 13, 13, 13, POT_D)
	# Leaves.
	var leaves := [[7, 1], [4, 3], [10, 3], [2, 6], [12, 6], [6, 6], [9, 8], [4, 9], [11, 10]]
	for l: Array in leaves:
		_r(l[0], l[1], l[0] + 2, l[1] + 2, G)
		_p(l[0], l[1], G_L)
		_p(l[0] + 2, l[1] + 2, G_D)
	_r(7, 4, 7, 12, G_D)
	_save("plant")


# --- Shrine ------------------------------------------------------------------

## Stepping stones up to the gate, flat; smaller further back.
func _stepping_stones() -> void:
	_new(30, 64)
	var stones := [[15, 56, 7, 4], [12, 44, 6, 3], [17, 33, 5, 3], [13, 23, 5, 2], [16, 13, 4, 2], [14, 5, 4, 2]]
	for s: Array in stones:
		var cx: int = s[0]
		var cy: int = s[1]
		var rx: int = s[2]
		var ry: int = s[3]
		for dy in range(-ry, ry + 1):
			# Rounded slabs: the top and bottom rows are shorter.
			var half := rx - (2 if absi(dy) == ry else 0)
			_r(cx - half, cy + dy, cx + half, cy + dy, ST_L if dy < 0 else ST)
		_r(cx - rx + 2, cy + ry + 1, cx + rx - 2, cy + ry + 1, ST_D)
		_p(cx + rx, cy, ST_M)
	_save("stepping_stones")


## A red gate: two pillars, two beams, a plaque and a rope of paper charms.
func _torii() -> void:
	_new(44, 48)
	var feet := 44
	_shadow(5, 13, feet)
	_shadow(30, 38, feet)
	# Pillars, running right up under the top beams.
	for x0 in [7, 31]:
		_blk(x0, 4, x0 + 5, feet, R_L, R, R_D)
		_blk(x0 - 1, feet - 2, x0 + 6, feet, ST_L, ST, ST_D)
	# The tie beam just under the top, its ends past the pillars.
	_blk(2, 4, 41, 6, R_L, R, R_D)
	# The lower beam through the pillars.
	_blk(3, 14, 40, 16, R_L, R, R_D)
	# A short post between the beams holding the name plaque.
	_blk(18, 7, 25, 13, ST_L, ST_D, ST_DD)
	_r(20, 9, 23, 11, YEL)
	_r(23, 10, 23, 11, YEL_D)
	# The dark top beam, its ends sweeping up.
	_r(1, 1, 42, 3, W_D)
	_r(2, 1, 41, 1, W_2)
	_r(0, 0, 2, 1, W_2)
	_r(41, 0, 43, 1, W_D)
	# Rope with paper charms between the pillars.
	for x in range(13, 31):
		_p(x, 19 + (1 if (x / 4) % 2 == 0 else 0), CUT)
	for x in [16, 21, 26]:
		_r(x, 21, x + 1, 25, WH)
		_r(x + 1, 22, x + 1, 25, WH_D)
	_save("torii")


## A stone lantern with a lit window.
func _stone_lantern() -> void:
	_new(16, 30)
	var feet := 26
	_shadow(3, 12, feet)
	_blk(4, feet - 2, 11, feet, ST_L, ST, ST_D)
	_blk(6, 15, 9, feet - 3, ST_L, ST, ST_D)
	_blk(3, 12, 12, 14, ST_L, ST, ST_D)
	# The light box.
	_blk(4, 6, 11, 11, ST_L, ST, ST_D)
	_r(6, 7, 9, 10, YEL)
	_r(9, 8, 9, 10, YEL_D)
	# Roof.
	_r(1, 4, 14, 5, ST_D)
	_r(2, 3, 13, 3, ST)
	_r(4, 2, 11, 2, ST_L)
	_r(7, 0, 8, 1, ST)
	_save("stone_lantern")


# --- Garden ------------------------------------------------------------------

## A sandy path winding across a tile, flat.
func _garden_path() -> void:
	var w := 100
	var h := 50
	_new(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in w:
		var middle := 38.0 - 26.0 * x / w + 5.0 * sin(x / 14.0)
		var half := 4.0
		if x < 8:
			half = 4.0 * x / 8.0
		elif x > w - 9:
			half = 4.0 * (w - 1 - x) / 8.0
		for y in range(int(middle - half), int(middle + half) + 1):
			var c := Color("dcc8a8")
			var roll := rng.randf()
			if roll < 0.12:
				c = Color("c19c61")
			elif roll < 0.18:
				c = Color("f0e0c0")
			_p(x, y, c)
		_p(x, int(middle + half) + 1, Color("8fb443"))
	_save("garden_path")


# --- Sparring ring -----------------------------------------------------------

## A painted circle on the mat, worn in places, flat.
func _ring_paint() -> void:
	var w := 110
	var h := 50
	_new(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var cx := (w - 1) / 2.0
	var cy := (h - 1) / 2.0
	for y in h:
		for x in w:
			var d := Vector2((x - cx) / cx, (y - cy) / cy).length()
			if d > 0.93 and d <= 1.0 and rng.randf() > 0.12:
				_p(x, y, R if d < 0.95 else R_D)
	_save("ring_paint")


## A corner stool with a bucket and towel.
func _corner_stool() -> void:
	_new(24, 20)
	var feet := 16
	_shadow(1, 22, feet)
	# Stool.
	_blk(0, 6, 11, 8, W_L, W, W_D)
	_r(1, 9, 1, feet, W_2)
	_r(10, 9, 10, feet, W_D)
	_r(5, 9, 6, feet - 1, W_2)
	# Towel over the stool.
	_r(2, 5, 8, 6, WH)
	_r(7, 7, 8, 11, WH)
	_r(8, 8, 8, 11, WH_D)
	# Bucket.
	_blk(14, 8, 22, feet, ST_L, ST, ST_D)
	_r(15, 8, 21, 9, Color("5fcde4"))
	_r(14, 7, 22, 7, ST_D)
	_r(17, 4, 19, 4, ST_D)
	_p(16, 5, ST_D)
	_p(20, 5, ST_D)
	_save("corner_stool")


# --- Log haul ------------------------------------------------------------------

## Wood chips and sawdust on the planks, flat.
func _sawdust() -> void:
	var w := 56
	var h := 26
	_new(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var cx := (w - 1) / 2.0
	var cy := (h - 1) / 2.0
	for y in h:
		for x in w:
			var d := Vector2((x - cx) / cx, (y - cy) / cy).length()
			var chance := 0.85 - d * 0.9
			if rng.randf() < chance:
				var roll := rng.randf()
				_p(x, y, STRAW_L if roll < 0.45 else (W_L if roll < 0.8 else W_M))
	_save("sawdust")


## A chopping block with an axe stuck in it.
func _chopping_block() -> void:
	_new(24, 26)
	var feet := 22
	_shadow(2, 19, feet)
	# The stump.
	_blk(3, 12, 18, feet, W_M, W_2, W_D)
	_r(2, 10, 19, 13, CUT)
	_r(3, 10, 18, 10, Color("f0d9b4"))
	_r(5, 11, 16, 12, CUT_D)
	_r(7, 11, 14, 11, CUT)
	_r(19, 11, 19, 13, CUT_D)
	_r(6, 15, 6, 20, W_D)
	_r(13, 14, 13, 19, W_D)
	# The axe: head in the wood, handle up to the right.
	_r(8, 8, 12, 10, ST)
	_r(8, 8, 12, 8, ST_L)
	_r(12, 9, 12, 10, ST_D)
	for i in 9:
		_p(12 + i, 8 - i, W_L)
		_p(13 + i, 8 - i, W)
	_save("chopping_block")


# --- Nest ----------------------------------------------------------------------

## Feathers and loose straw scattered round, flat.
func _feathers() -> void:
	_new(70, 34)
	var bits := [[6, 8, 0], [20, 26, 1], [52, 6, 0], [62, 24, 1], [36, 30, 0], [10, 20, 2], [44, 18, 2], [58, 14, 2], [28, 4, 2]]
	for b: Array in bits:
		var x: int = b[0]
		var y: int = b[1]
		if b[2] == 2:
			# A tuft of straw.
			_p(x, y, STRAW_L)
			_p(x + 1, y + 1, STRAW_L)
			_p(x + 2, y + 1, STRAW)
			_p(x - 1, y + 1, STRAW)
		else:
			var c := WH if b[2] == 0 else Color("f6c6ca")
			_r(x, y, x + 3, y, c)
			_r(x + 1, y + 1, x + 4, y + 1, c)
			_p(x + 5, y + 2, CUT_D)
			_p(x + 4, y + 1, WH_D if b[2] == 0 else Color("d77bba"))
	_save("feathers")

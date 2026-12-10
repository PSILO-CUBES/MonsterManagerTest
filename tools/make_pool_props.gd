extends SceneTree
# Draws the props of the wading pool into art/props. Run:
#   Godot --headless --path . --script tools/make_pool_props.gd
# No outlines: shapes are made by their own light top/left and dark right/bottom.

const SH := Color8(0x21, 0x1e, 0x33, 0x51)
const S_HI := Color("f4f8ff")
const S_L := Color("cbdbfc")
const S := Color("a9b4bd")
const S_M := Color("98a4af")
const S_D := Color("6f7882")
const S_DD := Color("595652")
const WET := Color("4a6a82")
const FOAM := Color("8dd1df")
const TILE := Color("5fcde4")
const SHALLOW := Color("4a86b0")
const SHALLOW_L := Color("5a9cc4")
const SAND := Color("d9a066")
const SAND_D := Color("cf955c")
const WET_SAND := Color("a8704a")
const TILE_L := Color("cbdbfc")
const ST_L := Color("f4f8ff")
const ST := Color("cbdbfc")
const ST_D := Color("9badb7")

var img: Image


func _initialize() -> void:
	_wall()
	_shallows()
	_ladder()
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


## A wall of stone blocks with a band of pool tiles along a back edge, rising 1 row every 2 columns,
## as long as one edge of a tile, like the yard's fence.
func _wall() -> void:
	var w := 80
	var tall := 15
	var h := tall + w / 2 + 6
	_new(w, h)
	for x in w:
		var b := h - 4 - x / 2
		for k in range(1, tall):
			var y := b - k
			var row := (k - 1) / 4
			# Staggered seams between the blocks.
			var seam := (x + row * 5) % 10 == 0
			var c := S if row % 2 == 0 else S_M
			if seam or k % 4 == 0:
				c = S_D
			if k >= tall - 2:
				c = S_L
			elif k >= tall - 5:
				c = TILE if (x / 3 + k) % 2 == 0 else TILE_L
			_p(x, y, c)
		# Coping stones on top.
		_p(x, b - tall, S_HI)
		_p(x, b - tall + 1, S_L)
		# Wet foot of the wall and the water touching it.
		_p(x, b, WET)
		_p(x, b + 1, FOAM if x % 6 < 3 else SH)
		_p(x, b + 2, SH)
	img.save_png("res://art/props/pool_wall_l.png")
	img.flip_x()
	img.save_png("res://art/props/pool_wall_r.png")


## Shallow water and a strip of sand in the front left corner, where the reeds
## grow. Lies flat. Its corner (0, 0) is art pixel (-78, 4) from the middle
## of the tile; it keeps inside the rim's left side and front left edge.
func _shallows() -> void:
	var w := 54
	var h := 56
	_new(w, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for y in h:
		for x in w:
			var ax := x - 78
			var ay := y + 4
			# Inside the rim: right of the left side, above the front left edge.
			var to_edge := (40 + (ax + 80) / 2.0 - 4) - ay
			if ax < -74 or to_edge < 0:
				continue
			# Distance from the corner, made ragged.
			var d := Vector2((ax + 74) / 44.0, (ay - 44) / 34.0).length()
			d += 0.08 * sin(x * 0.7 + y * 0.3) + rng.randf_range(-0.03, 0.03)
			var c := Color(0, 0, 0, 0)
			if d < 0.38:
				c = SAND if rng.randf() > 0.12 else SAND_D
			elif d < 0.46:
				c = SAND_D if rng.randf() > 0.3 else WET_SAND
			elif d < 0.72:
				c = SHALLOW_L
				if rng.randf() < 0.05:
					c = S
			elif d < 1.0:
				c = SHALLOW
				if rng.randf() < 0.03:
					c = FOAM
			_p(x, y, c)
	img.save_png("res://art/props/pool_shallows.png")

## A steel pool ladder: two rails bending over the edge, three rungs.
func _ladder() -> void:
	_new(12, 24)
	var feet := 20
	for x in [1, 9]:
		_r(x, 4, x, feet, ST)
		_r(x + 1, 4, x + 1, feet, ST_D)
		_r(x, 1, x + 1, 1, ST_L)
		_r(x - 1, 2, x - 1, 6, ST)
		_p(x - 1, 1, ST_L)
	for y in [8, 13, 18]:
		_r(2, y, 8, y, ST_L)
		_r(2, y + 1, 8, y + 1, ST_D)
	for x in range(0, 12):
		_p(x, feet + 1, FOAM if x % 3 != 1 else SH)
	img.save_png("res://art/props/pool_ladder.png")

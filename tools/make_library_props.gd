extends SceneTree
# Draws the bookshelf wall and furniture of the library cage into art/props. Run:
#   Godot --headless --path . --script tools/make_library_props.gd
# No outlines; standing props keep 3 rows under their feet for the painted shadow.

const SH := Color8(0x21, 0x1e, 0x33, 0x51)
const WOOD_L := Color("6a4228")
const WOOD := Color("4a2e1c")
const WOOD_D := Color("2a1a10")
const TOP_LL := Color("b57a50")
const TOP_L := Color("8f563b")
const TOP := Color("754830")
const PAPER := Color("e8dcc0")
const PAPER_D := Color("b8a888")
const WEB := Color("c4bcd6")
const FLAME := Color("fbf236")
const FLAME_D := Color("df7126")
const GOLD := Color("c8a43a")
const IRON := Color("5a5a6e")
const IRON_L := Color("a8a8bc")
const BOOKS := [Color("a83a3a"), Color("3a6aa8"), Color("c8a43a"), Color("3a8a5a"), Color("7a3a8a")]

var img: Image


func _initialize() -> void:
	_shelves()
	_lectern()
	_book_stack()
	_candles()
	_pages()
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


## Tall dark shelves full of books, with gaps and cobwebs. Their depth shows: a top
## seen from above, books set back in the shade under each board, and uprights and a
## plinth that stand proud of them.
func _shelves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var books := []
	for i in 4 * 40:
		books.append([rng.randi() % BOOKS.size(), rng.randi_range(4, 7), rng.randf() < 0.14])
	var cap := 9
	_wall("shelves", 34 + cap, func(x: int, b: int, whole: int) -> void:
		var tall := whole - cap
		var bay := x % 20
		for k in tall:
			var c := WOOD_D
			if bay < 3:
				c = TOP_L if bay == 0 else (WOOD_L if bay == 1 else WOOD_D)
			elif k < 4:
				c = TOP_L if k == 3 else (WOOD_L if k == 2 else WOOD)
			elif k % 10 < 3:
				c = TOP_L if k % 10 == 2 else WOOD_L if k % 10 == 1 else WOOD_D
			else:
				var book: Array = books[(k / 10) * 40 + x / 2]
				var hollow := WOOD_D.darkened(0.45)
				c = hollow if bay < 5 or k % 10 > 7 else WOOD_D
				if not book[2] and k % 10 - 3 < book[1] and bay >= 4:
					c = BOOKS[book[0]].darkened(0.15 if x % 2 == 1 else 0.0)
					if k % 10 == 6 and x % 2 == 0:
						c = GOLD
					if k % 10 > 7 or bay < 5:
						c = c.darkened(0.45)
			_p(x, b - k, c)
		# The top of the shelves, going back from a lit front lip.
		_p(x, b - tall, TOP_LL)
		for k in range(1, cap - 1):
			_p(x, b - tall - k, TOP if bay > 0 else WOOD_L)
		_p(x, b - tall - cap + 1, WOOD)
		_p(x, b - tall - cap, WOOD_D)
		# A shadow on the floor in front.
		_p(x, b + 3, SH)
		# A cobweb hung in the top of each bay.
		var in_bay := bay - 3
		if in_bay >= 0 and in_bay < 8:
			var drop := 8 - in_bay
			_p(x, b - tall + drop, WEB)
			if in_bay % 3 == 0:
				for k in drop:
					_p(x, b - tall + k, WEB))


## A reading stand with a book lying open on it.
func _lectern() -> void:
	_new(26, 34)
	_blk(11, 14, 14, 29, WOOD_L, WOOD, WOOD_D)
	_blk(6, 27, 19, 30, WOOD_L, WOOD, WOOD_D)
	_blk(2, 11, 23, 15, WOOD_L, WOOD, WOOD_D)
	_r(3, 5, 12, 11, PAPER)
	_r(13, 5, 22, 11, PAPER)
	_r(12, 6, 13, 12, PAPER_D)
	for y in [7, 9]:
		_r(5, y, 10, y, IRON)
		_r(15, y, 20, y, IRON)
	_r(3, 12, 11, 12, BOOKS[4])
	_r(14, 12, 22, 12, BOOKS[4])
	_p(17, 2, WEB)
	_p(9, 1, Color("d08cff"))
	_p(14, 3, Color("d08cff"))
	_shadow(6, 19, 30)
	_save("lectern")


## A leaning pile of old books.
func _book_stack() -> void:
	_new(22, 28)
	var rows := [[3, 18, 0], [5, 19, 3], [2, 15, 1], [6, 18, 4], [4, 16, 2]]
	for i in rows.size():
		var y := 21 - i * 4
		var c: Color = BOOKS[rows[i][2]]
		_blk(rows[i][0], y, rows[i][1], y + 3, c.lightened(0.2), c, c.darkened(0.35))
		_r(rows[i][1] - 2, y + 1, rows[i][1] - 1, y + 2, PAPER)
		_r(rows[i][0] + 2, y + 1, rows[i][0] + 2, y + 2, GOLD)
	_shadow(3, 18, 24)
	_save("book_stack")


## An iron stand with three candles.
func _candles() -> void:
	_new(19, 36)
	_blk(8, 15, 10, 31, IRON_L, IRON, WOOD_D)
	_blk(5, 31, 13, 32, IRON_L, IRON, WOOD_D)
	_r(2, 16, 16, 17, IRON)
	for at: Array in [[2, 10], [8, 7], [14, 10]]:
		var x: int = at[0]
		var y: int = at[1]
		_r(x, y, x + 2, 15, PAPER)
		_r(x + 2, y + 1, x + 2, 15, PAPER_D)
		_p(x + 1, y - 1, FLAME_D)
		_p(x + 1, y - 2, FLAME)
		_p(x + 1, y - 3, FLAME)
		_p(x, y - 2, FLAME_D)
		_p(x + 1, y - 4, FLAME_D)
	_shadow(5, 13, 32)
	_save("candles")


## Loose pages and a fallen book on the floor.
func _pages() -> void:
	_new(70, 34)
	for at: Array in [[6, 6], [24, 24], [52, 8], [44, 27]]:
		var x: int = at[0]
		var y: int = at[1]
		_r(x + 1, y, x + 7, y, PAPER)
		_r(x, y + 1, x + 6, y + 3, PAPER)
		_r(x + 1, y + 4, x + 7, y + 4, PAPER_D)
		_r(x + 2, y + 2, x + 5, y + 2, IRON_L)
	_blk(58, 22, 66, 28, BOOKS[0].lightened(0.2), BOOKS[0], BOOKS[0].darkened(0.35))
	_r(60, 24, 64, 24, GOLD)
	_save("pages")

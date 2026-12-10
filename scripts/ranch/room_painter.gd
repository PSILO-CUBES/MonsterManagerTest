class_name RoomPainter
extends RefCounted
## Paints the ground as pixel art: station rooms, the platform, the floating
## island and the tile outlines. Everything here works in art pixels (one art
## pixel is RanchArt.PX world pixels) and is only painted once, then reused.
##
## To paint a floor yourself, save a tileable PNG as res://art/floors/<style>.png
## where <style> is a key of RanchArt.FLOORS.

## Centre-to-side size of a tile, and how far apart rows are.
const HALF := 80
const ROW := 120
## Path left between a room and the edge of its tiles.
const GAP := 2
## Width of the raised border.
const BORDER := 5
## Height of the border above the island.
const LIFT := 4
## How far the island sticks out past the outer tiles, and its cliff below.
const SHORE := 11
const CLIFF := 74

const CACHE_DIR := "user://paint_cache"
const CACHE_VERSION := 2

static var _cache := {}
static var _cache_mutex := Mutex.new()
static var _noise: FastNoiseLite
static var _noise_mutex := Mutex.new()
static var _save_tasks: Array[int] = []
static var _save_mutex := Mutex.new()


## Packs a Color into little-endian RGBA8 uint32 for PackedByteArray.encode_u32().
static func abgr(color: Color) -> int:
	return (color.a8 << 24) | (color.b8 << 16) | (color.g8 << 8) | color.r8


## Paints `height` rows in parallel across worker threads. `paint_band(y0, y1)`
## returns a PackedByteArray of `(y1 - y0) * row_stride` bytes.
static func paint_rows(height: int, row_stride: int, paint_band: Callable) -> PackedByteArray:
	if height <= 0:
		return PackedByteArray()
	var workers := maxi(1, OS.get_processor_count())
	var bands := mini(workers * 2, maxi(1, height / 16))
	if bands <= 1:
		return paint_band.call(0, height)
	var band_rows := ceili(float(height) / bands)
	var actual_bands := ceili(float(height) / band_rows)
	var chunks: Array[PackedByteArray] = []
	chunks.resize(actual_bands)
	var group := WorkerThreadPool.add_group_task(func(band: int) -> void:
		var y0 := band * band_rows
		var y1 := mini(height, y0 + band_rows)
		chunks[band] = paint_band.call(y0, y1)
	, actual_bands, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var out := PackedByteArray()
	for chunk in chunks:
		if not chunk.is_empty():
			out.append_array(chunk)
	if out.size() != height * row_stride:
		out.resize(height * row_stride)
	return out


## Whether a cached procedural image exists on disk for `key`.
static func cache_has(key: String) -> bool:
	return FileAccess.file_exists(_cache_path(key))


## Loads a cached procedural image from user://paint_cache if present.
static func cache_load(key: String) -> Image:
	var path := _cache_path(key)
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image


## Saves a procedural image to user://paint_cache atomically.
static func cache_save(key: String, image: Image) -> void:
	if image == null or image.is_empty():
		return
	var dir := ProjectSettings.globalize_path(CACHE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var target := ProjectSettings.globalize_path(_cache_path(key))
	var tmp := "%s.%d.tmp.png" % [target, Time.get_ticks_usec()]
	if image.save_png(tmp) == OK:
		if DirAccess.rename_absolute(tmp, target) != OK:
			DirAccess.remove_absolute(tmp)


## Queues a disk cache save in the background so it adds 0 ms to loading.
static func cache_save_async(key: String, image: Image) -> void:
	var copy := image.duplicate()
	var task := WorkerThreadPool.add_task(func() -> void:
		cache_save(key, copy)
	)
	_save_mutex.lock()
	var remaining: Array[int] = []
	for id in _save_tasks:
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
		else:
			remaining.append(id)
	remaining.append(task)
	_save_tasks = remaining
	_save_mutex.unlock()


## Waits for any background PNG cache writes to finish before shutdown.
static func flush_cache_saves() -> void:
	_save_mutex.lock()
	var tasks := _save_tasks.duplicate()
	_save_tasks.clear()
	_save_mutex.unlock()
	for id in tasks:
		WorkerThreadPool.wait_for_task_completion(id)


static func _cache_path(key: String) -> String:
	return "%s/v%d_%s.png" % [CACHE_DIR, CACHE_VERSION, key.md5_text()]


static func _cache_get(key: String) -> Variant:
	_cache_mutex.lock()
	var value = _cache.get(key)
	_cache_mutex.unlock()
	return value


static func _cache_put(key: String, value: Variant) -> Variant:
	_cache_mutex.lock()
	if not _cache.has(key):
		_cache[key] = value
	var stored = _cache[key]
	_cache_mutex.unlock()
	return stored


## A painted picture and where its top-left corner goes, in art pixels from the
## middle of the first tile given.
class Picture:
	var texture: ImageTexture
	var corner := Vector2i.ZERO


# --- Pictures ---------------------------------------------------------------

## A station's room or the platform, for tiles listed relative to anything.
static func room(style: String, cells: Array) -> Picture:
	var spots := _spots(cells)
	var key := "room %s %s" % [style, spots]
	var hit = _cache_get(key)
	if hit != null:
		return hit
	var painted: Picture = null
	if _override(style) == null:
		var disk_key := "%s_%s" % [key, str(RanchArt.floor_of(style))]
		var cached := cache_load(disk_key)
		if cached != null:
			painted = _picture(cached, _spots_corner(spots, HALF, LIFT + 5))
		else:
			painted = _paint_room(style, cells, spots)
			cache_save_async(disk_key, painted.texture.get_image())
	else:
		painted = _paint_room(style, cells, spots)
	return _cache_put(key, painted)


## The whole island, in the look of a theme.
static func island(cells: Array, theme_id := "sky_garden") -> Picture:
	var look_id: String = ThemeData.THEMES[theme_id]["look"]
	var key := "island %d %s" % [cells.size(), look_id]
	var hit = _cache_get(key)
	if hit != null:
		return hit
	var spots := _spots(cells)
	var look := ThemeLooks.of(theme_id)
	var painted: Picture = null
	if cells.size() > 1:
		var disk_key := "%s_%s" % [key, str(look["ground"][0])]
		var cached := cache_load(disk_key)
		if cached != null:
			painted = _picture(cached, _spots_corner(spots, HALF, SHORE + CLIFF))
		else:
			painted = _paint_island(spots, look)
			cache_save_async(disk_key, painted.texture.get_image())
	else:
		painted = _paint_island(spots, look)
	return _cache_put(key, painted)


## A line just inside the edge of some tiles, optionally dashed, with a tint
## across the middle.
static func frame_of(cells: Array, color: Color, tint: Color, inset: int, width: int, dashed := false) -> Picture:
	var spots := _spots(cells)
	var key := "frame %s %s %s %d %d %s" % [spots, color, tint, inset, width, dashed]
	var hit = _cache_get(key)
	if hit != null:
		return hit
	var mask := Mask.new(spots, HALF, 2)
	var depth := mask.depth()
	var image := mask.blank()
	for y in mask.height:
		for x in mask.width:
			var d := depth[y * mask.width + x]
			if d <= inset:
				continue
			if d > inset + width:
				image.set_pixel(x, y, tint)
			elif not dashed or posmod((x + y * 2) / 7, 2) == 0:
				image.set_pixel(x, y, color)
	return _cache_put(key, _picture(image, mask.corner))


## A miniature of a station's shape, `half` art pixels from centre to side.
static func icon(station_id: String, half: int) -> Picture:
	var key := "icon %s %d" % [station_id, half]
	var hit = _cache_get(key)
	if hit != null:
		return hit
	var spots: Array[Vector2i] = []
	var row := roundi(half * 1.5)
	for offset: Vector2i in RanchData.STATIONS[station_id]["shape"]:
		spots.append(Vector2i(offset.x * half * 2 + offset.y * half, offset.y * row))
	var mask := Mask.new(spots, half, 3)
	var image := mask.blank()
	var theme := RanchData.theme_of(station_id)
	var rim: Array = RanchArt.border_of(theme)
	var floor_color := Color(RanchArt.floor_of(theme)[1])
	for spot in spots:
		var one := Mask.new([spot], half, 1)
		var depth := one.depth()
		for y in one.height:
			for x in one.width:
				if depth[y * one.width + x] > 0:
					var at := Vector2i(x, y) + one.corner - mask.corner
					var edge: bool = depth[y * one.width + x] <= 2
					image.set_pixel(at.x, at.y, Color(rim[0]) if edge else floor_color)
	# A darker edge underneath, like the rooms themselves.
	var flat := image.duplicate()
	for y in range(2, mask.height):
		for x in mask.width:
			if flat.get_pixel(x, y).a == 0.0 and flat.get_pixel(x, y - 2).a > 0.0:
				image.set_pixel(x, y, Color(rim[2]))
	# Centre the picture on the whole shape.
	var picture := _picture(image, Vector2i(-mask.width / 2, -mask.height / 2))
	return _cache_put(key, picture)


# --- Things that stand up ---------------------------------------------------

## A soft oval for the ground, `width` art pixels across.
static func shadow(width: int) -> ImageTexture:
	var key := "shadow %d" % width
	var hit = _cache_get(key)
	if hit != null:
		return hit
	return _cache_put(key, ImageTexture.create_from_image(shadow_image(width)))


## The same as a picture to paint with.
static func shadow_image(width: int) -> Image:
	var height := maxi(4, roundi(width * 0.36))
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var from_middle := Vector2((x + 0.5) / width, (y + 0.5) / height) * 2.0 - Vector2.ONE
			if from_middle.length_squared() <= 1.0:
				image.set_pixel(x, y, Color(0.08, 0.08, 0.16, 0.3))
	return image


## The posts and ropes around a room, as things for RanchArt.standing_sprite().
## `at` is the middle of the room's first tile.
static func fittings(style: String, cells: Array, at: Vector2) -> Array[Dictionary]:
	var spots := _spots(cells)
	var result: Array[Dictionary] = []
	var post := post_picture(style)
	for spot in _corner_posts(cells, spots, RanchArt.WALLS.has(style)):
		var thing := RanchArt.measured(post, 10)
		thing["ground"] = at + Vector2(spot + Vector2i(0, 2)) * RanchArt.PX
		thing["post"] = true
		result.append(thing)
	return result


## One corner post in the colours of a room's border.
static func post_picture(style: String) -> ImageTexture:
	var key := "post " + style
	var hit = _cache_get(key)
	if hit != null:
		return hit
	return _cache_put(key, ImageTexture.create_from_image(post_image(style)))


## The same as a picture to paint with.
static func post_image(style: String) -> Image:
	# Two empty rows under the post: room for it to stand in.
	var image := Image.create_empty(7, 10, false, Image.FORMAT_RGBA8)
	_draw_post(image, Vector2i(3, 5), Color(RanchArt.border_of(style)[0]),
			Color(RanchArt.border_of(style)[1]), Color(RanchArt.border_of(style)[2]))
	return image


# --- Painting ---------------------------------------------------------------

static func _spots(cells: Array) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for hex: Vector2i in cells:
		var step: Vector2i = hex - cells[0]
		spots.append(Vector2i(step.x * HALF * 2 + step.y * HALF, step.y * ROW))
	return spots


static func _picture(image: Image, corner: Vector2i) -> Picture:
	var picture := Picture.new()
	picture.texture = ImageTexture.create_from_image(image)
	picture.corner = corner
	return picture


static func _paint_room(style: String, cells: Array, spots: Array[Vector2i]) -> Picture:
	var mask := Mask.new(spots, HALF, LIFT + 5)
	var depth := mask.depth()
	var image := mask.blank()
	var rim_top := Color(RanchArt.border_of(style)[0])
	var rim_light := Color(RanchArt.border_of(style)[1])
	var rim_side := Color(RanchArt.border_of(style)[2])
	var override := _override(style)
	var middle := Vector2.ZERO
	for spot in spots:
		middle += Vector2(spot) / spots.size()
	var w := mask.width
	var top := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < mask.height and depth[y * w + x] > GAP

	for y in mask.height:
		for x in w:
			var at := Vector2i(x, y) + mask.corner
			if top.call(x, y):
				var inward: int = depth[y * w + x] - GAP
				var color: Color
				if inward <= BORDER:
					color = rim_top
					if inward <= 2 and not top.call(x, y - 3):
						color = rim_light
					elif inward == BORDER:
						color = rim_side
				else:
					if override != null:
						color = override.get_pixel(posmod(at.x, override.get_width()),
								posmod(at.y, override.get_height()))
					else:
						color = _floor(style, at, at - Vector2i(middle.round()))
					# The border shades the floor along the far side.
					if inward <= BORDER + 3 and not _is_floor(depth, mask, x, y - 4):
						color = color.darkened(0.22)
					elif inward <= BORDER + 1:
						color = color.darkened(0.1)
				image.set_pixel(x, y, color)
				continue
			# The side of the raised bed, then its shadow on the grass.
			for drop in range(1, LIFT + 4):
				if top.call(x, y - drop):
					if drop <= LIFT:
						image.set_pixel(x, y, rim_side if drop < LIFT else rim_side.darkened(0.2))
					else:
						image.set_pixel(x, y, Color(0.1, 0.16, 0.12, 0.3))
					break

	return _picture(image, mask.corner)


static func _is_floor(depth: PackedInt32Array, mask: Mask, x: int, y: int) -> bool:
	return y >= 0 and depth[y * mask.width + x] > GAP + BORDER


static func _override(style: String) -> Image:
	var path := "res://art/floors/%s.png" % style
	if not ResourceLoader.exists(path):
		return null
	var image: Image = (load(path) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


## Where the border turns a corner, far to near so near posts overlap. With
## `walled`, none at the back corners (upper left, top, upper right): the wall
## along the back edges ends there and a post would stick out through it.
static func _corner_posts(cells: Array, spots: Array[Vector2i], walled := false) -> Array[Vector2i]:
	var reach := GAP + 3
	var corners := [
		Vector2i(HALF - reach, -HALF / 2 + 1), Vector2i(HALF - reach, HALF / 2 - 1),
		Vector2i(0, HALF - reach - 1), Vector2i(-HALF + reach, HALF / 2 - 1),
		Vector2i(-HALF + reach, -HALF / 2 + 1), Vector2i(0, -HALF + reach + 1),
	]
	var posts: Array[Vector2i] = []
	for n in cells.size():
		for i in 6:
			# Corner i touches the neighbours across edges i - 1 and i.
			var hex: Vector2i = cells[n]
			if cells.has(hex + HexGrid.NEIGHBORS[i]) or cells.has(hex + HexGrid.NEIGHBORS[(i + 5) % 6]):
				continue
			if walled and i in [0, 4, 5]:
				continue
			# HexGrid's corner 0 is the upper right one, as here.
			posts.append(spots[n] + corners[i])
	posts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)
	return posts


static func _put(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


static func _draw_post(image: Image, at: Vector2i, top: Color, light: Color, side: Color) -> void:
	for x in range(-3, 4):
		for y in range(-5, 3):
			if absi(x) == 3 and (y == -5 or y == 2):
				continue
			var color := side if x > 0 else side.lightened(0.12)
			if y <= -2:
				color = light if y == -5 or (x < -1 and y < -3) else top
			_put(image, at.x + x, at.y + y, color)


static func _spots_corner(spots: Array[Vector2i], half: int, margin: int) -> Vector2i:
	var low := Vector2i(spots[0])
	for spot: Vector2i in spots:
		low = low.min(spot)
	return low - Vector2i(half + margin, half + margin)


static func _paint_island(spots: Array[Vector2i], look: Dictionary) -> Picture:
	var mask := Mask.new(spots, HALF, SHORE + CLIFF)
	mask.grow(SHORE)
	var depth := mask.depth()
	var w := mask.width
	var h := mask.height
	var corner := mask.corner
	var lowest := PackedInt32Array()
	lowest.resize(w)
	lowest.fill(-1)
	for column in w:
		for y in range(h - 1, -1, -1):
			if depth[y * w + column] > 0:
				lowest[column] = y
				break

	var tones: Array = look["ground"][0]
	var base: Color = tones[0]
	var base_abgr := abgr(base)
	var alt_abgr := abgr(tones[1])
	var detail_abgr := abgr(tones[2])
	var light_abgr := abgr(tones[3])
	var edge_dark_abgr := abgr(base.darkened(0.25))
	var lit_abgr := abgr(look["island"][0].lerp(base, 0.35))
	var marks: Dictionary = ThemeLooks.MARKS[look["marks"]]
	var dark_marks: Array = marks["dark"]
	var light_marks: Array = marks["light"]

	var data := paint_rows(h, w * 4, func(y0: int, y1: int) -> PackedByteArray:
		var band := PackedByteArray()
		band.resize((y1 - y0) * w * 4)
		var noise := _make_patch_noise()
		for y in range(y0, y1):
			var row_off := y * w
			var dst_row := (y - y0) * w * 4
			var ay := y + corner.y
			var cy := floori(ay / 11.0)
			var dy := ay - cy * 11 - 2
			for column in w:
				var d := depth[row_off + column]
				if d <= 0:
					continue
				var out_off := dst_row + column * 4
				if d <= 2:
					var above := y >= 3 and depth[(y - 3) * w + column] > 0
					band.encode_u32(out_off, edge_dark_abgr if above else lit_abgr)
					continue
				var ax := column + corner.x
				var cx := floori(ax / 13.0)
				var roll := _hash(cx, cy)
				var dot := Vector2i(ax - cx * 13 - 2 - int(_hash(cy, cx) * 6.0),
						dy - int(_hash(cx + 7, cy) * 4.0))
				if roll < 0.34:
					if dot in dark_marks:
						band.encode_u32(out_off, detail_abgr)
						continue
					if dot in light_marks:
						band.encode_u32(out_off, light_abgr)
						continue
				elif roll > 0.96 and dot.x >= 0 and dot.x < 2 and dot.y == 0:
					band.encode_u32(out_off, light_abgr)
					continue
				band.encode_u32(out_off, alt_abgr if noise.get_noise_2d(ax, ay * 1.3) > 0.22 else base_abgr)
		return band
	)
	var image := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	hang_cliff(image, lowest, look)
	return _picture(image, corner)


## Hangs the cliff under an island's grass: overhang, soil, deeper soil, then
## rock. `lowest` is the last row of grass in each column, -1 where there is none.
static func hang_cliff(image: Image, lowest: PackedInt32Array, look: Dictionary) -> void:
	var w := image.get_width()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5

	# How deep the rock hangs under each column: overlapping points.
	var hang := PackedInt32Array()
	hang.resize(w)
	hang.fill(10)
	var x := 8
	while x < w - 8:
		var half := rng.randi_range(14, 34)
		var drop := rng.randi_range(16, CLIFF - 32)
		for i in range(maxi(0, x - half), mini(w, x + half)):
			var reach := 10 + int(drop * (1.0 - absf(i - x) / half))
			hang[i] = maxi(hang[i], reach)
		x += rng.randi_range(half / 2 + 4, half + 8)

	for column in w:
		if lowest[column] < 0:
			continue
		var fringe := 3 + (2 if posmod(column / 3, 4) == 0 else 0) + (1 if posmod(column / 2, 3) == 0 else 0)
		var total := 26 + hang[column]
		for drop in range(1, total):
			var y := lowest[column] + drop
			if y >= image.get_height():
				break
			var color := _cliff_color(column, y, drop, fringe, look["island"])
			if drop >= total - 2:
				color = look["island"][7]
			image.set_pixel(column, y, color)


## The colour of an island's side, `drop` pixels below its grass.
static func _cliff_color(column: int, y: int, drop: int, fringe: int, tones: Array) -> Color:
	if drop <= fringe:
		return tones[1]
	if drop <= 15:
		return tones[2] if _hash(column / 3, y / 2) < 0.12 else tones[3]
	if drop <= 25:
		return tones[3] if _hash(column / 4, y / 3) < 0.1 else tones[4]
	return tones[5] if posmod(column + y / 2, 23) < 7 else tones[6]


# --- Floors -----------------------------------------------------------------

static func _hash(x: int, y: int) -> float:
	return float(posmod(hash(Vector2i(x, y)), 1000)) / 1000.0


static func _make_patch_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	return noise


static func _patch(at: Vector2i) -> float:
	_noise_mutex.lock()
	if _noise == null:
		_noise = _make_patch_noise()
	var value := _noise.get_noise_2d(at.x, at.y * 1.3)
	_noise_mutex.unlock()
	return value


## The colour of one pixel of an island's ground.
static func _ground(at: Vector2i, look: Dictionary) -> Color:
	var tones: Array = look["ground"][0]
	var cx := floori(at.x / 13.0)
	var cy := floori(at.y / 11.0)
	var roll := _hash(cx, cy)
	var dot := Vector2i(at.x - cx * 13 - 2 - int(_hash(cy, cx) * 6.0),
			at.y - cy * 11 - 2 - int(_hash(cx + 7, cy) * 4.0))
	if roll < 0.34:
		var marks: Dictionary = ThemeLooks.MARKS[look["marks"]]
		if dot in marks["dark"]:
			return tones[2]
		if dot in marks["light"]:
			return tones[3]
	elif roll > 0.96 and dot.x >= 0 and dot.x < 2 and dot.y == 0:
		return tones[3]
	return tones[1] if _patch(at) > 0.22 else tones[0]


## A whole picture of ground like the island's. Much quicker than painting a
## large area pixel by pixel.
static func ground_image(width: int, height: int, look: Dictionary) -> Image:
	var base_abgr := abgr(look["ground"][0][0])
	var alt_abgr := abgr(look["ground"][0][1])
	var detail_abgr := abgr(look["ground"][0][2])
	var light_abgr := abgr(look["ground"][0][3])
	var marks: Dictionary = ThemeLooks.MARKS[look["marks"]]
	var dark_marks: Array = marks["dark"]
	var light_marks: Array = marks["light"]
	# The darker patches; 155 corresponds to 0.22 in _patch().
	var patches := _make_patch_noise().get_image(width, height, false, false, false).get_data()
	var data := paint_rows(height, width * 4, func(y0: int, y1: int) -> PackedByteArray:
		var band := PackedByteArray()
		band.resize((y1 - y0) * width * 4)
		for y in range(y0, y1):
			var src_row := y * width
			var dst_row := (y - y0) * width * 4
			for x in width:
				band.encode_u32(dst_row + x * 4, alt_abgr if patches[src_row + x] > 155 else base_abgr)
		return band
	)
	# The marks and specks, on the same grid as the floor pattern.
	for cy in height / 11 + 1:
		for cx in width / 13 + 1:
			var roll := _hash(cx, cy)
			var at := Vector2i(cx * 13 + 2 + int(_hash(cy, cx) * 6.0),
					cy * 11 + 2 + int(_hash(cx + 7, cy) * 4.0))
			if roll < 0.34:
				for dot: Vector2i in dark_marks:
					var px := at.x + dot.x
					var py := at.y + dot.y
					if px >= 0 and py >= 0 and px < width and py < height:
						data.encode_u32((py * width + px) * 4, detail_abgr)
				for dot: Vector2i in light_marks:
					var px := at.x + dot.x
					var py := at.y + dot.y
					if px >= 0 and py >= 0 and px < width and py < height:
						data.encode_u32((py * width + px) * 4, light_abgr)
			elif roll > 0.96:
				if at.x >= 0 and at.y >= 0 and at.x < width and at.y < height:
					data.encode_u32((at.y * width + at.x) * 4, light_abgr)
				if at.x + 1 >= 0 and at.y >= 0 and at.x + 1 < width and at.y < height:
					data.encode_u32((at.y * width + at.x + 1) * 4, light_abgr)
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)


## The colour of one floor pixel. `local` is measured from the room's middle.
static func _floor(style: String, at: Vector2i, local: Vector2i) -> Color:
	var entry: Array = RanchArt.floor_of(style)
	var base := Color(entry[1])
	var alt := Color(entry[2])
	var detail := Color(entry[3])
	var light := Color(entry[4])
	var plain := alt if _patch(at) > 0.22 else base
	var x := at.x
	var y := at.y
	match entry[0]:
		"grass":
			var cx := floori(x / 13.0)
			var cy := floori(y / 11.0)
			var roll := _hash(cx, cy)
			var px := x - cx * 13 - 2 - int(_hash(cy, cx) * 6.0)
			var py := y - cy * 11 - 2 - int(_hash(cx + 7, cy) * 4.0)
			if roll < 0.34:
				# A little tuft.
				if (py == 0 and (px == 0 or px == 4)) or (py == 1 and (px == 1 or px == 3)) or (py == 2 and px == 2):
					return detail
				if py == 1 and px == 2:
					return light
			elif roll > 0.9:
				if absi(px - 2) + absi(py - 2) == 1:
					return Color("ffffff") if roll > 0.95 else Color("d77bba")
				if px == 2 and py == 2:
					return Color("fbf236")
			return plain
		"sand", "stone":
			var cx := floori(x / 12.0)
			var cy := floori(y / 9.0)
			var px := x - cx * 12 - int(_hash(cx, cy + 3) * 7.0)
			var py := y - cy * 9 - int(_hash(cx + 5, cy) * 5.0)
			if _hash(cx, cy) < 0.3 and px >= 0 and px < 4 and py >= 0 and py < 3:
				if py == 2:
					return detail if px > 0 else plain
				return light if py == 0 and (px == 1 or px == 2) else alt.darkened(0.08)
			if entry[0] == "stone" and absf(_patch(at + Vector2i(91, 17))) < 0.012:
				return detail
			if _hash(x, y) < (0.015 if entry[0] == "stone" else 0.05):
				return detail.lerp(plain, 0.5)
			return plain
		"planks":
			var row := floori(y / 9.0)
			var along := x + int(_hash(row, 3) * 40.0)
			var board := floori(along / 40.0)
			var shade := base if _hash(board, row) < 0.5 else alt
			var py := y - row * 9
			var bx := along - board * 40
			if py == 0 or bx == 0:
				return detail
			if (bx == 3 or bx == 37) and py == 4:
				return detail
			if py == 1 and _hash(floori(along / 11.0), y) < 0.6:
				return light
			if _hash(floori(along / 5.0), y) < 0.14:
				return shade.darkened(0.12)
			return shade
		"tiles":
			var tx := posmod(x, 16)
			var ty := posmod(y, 12)
			if tx == 0 or ty == 0:
				return detail
			if tx == 1 or ty == 1:
				return light
			return base if posmod(floori(x / 16.0) + floori(y / 12.0), 2) == 0 else alt
		"water":
			# Plain water: water_ripples.gdshader draws the patches, ripples and glints.
			return base
		"track":
			var lane := posmod(y, 20)
			if lane < 2:
				return detail if _hash(x / 3, y) > 0.05 else plain
			if lane == 2:
				return base.darkened(0.14)
			if _hash(x, y) < 0.07:
				return alt.darkened(0.1)
			return plain
		"straw":
			for layer in 2:
				var sx := x + layer * 5
				var sy := y + layer * 3
				var cx := floori(sx / 9.0)
				var cy := floori(sy / 7.0)
				var px := sx - cx * 9 - 1
				var py := sy - cy * 7 - 1
				var lean := 1 if _hash(cx, cy + layer * 19) < 0.5 else -1
				var line := py == (px / 2 if lean > 0 else 3 - px / 2)
				if px >= 0 and px < 7 and line and _hash(cx + layer, cy) < 0.8:
					return light if layer == 1 else detail
			return plain
		"plaza":
			return _plaza(local, base, alt, detail, light)
		"mat":
			var u := posmod(x + y * 2, 28)
			var v := posmod(x - y * 2, 28)
			if (u < 2 and posmod(v, 5) < 3) or (v < 2 and posmod(u, 5) < 3):
				return detail
			var check := posmod(floori((x + y * 2) / 28.0) + floori((x - y * 2) / 28.0), 2)
			return base if check == 0 else alt
	return base


## Rings of paving around the middle of the platform, with a sun in the centre.
static func _plaza(local: Vector2i, base: Color, alt: Color, detail: Color, light: Color) -> Color:
	var flat := Vector2(local.x + 0.5, (local.y + 0.5) / RanchData.TILT)
	var radius := flat.length()
	if radius < 36.0:
		var angle := flat.angle()
		var spoke := absf(fposmod(angle + PI / 8.0, PI / 4.0) - PI / 8.0)
		var long := 24.0 if posmod(roundi(angle / (PI / 4.0)), 2) == 0 else 15.0
		if radius < 5.0:
			return Color("df7126")
		if radius < long * (1.0 - spoke * 2.6):
			return Color("fbf236") if angle < 0.0 else Color("d9a066")
		if radius > 32.0:
			return detail
		return light
	var ring := floori((radius - 36.0) / 15.0)
	var across := radius - 36.0 - ring * 15.0
	var count := 12 + ring * 7
	var turn := (flat.angle() / TAU + 0.5) * count + _hash(ring, 1)
	var stone := posmod(floori(turn), count)
	var along := fposmod(turn, 1.0) * TAU * radius / count
	if across < 1.4 or along < 1.4:
		return detail
	if across < 2.8:
		return light
	return base if _hash(stone, ring) < 0.55 else alt


# --- Masks ------------------------------------------------------------------

## Which pixels a group of tiles covers, and how deep inside each one is.
class Mask:
	var width := 0
	var height := 0
	## Art pixel position of the mask's top-left, from the first tile's middle.
	var corner := Vector2i.ZERO
	var filled := PackedByteArray()

	func _init(spots: Array, half: int, margin: int) -> void:
		var low := Vector2i(spots[0])
		var high := Vector2i(spots[0])
		for spot: Vector2i in spots:
			low = low.min(spot)
			high = high.max(spot)
		corner = low - Vector2i(half + margin, half + margin)
		var far := high + Vector2i(half + margin, half + margin)
		width = far.x - corner.x
		height = far.y - corner.y
		filled.resize(width * height)
		for spot: Vector2i in spots:
			var center := spot - corner
			for dy in range(-half, half):
				var y := absf(dy + 0.5)
				# Full width in the middle band, then slanting in two for one.
				var reach := half if y <= half * 0.5 else roundi((half - y) * 2.0)
				var row := (center.y + dy) * width
				for x in range(center.x - reach, center.x + reach):
					filled[row + x] = 1

	func blank() -> Image:
		return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)

	## Distance in pixels from each filled pixel to the nearest empty one.
	func depth() -> PackedInt32Array:
		var d := PackedInt32Array()
		d.resize(width * height)
		for i in d.size():
			d[i] = 30000 if filled[i] == 1 else 0
		# Two sweeps, counting 3 for a straight step and 4 for a diagonal one.
		for y in range(1, height - 1):
			for x in range(1, width - 1):
				var i := y * width + x
				if d[i] > 0:
					d[i] = mini(d[i], mini(mini(d[i - 1] + 3, d[i - width] + 3),
							mini(d[i - width - 1] + 4, d[i - width + 1] + 4)))
		for y in range(height - 2, 0, -1):
			for x in range(width - 2, 0, -1):
				var i := y * width + x
				if d[i] > 0:
					d[i] = mini(d[i], mini(mini(d[i + 1] + 3, d[i + width] + 3),
							mini(d[i + width + 1] + 4, d[i + width - 1] + 4)))
		for i in d.size():
			d[i] = (d[i] + 2) / 3
		return d

	## Widens the filled area by some pixels.
	func grow(by: int) -> void:
		var inverse := Mask.new([Vector2i.ZERO], 1, 0)
		inverse.width = width
		inverse.height = height
		inverse.filled.resize(width * height)
		for i in filled.size():
			inverse.filled[i] = 1 - filled[i]
		var away := inverse.depth()
		for y in range(1, height - 1):
			for x in range(1, width - 1):
				var i := y * width + x
				if filled[i] == 0 and away[i] <= by:
					filled[i] = 1

extends RefCounted
## Paints the ground of a hunting ground from its Terrain, in art pixels: raised
## grass with cliffs and ramps, dirt paths, water and rock walls. It touches
## nothing on screen, so it can run on another thread.

## Art pixels along a side of a cell.
const SIDE := Terrain.CELL / RanchArt.PX
## How far the edges between kinds of ground wander, in art pixels.
const WANDER := 4.5
## Half the width of a dirt path, in art pixels.
const ROAD := 13

enum Kind { GRASS, PATH, WATER, WALL, FACE, RAMP, VOID }
## The open sky round floating islands, from the top of the map to the bottom.
const SKY: Array[Color] = [Color("6fb8e8"), Color("a8dcf4")]


## `look` is from ThemeLooks, and `grass` the bare low ground, a
## RoomPainter.ground_image() the size of the whole place.
static func paint(terrain: Terrain, grass: Image, look: Dictionary) -> Image:
	var cells := terrain.size
	var kinds := PackedByteArray()
	var levels := PackedByteArray()
	kinds.resize(cells.x * cells.y)
	levels.resize(cells.x * cells.y)
	for y in cells.y:
		for x in cells.x:
			var cell := Vector2i(x, y)
			var kind := Kind.GRASS
			if terrain.is_ramp(cell):
				kind = Kind.RAMP
			elif terrain.is_face(cell):
				kind = Kind.FACE
			else:
				match terrain.thing(cell):
					",":
						kind = Kind.PATH
					"~":
						kind = Kind.WATER
					"#":
						kind = Kind.WALL
					"_":
						kind = Kind.VOID
			kinds[y * cells.x + x] = kind
			levels[y * cells.x + x] = terrain.level(cell)

	var width := grass.get_width()
	var height := grass.get_height()
	var sideways := _wander(width, height, 11)
	var downwards := _wander(width, height, 12)
	var grass_data := grass.get_data()
	var road := _road(terrain, width, height)

	var tones: Array = look["ground"]
	var tones_abgr: Array = []
	for level_tones: Array in tones:
		tones_abgr.append(_abgr_list(level_tones))
	var shades := {}
	for i in tones_abgr[0].size():
		shades[tones_abgr[0][i]] = i
	var path_abgr := _abgr_list(look["path"])
	var wall_abgr := _abgr_list(look["wall"])
	var earth_abgr := _abgr_list(look["earth"])
	var stone_abgr := _abgr_list(look["stone"])
	var fringe0_abgr := RoomPainter.abgr(look["fringe"][0])
	var water_abgr := _abgr_list(look["water"]) if look.has("water") else _abgr_list([
		Color("3b6f9e"),
		Color("386996"),
		Color("306082"),
		Color("5fcde4"),
		Color("cbdbfc"),
	])
	var ramp_abgr := _abgr_list([
		Color("45283c"),
		Color("d9a066"),
		Color("8f563b"),
		Color("eec39a"),
		Color("d09a62"),
		Color("a8704a"),
		Color("663931"),
	])

	var workers := maxi(1, OS.get_processor_count())
	var cell_bands := mini(workers * 2, maxi(1, cells.y / 2))
	var rows_per_band := ceili(float(cells.y) / cell_bands)
	var actual_bands := ceili(float(cells.y) / rows_per_band)
	var chunks: Array[PackedByteArray] = []
	chunks.resize(actual_bands)
	var half_side := SIDE / 2.0
	var side_half_i := SIDE / 2
	var last := SIDE - 1

	var group := WorkerThreadPool.add_group_task(func(band_idx: int) -> void:
		var r0 := band_idx * rows_per_band
		var r1 := mini(cells.y, r0 + rows_per_band)
		var py0 := r0 * SIDE
		var py1 := mini(height, r1 * SIDE)
		var band := grass_data.slice(py0 * width * 4, py1 * width * 4)
		for row in range(r0, r1):
			for column in cells.x:
				if _plain(kinds, levels, cells, column, row):
					continue
				for y in range(row * SIDE, mini(height, (row + 1) * SIDE)):
					var dst_row := (y - py0) * width * 4
					var src_row := y * width * 4
					var noise_row := y * width
					for x in range(column * SIDE, (column + 1) * SIDE):
						var i := noise_row + x
						var wx := clampi(x + int((sideways[i] - 128) / 128.0 * WANDER * 1.8), 0, width - 1)
						var wy := clampi(y + int((downwards[i] - 128) / 128.0 * WANDER), 0, height - 1)
						var cx := wx / SIDE
						var cy := wy / SIDE
						if kinds[cy * cells.x + cx] == Kind.RAMP or kinds[row * cells.x + column] == Kind.RAMP:
							wx = x
							wy = y
							cx = column
							cy = row
						var at := cy * cells.x + cx
						var kind := kinds[at]
						var level := levels[at]
						var lx := wx - cx * SIDE
						var ly := wy - cy * SIDE
						var up := at - cells.x if cy > 0 else at
						var down := at + cells.x if cy < cells.y - 1 else at
						var left := at - 1 if cx > 0 else at
						var right := at + 1 if cx < cells.x - 1 else at
						var ground := kind == Kind.GRASS or kind == Kind.PATH
						var rim := 0.0
						if ground or kind == Kind.WATER:
							var across := left if lx < side_half_i else right
							var along := up if ly < side_half_i else down
							var wet_across := kinds[across] == Kind.WATER
							var wet_along := kinds[along] == Kind.WATER
							if wet_across == wet_along and wet_across == ground:
								var dx := absf(lx + 0.5 - half_side)
								var dy := absf(ly + 0.5 - half_side)
								rim = sqrt(dx * dx + dy * dy)
								if rim > half_side:
									kind = Kind.WATER if ground else Kind.GRASS
									ground = not ground
						var color: int
						match kind:
							Kind.GRASS, Kind.PATH:
								var from_road: int = road[wy * width + wx]
								if from_road < ROAD:
									color = _path_abgr(x, y, ROAD - from_road, path_abgr)
								else:
									color = grass_data.decode_u32(src_row + x * 4)
									if level > 0:
										color = tones_abgr[level][shades.get(color, 0)]
							Kind.WATER:
								if rim > half_side - 3.0 and kinds[at] == Kind.WATER:
									color = water_abgr[3]
								else:
									color = _water_abgr(x, y, lx, ly, kinds[up], kinds[down], kinds[left], kinds[right], earth_abgr, water_abgr)
							Kind.WALL:
								color = _wall_abgr(x, y, lx, ly, kinds[up], kinds[down], kinds[left], kinds[right], wall_abgr)
							Kind.FACE:
								color = _face_abgr(x, y, lx, ly, level, kinds[left], kinds[right], levels[left], levels[right], tones_abgr, earth_abgr, stone_abgr, fringe0_abgr)
							Kind.RAMP:
								color = _ramp_abgr(x, y, lx, ly, kinds[left], kinds[right], ramp_abgr)
							Kind.VOID:
								color = grass_data.decode_u32(src_row + x * 4)
						if kind == Kind.GRASS or kind == Kind.PATH:
							color = _relief_abgr(color, lx, ly, last, level, kinds, levels, up, left, right, tones_abgr, earth_abgr, fringe0_abgr)
						band.encode_u32(dst_row + x * 4, color)
		chunks[band_idx] = band
	, actual_bands, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)

	var out_data := PackedByteArray()
	for chunk in chunks:
		if not chunk.is_empty():
			out_data.append_array(chunk)
	out_data = _open_sky_data(out_data, grass_data, width, height, terrain, look)
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out_data)


static func _abgr_list(colors: Array) -> Array[int]:
	var result: Array[int] = []
	for c: Color in colors:
		result.append(RoomPainter.abgr(c))
	return result


static func _darken_abgr(px: int, amount: float) -> int:
	var keep := 1.0 - amount
	var r := int((px & 0xFF) * keep)
	var g := int(((px >> 8) & 0xFF) * keep)
	var b := int(((px >> 16) & 0xFF) * keep)
	return (px & 0xFF000000) | (b << 16) | (g << 8) | r


## The sky where there is no ground. The islands get ragged, rounded shores, a
## rocky rim, and their soil hanging underneath.
static func _open_sky_data(out_data: PackedByteArray, grass_data: PackedByteArray,
		width: int, height: int, terrain: Terrain, look: Dictionary) -> PackedByteArray:
	var cells := terrain.size
	var solid := PackedByteArray()
	solid.resize(cells.x * cells.y)
	var any_sky := false
	for y in cells.y:
		for x in cells.x:
			var open := terrain.thing(Vector2i(x, y)) == "_"
			any_sky = any_sky or open
			solid[y * cells.x + x] = 0 if open else 1
	if not any_sky:
		return out_data

	var soil_abgr := _abgr_list(look["island"])
	var rough := _wander(width, height, 21)
	var land := PackedByteArray()
	land.resize(width * height)
	var workers := maxi(1, OS.get_processor_count())
	var y_bands := mini(workers * 2, maxi(1, height / 16))
	var rows_per_band := ceili(float(height) / y_bands)
	var actual_y_bands := ceili(float(height) / rows_per_band)
	var land_rows: Array[PackedByteArray] = []
	land_rows.resize(actual_y_bands)
	var land_group := WorkerThreadPool.add_group_task(func(band_idx: int) -> void:
		var y0 := band_idx * rows_per_band
		var y1 := mini(height, y0 + rows_per_band)
		var band := PackedByteArray()
		band.resize((y1 - y0) * width)
		for y in range(y0, y1):
			var gy := float(y) / SIDE - 0.5
			var cy0 := clampi(floori(gy), 0, cells.y - 1)
			var cy1 := clampi(floori(gy) + 1, 0, cells.y - 1)
			var fy := gy - floorf(gy)
			var dst_row := (y - y0) * width
			var rough_row := y * width
			for x in width:
				var gx := float(x) / SIDE - 0.5
				var cx0 := clampi(floori(gx), 0, cells.x - 1)
				var cx1 := clampi(floori(gx) + 1, 0, cells.x - 1)
				var fx := gx - floorf(gx)
				var near := lerpf(lerpf(solid[cy0 * cells.x + cx0], solid[cy0 * cells.x + cx1], fx),
						lerpf(solid[cy1 * cells.x + cx0], solid[cy1 * cells.x + cx1], fx), fy)
				if near + (rough[rough_row + x] - 128) / 128.0 * 0.28 > 0.44:
					band[dst_row + x] = 1
		land_rows[band_idx] = band
	, actual_y_bands, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(land_group)
	land = PackedByteArray()
	for chunk in land_rows:
		land.append_array(chunk)

	var clouds := _clouds(width, height)
	var sky_base: Array[int] = []
	var sky_cloud1: Array[int] = []
	var sky_cloud2: Array[int] = []
	for y in height:
		var c := SKY[0].lerp(SKY[1], snappedf(float(y) / height, 0.05))
		sky_base.append(RoomPainter.abgr(c))
		sky_cloud1.append(RoomPainter.abgr(c.lerp(Color.WHITE, 0.4)))
		sky_cloud2.append(RoomPainter.abgr(c.lerp(Color.WHITE, 0.75)))

	var x_bands := mini(workers * 2, maxi(1, width / 32))
	var cols_per_band := ceili(float(width) / x_bands)
	var actual_x_bands := ceili(float(width) / cols_per_band)
	var col_chunks: Array = []
	col_chunks.resize(actual_x_bands)
	var sky_group := WorkerThreadPool.add_group_task(func(band_idx: int) -> void:
		var x0 := band_idx * cols_per_band
		var x1 := mini(width, x0 + cols_per_band)
		var span := x1 - x0
		var rows: Array[PackedByteArray] = []
		rows.resize(height)
		for y in height:
			var r := PackedByteArray()
			r.resize(span * 4)
			rows[y] = r
		for x in range(x0, x1):
			var lx_off := (x - x0) * 4
			var cell_x := x / SIDE
			var below := 1000
			var hang := 0
			for y in height:
				var i := y * width + x
				var row_buf := rows[y]
				if land[i] == 1:
					below = 0
					var px := grass_data.decode_u32(i * 4) if solid[(y / SIDE) * cells.x + cell_x] == 0 else out_data.decode_u32(i * 4)
					var rim := 7
					for reach in range(1, 7):
						if x >= reach and land[i - reach] == 0 or x + reach < width and land[i + reach] == 0 \
								or y >= reach and land[i - reach * width] == 0 \
								or y + reach < height and land[i + reach * width] == 0:
							rim = reach
							break
					if rim <= 2:
						px = soil_abgr[2]
					elif rim <= 4:
						px = soil_abgr[0]
					row_buf.encode_u32(lx_off, px)
					continue
				below += 1
				if below == 1:
					hang = 12 + int(RoomPainter._hash(x / 5, y / SIDE) * 12.0 + RoomPainter._hash(x / 23, 7) * 14.0)
				var color: int
				if below <= hang:
					color = soil_abgr[0] if below < 3 else soil_abgr[2] if below < 11 else soil_abgr[3] if below < 22 else soil_abgr[4]
				elif clouds[i] == 2:
					color = sky_cloud2[y]
				elif clouds[i] == 1:
					color = sky_cloud1[y]
				else:
					color = sky_base[y]
				row_buf.encode_u32(lx_off, color)
		col_chunks[band_idx] = rows
	, actual_x_bands, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(sky_group)

	var final_data := PackedByteArray()
	for y in height:
		for c in actual_x_bands:
			final_data.append_array(col_chunks[c][y])
	return final_data


## Puffy clouds, 2 where they are bright and 1 on their shaded bellies.
static func _clouds(width: int, height: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(width * height)
	var puffs := [Vector3(0, 0, 11), Vector3(13, -5, 14), Vector3(28, 1, 10), Vector3(-12, 3, 7)]
	for row in height / 80 + 1:
		for column in width / 130 + 1:
			if RoomPainter._hash(column, row + 40) > 0.55:
				continue
			var at := Vector2(column * 130 + RoomPainter._hash(column, row) * 80.0,
					row * 80 + RoomPainter._hash(row, column + 9) * 40.0)
			for puff: Vector3 in puffs:
				var middle := at + Vector2(puff.x, puff.y)
				var r := int(puff.z)
				for dy in range(-r, r + 1):
					var y := int(middle.y) + dy
					# Flat underneath.
					if y < 0 or y >= height or y > at.y + 6:
						continue
					for dx in range(-r, r + 1):
						var x := int(middle.x) + dx
						if x >= 0 and x < width and dx * dx + dy * dy <= r * r:
							var shade := 1 if y > at.y + 1 else 2
							result[y * width + x] = maxi(result[y * width + x], shade)
	return result


## Low bare grass with nothing but the same all round keeps what it was painted.
static func _plain(kinds: PackedByteArray, levels: PackedByteArray, cells: Vector2i, x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var at := clampi(y + dy, 0, cells.y - 1) * cells.x + clampi(x + dx, 0, cells.x - 1)
			if kinds[at] != Kind.GRASS or levels[at] != 0:
				return false
	return true


## Smooth noise, one byte for each pixel.
static func _wander(width: int, height: int, seed_of: int) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.06
	noise.seed = seed_of
	return noise.get_image(width, height, false, false, false).get_data()


## The rims of raised ground and the shade it throws on the ground below.
static func _relief_abgr(color: int, lx: int, ly: int, last: int, level: int, kinds: PackedByteArray,
		levels: PackedByteArray, up: int, left: int, right: int, tones_abgr: Array, earth_abgr: Array[int],
		fringe0_abgr: int) -> int:
	# The far edge of raised ground, and its sides.
	if kinds[up] != Kind.RAMP and levels[up] < level:
		if ly < 2:
			return fringe0_abgr
		if ly < 4:
			return tones_abgr[level][3]
	if kinds[left] != Kind.RAMP and levels[left] < level:
		if lx < 2:
			return earth_abgr[3]
		if lx < 6:
			return earth_abgr[1] if ly % 9 > 1 else earth_abgr[2]
		if lx < 8:
			return tones_abgr[level][3]
	if kinds[right] != Kind.RAMP and levels[right] < level:
		if lx > last - 2:
			return earth_abgr[3]
		if lx > last - 6:
			return earth_abgr[2] if ly % 9 > 1 else earth_abgr[3]
		if lx > last - 8:
			return tones_abgr[level][3]
	# Under a cliff or a wall, and to the side of one: the light comes from the
	# upper right.
	if kinds[up] == Kind.FACE or kinds[up] == Kind.WALL:
		if ly < 5:
			return _darken_abgr(color, 0.36)
		if ly < 11:
			return _darken_abgr(color, 0.2)
	if (levels[right] > level or kinds[right] == Kind.WALL) and kinds[right] != Kind.RAMP and lx > last - 9:
		return _darken_abgr(color, 0.24)
	if levels[left] > level and kinds[left] != Kind.RAMP and lx < 3:
		return _darken_abgr(color, 0.18)
	return color


## How near each pixel is to the middle of a dirt path, in art pixels, up to
## ROAD. Paths run from the middle of each path cell to the next, so one drawn
## cornerwise is a slanting road and not a stair.
static func _road(terrain: Terrain, width: int, height: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(width * height)
	result.fill(ROAD)
	var road_sq := float(ROAD * ROAD)
	var is_road := func(cell: Vector2i) -> bool:
		return cell.x >= 0 and cell.y >= 0 and cell.x < terrain.size.x and cell.y < terrain.size.y \
				and (terrain.thing(cell) == "," or terrain.is_ramp(cell))
	for row in terrain.size.y:
		for column in terrain.size.x:
			var cell := Vector2i(column, row)
			if not is_road.call(cell):
				continue
			var ends: Array[Vector2i] = [cell]
			for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]:
				# Cornerwise only where it cannot be walked square.
				if is_road.call(cell + step) and (step.x == 0 or step.y == 0
						or not is_road.call(cell + Vector2i(step.x, 0))
						and not is_road.call(cell + Vector2i(0, step.y))):
					ends.append(cell + step)
			# Off the edge of the map a road carries on.
			if column == 0:
				ends.append(cell + Vector2i(-1, 0))
			if column == terrain.size.x - 1:
				ends.append(cell + Vector2i(1, 0))
			if row == terrain.size.y - 1:
				ends.append(cell + Vector2i(0, 1))
			var fx := (column + 0.5) * SIDE
			var fy := (row + 0.5) * SIDE
			for end in ends:
				var tx := (end.x + 0.5) * SIDE
				var ty := (end.y + 0.5) * SIDE
				var dx := tx - fx
				var dy := ty - fy
				var len_sq := dx * dx + dy * dy
				var x0 := maxi(0, int(minf(fx, tx) - ROAD))
				var y0 := maxi(0, int(minf(fy, ty) - ROAD))
				var x1 := mini(width, int(maxf(fx, tx) + ROAD) + 1)
				var y1 := mini(height, int(maxf(fy, ty) + ROAD) + 1)
				for y in range(y0, y1):
					var py := y + 0.5
					var row_off := y * width
					for x in range(x0, x1):
						var px := x + 0.5
						var cx := fx
						var cy := fy
						if len_sq > 0.0:
							var t := clampf(((px - fx) * dx + (py - fy) * dy) / len_sq, 0.0, 1.0)
							cx += t * dx
							cy += t * dy
						var ddx := px - cx
						var ddy := py - cy
						var dist_sq := ddx * ddx + ddy * ddy
						if dist_sq < road_sq:
							var away := int(sqrt(dist_sq))
							if away < result[row_off + x]:
								result[row_off + x] = away
	return result


## Trodden earth, `inside` art pixels in from the edge of the path.
static func _path_abgr(x: int, y: int, inside: int, tones: Array[int]) -> int:
	# Fading into the grass at its edges.
	var edge := inside - 1
	if edge < 2:
		return tones[3]
	if edge < 4 and (x + y) % 2 == 0:
		return tones[4]
	var roll := RoomPainter._hash(x / 3, y / 2)
	if roll < 0.07:
		return tones[1]
	if roll > 0.9:
		return tones[2]
	return tones[0]


static func _water_abgr(x: int, y: int, lx: int, ly: int, up: int, down: int, left: int, right: int,
		earth: Array[int], water: Array[int]) -> int:
	# The far bank shows its side above the water.
	if up != Kind.WATER:
		if ly < 3:
			return earth[2]
		if ly < 8:
			return earth[1] if RoomPainter._hash(x / 4, ly / 2) > 0.2 else earth[2]
		if ly < 10:
			return water[4]
		if ly < 13:
			return water[2]
	if down != Kind.WATER and ly > SIDE - 3:
		return water[3]
	if left != Kind.WATER and lx < 2 or right != Kind.WATER and lx > SIDE - 3:
		return water[3]
	var row := y / 8
	var along := x + row * 11
	var cell := along / 22
	var px := along - cell * 22
	if RoomPainter._hash(cell, row) < 0.3 and y % 8 == 3 and px >= 4 and px < 11:
		return water[3]
	return water[0] if RoomPainter._hash(x / 11, y / 6) > 0.18 else water[1]


## A ridge of rock: its top, and its front where nothing of it lies below.
static func _wall_abgr(x: int, y: int, lx: int, ly: int, up: int, down: int, left: int, right: int,
		tones: Array[int]) -> int:
	if down != Kind.WALL and ly >= 14:
		if ly == 14:
			return tones[0]
		if ly >= SIDE - 3:
			return tones[7]
		var streak := x + int(RoomPainter._hash(ly / 7, 5) * 9.0)
		if streak % 8 == 0 or ly % 9 == 4 and RoomPainter._hash(streak / 8, ly / 9) < 0.6:
			return tones[6]
		return tones[4] if ly < 24 else tones[5]
	# Its sides show a little too: one in the shade, one catching the light.
	if left != Kind.WALL and lx < 6:
		return tones[7] if lx < 2 or ly % 9 == 0 else tones[5]
	if right != Kind.WALL and lx > SIDE - 4:
		return tones[6] if lx > SIDE - 2 else tones[0]
	if up != Kind.WALL:
		if ly < 2:
			return tones[6]
		if ly < 5:
			return tones[0]
	# Blocks of stone, offset row by row.
	var row := y / 9
	var along := x + int(RoomPainter._hash(row, 8) * 13.0)
	var px := along % 13
	var py := y % 9
	if py == 0 or px == 0:
		return tones[4]
	if py == 1:
		return tones[1]
	return tones[2] if RoomPainter._hash(along / 13, row) < 0.65 else tones[3]


## The side of raised ground: grass hanging over it, then earth, or grey stone
## for the higher ones.
static func _face_abgr(x: int, y: int, lx: int, ly: int, level: int, left: int, right: int,
		left_level: int, right_level: int, tones_abgr: Array, earth_abgr: Array[int],
		stone_abgr: Array[int], fringe0_abgr: int) -> int:
	var tone: Array[int] = tones_abgr[level]
	var rock: Array[int] = earth_abgr if level < 2 else stone_abgr
	var fringe := 4 + (3 if RoomPainter._hash(x / 3, 2) < 0.35 else 0)
	if ly < 2:
		return tone[3]
	if ly < fringe:
		return tone[2]
	if ly < fringe + 2:
		return fringe0_abgr
	if left != Kind.FACE and left_level < level and lx < 3 or right != Kind.FACE and right_level < level and lx > SIDE - 4:
		return rock[3]
	if ly >= SIDE - 3:
		return rock[3]
	var streak := x + int(RoomPainter._hash(ly / 8, 3) * 11.0)
	if streak % 10 == 0:
		return rock[2] if RoomPainter._hash(streak / 10, ly / 11) < 0.7 else rock[3]
	if ly % 8 == 0 and RoomPainter._hash(streak / 10, ly / 8) < 0.65:
		return rock[0]
	if ly >= SIDE - 9:
		return rock[2]
	return rock[1] if RoomPainter._hash(x / 4, y / 3) > 0.14 else rock[2]


## Steps of trodden earth cut into a cliff, with a stone kerb at its sides.
static func _ramp_abgr(x: int, y: int, lx: int, ly: int, left: int, right: int, ramp: Array[int]) -> int:
	if left != Kind.RAMP and lx < 5 or right != Kind.RAMP and lx > SIDE - 6:
		var side := lx if left != Kind.RAMP and lx < 5 else SIDE - 1 - lx
		if side == 0 or side == 4:
			return ramp[0]
		return ramp[1] if ly % 8 < 2 else ramp[2]
	var step := ly % 8
	if step < 2:
		return ramp[3]
	if step < 5:
		return ramp[4] if RoomPainter._hash(x / 3, y / 2) > 0.1 else ramp[5]
	return ramp[2] if step < 7 else ramp[6]


## Where flowers go on the bare grass, the same spots every visit: the top left of
## each, in art pixels. `flower` is the size of their picture.
static func flower_spots(terrain: Terrain, flower: Vector2i, count: int, seed_of: int) -> Array[Vector2i]:
	var spots := RandomNumberGenerator.new()
	spots.seed = seed_of
	var area := terrain.size * SIDE
	var result: Array[Vector2i] = []
	for i in count:
		var at := Vector2i(spots.randi_range(0, area.x - flower.x - 1),
				spots.randi_range(0, area.y - flower.y - 1))
		var cell := (at + flower / 2) / SIDE
		if not terrain.is_ramp(cell) and not terrain.is_face(cell) \
				and not terrain.thing(cell) in [",", "~", "#", "_"]:
			result.append(at)
	return result

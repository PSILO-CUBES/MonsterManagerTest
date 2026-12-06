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
	var tones: Array = look["ground"]
	var shades := {}
	for i in tones[0].size():
		shades[tones[0][i].to_rgba32()] = i
	var image: Image = grass.duplicate()
	var road := _road(terrain, width, height)

	for row in cells.y:
		for column in cells.x:
			if _plain(kinds, levels, cells, column, row):
				continue
			for y in range(row * SIDE, mini(height, (row + 1) * SIDE)):
				for x in range(column * SIDE, (column + 1) * SIDE):
					var i := y * width + x
					# Where this pixel looks for what it is, a little off, so that the
					# edges wander. Stairs stay straight.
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
					# The cells above, below and to either side.
					var up := at - cells.x if cy > 0 else at
					var down := at + cells.x if cy < cells.y - 1 else at
					var left := at - 1 if cx > 0 else at
					var right := at + 1 if cx < cells.x - 1 else at
					# Water gets round corners: its own are cut off, and the ground's
					# filled in.
					var ground := kind == Kind.GRASS or kind == Kind.PATH
					var rim := 0.0
					if ground or kind == Kind.WATER:
						var across := left if lx < SIDE / 2 else right
						var along := up if ly < SIDE / 2 else down
						var wet_across := kinds[across] == Kind.WATER
						var wet_along := kinds[along] == Kind.WATER
						if wet_across == wet_along and wet_across == ground:
							rim = Vector2(absf(lx + 0.5 - SIDE / 2.0), absf(ly + 0.5 - SIDE / 2.0)).length()
							if rim > SIDE / 2.0:
								kind = Kind.WATER if ground else Kind.GRASS
								ground = not ground
					var color: Color
					match kind:
						Kind.GRASS, Kind.PATH:
							var from_road: int = road[wy * width + wx]
							if from_road < ROAD:
								color = _path(x, y, ROAD - from_road, look["path"])
							else:
								color = grass.get_pixel(x, y)
								if level > 0:
									color = tones[level][shades.get(color.to_rgba32(), 0)]
						Kind.WATER:
							if rim > SIDE / 2.0 - 3.0 and kinds[at] == Kind.WATER:
								color = look["water"][3] if look.has("water") else Color("5fcde4")
							else:
								color = _water(x, y, lx, ly, kinds[up], kinds[down], kinds[left], kinds[right], look["earth"])
								if look.has("water"):
									color = _recolor(color, look["water"])
						Kind.WALL:
							color = _wall(x, y, lx, ly, kinds[up], kinds[down], kinds[left], kinds[right], look["wall"])
						Kind.FACE:
							color = _face(x, y, lx, ly, level, kinds[left], kinds[right], levels[left], levels[right], look)
						Kind.RAMP:
							color = _ramp(x, y, lx, ly, kinds[left], kinds[right])
						Kind.VOID:
							# Cut to the island's shape afterwards.
							color = grass.get_pixel(x, y)
					# Edges and shadows between heights, on ground you walk on.
					if kind == Kind.GRASS or kind == Kind.PATH:
						color = _relief(color, lx, ly, level, kinds, levels, up, left, right, look)
					image.set_pixel(x, y, color)

	_open_sky(image, grass, terrain, look)
	return image


## The sky where there is no ground. The islands get ragged, rounded shores, a
## rocky rim, and their soil hanging underneath.
static func _open_sky(image: Image, grass: Image, terrain: Terrain, look: Dictionary) -> void:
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
		return
	var soil: Array = look["island"]
	var width := image.get_width()
	var height := image.get_height()
	var rough := _wander(width, height, 21)
	var land := PackedByteArray()
	land.resize(width * height)
	for y in height:
		var gy := float(y) / SIDE - 0.5
		var y0 := clampi(floori(gy), 0, cells.y - 1)
		var y1 := clampi(floori(gy) + 1, 0, cells.y - 1)
		var fy := gy - floorf(gy)
		for x in width:
			var gx := float(x) / SIDE - 0.5
			var x0 := clampi(floori(gx), 0, cells.x - 1)
			var x1 := clampi(floori(gx) + 1, 0, cells.x - 1)
			var fx := gx - floorf(gx)
			# How much ground there is around, blended between the cells' middles.
			var near := lerpf(lerpf(solid[y0 * cells.x + x0], solid[y0 * cells.x + x1], fx),
					lerpf(solid[y1 * cells.x + x0], solid[y1 * cells.x + x1], fx), fy)
			if near + (rough[y * width + x] - 128) / 128.0 * 0.28 > 0.44:
				land[y * width + x] = 1
	var clouds := _clouds(width, height)
	for x in width:
		# How far below the last ground this pixel is.
		var below := 1000
		var hang := 0
		for y in height:
			var i := y * width + x
			if land[i] == 1:
				below = 0
				if solid[(y / SIDE) * cells.x + x / SIDE] == 0:
					image.set_pixel(x, y, grass.get_pixel(x, y))
				# The lip round the island.
				var rim := 7
				for reach in range(1, 7):
					if x >= reach and land[i - reach] == 0 or x + reach < width and land[i + reach] == 0 							or y >= reach and land[i - reach * width] == 0 							or y + reach < height and land[i + reach * width] == 0:
						rim = reach
						break
				if rim <= 2:
					image.set_pixel(x, y, soil[2])
				elif rim <= 4:
					image.set_pixel(x, y, soil[0])
				continue
			below += 1
			if below == 1:
				hang = 12 + int(RoomPainter._hash(x / 5, y / SIDE) * 12.0 + RoomPainter._hash(x / 23, 7) * 14.0)
			var color := SKY[0].lerp(SKY[1], snappedf(float(y) / height, 0.05))
			if below <= hang:
				color = soil[0] if below < 3 else soil[2] if below < 11 else soil[3] if below < 22 else soil[4]
			elif clouds[i] > 0:
				color = color.lerp(Color.WHITE, 0.75 if clouds[i] == 2 else 0.4)
			image.set_pixel(x, y, color)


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
static func _relief(color: Color, lx: int, ly: int, level: int, kinds: PackedByteArray,
		levels: PackedByteArray, up: int, left: int, right: int, look: Dictionary) -> Color:
	var tones: Array = look["ground"]
	var earth: Array = look["earth"]
	var last := SIDE - 1
	# The far edge of raised ground, and its sides.
	if kinds[up] != Kind.RAMP and levels[up] < level:
		if ly < 2:
			return look["fringe"][0]
		if ly < 4:
			return tones[level][3]
	if kinds[left] != Kind.RAMP and levels[left] < level:
		if lx < 2:
			return earth[3]
		if lx < 6:
			return earth[1] if ly % 9 > 1 else earth[2]
		if lx < 8:
			return tones[level][3]
	if kinds[right] != Kind.RAMP and levels[right] < level:
		if lx > last - 2:
			return earth[3]
		if lx > last - 6:
			return earth[2] if ly % 9 > 1 else earth[3]
		if lx > last - 8:
			return tones[level][3]
	# Under a cliff or a wall, and to the side of one: the light comes from the
	# upper right.
	if kinds[up] == Kind.FACE or kinds[up] == Kind.WALL:
		if ly < 5:
			return color.darkened(0.36)
		if ly < 11:
			return color.darkened(0.2)
	if (levels[right] > level or kinds[right] == Kind.WALL) and kinds[right] != Kind.RAMP and lx > last - 9:
		return color.darkened(0.24)
	if levels[left] > level and kinds[left] != Kind.RAMP and lx < 3:
		return color.darkened(0.18)
	return color


## How near each pixel is to the middle of a dirt path, in art pixels, up to
## ROAD. Paths run from the middle of each path cell to the next, so one drawn
## cornerwise is a slanting road and not a stair.
static func _road(terrain: Terrain, width: int, height: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(width * height)
	result.fill(ROAD)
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
			var from := (Vector2(cell) + Vector2(0.5, 0.5)) * SIDE
			for end in ends:
				var to := (Vector2(end) + Vector2(0.5, 0.5)) * SIDE
				var box := Rect2(from, Vector2.ZERO).expand(to).grow(ROAD)
				for y in range(maxi(0, int(box.position.y)), mini(height, int(box.end.y) + 1)):
					for x in range(maxi(0, int(box.position.x)), mini(width, int(box.end.x) + 1)):
						var point := Vector2(x + 0.5, y + 0.5)
						var away := int(point.distance_to(
								Geometry2D.get_closest_point_to_segment(point, from, to)))
						if away < result[y * width + x]:
							result[y * width + x] = away
	return result


## Trodden earth, `inside` art pixels in from the edge of the path.
static func _path(x: int, y: int, inside: int, tones: Array) -> Color:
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


static func _water(x: int, y: int, lx: int, ly: int, up: int, down: int, left: int, right: int,
		earth: Array) -> Color:
	# The far bank shows its side above the water.
	if up != Kind.WATER:
		if ly < 3:
			return earth[2]
		if ly < 8:
			return earth[1] if RoomPainter._hash(x / 4, ly / 2) > 0.2 else earth[2]
		if ly < 10:
			return Color("cbdbfc")
		if ly < 13:
			return Color("306082")
	if down != Kind.WATER and ly > SIDE - 3:
		return Color("5fcde4")
	if left != Kind.WATER and lx < 2 or right != Kind.WATER and lx > SIDE - 3:
		return Color("5fcde4")
	var row := y / 8
	var along := x + row * 11
	var cell := along / 22
	var px := along - cell * 22
	if RoomPainter._hash(cell, row) < 0.3 and y % 8 == 3 and px >= 4 and px < 11:
		return Color("5fcde4")
	return Color("3b6f9e") if RoomPainter._hash(x / 11, y / 6) > 0.18 else Color("386996")


## Water in a place's own colours: lava, bog or ice.
static func _recolor(color: Color, tones: Array) -> Color:
	var usual := ["3b6f9e", "386996", "306082", "5fcde4", "cbdbfc"]
	var at := usual.find(color.to_html(false))
	return color if at < 0 else tones[at]


## A ridge of rock: its top, and its front where nothing of it lies below.
static func _wall(x: int, y: int, lx: int, ly: int, up: int, down: int, left: int, right: int,
		tones: Array) -> Color:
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
static func _face(x: int, y: int, lx: int, ly: int, level: int, left: int, right: int,
		left_level: int, right_level: int, look: Dictionary) -> Color:
	var tone: Array = look["ground"][level]
	var rock: Array = look["earth"] if level < 2 else look["stone"]
	var fringe := 4 + (3 if RoomPainter._hash(x / 3, 2) < 0.35 else 0)
	if ly < 2:
		return tone[3]
	if ly < fringe:
		return tone[2]
	if ly < fringe + 2:
		return look["fringe"][0]
	if left != Kind.FACE and left_level < level and lx < 3 or right != Kind.FACE and right_level < level and lx > SIDE - 4:
		return rock[3]
	if ly >= SIDE - 3:
		return rock[3]
	var streak := x + int(RoomPainter._hash(ly / 8, 3) * 11.0)
	if streak % 10 == 0:
		return (rock[2] if RoomPainter._hash(streak / 10, ly / 11) < 0.7 else rock[3])
	if ly % 8 == 0 and RoomPainter._hash(streak / 10, ly / 8) < 0.65:
		return rock[0]
	if ly >= SIDE - 9:
		return rock[2]
	return (rock[1] if RoomPainter._hash(x / 4, y / 3) > 0.14 else rock[2])


## Steps of trodden earth cut into a cliff, with a stone kerb at its sides.
static func _ramp(x: int, y: int, lx: int, ly: int, left: int, right: int) -> Color:
	if left != Kind.RAMP and lx < 5 or right != Kind.RAMP and lx > SIDE - 6:
		var side := lx if left != Kind.RAMP and lx < 5 else SIDE - 1 - lx
		if side == 0 or side == 4:
			return Color("45283c")
		return Color("d9a066") if ly % 8 < 2 else Color("8f563b")
	var step := ly % 8
	if step < 2:
		return Color("eec39a")
	if step < 5:
		return Color("d09a62") if RoomPainter._hash(x / 3, y / 2) > 0.1 else Color("a8704a")
	return Color("8f563b") if step < 7 else Color("663931")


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

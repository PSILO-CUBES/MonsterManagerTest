extends Control
## In the corner of a hunt: a map of the place with your view on it, and what is
## known of the monster you point at. Radars put things on the map and analyzers
## fill in the lines, while they are plugged in.

## Screen pixels for each cell of the map.
const CELL := 4
const EDGE := 16.0
const WATER := Color("3b6f9e")
const CAVE := Color("222034")
## What marks a monster on the map: the letter of its stage, on a tile of its colour.
const MARKS := {
	"baby": {"letter": "B", "tile": Color("fff1d6"), "ink": Color("222034")},
	"rookie": {"letter": "R", "tile": Color("306082"), "ink": Color("ffffff")},
	"challenger": {"letter": "C", "tile": Color("ac3232"), "ink": Color("ffffff")},
}
## A loot star, in squares of two screen pixels.
const STAR: Array[String] = ["...#...", "..###..", "#######", ".#####.", ".##.##.", ".#...#."]
const STAR_COLOR := Color("ffffff")
const LINES := {"hp": "HP", "stage": "Stage", "temper": "Temper", "iv": "IV total"}

var hunt: Hunt
var _map: ImageTexture
var _area := Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map = ImageTexture.create_from_image(_paint_map())
	var shown := Vector2(hunt.terrain.size * CELL)
	_area = Rect2(Vector2(1280.0 - EDGE - shown.x, EDGE), shown)


func _process(_delta: float) -> void:
	queue_redraw()


## What an analyzer says of a monster.
static func reading(monster: WildMonster, line: String) -> String:
	if not Game.has_module("reads", line):
		return "???"
	match line:
		"hp":
			return "%d/%d" % [ceili(monster.hp), int(monster.max_hp)]
		"iv":
			var total := 0
			for stat: String in monster.entry["iv"]:
				total += monster.entry["iv"][stat]
			return str(total)
	return monster.entry[line].capitalize()


## The monsters the plugged in radars show. One in a cave cannot be seen.
func found() -> Array[WildMonster]:
	return hunt.wild().filter(func(monster: WildMonster) -> bool:
		return monster.state != WildMonster.State.HIDDEN \
				and Game.has_module("finds", monster.entry["stage"]))


## The ground only: caves look like the rock they are in.
func _paint_map() -> Image:
	var terrain := hunt.terrain
	var look := ThemeLooks.of(HuntData.NODES[hunt.node_id]["biome"])
	var image := Image.create_empty(terrain.size.x, terrain.size.y, false, Image.FORMAT_RGB8)
	for y in terrain.size.y:
		for x in terrain.size.x:
			var cell := Vector2i(x, y)
			var color: Color = look["ground"][terrain.level(cell)][0]
			if terrain.is_ramp(cell):
				color = look["path"][0]
			elif terrain.is_face(cell):
				color = look["earth"][1]
			match terrain.thing(cell):
				"_":
					color = Color("6fb8e8")
				"~":
					color = WATER
				"T", "p":
					color = look["tree"][0]
				"#", "r", "C", "c":
					color = look["wall"][3]
				",":
					color = look["path"][0]
			image.set_pixel(x, y, color)
	return image


## Whether a point on screen is on the map, frame and all.
func over_map(at: Vector2) -> bool:
	return _area.grow(6.0).has_point(at)


## The place in the world a point on the map stands for.
func point_at(at: Vector2) -> Vector2:
	return (at - _area.position) / _area.size * hunt.size


func _on_map(point: Vector2) -> Vector2:
	return _area.position + (point / hunt.size * _area.size).clamp(Vector2.ZERO, _area.size)


func _draw() -> void:
	RanchArt.panel(self, _area.grow(6.0), RanchArt.WOOD, RanchArt.WOOD_DARK)
	draw_texture_rect(_map, _area, false)
	if Game.has_module("finds", "cave"):
		for cave in hunt.caves:
			_dot(_on_map(cave["inside"]), CAVE, 8.0)
	if Game.has_module("finds", "loot"):
		for point in hunt.loot_spots():
			_star(_on_map(point))
	for monster in found():
		_mark(_on_map(monster.position), MARKS[monster.entry["stage"]])
	var seen := get_viewport_rect().size / Hunt.ZOOM
	var corner := _on_map(hunt.camera.position - seen / 2.0)
	draw_rect(Rect2(corner, _on_map(hunt.camera.position + seen / 2.0) - corner), Color.WHITE, false, 2.0)

	var monster := hunt.pointed_at()
	if monster != null:
		_draw_monster(monster)


func _dot(at: Vector2, color: Color, width: float) -> void:
	draw_rect(Rect2((at - Vector2.ONE * (width / 2.0 + 1.0)).round(), Vector2.ONE * (width + 2.0)),
			RanchArt.INK if color != CAVE else Color.WHITE)
	draw_rect(Rect2((at - Vector2.ONE * width / 2.0).round(), Vector2.ONE * width), color)


## A monster: a little tile with the letter of its stage.
func _mark(at: Vector2, mark: Dictionary) -> void:
	var corner := (at - Vector2(7.0, 9.0)).round()
	draw_rect(Rect2(corner, Vector2(14.0, 18.0)), mark["tile"])
	var rows: PackedStringArray = PixelFont.GLYPHS[mark["letter"]].split("|")
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				draw_rect(Rect2(corner + Vector2(2.0 + x * 2.0, 2.0 + y * 2.0), Vector2(2.0, 2.0)), mark["ink"])


## A little star, with a shadow under it to stand out on pale ground.
func _star(at: Vector2) -> void:
	var corner := (at - Vector2(7.0, 6.0)).round()
	for drop: Array in [[Vector2(2.0, 2.0), RanchArt.INK], [Vector2.ZERO, STAR_COLOR]]:
		for y in STAR.size():
			for x in STAR[y].length():
				if STAR[y][x] == "#":
					draw_rect(Rect2(corner + drop[0] + Vector2(x, y) * 2.0, Vector2(2.0, 2.0)), drop[1])


func _draw_monster(monster: WildMonster) -> void:
	var box := Rect2(_area.position.x - 6.0, _area.end.y + 18.0, _area.size.x + 12.0, 148.0)
	RanchArt.panel(self, box, RanchArt.PAPER, RanchArt.WOOD)
	RanchArt.text(self, monster.entry["name"], Vector2(box.get_center().x, box.position.y + 32.0),
			RanchArt.BIG, RanchArt.INK)
	var y := box.position.y + 60.0
	for line: String in LINES:
		var value := reading(monster, line)
		var label: String = LINES[line]
		RanchArt.text(self, label, Vector2(box.position.x + 15.0
				+ RanchArt.text_width(label, RanchArt.SMALL) / 2.0, y), RanchArt.SMALL, RanchArt.INK)
		RanchArt.text(self, value, Vector2(box.end.x - 15.0
				- RanchArt.text_width(value, RanchArt.SMALL) / 2.0, y), RanchArt.SMALL, RanchArt.ACCENT)
		y += 23.0

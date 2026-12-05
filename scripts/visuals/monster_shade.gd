extends RefCounted
## Puts the shader every monster shares (monster_shade.gdshader) on its sprite.

const SHADER := preload("res://scripts/visuals/monster_shade.gdshader")

## One material per sheet, and per colour of a "dyed" one, made the first time it is needed.
static var _materials := {}
## What each sheet's standing frame covers, in sheet pixels, measured once.
static var _sizes := {}


## `sprite` is a sheet in sprite_data.gd. `dye` is the monster's own colour, which only
## shows on a "dyed" sheet; transparent leaves the sheet as drawn.
static func material_for(sprite: String, dye := Color.TRANSPARENT) -> ShaderMaterial:
	if dye.a > 0.0 and SpriteData.is_dyed(sprite):
		var key := "%s %s" % [sprite, dye.to_html()]
		if not _materials.has(key):
			var dyed: ShaderMaterial = material_for(sprite).duplicate()
			dyed.set_shader_parameter("dye", dye)
			_materials[key] = dyed
		return _materials[key]
	if not _materials.has(sprite):
		var sheet: Dictionary = SpriteData.SHEETS[sprite]
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("art_pixel", int(sheet.get("pixel", 2)))
		material.set_shader_parameter("cell", int(sheet["cell"]))
		material.set_shader_parameter("bounds", _bounds_of(sprite))
		_materials[sprite] = material
	return _materials[sprite]


## Turns `node` into a still picture of a monster: the first standing frame of its
## sheet, feet on a point. `shrink` scales it from the size it has on the ranch.
static func show_portrait(node: Sprite2D, sprite: String, feet: Vector2,
		shrink := 1.0, tint := Color.WHITE, dye := Color.TRANSPARENT) -> void:
	var sheet: Dictionary = SpriteData.SHEETS[sprite]
	var frame: Vector2i = sheet["idle"][0]
	var cell: Vector2 = Vector2.ONE * sheet["cell"]
	var scale_by: float = sheet["scale"] * shrink
	node.centered = false
	node.texture = RanchArt.texture("sprites/" + sprite)
	node.region_enabled = true
	node.region_rect = Rect2(Vector2(frame) * cell, cell)
	node.scale = Vector2.ONE * scale_by
	node.position = (feet - sheet["feet"] * scale_by).round()
	node.self_modulate = tint
	node.material = material_for(sprite, dye)


## The shadow a monster throws: the usual one, or a wider one under a big monster,
## so that it still looks like it stands on the ground.
static func shadow_for(sprite: String) -> Texture2D:
	var usual := RanchArt.texture("props/shadow")
	# In art pixels, as it is on the ranch.
	var painted: float = _size_of(sprite).x * SpriteData.SHEETS[sprite]["scale"] / RanchArt.PX
	var width := roundi(painted * 0.65)
	return RoomPainter.shadow(width) if width > usual.get_width() else usual


## `shrink`, or as much less as a still picture needs to fit in `room`, in steps
## of a third of it so that its pixels stay even.
static func fit_shrink(sprite: String, room: Vector2, shrink := 1.0) -> float:
	var span: Vector2 = _size_of(sprite) * SpriteData.SHEETS[sprite]["scale"] * shrink
	var thirds := 3
	while thirds > 1 and (span.x * thirds / 3.0 > room.x or span.y * thirds / 3.0 > room.y):
		thirds -= 1
	return shrink * thirds / 3.0


static func _size_of(sprite: String) -> Vector2:
	if not _sizes.has(sprite):
		var sheet: Dictionary = SpriteData.SHEETS[sprite]
		var cell := Vector2i(sheet["cell"], sheet["cell"])
		var frame: Vector2i = sheet["idle"][0]
		var image := RanchArt.texture("sprites/" + sprite).get_image()
		_sizes[sprite] = Vector2(image.get_region(Rect2i(frame * cell, cell)).get_used_rect().size)
	return _sizes[sprite]


## Which rows each frame of a sheet covers, as the shader reads them.
static func _bounds_of(sprite: String) -> ImageTexture:
	var image := RanchArt.texture("sprites/" + sprite).get_image()
	var side: int = SpriteData.SHEETS[sprite]["cell"]
	var frames := image.get_size() / side
	var bounds := Image.create_empty(frames.x, frames.y, false, Image.FORMAT_RGB8)
	for y in frames.y:
		for x in frames.x:
			var used := image.get_region(Rect2i(x * side, y * side, side, side)).get_used_rect()
			bounds.set_pixel(x, y, Color8(used.position.y, used.size.y, 0))
	return ImageTexture.create_from_image(bounds)

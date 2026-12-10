class_name CampScene
extends RefCounted
## Logging Camp: a clearing in a thick wood, with a pile of logs, a boulder and a great
## trunk to break through. See TripArt for `s`.

const TOP := 250.0


static func draw(canvas: CanvasItem, s: Dictionary) -> void:
	var t: float = s["t"]
	var f := TripArt.FRAME
	TripArt.iso_floor(canvas, Color("7d9c54"), [Color("86a85c"), Color("7d9c54")], Color("688a46"), [Color("8f6a3e"), Color("b58a56"), Color("6a4a2a")], Color("9a7444"))
	TripArt.iso_wall(canvas, "hedge", [Color("2a5632"), Color("3d7a42"), Color("1e4026")], Color("2a5632"), Color("2a5632"))
	for i in 20:
		var x := f.position.x + 10.0 + i * 61.0
		var foot := Vector2(x, TripArt.wall_bottom(x) - 8.0 + (i % 2) * 6.0)
		TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
			TripArt.prop(c, "props/tree", foot, Color(0.55, 0.7, 0.6), Color(0.0, 0.1, 0.0, 0.2)))
	for i in 18:
		var x := f.position.x + 40.0 + i * 66.0
		var foot := Vector2(x, TripArt.wall_bottom(x) + 12.0 + (i % 3) * 5.0)
		TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
			TripArt.prop(c, "props/tree", foot, Color(0.85, 0.95, 0.85)))
	TripArt.scatter(canvas, [["props/stump", 130.0, -70.0], ["props/bush", 250.0, -85.0], ["props/stump", 320.0, 80.0], ["props/bush", 150.0, 96.0],
			["props/stump", 1020.0, -60.0], ["props/bush", 1130.0, -60.0], ["props/stump", 1090.0, 84.0], ["props/bush", 960.0, 90.0]], s)
	var xs: Array = s["xs"]
	var kinds: Array = s["kinds"]
	for i in xs.size():
		var center := Vector2(xs[i], TripArt.ground(xs[i]))
		match kinds[i]:
			"logs":
				if i == 2:
					_giant_tree(canvas, center, s["passed"][i], s, i)
				else:
					_logs(canvas, center, s["passed"][i], s, i)
			"boulders":
				_boulder(canvas, center, s["passed"][i], s, i)
	TripArt.flag(canvas, s["goal"], t, Color("e8a43a"), s)
	TripArt.harsh_props(canvas, s)
	TripArt.flush(canvas, s, false)
	TripArt.monster_shadow(canvas, s)
	TripArt.mood(canvas, s, false)

static func draw_front(canvas: CanvasItem, s: Dictionary) -> void:
	TripArt.mood(canvas, s, true)
	var t: float = s["t"]
	# Leaves and sawdust turning in the air.
	TripArt.drift(canvas, t, Color(0.7, 0.8, 0.3, 0.9), 22, 26.0, 40.0)
	TripArt.drift(canvas, t + 3.0, Color(0.95, 0.85, 0.6, 0.8), 14, 18.0, 30.0, 3.0)
	# Light through the leaves.
	for i in 4:
		var x := 200.0 + i * 270.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 120.0), Vector2(x + 50.0, 120.0), Vector2(x + 150.0, 470.0), Vector2(x + 60.0, 470.0)]),
				Color(1.0, 0.95, 0.7, 0.05 + 0.025 * sin(t * 0.7 + i)))
	TripArt.vignette(canvas, Color(0.02, 0.08, 0.02))


## A stack of isometric logs across the path along B, or scattered when broken.
static func _logs(canvas: CanvasItem, center: Vector2, passed: bool, s := {}, index := -1) -> void:
	if passed:
		for k in 5:
			var at := center + TripArt.A * ((k - 2) * 32.0) + TripArt.B * ((k % 2) * 20.0 - 10.0)
			TripArt.put(canvas, s, at.y, func(c: CanvasItem) -> void: _log(c, at, 32.0))
		return
	var active: bool = s.get("beat", -1) == index
	var act_t := float(s.get("act_t", 0.0))
	var chipped := active and int(s.get("act_opt", 0)) == 0 and act_t >= 0.25
	var shake := TripArt.hit_shake(s, index)
	TripArt.put(canvas, s, center.y, func(c: CanvasItem) -> void:
		for row in 3:
			if chipped and row == 2:
				continue
			for i in range(3 - row - 1, -1, -1):
				var at := center + shake + TripArt.A * ((i - (2 - row) * 0.5) * 19.0) - Vector2(0.0, row * 15.0)
				_log(c, at, 58.0)
		if chipped:
			_log(c, center + TripArt.A * -34.0 + TripArt.B * 18.0, 28.0)
		if shake != Vector2.ZERO:
			TripArt.dust_puffs(c, center + Vector2(-26.0, -18.0), fmod(act_t * 6.0, 1.0), Color("e6c28a"), 16.0))


static func _log(canvas: CanvasItem, at: Vector2, span: float) -> void:
	var along := TripArt.B_DIR * (span * 0.5)
	var r := 9.0
	var side := Vector2(-TripArt.B_DIR.y, TripArt.B_DIR.x) * r
	var body_center := at + Vector2(0.0, -r)
	TripArt.iso_ellipse(canvas, at + Vector2(0.0, 2.0), 12.0, span * 0.56, Color(0.0, 0.1, 0.0, 0.25))
	_log_cap(canvas, body_center - along, side, TripArt.B_DIR * 4.5, Color("663c1a"))
	canvas.draw_colored_polygon(PackedVector2Array([body_center - along - side, body_center + along - side, body_center + along + side, body_center - along + side]), Color("7a4a22"))
	canvas.draw_colored_polygon(PackedVector2Array([body_center - along - side, body_center + along - side, body_center + along - side * 0.35, body_center - along - side * 0.35]), Color("5a3418"))
	canvas.draw_colored_polygon(PackedVector2Array([body_center - along + side * 0.25, body_center + along + side * 0.25, body_center + along + side * 0.8, body_center - along + side * 0.8]), Color("9a6a38"))
	_log_cap(canvas, body_center + along, side, TripArt.B_DIR * 4.5, Color("c89860"))
	_log_cap(canvas, body_center + along, side * 0.52, TripArt.B_DIR * 2.3, Color("a87840"))


static func _log_cap(canvas: CanvasItem, centre: Vector2, u: Vector2, v: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var ang := i * TAU / 20.0
		pts.append(centre + u * cos(ang) + v * sin(ang))
	canvas.draw_colored_polygon(pts, color)


static func _boulder(canvas: CanvasItem, foot: Vector2, passed: bool, s := {}, index := -1) -> void:
	var pit: bool = s.get("mood", "") == "warlords_pit"
	var rubble_pic := "props/ash_rocks" if pit else "props/rocks"
	if passed:
		for k in 4:
			var pos := foot + TripArt.A * ((k - 1.5) * 32.0) + TripArt.B * ((k % 2) * 20.0 - 10.0)
			TripArt.put(canvas, s, pos.y, func(c: CanvasItem) -> void:
				TripArt.prop(c, rubble_pic, pos))
		return
	TripArt.iso_ellipse(canvas, foot + Vector2(0.0, 4.0), 62.0, 20.0, Color(0.0, 0.1, 0.0, 0.3))
	var active: bool = s.get("beat", -1) == index
	var act_t := float(s.get("act_t", 0.0))
	var cracked := active and int(s.get("act_opt", 0)) == 0 and act_t >= 0.25
	var shake := TripArt.hit_shake(s, index)
	var tex: Texture2D = RanchArt.standing("ash_boulder" if pit else "boulder", foot)["texture"]
	TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
		var at := foot + shake
		var size := tex.get_size() * 4.0
		c.draw_texture_rect(tex, Rect2(at - Vector2(size.x * 0.5, size.y - 12.0), size), false)
		if cracked:
			c.draw_polyline(PackedVector2Array([at + Vector2(-8.0, -70.0), at + Vector2(-2.0, -48.0), at + Vector2(-12.0, -28.0), at + Vector2(-4.0, -12.0)]), Color("2b2b34"), 4.0)
			c.draw_polyline(PackedVector2Array([at + Vector2(-26.0, -42.0), at + Vector2(-14.0, -30.0), at + Vector2(-24.0, -14.0)]), Color("2b2b34"), 3.0)
		if shake != Vector2.ZERO:
			TripArt.glow(c, foot + Vector2(-46.0, -24.0), 18.0, Color(1.0, 0.9, 0.5, 0.85))
			TripArt.dust_puffs(c, foot + Vector2(-36.0, -20.0), fmod(act_t * 6.0, 1.0), Color("b8b8c6"), 14.0))


## Giant tree blocking the path: unbroken until chopped, then topples over to leave a stump.
static func _giant_tree(canvas: CanvasItem, foot: Vector2, passed: bool, s := {}, index := -1) -> void:
	var pit: bool = s.get("mood", "") == "warlords_pit"
	var active: bool = s.get("beat", -1) == index
	var act_t := float(s.get("act_t", 0.0))
	var shake := TripArt.hit_shake(s, index) if not passed else Vector2.ZERO
	var fall := 0.0
	if passed:
		fall = clampf((act_t - 0.48) / 0.22, 0.0, 1.0) if active else 1.0
	var tree_tex: Texture2D = RanchArt.standing("ash_tree" if pit else "tree", foot)["texture"]
	var stump_tex: Texture2D = RanchArt.standing("ash_stump" if pit else "stump", foot)["texture"]
	TripArt.iso_ellipse(canvas, foot + Vector2(0.0, 4.0), 48.0, 18.0, Color(0.0, 0.05, 0.0, 0.32))
	TripArt.put(canvas, s, foot.y, func(c: CanvasItem) -> void:
		var base := foot + shake
		if fall <= 0.0:
			var size := tree_tex.get_size() * 4.0
			c.draw_texture_rect(tree_tex, Rect2(base - Vector2(size.x * 0.5, size.y - 12.0), size), false)
			if active and int(s.get("act_opt", 0)) == 0 and act_t >= 0.24:
				c.draw_colored_polygon(PackedVector2Array([base + Vector2(-14.0, -28.0), base + Vector2(-2.0, -22.0), base + Vector2(-14.0, -17.0)]), Color("d6a66e"))
		elif fall < 1.0:
			var st_size := stump_tex.get_size() * 3.5
			c.draw_texture_rect(stump_tex, Rect2(foot - Vector2(st_size.x * 0.5, st_size.y - 10.0), st_size), false)
			var ang := (fall * fall) * (PI * 0.46)
			var pivot := foot + Vector2(0.0, -22.0)
			var tr_size := tree_tex.get_size() * 4.0
			c.draw_set_transform(pivot - TripArt.FRAME.position, ang, Vector2.ONE)
			c.draw_texture_rect(tree_tex, Rect2(Vector2(-tr_size.x * 0.5, -(tr_size.y - 34.0)), tr_size), false)
			TripArt.level(c)
		else:
			var st_size := stump_tex.get_size() * 3.5
			c.draw_texture_rect(stump_tex, Rect2(foot - Vector2(st_size.x * 0.5, st_size.y - 10.0), st_size), false)
			var fallen := foot + TripArt.B * -28.0 + TripArt.A * 22.0
			_log(c, fallen, 76.0)
			if active and act_t < 0.85:
				TripArt.dust_puffs(c, fallen, (act_t - 0.70) / 0.15, Color("b8a888"), 22.0)
		if shake != Vector2.ZERO:
			TripArt.dust_puffs(c, base + Vector2(-24.0, -24.0), fmod(act_t * 6.0, 1.0), Color("e6c28a"), 16.0))

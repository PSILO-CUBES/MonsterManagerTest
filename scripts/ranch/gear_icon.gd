class_name GearIcon
extends RefCounted
## Draws a piece of hunting gear, for the shop and the tool belt.


## `id` is a key of HuntData.GEAR, `times` the screen pixels for each art pixel.
## `base` is where the canvas is drawing from, which is put back afterwards.
static func paint(canvas: CanvasItem, id: String, middle: Vector2, times: int, base := Vector2.ZERO) -> void:
	var item: Dictionary = HuntData.GEAR[id]
	if not item.has("rope"):
		var picture := RanchArt.icon(item["icon"], times)
		canvas.draw_texture(picture, (middle - picture.get_size() / 2.0).round())
		return
	# The rope as a loop with its end hanging out, the two together in the middle.
	canvas.draw_set_transform(base + middle - Vector2(0.0, times * 3.0), 0.0, Vector2.ONE * times / RanchArt.PX)
	var line := PackedVector2Array()
	for i in 25:
		line.append(Vector2.from_angle(PI * 0.5 + TAU * i / 24.0) * Vector2(30.0, 21.0))
	line.append(Vector2(12.0, 36.0))
	line.append(Vector2(30.0, 36.0))
	Lasso.draw_rope(canvas, line, 0.0, HuntData.ROPES[item["rope"]]["twist"])
	canvas.draw_set_transform(base)

extends Node2D
## Hearts floating up from a monster that is being petted.

const PER_SECOND := 5.0
## Seconds each one lasts, and how long before the end it starts to fade.
const LIFE := 0.9
const FADE := 0.35
## A big heart and a small one, in art pixels.
const SHAPES := [
	[".XX.XX.", "XoXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."],
	[".X.X.", "XoXXX", ".XXX.", "..X.."],
]
const BODY := Color("d95763")
const SHINE := Color("ffffff")

## Set while the monster is happy; hearts already out carry on by themselves.
var emitting := false
## Where the top of its head is, from this node's position.
var head := Vector2.ZERO

var _hearts: Array[Dictionary] = []
## Starts full, so the first heart appears with the first stroke.
var _due := 1.0
var _rng := RandomNumberGenerator.new()


func _process(delta: float) -> void:
	if emitting:
		_due += delta * PER_SECOND
		while _due >= 1.0:
			_due -= 1.0
			_hearts.append({
				"at": head + Vector2(_rng.randf_range(-36.0, 36.0), _rng.randf_range(0.0, 21.0)),
				"age": 0.0,
				"shape": SHAPES[0 if _rng.randf() < 0.6 else 1],
				"sway": _rng.randf() * TAU,
			})
	else:
		_due = 1.0
	if _hearts.is_empty():
		return
	for heart in _hearts:
		heart["age"] += delta
		heart["at"].y -= 48.0 * delta
	_hearts = _hearts.filter(func(heart: Dictionary) -> bool: return heart["age"] < LIFE)
	queue_redraw()


func _draw() -> void:
	for heart in _hearts:
		var rows: Array = heart["shape"]
		var alpha := clampf((LIFE - heart["age"]) / FADE, 0.0, 1.0)
		var sway: float = sin(heart["sway"] + heart["age"] * 7.0) * RanchArt.PX
		var corner: Vector2 = RanchArt.snap(heart["at"]
				+ Vector2(sway - rows[0].length() * RanchArt.PX / 2.0, -rows.size() * RanchArt.PX))
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == ".":
					continue
				var color := SHINE if rows[y][x] == "o" else BODY
				draw_rect(Rect2(corner + Vector2(x, y) * RanchArt.PX, Vector2.ONE * RanchArt.PX),
						Color(color, alpha))

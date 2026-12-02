extends CanvasGroup
## A see-through reminder of how you move, beside your monster as a fight starts:
## the WASD keys, or a mouse with its right button clicking. It fades once you move.

const P := 3.0  # screen pixels per art pixel
const ALPHA := 0.75
## Shown at least this long, then gone in this long.
const LEAST := 1.0
const FADE := 0.5
## Seconds each key, or click, takes.
const BEAT := 0.5
## Where its top middle is from your monster, on screen: clear of your team.
const BESIDE := Vector2(138.0, -45.0)
const KEY := 45.0
const KEY_STEP := 48.0
const KEYS := {"W": Vector2(0, 0), "A": Vector2(-1, 1), "S": Vector2(0, 1), "D": Vector2(1, 1)}
const LIGHT := Color("fbe4c4")
const SHADE := Color("c4a888")
const PRESSED := Color("fbf236")

var arena: Arena
## Holds the drawing, so that the group fades it as one picture.
var _art := Node2D.new()
var _age := 0.0
var _moved := false
var _fading := 0.0


func _ready() -> void:
	_art.draw.connect(_draw_art)
	add_child(_art)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	if arena.controlled != null:
		_moved = _moved or arena.controlled.move_intent != Vector2.ZERO
		position = (arena.get_canvas_transform() * arena.controlled.position + BESIDE).round()
	if arena.battle_over or (_moved and _age >= LEAST):
		_fading += delta
	if _fading >= FADE:
		queue_free()
	self_modulate.a = ALPHA * (1.0 - _fading / FADE)
	_art.queue_redraw()


func _draw_art() -> void:
	if Game.wasd_controls:
		_draw_keys()
	else:
		_draw_mouse()


## The four keys, going down one after another.
func _draw_keys() -> void:
	var now := int(_age / BEAT) % KEYS.size()
	for letter: String in KEYS:
		var is_down: bool = KEYS.keys()[now] == letter
		var corner: Vector2 = KEYS[letter] * KEY_STEP + Vector2(-24.0, P if is_down else 0.0)
		# Clipped corners: the rim, then the side of the key, then its top.
		_rounded(Rect2(corner, Vector2(KEY, KEY)), RanchArt.INK)
		_rounded(Rect2(corner, Vector2(KEY, KEY)).grow(-P), SHADE)
		_rounded(Rect2(corner + Vector2(P, P), Vector2(KEY - P * 2.0, KEY - P * (3.0 if is_down else 4.0))),
				PRESSED if is_down else LIGHT)
		RanchArt.text(_art, letter, corner + Vector2(KEY / 2.0, 30.0), RanchArt.BIG, RanchArt.INK)


## A mouse seen from above, its right button clicking.
func _draw_mouse() -> void:
	var is_down := fmod(_age, BEAT * 2.0) < BEAT
	# How far each row is cut in at the sides, in art pixels, from the top; the
	# bottom is the same the other way up.
	var cuts := [4, 2, 1, 1]
	var rows := 26
	for layer in 2:
		for y in range(layer, rows - layer):
			var edge := mini(y, rows - 1 - y) - layer
			var cut: int = (cuts[edge] if edge < cuts.size() else 0) + layer
			var half := 9 - cut
			var row_at := y * P
			if layer == 0:
				_art.draw_rect(Rect2(-half * P, row_at, half * 2 * P, P), RanchArt.INK)
				continue
			_art.draw_rect(Rect2(-half * P, row_at, half * 2 * P, P), SHADE if y > 22 else LIGHT)
			if y < 11 and is_down:
				_art.draw_rect(Rect2(0.0, row_at, half * P, P), PRESSED)
	# Between the buttons and under them, and the wheel.
	_art.draw_rect(Rect2(-P, P, P * 2.0, 10.0 * P), RanchArt.INK)
	_art.draw_rect(Rect2(-8.0 * P, 11.0 * P, 16.0 * P, P), RanchArt.INK)
	_art.draw_rect(Rect2(-2.0 * P, 3.0 * P, 4.0 * P, 6.0 * P), RanchArt.INK)
	_art.draw_rect(Rect2(-P, 4.0 * P, 2.0 * P, 4.0 * P), SHADE)
	if is_down:
		# Three ticks off the corner of the button.
		for i in 3:
			for step: Vector2 in [[Vector2(7, -4), Vector2(7, -3)], [Vector2(11, -2), Vector2(10, -1)],
					[Vector2(13, 2), Vector2(12, 2)]][i]:
				_art.draw_rect(Rect2(step * P, Vector2(P, P)), PRESSED)


func _rounded(area: Rect2, color: Color) -> void:
	_art.draw_rect(area.grow_individual(-P, 0.0, -P, 0.0), color)
	_art.draw_rect(area.grow_individual(0.0, -P, 0.0, -P), color)

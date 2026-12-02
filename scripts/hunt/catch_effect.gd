extends Node2D
## What you see when you catch a monster: it flashes white and draws itself into
## a ball of energy, which flies into your bag. Drawn in screen pixels, over the
## hunt. It is only for show: the monster is yours already.

## The ball has gone into the bag.
signal arrived

## Seconds to turn into the ball, then to fly to the bag.
const MORPH_SECONDS := 0.35
const FLY_SECONDS := 0.55
## How high above its way the ball swings.
const ARC := 220.0
## The ball's size, and the pixel it is drawn with.
const RADIUS := 18.0
const BLOCK := 3.0
const SPARK_SECONDS := 0.3
const GLOW := Color("5fcde4")
const PALE := Color("cbdbfc")
const FLASH := "shader_type canvas_item;
uniform float amount;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(0.8, 0.96, 1.0), amount);
}"

static var _shader: Shader

var _ground: Hunt
## The middle of the monster in the world, and the bag on screen.
var _from := Vector2.ZERO
var _bag := Vector2.ZERO
## Where the ball is on screen, where it set off from, and how big it is.
var _ball := Vector2.ZERO
var _start := Vector2.ZERO
var _radius := 0.0
## The picture of the monster, shrinking about its middle.
var _picture := Node2D.new()
var _flash := ShaderMaterial.new()
var _sparks: Array[Dictionary] = []
var _time := 0.0
var _landed := false


## Copies how a monster looks: `creature` is its picture, on something standing
## at `at`, and `middle` the point in the world it draws together into. Call it
## before that is gone.
func setup(creature: Node2D, at: Vector2, middle: Vector2, ground: Hunt, bag: Vector2) -> void:
	_ground = ground
	_from = middle
	_bag = bag
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLASH
	_flash.shader = _shader
	var body: Sprite2D = creature.body
	var copy := Sprite2D.new()
	copy.texture = body.texture
	copy.centered = false
	copy.region_enabled = true
	copy.region_rect = body.region_rect
	copy.flip_h = body.flip_h
	copy.offset = body.offset
	copy.scale = body.scale * Hunt.ZOOM
	copy.position = (at + body.position - _from) * Hunt.ZOOM
	copy.material = _flash
	_picture.add_child(copy)
	# Behind the ball.
	_picture.show_behind_parent = true
	add_child(_picture)
	_follow()


func _process(delta: float) -> void:
	_time += delta
	for spark in _sparks:
		spark["age"] += delta
		spark["at"] += spark["drift"] * delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark["age"] < SPARK_SECONDS)
	if _time < MORPH_SECONDS:
		_follow()
	elif not _landed:
		_fly()
	elif _sparks.is_empty():
		queue_free()
	queue_redraw()


## Turning into the ball, on the spot where it lay.
func _follow() -> void:
	var done := clampf(_time / MORPH_SECONDS, 0.0, 1.0)
	_start = _ground.on_screen(_from)
	_ball = _start
	_radius = RADIUS * done
	_picture.position = _start
	_picture.scale = Vector2.ONE * (1.0 - done * done)
	_flash.set_shader_parameter("amount", minf(1.0, 0.6 + done))


## Swinging over to the bag, faster and faster.
func _fly() -> void:
	_picture.visible = false
	var done := clampf((_time - MORPH_SECONDS) / FLY_SECONDS, 0.0, 1.0)
	var along := lerpf(done, done * done, 0.7)
	var top := (_start + _bag) / 2.0 - Vector2(0.0, ARC)
	top.y = maxf(top.y, RADIUS * 2.0)
	var from := _ball
	_ball = _start.lerp(top, along).lerp(top.lerp(_bag, along), along)
	# It gets small as it goes in.
	_radius = RADIUS * minf(1.0, 0.35 + (1.0 - done) * 2.6)
	for i in 3:
		_spark(from.lerp(_ball, i / 3.0), Vector2.from_angle(randf() * TAU) * randf_range(10.0, 60.0))
	if done >= 1.0:
		_landed = true
		_radius = 0.0
		for i in 14:
			_spark(_bag, Vector2.from_angle(TAU * i / 14.0) * randf_range(150.0, 240.0))
		arrived.emit()


func _spark(at: Vector2, drift: Vector2) -> void:
	_sparks.append({"at": at, "drift": drift, "age": 0.0})


func _draw() -> void:
	for spark in _sparks:
		var fresh: float = 1.0 - spark["age"] / SPARK_SECONDS
		var side := BLOCK * (3.0 if fresh > 0.65 else 2.0 if fresh > 0.3 else 1.0)
		var at: Vector2 = (spark["at"] / BLOCK).round() * BLOCK
		draw_rect(Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side),
				Color(PALE if fresh > 0.65 else GLOW, fresh))
	if _radius <= 0.0:
		return
	var pulse := 1.0 + sin(_time * 34.0) * 0.12
	_disc(_radius * 1.6 * pulse, Color(GLOW, 0.35))
	_disc(_radius * 1.1 * pulse, GLOW)
	_disc(_radius * 0.8, PALE)
	_disc(_radius * 0.5, Color.WHITE)
	# Bits of energy circling it.
	for i in 4:
		var out := Vector2.from_angle(_time * 11.0 + TAU * i / 4.0) * _radius * 2.0
		var at := ((_ball + out) / BLOCK).round() * BLOCK
		draw_rect(Rect2(at - Vector2.ONE * BLOCK, Vector2.ONE * BLOCK * 2.0), PALE)


## A round blob of pixels about the ball's middle.
func _disc(radius: float, color: Color) -> void:
	var middle := (_ball / BLOCK).round() * BLOCK
	var rows := int(radius / BLOCK)
	for row in range(-rows, rows + 1):
		var y := row * BLOCK
		var half := roundf(sqrt(radius * radius - y * y) / BLOCK) * BLOCK
		draw_rect(Rect2(middle + Vector2(-half, y) - Vector2.ONE * BLOCK / 2.0,
				Vector2(half * 2.0 + BLOCK, BLOCK)), color)

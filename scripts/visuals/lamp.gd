class_name Lamp
extends PointLight2D
## The warm light round a lantern, lit when it gets dark. Put it under a node that
## is scaled to art pixels.

const GLOW := Color(1.0, 0.64, 0.3)
const BRIGHTNESS := 0.6
## How far it reaches, in art pixels.
const REACH := 75.0
const PICTURE := 128

static var _glow: GradientTexture2D


func _init(at := Vector2.ZERO) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = PICTURE
		_glow.height = PICTURE
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.gradient = Gradient.new()
		_glow.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		_glow.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_glow.gradient.colors = PackedColorArray([Color.WHITE, Color(0.4, 0.4, 0.4), Color.BLACK])
	texture = _glow
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_scale = REACH * 2.0 / PICTURE
	color = GLOW
	position = at


func _ready() -> void:
	_process(0.0)


func _process(_delta: float) -> void:
	energy = BRIGHTNESS * Daylight.darkness()
	enabled = energy > 0.0

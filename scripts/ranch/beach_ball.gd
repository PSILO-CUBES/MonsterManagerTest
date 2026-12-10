extends Node2D
## The beach ball, a toy from the shop. Click it and the game starts: keep it off
## the ground. Your monsters run under it and bop it back up too. Its position is
## the spot on the ground under it; it is `height` above that.

## It was bopped: how many times in this game.
signal bopped(count: int)
## It touched the ground.
signal landed(count: int)

## Where it is when you get it, in front of the middle of the platform.
## After a game it waits wherever it came to rest.
const REST := Vector2(0.0, 150.0)
const COLORS: Array[Color] = [Color("e43b44"), Color("fff1d6"), Color("fbc236"), Color("fff1d6"),
		Color("3b82d4"), Color("fff1d6")]
## How big it is: the radius of the round part, in art pixels, and how far a
## click can be from its middle, in world pixels.
const RADIUS := 8
const CLICK := 48.0
## It falls gently, as beach balls do, and no faster than this.
const GRAVITY := 360.0
const TERMINAL := 165.0
## How fast a bop sends it up, and sideways at most.
const BOP_UP := 340.0
const BOP_SIDE := 200.0
## On the ground: how much of its speed a bounce keeps, the slowest fall it still
## bounces from, and how fast it stops rolling.
const BOUNCE := 0.75
const SETTLED := 40.0
const FRICTION := 90.0
## Seconds before it can be bopped again.
const AGAIN := 0.3
## A monster reaches it when it is this near on the ground and this low.
const HELPER_NEAR := 50.0
const HELPER_HIGH := 60.0
## Seconds a monster needs after a bop before it can do another, and the chance
## it gets there in time, so that your hand still matters.
const HELPER_REST := 6.0
const HELPER_SKILL := 0.45

var playing := false
var count := 0
var height := 0.0

var _rise := 0.0
var _drift := Vector2.ZERO
var _since := AGAIN
var _time := 0.0
## How far round it has rolled, in turns.
var _turn := 0.0
## Monster -> the game time it may bop again.
var _ready_at := {}


func _init() -> void:
	# It goes in the y-sorted world, where the spot on the ground under it decides
	# what is in front of it.
	position = REST


## Whether a click at a point of the world is on it.
func is_under(point: Vector2) -> bool:
	return point.distance_to(position + Vector2(0.0, -height - RADIUS * RanchArt.PX)) <= CLICK


## Your click on it: starts the game, or knocks it away from where you hit it.
func tap(point: Vector2) -> void:
	if not playing:
		playing = true
		count = 0
		_ready_at.clear()
		# The first one lifts it off the ground, wherever you hit it.
		_bop(0.0, BOP_UP)
		return
	if _since < AGAIN:
		return
	var middle := position + Vector2(0.0, -height - RADIUS * RanchArt.PX)
	var away := ((middle - point) / float(RADIUS * RanchArt.PX)).limit_length(1.0)
	# Hit under it, it flies up; on a side, off the other way; on top, down. Even a
	# little to one side sends it clearly the other way.
	var side := 0.0 if absf(away.x) < 0.1 else signf(away.x) * lerpf(0.7, 1.0, absf(away.x))
	_bop(side * BOP_SIDE, BOP_UP * clampf(0.5 - 0.7 * away.y, -0.2, 1.0))


## A monster standing here tries to help. True if it bopped it.
func help(who: Object, ground: Vector2) -> bool:
	if not playing or _rise > 0.0 or _since < AGAIN or height > HELPER_HIGH \
			or ground.distance_to(position) > HELPER_NEAR or _time < _ready_at.get(who, 0.0):
		return false
	_ready_at[who] = _time + HELPER_REST
	if randf() > HELPER_SKILL:
		return false
	_bop(randf_range(-0.6, 0.6) * BOP_SIDE, BOP_UP)
	return true


## Ends the game without a result, as when you start building.
func stop() -> void:
	playing = false
	height = 0.0
	_rise = 0.0
	_drift = Vector2.ZERO
	queue_redraw()


func _bop(sideways: float, upwards: float) -> void:
	_since = 0.0
	_rise = upwards
	_drift = Vector2(sideways, 0.0)
	count += 1
	bopped.emit(count)


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	if playing or height > 0.0 or _rise > 0.0 or not _drift.is_zero_approx():
		_rise = maxf(_rise - GRAVITY * delta, -TERMINAL)
		_roll(delta)
		height += _rise * delta
		_bounce_off_screen()
		if height <= 0.0:
			_touch_ground(delta)
		_drift = _drift.move_toward(Vector2.ZERO, 25.0 * delta)
		_turn += _drift.x * delta / 120.0
	queue_redraw()


## Touching the ground ends the game. It bounces lower each time, then rolls to
## a stop where it is.
func _touch_ground(delta: float) -> void:
	height = 0.0
	if playing:
		playing = false
		landed.emit(count)
	var back := -_rise * BOUNCE
	if back > SETTLED:
		_rise = back
		_drift *= BOUNCE
	else:
		_rise = 0.0
		_drift = _drift.move_toward(Vector2.ZERO, FRICTION * delta)


## Moves it across. The locked cells are walls with the shape of the cells, met by
## the ball you see, not by its shadow. The sky over the island is open.
func _roll(delta: float) -> void:
	var wide := float(RADIUS * RanchArt.PX)
	var middle := position + Vector2(0.0, -height - wide)
	var velocity := Vector2(_drift.x, -_rise)
	var here := HexGrid.from_world(middle)
	var there := HexGrid.from_world(middle + velocity * delta + velocity.normalized() * wide)
	if _locked(there) and not _locked(here):
		# Straight out of the edge between the two cells, allowing for their tilt.
		var out := HexGrid.to_world(here) - HexGrid.to_world(there)
		if RanchData.WRAP_AROUND:
			out.x = wrapf(out.x, -HexGrid.period() / 2.0, HexGrid.period() / 2.0)
		out.y /= RanchData.TILT * RanchData.TILT
		out = out.normalized()
		if velocity.dot(out) < 0.0:
			velocity = velocity.bounce(out)
			_drift.x = velocity.x
			_rise = -velocity.y
	position.x += _drift.x * delta
	# The ground under it has to be open too: if not, its shadow slides to a row
	# that is, while the ball stays where it looks to be.
	var ground := move_toward(position.y, _ground_at(position.x), 500.0 * delta)
	height += ground - position.y
	position.y = ground


func _locked(hex: Vector2i) -> bool:
	return hex.y >= 0 and hex.y < RanchData.ROWS and not HexGrid.is_on_ranch(hex)


## The nearest ground it can come down on at this point across the ranch.
func _ground_at(x: float) -> float:
	if HexGrid.is_on_ranch(HexGrid.from_world(Vector2(x, position.y))):
		return position.y
	var best := position.y
	var gap := INF
	for row in RanchData.ROWS:
		var y := HexGrid.to_world(Vector2i(0, row)).y
		if absf(y - position.y) < gap and HexGrid.is_on_ranch(HexGrid.from_world(Vector2(x, y))):
			best = y
			gap = absf(y - position.y)
	return best


## So are the edges of the screen.
func _bounce_off_screen() -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var wide := float(RADIUS * RanchArt.PX)
	if (position.x - wide < view.position.x and _drift.x < 0.0) \
			or (position.x + wide > view.end.x and _drift.x > 0.0):
		_drift.x = -_drift.x
	if position.y - height - wide * 2.0 < view.position.y and _rise > 0.0:
		_rise = -_rise * 0.5

func _draw() -> void:
	var px := float(RanchArt.PX)
	# Its shadow, smaller the higher it is.
	var wide := roundf(lerpf(12.0, 5.0, clampf(height / 260.0, 0.0, 1.0)))
	draw_rect(Rect2(-wide * px / 2.0, -px, wide * px, px * 2.0), Color(0.13, 0.12, 0.2, 0.32))
	var middle := RanchArt.snap(Vector2(0.0, -height - RADIUS * px))
	# Coloured slices round a white cap, shaded away from the top left. No outline.
	for y in range(-RADIUS, RADIUS + 1):
		for x in range(-RADIUS, RADIUS + 1):
			var from := Vector2(x, y) / (RADIUS + 0.4)
			if from.length() > 1.0:
				continue
			var around := Vector2(x, y + RADIUS * 0.35)
			var slice := posmod(floori((around.angle() / TAU + _turn) * COLORS.size()), COLORS.size())
			var color := COLORS[slice] if around.length() > 2.2 else Color("fff1d6")
			var lit := from.distance_to(Vector2(-0.4, -0.45))
			if lit > 1.1:
				color = color.darkened(0.28)
			elif lit < 0.22:
				color = color.lightened(0.55)
			draw_rect(Rect2(middle + Vector2(x, y) * px, Vector2(px, px)), color)
	if playing:
		RanchArt.text(self, str(count), middle + Vector2(0.0, -(RADIUS + 5) * px), RanchArt.BIG,
				Color("fff1d6"), Color("222034"))

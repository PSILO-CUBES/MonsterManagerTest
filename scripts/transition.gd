extends CanvasLayer
## Autoload "Transition": covers the screen while one scene gives way to another.
## When something has to load first it shows a bar with a Zygot running along it,
## and keeps moving because the slow work runs on another thread. The game is
## paused meanwhile, so nothing happens that you cannot see or answer.

const CreatureScene := preload("res://scenes/creature_view.tscn")
const SkyView := preload("res://scripts/ranch/sky.gd")
## Seconds to cover the screen, and to uncover it.
const FADE := 0.2
## The bar on screen.
const BAR := Rect2(339.0, 420.0, 600.0, 36.0)
const FILL := Color("4fa83a")
## The bar fills at most this many times its length a second, so a quick load does
## not just flash past.
const BAR_SPEED := 2.5
## Once loading is done, the bar finishes filling at this speed so it does not linger.
const BAR_FINISH_SPEED := 6.0
## The Zygot is shown this many times its size on the ranch, and moves its feet
## this many times as fast.
const RUNNER_SIZE := 2.0
const RUNNER_TEMPO := 2.0

## True from the moment the screen starts to cover until it is clear again.
var busy := false

var _screen := Control.new()
## The bar and its runner.
var _loading := Node2D.new()
var _bar := Node2D.new()
var _runner: Node2D = CreatureScene.instantiate()
## How full the bar is drawn, how full it is heading for, and how far it may creep
## while the step in hand is still running. All 0..1.
var _shown := 0.0
var _wanted := 0.0
var _limit := 0.0
var _steps_done := true
var _finishing := false
## Jobs still running on other threads.
var _tasks: Array[int] = []
## Background pre-warming jobs keyed by name -> {"task": int, "box": Array, "on_ready": Callable}.
var _warm_tasks := {}


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	_screen.add_child(SkyView.new())
	_screen.add_child(_loading)
	_bar.draw.connect(_draw_bar)
	_loading.add_child(_bar)
	_loading.add_child(_runner)
	_runner.show_sprite("zygot")
	_runner.set_pose("walk", false)
	_runner.scale = Vector2.ONE * RUNNER_SIZE
	_runner.tempo = RUNNER_TEMPO


## Covers the screen, calls `swap` to change what is behind it, and uncovers it.
## With `steps` it shows the loading bar and runs them first, one after another;
## a step may wait on work(). `from_clear` is false when there is nothing to fade
## away from. Does nothing while another change is under way.
func change(swap: Callable, steps: Array[Callable] = [], from_clear := true) -> void:
	if busy:
		return
	busy = true
	var started := Time.get_ticks_msec()
	get_tree().paused = true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_shown = 0.0
	_wanted = 0.0
	_limit = 0.0
	_finishing = false
	_steps_done = steps.is_empty()
	_loading.visible = not from_clear and not _steps_done
	_bar.queue_redraw()
	_place_runner()
	_screen.modulate.a = 0.0 if from_clear else 1.0
	visible = true
	if not _steps_done:
		_run_steps(steps)
	if from_clear:
		await _fade(1.0)
	if not _steps_done:
		_loading.visible = true
		_place_runner()
		_bar.queue_redraw()
		while not _steps_done:
			await get_tree().process_frame
	swap.call()
	# A new screen's first frames can be slow: let them pass out of sight.
	for i in 3:
		await get_tree().process_frame
	if _loading.visible:
		_finishing = true
		_wanted = 1.0
		_limit = 1.0
		while _shown < 1.0:
			await get_tree().process_frame
	await _fade(0.0)
	visible = false
	get_tree().paused = false
	busy = false
	print("[Transition] done in %d ms" % (Time.get_ticks_msec() - started))


func _run_steps(steps: Array[Callable]) -> void:
	for i in steps.size():
		_wanted = float(i) / (steps.size() + 1)
		_limit = float(i + 1) / (steps.size() + 1)
		await steps[i].call()
	_wanted = _limit
	_steps_done = true


## Runs `job` on another thread while the screen goes on moving, and returns what
## it returns. The job must not touch anything on screen.
func work(job: Callable) -> Variant:
	var result := []
	var task := WorkerThreadPool.add_task(func() -> void: result.append(job.call()))
	_tasks.append(task)
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	_tasks.erase(task)
	return result[0]


## Starts `job` silently on a worker thread if `key` is not already running, and
## calls `on_ready(result)` on the main thread when it finishes.
func warm(key: String, job: Callable, on_ready := Callable()) -> void:
	if _warm_tasks.has(key):
		return
	var box := []
	var task := WorkerThreadPool.add_task(func() -> void: box.append(job.call()))
	_tasks.append(task)
	_warm_tasks[key] = {"task": task, "box": box, "on_ready": on_ready}


## Awaits an in-flight `warm(key, ...)` job if one exists, otherwise runs `job` via work().
func await_warm(key: String, job: Callable) -> Variant:
	if not _warm_tasks.has(key):
		return await work(job)
	var entry: Dictionary = _warm_tasks[key]
	var task: int = entry["task"]
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	if _warm_tasks.has(key):
		WorkerThreadPool.wait_for_task_completion(task)
		_tasks.erase(task)
		_warm_tasks.erase(key)
		var cb: Callable = entry["on_ready"]
		if cb.is_valid():
			cb.call(entry["box"][0])
	return entry["box"][0]


## The game is closing. A job still running has to finish first, or closing
## crashes.
func _exit_tree() -> void:
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()
	_warm_tasks.clear()
	RoomPainter.flush_cache_saves()


func _process(delta: float) -> void:
	_poll_warm_tasks()
	if not visible or not _loading.visible:
		return
	# After a slow frame the Zygot carries on from where it was, without a leap.
	delta = minf(delta, 0.05)
	# How far a step has got is not known: the bar creeps towards its end.
	_wanted += (_limit - _wanted) * minf(1.0, delta * 1.5)
	if _limit - _wanted < 0.005:
		_wanted = _limit
	var speed := BAR_FINISH_SPEED if _finishing else BAR_SPEED
	_shown = move_toward(_shown, _wanted, speed * delta)
	_place_runner()
	_bar.queue_redraw()


func _poll_warm_tasks() -> void:
	if _warm_tasks.is_empty():
		return
	for key: String in _warm_tasks.keys():
		var entry: Dictionary = _warm_tasks[key]
		var task: int = entry["task"]
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			_tasks.erase(task)
			_warm_tasks.erase(key)
			var cb: Callable = entry["on_ready"]
			if cb.is_valid():
				cb.call(entry["box"][0])


## Its feet on top of the bar, at the end of the filled part.
func _place_runner() -> void:
	_runner.position = RanchArt.snap(Vector2(BAR.position.x + BAR.size.x * _shown,
			BAR.position.y - RanchArt.FEET * RUNNER_SIZE))


func _draw_bar() -> void:
	RanchArt.panel(_bar, BAR, RanchArt.PAPER, RanchArt.WOOD)
	var inside := BAR.grow(-RanchArt.PX * 3.0)
	var length := snappedf(inside.size.x * _shown, float(RanchArt.PX))
	if length > 0.0:
		_bar.draw_rect(Rect2(inside.position, Vector2(length, inside.size.y)), FILL)


func _fade(to: float) -> void:
	var tween := create_tween()
	tween.tween_property(_screen, "modulate:a", to, FADE)
	await tween.finished

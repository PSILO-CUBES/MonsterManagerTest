extends Node
## The scene the game starts on: loads the ranch behind the loading bar. A release
## shows the start menu first.

const RANCH := "res://scenes/ranch.tscn"
const StartMenu := preload("res://scripts/start_menu.gd")

var menu: StartMenu


func _ready() -> void:
	if Game.dev:
		_start(false)
		return
	menu = StartMenu.new()
	menu.play_chosen.connect(_start.bind(true))
	add_child(menu)
	menu.open()


## `from_menu` fades the menu out first.
func _start(from_menu: bool) -> void:
	var steps: Array[Callable] = [_boot_all]
	Transition.change(_open_ranch, steps, from_menu)


func _boot_all() -> void:
	ResourceLoader.load_threaded_request(RANCH)
	var done := {"ranch": false, "globe": false}
	_run_prepare(load("res://scripts/ranch/ranch_map.gd"), done, "ranch")
	_run_prepare(load("res://scripts/hunt/globe_menu.gd"), done, "globe")
	while not done["ranch"] or not done["globe"] \
			or ResourceLoader.load_threaded_get_status(RANCH) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame


# Loaded by path, so that starting up does not wait for these scripts before the
# loading bar is on screen.
func _run_prepare(target: Script, done: Dictionary, key: String) -> void:
	await target.prepare()
	done[key] = true


func _open_ranch() -> void:
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(RANCH))

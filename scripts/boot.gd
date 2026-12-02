extends Node
## The scene the game starts on: loads the ranch behind the loading bar.

const RANCH := "res://scenes/ranch.tscn"


func _ready() -> void:
	var steps: Array[Callable] = [_load_ranch, _paint_ranch, _paint_globe]
	Transition.change(_open_ranch, steps, false)


func _load_ranch() -> void:
	ResourceLoader.load_threaded_request(RANCH)
	while ResourceLoader.load_threaded_get_status(RANCH) \
			== ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame


# Loaded by path, so that starting up does not wait for these scripts before the
# loading bar is on screen.
func _paint_ranch() -> void:
	await load("res://scripts/ranch/ranch_map.gd").prepare()


func _paint_globe() -> void:
	await load("res://scripts/hunt/globe_menu.gd").prepare()


func _open_ranch() -> void:
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(RANCH))

class_name Brain
extends RefCounted
## Base class for whatever controls a monster.

var arena: Arena


func _init(owner_arena: Arena = null) -> void:
	arena = owner_arena


## Called every physics frame while the monster is alive.
func think(_me: Monster, _delta: float) -> void:
	pass


## Short text shown under the monster.
func status_text() -> String:
	return ""

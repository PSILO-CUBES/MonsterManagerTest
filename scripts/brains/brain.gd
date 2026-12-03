class_name Brain
extends RefCounted
## Base class for whatever controls a monster.

## Ranged monsters back off from a target nearer than this share of their range.
const KEEP_AWAY := 0.5

var arena: Arena


func _init(owner_arena: Arena = null) -> void:
	arena = owner_arena


## Called every physics frame while the monster is alive.
func think(_me: Monster, _delta: float) -> void:
	pass


## Away from `from`, sliding towards the middle so it does not get pinned against a wall.
func retreat(me: Monster, from: Vector2) -> Vector2:
	var to_center := (arena.ARENA_CENTER - me.position) / 400.0
	return ((me.position - from).normalized() + to_center).normalized()


## Short text shown under the monster.
func status_text() -> String:
	return ""

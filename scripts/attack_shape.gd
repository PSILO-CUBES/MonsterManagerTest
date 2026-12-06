class_name AttackShape
extends RefCounted
## Geometry for the attack shapes. Used for hits, telegraphs and ally AI,
## so what you see drawn is what actually hits.


## True if `point` is hit. `pad` widens the shape by the target's body size.
static func contains(attack: Dictionary, origin: Vector2, dir: Vector2, point: Vector2, pad: float) -> bool:
	if attack.has("haste") or attack.has("buff") or attack.has("back") \
			or attack.has("friendly"):  # hits nothing by itself
		return false
	var to := point - origin
	var distance := to.length()
	match attack["shape"]:
		"circle":
			return distance <= attack["range"] + pad
		"arc":
			if distance > attack["range"] + pad:
				return false
			if distance <= pad:
				return true
			var half := deg_to_rad(attack["angle"]) * 0.5
			return absf(dir.angle_to(to)) <= half + asin(clampf(pad / distance, 0.0, 1.0))
		"slash":
			var turn := dir.angle() + deg_to_rad(attack["angle"])
			var local: Vector2 = (to - dir * attack["offset"]).rotated(-turn)
			return absf(local.x) <= attack["length"] * 0.5 + pad and absf(local.y) <= attack["width"] * 0.5 + pad
		"line":
			var along := to.dot(dir)
			var across := absf(to.dot(dir.orthogonal()))
			return along >= -pad and along <= attack["range"] + pad and across <= attack["width"] * 0.5 + pad
	push_error("[AttackShape] unknown shape: %s" % attack["shape"])
	return false


## How far away a target can be for the attack to get to it.
static func reach(attack: Dictionary) -> float:
	return attack.get("use", attack.get("leap", attack.get("throw", attack["range"])))


## Which way to run from `point` to get out of the shape fastest.
static func escape_direction(attack: Dictionary, origin: Vector2, dir: Vector2, point: Vector2) -> Vector2:
	var away := point - origin
	if attack["shape"] == "line":
		var side := dir.orthogonal()
		return side if away.dot(side) >= 0.0 else -side
	if away.length() < 1.0:
		return -dir
	return away.normalized()


## Outline relative to the attacker, for drawing. `progress` 0-1 grows the shape.
static func outline(attack: Dictionary, dir: Vector2, progress: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var reach: float = attack["range"] * progress
	match attack["shape"]:
		"circle":
			for i in 40:
				points.append(Vector2.from_angle(TAU * i / 40.0) * reach)
		"arc":
			var half := deg_to_rad(attack["angle"]) * 0.5
			points.append(Vector2.ZERO)
			for i in 17:
				points.append(Vector2.from_angle(dir.angle() - half + half * 2.0 * i / 16.0) * reach)
		"slash":
			# It is swiped out from the near end, or back in from the far one.
			var along: Vector2 = dir.rotated(deg_to_rad(attack["angle"]))
			if attack.get("inward", false):
				along = -along
			var side: Vector2 = along.orthogonal() * attack["width"] * 0.5
			var from: Vector2 = dir * attack["offset"] - along * attack["length"] * 0.5
			var to: Vector2 = from + along * attack["length"] * progress
			points.append_array([from + side, to + side, to - side, from - side])
		"line":
			var side: Vector2 = dir.orthogonal() * attack["width"] * 0.5
			points.append_array([side, side + dir * reach, -side + dir * reach, -side])
	return points

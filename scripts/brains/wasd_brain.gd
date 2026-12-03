class_name WasdBrain
extends Brain
## The WASD controls. WASD walks, the left button or J attacks, the right button
## or K uses the special and Space or Shift dashes the way you walk. Presses are
## remembered briefly, so pressing a button a moment before you are able to act
## still works.

const BUFFER_TIME := 0.18
const AIM_ASSIST_EXTRA := 50.0

var _buffered := ""
var _buffer_left := 0.0
var _buffered_with_mouse := false


func think(me: Monster, delta: float) -> void:
	me.move_intent = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	for action in ["attack", "special", "dodge"]:
		if Input.is_action_just_pressed(action):
			_buffered = action
			_buffer_left = BUFFER_TIME
			_buffered_with_mouse = (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
					or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
			if action == "special" and not me.special_ready():
				print("[Player] special not ready (MP %.0f/%.0f)" % [me.mp, me.max_mp])
				arena.popup(me.position, me.special_problem(), Color.GRAY)
			elif action != "special" and me.tired:
				arena.popup(me.position, "tired!", Color.GRAY)

	if _buffered == "":
		return
	var done := false
	match _buffered:
		"attack":
			done = me.try_attack(_aim(me, me.basic_attack()))
		"special":
			if me.special_ready():
				done = me.try_special(_aim(me, me.special_attack()))
		"dodge":
			done = me.try_dodge(me.move_intent)
	_buffer_left -= delta
	if done or _buffer_left <= 0.0:
		_buffered = ""


## From the monster to what it aims at. Mouse buttons aim at the cursor. Keys aim
## where you face, snapping to an enemy that is close by.
func _aim(me: Monster, attack: Dictionary) -> Vector2:
	if _buffered_with_mouse:
		return arena.cursor() - me.position
	var nearest := arena.nearest_opponent(me)
	if nearest != null and me.position.distance_to(nearest.position) <= AttackShape.reach(attack) + AIM_ASSIST_EXTRA:
		return nearest.position - me.position
	return me.facing * AttackShape.reach(attack)

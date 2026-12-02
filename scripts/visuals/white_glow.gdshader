shader_type canvas_item;
// The shape of a picture in plain white; the node's alpha says how much.

void fragment() {
	COLOR = vec4(1.0, 1.0, 1.0, COLOR.a);
}

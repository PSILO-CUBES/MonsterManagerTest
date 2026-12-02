shader_type canvas_item;
render_mode unshaded;
// A pixel art ball with a flat map wrapped round it, lit from the upper right.

// The whole planet unrolled: longitude across, latitude down.
uniform sampler2D map : filter_nearest, repeat_enable;
// Turns a direction as seen on screen into one on the planet.
uniform mat3 to_planet;
// Art pixels across the ball.
uniform float pixels = 160.0;

const vec3 SUN = vec3(0.5, 0.55, 0.67);
const vec3 INK = vec3(0.133, 0.125, 0.204);

void fragment() {
	vec2 cell = floor(UV * pixels);
	vec2 spot = (cell + 0.5) / (pixels * 0.5) - 1.0;
	float out_from_middle = length(spot);
	if (out_from_middle > 1.0) {
		discard;
	}
	// Towards the viewer: x right, y up.
	vec3 seen = vec3(spot.x, -spot.y, sqrt(1.0 - out_from_middle * out_from_middle));
	vec3 there = to_planet * seen;
	vec2 on_map = vec2(atan(there.x, there.z) / TAU + 0.5,
			0.5 - asin(clamp(there.y, -1.0, 1.0)) / PI);
	vec3 color = textureLod(map, on_map, 0.0).rgb;
	// Bands of shade, dithered where they meet.
	float lit = dot(seen, normalize(SUN)) + (mod(cell.x + cell.y, 2.0) < 0.5 ? 0.06 : -0.06);
	if (lit < 0.15) {
		color *= 0.55;
	} else if (lit < 0.5) {
		color *= 0.78;
	} else if (lit > 0.92) {
		color = mix(color, vec3(1.0), 0.18);
	}
	if (out_from_middle > 1.0 - 3.0 / pixels) {
		color = INK;
	}
	COLOR = vec4(color, 1.0);
}

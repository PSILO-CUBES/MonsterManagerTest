shader_type canvas_item;
// Painted ground: as a gust passes, its little tufts (or ripples of sand) move one
// art pixel and catch the light.

#include "res://scripts/visuals/wind.gdshaderinc"

// The low and then the raised ground, as in ThemeLooks: base, patch, mark and light.
uniform vec3 tones[8];
// How far a gust turns the tufts to their lighter colour.
uniform float gleam = 0.85;
// How much it lightens the grass around them.
uniform float sheen = 0.035;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Exactly the same: some of the greens are very near each other.
bool same(vec3 a, vec3 b) {
	return all(lessThan(abs(a - b), vec3(0.003)));
}

bool is_tuft(vec3 color) {
	return same(color, tones[2]) || same(color, tones[3]) || same(color, tones[6]);
}

void fragment() {
	ivec2 at = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec4 color = texelFetch(TEXTURE, at, 0);
	float force = gust(wind_time(world));
	bool ground = false;
	for (int i = 0; i < 8; i++) {
		ground = ground || same(color.rgb, tones[i]);
	}
	if (color.a == 1.0 && ground) {
		int lean = int(sign(direction.x));
		vec4 upwind = texelFetch(TEXTURE, at - ivec2(lean, 0), 0);
		if (force > 0.35 && upwind.a == 1.0 && (is_tuft(color.rgb) || is_tuft(upwind.rgb))) {
			color = upwind;
		}
		if (is_tuft(color.rgb)) {
			color.rgb = mix(color.rgb, same(color.rgb, tones[6]) ? tones[7] : tones[3], gleam * smoothstep(0.15, 0.45, force));
		}
		color.rgb *= 1.0 + force * sheen;
	}
	COLOR = color;
}

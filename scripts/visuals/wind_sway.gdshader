shader_type canvas_item;
// A plant leaning in the wind, or the cloth of a flag rippling in it. Rows (or
// columns) of the picture move by whole art pixels, so nothing is blurred.

#include "res://scripts/visuals/wind.gdshaderinc"

// Art pixels the top (or the free end of the cloth) moves in a full gust.
uniform float reach = 1.5;
// Rows at the bottom that never move.
uniform float still = 4.0;
// 1 moves the rest in one piece, 0 bends it more and more toward the top.
uniform float whole = 0.0;
// Columns at the left that never move. 0 for a plant, which leans instead.
uniform float pole = 0.0;

// Art pixels added around the picture, so that what moves out of it still shows.
const float ROOM = 6.0;

// How far it bends: 1 is a full gust.
varying flat float bend;
// The sprite's modulate.
varying vec4 tint;

void vertex() {
	tint = COLOR;
	vec2 side = UV * 2.0 - 1.0;
	VERTEX += side * ROOM;
	UV += side * ROOM * TEXTURE_PIXEL_SIZE;

	// Everything in one picture goes by the spot it stands on.
	vec2 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float since = wind_time(spot);
	// Each plant flutters and sways at a moment of its own.
	float own = fract(dot(spot, vec2(0.0131, 0.0277))) * TAU;
	bend = gust(since) * (0.86 + 0.14 * sin(now * 8.0 + own))
			+ breeze * sin(since * 1.7 + own * 0.3);
}

void fragment() {
	ivec2 size = ivec2(round(1.0 / TEXTURE_PIXEL_SIZE));
	ivec2 at = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	if (pole > 0.0) {
		float along = (float(at.x) - pole + 1.0) / (float(size.x) - pole);
		if (along > 0.0) {
			float wave = sin(now * 7.0 - float(at.x) * 0.6);
			at.y -= int(round(wave * reach * min(1.0, along * 1.6) * (0.5 + 0.5 * bend)));
		}
	} else {
		float height = float(size.y) - still - float(at.y);
		if (height > 0.0) {
			float share = mix(height / (float(size.y) - still), 1.0, whole);
			at.x -= int(round(bend * reach * sign(direction.x) * share));
		}
	}
	vec4 color = vec4(0.0);
	if (at.x >= 0 && at.y >= 0 && at.x < size.x && at.y < size.y) {
		color = texelFetch(TEXTURE, at, 0);
	}
	COLOR = color * tint;
}

shader_type canvas_item;
// Shared by every monster: a little lighter at the head, darker toward the feet,
// and a thin light rim wherever there is nothing above.

// Sheet pixels in one of its art pixels, and in one frame.
uniform int art_pixel = 2;
uniform int cell = 64;
// One pixel per frame: the first row the monster covers in it (red) and how many
// rows it covers (green).
uniform sampler2D bounds : filter_nearest;
// How strong the colours are afterwards, to make up for what the shading washes
// out: 1 leaves them as shaded.
uniform float saturation = 1.24;
// How far the very bottom is darkened, toward DARK.
uniform float shadow = 0.11;
// Takes the place of the grey of the sheet; no alpha leaves it as drawn.
uniform vec4 dye = vec4(0.0);

const vec3 DARK = vec3(34.0, 32.0, 52.0) / 255.0;
// How light the grey of a dyed sheet is (#696a6a): drawn there, the dye shows as it is.
const float BASE_GREY = 0.4148;

// The modulate the monster is drawn with, applied after the shading.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	ivec2 at = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec4 own = texture(TEXTURE, UV);
	// Black, white and near-black (eyes, mouths) are never dyed. The base grey becomes the dye,
	// and lighter or darker greys stay as much lighter or darker.
	if (dye.a > 0.0 && own.r > 0.27 && own.r < 0.8) {
		float shade = dot(own.rgb, vec3(0.2126, 0.7152, 0.0722)) / BASE_GREY;
		own.rgb = clamp(dye.rgb * shade, 0.0, 1.0);
	}
	ivec2 frame = at / cell;
	ivec2 covered = ivec2(texelFetch(bounds, frame, 0).rg * 255.0 + 0.5);
	int within = at.y - frame.y * cell;

	// Counted in whole art pixels, so the fade steps with the drawing.
	int row = (within - covered.x) / art_pixel * art_pixel;
	float t = clamp(float(row) / float(max(1, covered.y - art_pixel)), 0.0, 1.0);
	vec3 color = own.rgb;
	if (t < 0.4) {
		color = mix(color, vec3(1.0), 0.12 * (1.0 - t / 0.4));
	} else {
		color = mix(color, DARK, shadow * (t - 0.4) / 0.6);
	}

	// Black lines such as legs and eyes get no rim.
	bool lit = dot(own.rgb, vec3(0.2126, 0.7152, 0.0722)) > 0.1;
	if (lit && (within < art_pixel
			|| texelFetch(TEXTURE, at - ivec2(0, art_pixel), 0).a == 0.0)) {
		color = mix(color, vec3(1.0), 0.3);
	}

	float grey = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = clamp(mix(vec3(grey), color, saturation), 0.0, 1.0);
	COLOR = vec4(color, own.a) * tint;
}

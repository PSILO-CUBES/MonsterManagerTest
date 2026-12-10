shader_type canvas_item;
// Painted water, moving: the deep patches drift one way and the ripple rows slide
// left and right, a whole art pixel at a time and without end, so there is no
// loop to jump back. Glints light up now and then at fixed spots. The painter
// leaves the water a plain base colour (darker along the rim); only those pixels
// change, so the rim and everything on the water stay as painted.

// The water's base and patch tones, the ripple crest and the glint (RanchArt.FLOORS).
uniform vec3 base;
uniform vec3 deep;
uniform vec3 crest;
uniform vec3 glint;
// A seamless noise tile for the patches, and how far up it a patch starts.
uniform sampler2D patches : filter_nearest, repeat_enable;
uniform float patch_level = 0.55;
// Art pixels a second.
uniform float patch_speed = 4.0;
uniform float ripple_speed = 8.0;

varying vec4 tint;

void vertex() {
	// The sprite's modulate, so the room still fades.
	tint = COLOR;
}

bool same(vec3 a, vec3 b) {
	return all(lessThan(abs(a - b), vec3(0.005)));
}

float hash(int a, int b) {
	return fract(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453);
}

int floor_div(int a, int b) {
	return int(floor(float(a) / float(b)));
}

void fragment() {
	ivec2 at = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec4 color = texelFetch(TEXTURE, at, 0);
	vec4 result = color;
	// Plain water, or water in the rim's shade.
	float shade = -1.0;
	if (color.a == 1.0) {
		if (same(color.rgb, base)) {
			shade = 1.0;
		} else if (same(color.rgb, base * 0.9)) {
			shade = 0.9;
		} else if (same(color.rgb, base * 0.78)) {
			shade = 0.78;
		}
	}
	if (shade > 0.0) {
		vec3 water = base;
		// Patches drift right.
		ivec2 size = textureSize(patches, 0);
		int drift = int(floor(TIME * patch_speed));
		ivec2 spot = ivec2(at.x - drift, int(float(at.y) * 1.3));
		spot = ivec2(spot.x - floor_div(spot.x, size.x) * size.x, spot.y - floor_div(spot.y, size.y) * size.y);
		if (texelFetch(patches, spot, 0).r > patch_level) {
			water = deep;
		}
		// Ripples: every other row slides the other way.
		int row = floor_div(at.y, 8);
		int py = at.y - row * 8;
		int slide = int(floor(TIME * ripple_speed));
		int along = at.x + row * 11 + (row % 2 == 0 ? -slide : slide);
		int cell = floor_div(along, 20);
		int px = along - cell * 20;
		if (hash(cell, row) < 0.5) {
			if ((py == 3 && px >= 4 && px < 11) || (py == 2 && (px == 11 || px == 12))) {
				water = crest;
			} else if (py == 4 && px >= 5 && px < 9) {
				water = base * 0.88;
			}
		}
		// Glints at fixed spots, each lit for a moment now and then.
		int gx = floor_div(at.x, 2);
		int gy = floor_div(at.y, 2);
		if (hash(gx, gy) < 0.004 && fract(TIME * 0.5 + hash(gy, gx)) < 0.12) {
			water = glint;
		}
		result.rgb = water * shade;
	}
	COLOR = result * tint;
}

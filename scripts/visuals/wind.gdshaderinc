// The wind for anything that moves in it. Wind (wind.gd) has the settings and
// sets all of these.
uniform float now = 0.0;
uniform vec2 direction = vec2(1.0, 0.0);
uniform float gust_strength = 1.0;
uniform float breeze = 0.3;
uniform float sweep_speed = 700.0;
uniform float gust_every = 5.5;
uniform float gust_lasts = 2.2;

// Seconds, later the further downwind a point is: this is what makes a gust
// sweep across.
float wind_time(vec2 world) {
	return now - dot(world, direction) / sweep_speed;
}

float pulse(float since, float every) {
	float at = mod(since, every) / gust_lasts;
	return smoothstep(0.0, 0.3, at) * (1.0 - smoothstep(0.4, 1.0, at));
}

// The same sum as Wind.gust_at().
float gust(float since) {
	return gust_strength * max(pulse(since, gust_every), 0.6 * pulse(since + 2.0, gust_every * 1.618));
}

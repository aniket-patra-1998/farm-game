shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Still water (ponds, troughs, wells, birdbaths, basins, pools): calm and deep. Its depth is its colour (pale
// and clear over a pond's shallows, deeper in its middle), broad soft light drifts slowly across it, its edge
// laps pale and clear at a pond's bank so the bank shows through, and a glint breathes here and there. (2 Dec,
// the owner: the ripples "look poor". It was a bright swimming-pool blue under a sharp moving net of light,
// with a hard white line round the bank and blinking sparks: nothing on it was soft, so nothing was calm.) The weather shows on it:
// rain fills it with small rings, wind hurries it, snow freezes it over; at night it glitters under the moon.
// All from time, position and the farm's global moods, so it moves without any script, and every water on
// the farm is this one material (DecorMotion.water, pond_water).

global uniform float wind;         // the weather's wind
global uniform float rain;         // 0..1: how hard it rains now (SurfaceWeather)
global uniform float snow_cover;   // 0..1: how much snow lies (SurfaceWeather): the water freezes over
global uniform float dark;         // 0..1: how far into the night it is
uniform float ripple = 1.0;        // how lively it is (0: glassy)
// A pond (PondModel): UV.x runs from its middle (0) to its shore (1). 0 for water with no shore (troughs,
// basins): that is one depth all over.
uniform float shore_fade = 0.0;
uniform vec3 pale : source_color = vec3(0.60, 0.83, 0.78);     // over the shallows
uniform vec3 mid : source_color = vec3(0.25, 0.60, 0.72);
uniform vec3 depths : source_color = vec3(0.11, 0.38, 0.57);   // the middle of a pond
uniform vec3 ice : source_color = vec3(0.80, 0.90, 0.96);
uniform vec3 moon : source_color = vec3(0.86, 0.92, 1.0);
uniform float basin_depth = 0.55;  // how deep water with no shore reads (0 pale .. 1 the depths)

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Rings spreading from raindrops that fall here and there, each fading as it widens.
float rings(vec2 p, float t) {
	float sum = 0.0;
	vec2 cell = floor(p);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float h = hash(c);
			float age = fract(t * 0.9 + h);
			float d = length(p - c - vec2(hash(c + 3.1), hash(c + 7.7)));
			sum += smoothstep(0.09, 0.0, abs(d - age * 0.7)) * (1.0 - age);
		}
	}
	return sum;
}

// Glints that blink where the light catches: a few by day, a glitter of them under the moon.
float glints(vec2 p, float t, float share) {
	vec2 c = floor(p * 5.0);
	vec2 f = fract(p * 5.0) - 0.5;
	float h = hash(c);
	float on = smoothstep(0.6, 1.0, sin(t * 0.8 + h * 40.0)) * step(1.0 - share, h);   // (it breathes: no blink)
	return on * smoothstep(0.16, 0.0, abs(f.x) + abs(f.y));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float frozen = smoothstep(0.35, 0.7, snow_cover);
	float lively = ripple * (0.6 + 0.6 * wind) * (1.0 - frozen);
	float t = TIME * (0.7 + 0.5 * wind);
	// How deep it is here: 1 in the middle of a pond, 0 at its shore.
	float d = shore_fade > 0.0 ? 1.0 - UV.x : basin_depth;
	vec3 body = mix(mix(pale, mid, smoothstep(0.0, 0.5, d)), depths, smoothstep(0.3, 1.0, d));
	// Light drifting over it: two broad, slow swells crossing, their sizes and speeds sharing no beat (so no
	// cycle shows), with no sharp line anywhere. A few sines a pixel, where the web took more.
	float one = sin(p.x * 2.3 + p.y * 1.1 + t * 0.31) * sin(p.y * 2.9 - p.x * 0.7 - t * 0.23);
	float two = sin(p.x * 4.7 - p.y * 3.1 - t * 0.41 + one * 0.8);
	body += vec3(0.55, 0.75, 0.80) * (0.5 * one + 0.5 * two) * 0.07 * (0.6 + 0.4 * lively) * (1.0 - d * 0.5)
		* (1.0 - dark * 0.7) * (1.0 - frozen);
	// Rain: small rings all over it.
	if (rain > 0.01 && frozen < 0.99) {   // (the rings cost nine looks a pixel: only while it rains)
		body = mix(body, vec3(1.0), clamp(rings(p * 5.0, TIME), 0.0, 1.0) * 0.55 * rain * (1.0 - frozen));
	}
	// The bank of a pond: the water pales as it laps in and out, softly (a hard white line drew a border).
	float foam = 0.0;
	if (shore_fade > 0.0) {
		float lap = 0.96 + 0.015 * sin(t * 0.9 + (p.x - p.y) * 5.0) * lively;
		foam = smoothstep(lap - 0.11, lap, UV.x) * 0.36;
	}
	// Frozen over: pale ice, clouded in patches, a crack or two across it.
	float cloud = 0.5 + 0.5 * sin(p.x * 3.1 + sin(p.y * 2.3) * 1.7) * sin(p.y * 2.7 + sin(p.x * 1.9));
	float crack = smoothstep(0.03, 0.0, abs(sin(p.x * 2.1 + p.y * 3.3 + sin(p.y * 4.0) * 0.6))) * step(0.5, hash(floor(p * 1.3)));
	vec3 sheet = mix(ice * (0.9 + 0.1 * cloud), vec3(1.0), crack * 0.6);
	body = mix(mix(body, vec3(0.90, 0.96, 0.94), foam), sheet, frozen);
	// What catches the light: glints by day, the moon's glitter by night.
	float spark = glints(p, t, 0.04 + 0.26 * dark) * lively;
	vec2 slope = vec2(cos(p.x * 9.0 + p.y * 3.6 + t * 2.1), cos(p.y * 11.7 - p.x * 4.5 + t * 1.7)) * 0.5;
	vec3 n = normalize(vec3(-slope.x * 0.018 * lively, 1.0, -slope.y * 0.018 * lively));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ALBEDO = body + mix(vec3(0.45), moon * 1.1, dark) * spark;
	ALPHA = mix(mix(mix(0.5, 0.96, smoothstep(0.0, 0.45, d)), 0.85, foam), 1.0, frozen);
	ROUGHNESS = mix(0.2, 0.5, frozen);
	SPECULAR = mix(0.45, 0.4, frozen);
}

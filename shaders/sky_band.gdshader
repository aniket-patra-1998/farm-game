shader_type canvas_item;
// The strip of sky at the top of a panel and behind a pop-up's picture (SkyBand): the farm's own sky at this
// hour and in this weather. Blue with slow clouds and the sun where the hour puts it; the app icon's dusk; a
// night of stars and a moon; grey with rain; pale with falling snow. Drawn only in the strip, with no script
// running for it; `still` (low quality) leaves the plain sky.

global uniform float dark;   // 0..1
global uniform float rain;   // 0..1

uniform vec2 size = vec2(600.0, 90.0);   // the strip, in the interface's units
uniform float corner = 20.0;             // its top corners (the frame's own, inside the frame)
uniform float sun = 0.5;                 // where the sun or the moon stands along the strip (0..1)
uniform float snowing = 0.0;             // 0..1
uniform float side = 0.0;                // 1: the strip stands down the box's left side (a pop-up's picture)
uniform float still = 0.0;               // 1: no clouds, stars, rain or snow (low quality)
uniform float drift = 0.2;               // the clouds' pace, strip heights a second
uniform float line = 3.0;                // the gold line under the strip
uniform vec4 line_colour : source_color = vec4(0.95, 0.78, 0.35, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * size;
	float t = UV.y;
	float dusk_k = smoothstep(0.1, 0.45, dark) * (1.0 - smoothstep(0.55, 0.9, dark));
	float night_k = smoothstep(0.55, 0.9, dark);
	float wet = clamp(rain, 0.0, 1.0);
	float snow = clamp(snowing, 0.0, 1.0);

	vec3 day = mix(vec3(0.29, 0.61, 0.88), vec3(0.65, 0.84, 0.96), t);
	vec3 dusk = t < 0.45 ? mix(vec3(0.17, 0.18, 0.39), vec3(0.43, 0.29, 0.53), t / 0.45)
		: mix(vec3(0.43, 0.29, 0.53), vec3(0.95, 0.60, 0.36), (t - 0.45) / 0.55);
	vec3 night = mix(vec3(0.075, 0.094, 0.22), vec3(0.15, 0.18, 0.37), t);
	vec3 sky = mix(mix(day, dusk, dusk_k), night, night_k);
	vec3 grey = mix(vec3(0.31, 0.37, 0.47), vec3(0.54, 0.59, 0.66), t) * (1.0 - 0.45 * night_k);
	vec3 pale = mix(vec3(0.55, 0.64, 0.74), vec3(0.83, 0.87, 0.92), t) * (1.0 - 0.5 * night_k);
	sky = mix(mix(sky, grey, wet * 0.9), pale, snow * 0.85 * (1.0 - wet));
	float clear = (1.0 - wet) * (1.0 - snow);
	float base = min(size.x, size.y);
	vec2 unit = px / base;   // the strip's shorter side as one

	// The sun by day, low and warm towards dusk; the moon at night.
	vec2 orb = vec2(sun * size.x, size.y * mix(mix(0.34, 0.6, dusk_k), mix(0.16, 0.8, dusk_k), side)) / base;
	float away = distance(unit, orb);
	float sun_k = (1.0 - night_k) * clear;
	vec3 sun_colour = mix(vec3(1.0, 0.95, 0.63), vec3(1.0, 0.82, 0.5), dusk_k);
	sky = mix(sky, sun_colour, sun_k * (smoothstep(0.26, 0.2, away) + 0.45 * smoothstep(0.75, 0.2, away)));
	float moon_k = night_k * clear;
	float moon = smoothstep(0.21, 0.17, away) * (1.0 - 0.75 * smoothstep(0.2, 0.15, distance(unit, orb + vec2(0.09, -0.05))));
	sky = mix(sky, vec3(0.96, 0.95, 0.87), moon_k * moon);

	if (still < 0.5) {
		// Stars: one in some of the sky's squares, each with its own slow twinkle.
		vec2 cell = floor(px / 17.0);
		float h = hash(cell);
		vec2 spot = (cell + vec2(0.2 + 0.6 * hash(cell + 3.1), 0.2 + 0.6 * hash(cell + 7.7))) * 17.0;
		float star = step(0.8, h) * smoothstep(1.7, 0.5, distance(px, spot)) * (0.45 + 0.55 * sin(TIME * (1.2 + 2.5 * h) + h * 40.0));
		sky += vec3(1.0, 0.97, 0.86) * star * night_k * clear;

		// Clouds: soft lumps of noise drifting one way, more of them and quicker in rain or snow. Each lump is
		// rounded off inside the strip (`room`: thickest across its middle, nothing at its top or bottom edge), so a
		// cloud is a whole puff, never one cut flat by the strip's edge or the gold line (owner, 3 Dec). Down a
		// pop-up's picture the clouds keep to the column's upper part the same way.
		vec2 q = vec2(unit.x * 0.8 - TIME * drift * (1.0 + 1.4 * wet), t * mix(2.1, 3.2, side));
		float n = noise(q) * 0.78 + noise(q * 2.3 + 9.0) * 0.22;
		float cover = mix(0.6, 0.46, max(wet, snow));
		float mid = mix(0.42, 0.3, side);
		float half_room = mix(0.3, 0.24, side);
		float room = 1.0 - smoothstep(0.35, 1.0, abs(t - mid) / half_room);
		float cloud = smoothstep(cover, cover + 0.06, n - (1.0 - room) * 0.6);   // (n is under 1: none where room is 0)
		vec3 cloud_colour = mix(mix(vec3(1.0), vec3(0.97, 0.69, 0.58), dusk_k), vec3(0.27, 0.31, 0.51), night_k);
		cloud_colour = mix(cloud_colour, vec3(0.77, 0.8, 0.85) * (1.0 - 0.5 * night_k), wet);
		sky = mix(sky, cloud_colour, cloud * mix(0.95, 0.6, night_k));

		// Rain: thin slanting streaks, each column its own pace.
		vec2 r = vec2(px.x + px.y * 0.25, px.y);
		float col = floor(r.x / 9.0);
		float rh = hash(vec2(col, 1.0));
		float fall = fract(r.y / 52.0 - TIME * (1.5 + rh) + rh * 9.0);
		float streak = step(0.5, rh) * smoothstep(0.0, 0.04, fall) * smoothstep(0.3, 0.22, fall) * mix(1.0, 0.5, side)
			* (1.0 - smoothstep(0.07, 0.13, abs(fract(r.x / 9.0) - 0.5)));
		sky += vec3(0.9, 0.95, 1.0) * streak * 0.4 * wet;

		// Snow: round flakes, each column falling at its own pace.
		float sc = floor(px.x / 21.0);
		float sh = hash(vec2(sc, 5.0));
		vec2 g = vec2(px.x + 3.0 * sin(TIME * 0.9 + sh * 6.0), px.y - TIME * 13.0 * (0.6 + sh));
		vec2 flake_cell = vec2(sc, floor(g.y / 21.0));
		vec2 flake = (flake_cell + vec2(0.5, 0.25 + 0.5 * hash(flake_cell))) * 21.0;
		sky = mix(sky, vec3(1.0), step(0.35, hash(flake_cell + 2.0)) * smoothstep(2.4, 1.3, distance(g, flake)) * snow * 0.95);
	}

	// The gold line under the strip, warmer at night.
	sky = mix(sky, mix(line_colour.rgb, vec3(1.0, 0.75, 0.35), dark * 0.6), step(mix(size.y, size.x, side) - line, mix(px.y, px.x, side)));
	// The frame's own round corners: the top's, or the left side's.
	vec2 inner = mix(vec2(clamp(px.x, corner, size.x - corner), max(px.y, corner)),
		vec2(max(px.x, corner), clamp(px.y, corner, size.y - corner)), side);
	float inside = 1.0 - smoothstep(corner - 1.0, corner, distance(px, inner));
	COLOR = vec4(sky, inside);
}

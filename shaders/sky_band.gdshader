shader_type canvas_item;
// The strip of sky at the top of a panel and behind a pop-up's picture (SkyBand): the farm's own sky at this
// hour and in this weather. Blue with slow puffy clouds and the sun where the hour puts it; the app icon's dusk; a
// night of stars and a moon; grey with rain; pale with falling snow. Drawn only in the strip, with no script
// running for it; `still` (low quality) leaves the plain sky.

global uniform float dark;   // 0..1
global uniform float rain;   // 0..1
global uniform float rainbow;   // 0..1: a rainbow after a shower (SurfaceWeather; our own touch)

uniform vec2 size = vec2(600.0, 90.0);   // the strip, in the interface's units
uniform float corner = 20.0;             // its top corners (the frame's own, inside the frame)
uniform float sun = 0.5;                 // where the sun or the moon stands along the strip (0..1)
uniform float snowing = 0.0;             // 0..1
uniform float side = 0.0;                // 1: the strip stands down the box's left side (a pop-up's picture)
uniform float still = 0.0;               // 1: no clouds, stars, rain or snow (low quality)
uniform float base_px = 0.0;            // >0: the sun, moon and clouds sized as on a strip this tall (a tall stage: the Pass)
uniform float bow_strength = 0.45;     // how much of a rainbow's colour shows over the sky
uniform float drift = 0.2;               // the clouds' pace, strip heights a second
uniform vec2 notch = vec2(0.0);          // >0: down the left side to x and across the top to y, a lawn at its foot
uniform float lawn = 0.40;               // ..this share of the side high
uniform vec4 lawn_top = vec4(0.62, 0.80, 0.38, 1.0);   // (the theme's: SkyBand.round_corner)
uniform vec4 lawn_foot = vec4(0.45, 0.67, 0.27, 1.0);
uniform vec4 lawn_snow_top = vec4(0.95, 0.97, 1.0, 1.0);
uniform vec4 lawn_snow_foot = vec4(0.80, 0.86, 0.94, 1.0);
uniform float line = 3.0;                // the gold line under the strip
uniform vec4 line_colour : source_color = vec4(0.95, 0.78, 0.35, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// One row of puffy clouds, as coverage (x) and how far down the cloud a point is (y: 0 at its top, 1 at its flat
// base). `p` is in cloud sizes (a cloud is about two across, its base on y = 0, up is -y); the row is cut into
// cells, and `share` of them hold a cloud: a few round puffs side by side on one flat underside, each cloud its own
// size and height. `soft` is the edge's width.
vec2 puffs(vec2 p, float row, float share, float soft) {
	float cell = floor(p.x / 2.8);
	vec2 best = vec2(0.0);
	for (int k = -1; k <= 1; k++) {
		float c = cell + float(k);
		float h = hash(vec2(c, row));
		if (h > share) {
			continue;
		}
		float big = 0.75 + 0.5 * hash(vec2(c, row + 3.0));
		vec2 mid = vec2((c + 0.35 + 0.3 * hash(vec2(c, row + 1.0))) * 2.8, (hash(vec2(c, row + 2.0)) - 0.5) * 0.5);
		vec2 d = (p - mid) / big;
		float m = length(d - vec2(0.05, -0.3)) - 0.4;
		m = min(m, length(d - vec2(-0.45, -0.14)) - 0.28);
		m = min(m, length(d - vec2(0.5, -0.17)) - 0.3);
		m = min(m, length(d - vec2(-0.82, -0.02)) - 0.17);
		m = min(m, length(d - vec2(0.88, -0.03)) - 0.18);
		m = max(m, d.y - 0.1);   // (the flat underside)
		float cover = smoothstep(soft, -soft, m * big);
		if (cover > best.x) {
			best = vec2(cover, clamp((d.y + 0.7) / 0.8, 0.0, 1.0));
		}
	}
	return best;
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
	float base = base_px > 0.0 ? base_px : min(size.x, size.y);
	vec2 unit = px / base;   // the strip's shorter side as one

	// The sun by day, low and warm towards dusk; the moon at night.
	float orb_y = (base_px > 0.0 ? base_px : size.y) * mix(mix(0.34, 0.6, dusk_k), mix(0.16, 0.8, dusk_k), side);
	vec2 orb = vec2(sun * size.x, orb_y) / base;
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

		// Clouds: two rows of puffy clouds drifting one way, the far row smaller, slower and fainter; more of
		// them, bigger and quicker in rain or snow. White with a shaded underside by day, lit pink at dusk, dim
		// blue with a pale top at night, grey when it is wet.
		float heavy = max(wet, snow);
		float pace = TIME * drift * (1.0 + 1.4 * wet);
		float soft = 1.5 / base;
		vec3 top_colour = mix(mix(vec3(1.0), vec3(1.0, 0.86, 0.78), dusk_k), vec3(0.42, 0.47, 0.68), night_k);
		vec3 under_colour = mix(mix(vec3(0.8, 0.88, 0.97), vec3(0.93, 0.58, 0.55), dusk_k), vec3(0.2, 0.23, 0.42), night_k);
		top_colour = mix(top_colour, vec3(0.83, 0.86, 0.9) * (1.0 - 0.45 * night_k), heavy);
		under_colour = mix(under_colour, vec3(0.6, 0.65, 0.72) * (1.0 - 0.45 * night_k), heavy);
		float far_size = mix(0.3, 0.38, heavy);
		vec2 far = puffs(vec2(unit.x - pace * 0.55 + 7.0, unit.y - 0.36) / far_size, 11.0, mix(0.5, 0.85, heavy), soft / far_size);
		sky = mix(sky, mix(top_colour, under_colour, far.y * 0.8), far.x * mix(0.6, 0.45, night_k));
		// A rainbow after a shower: a soft arc of bands, red outside, faint at its feet, in front of the far
		// clouds and behind the near ones.
		if (rainbow > 0.0) {
			float reach = size.x * 0.42 / base;   // the arc's radius: it spans most of the strip
			vec2 foot = vec2(size.x * 0.5 / base, size.y * 0.3 / base + reach);   // (its middle, far below)
			float band = (reach - distance(unit, foot)) / (size.y * 0.3 / base);   // 0 outside (red) .. 1 inside
			vec3 hue = clamp(abs(fract(vec3(0.0, 0.67, 0.33) + band * 0.78) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
			float within = smoothstep(0.0, 0.15, band) * smoothstep(1.0, 0.85, band);
			float feet = smoothstep(1.05, 0.5, unit.y / (size.y / base));   // (fading toward its feet)
			sky = mix(sky, hue, within * feet * rainbow * bow_strength * (1.0 - night_k));
		}
		float near_size = mix(0.44, 0.56, heavy);
		vec2 near = puffs(vec2(unit.x - pace, unit.y - 0.7) / near_size, 23.0, mix(0.55, 0.9, heavy), soft / near_size);
		sky = mix(sky, mix(top_colour, under_colour, near.y * near.y), near.x * mix(0.96, 0.7, night_k));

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

	bool corner_sky = notch.x > 0.0;
	if (corner_sky && px.x < notch.x) {   // the lawn the building stands on: a low hill, white under snow, dim at night
		float hill = size.y * (1.0 - lawn) + 10.0 * cos((px.x / notch.x - 0.45) * 2.6 + 3.14159);
		float down = (px.y - hill) / (size.y * lawn);
		vec3 grass = mix(lawn_top.rgb, lawn_foot.rgb, clamp(down, 0.0, 1.0));
		grass = mix(grass, mix(lawn_snow_top.rgb, lawn_snow_foot.rgb, clamp(down, 0.0, 1.0)), snow * 0.9);
		grass *= mix(vec3(1.0), vec3(0.42, 0.47, 0.66), night_k) * mix(vec3(1.0), vec3(0.96, 0.78, 0.74), dusk_k)
			* (1.0 - 0.25 * wet);
		sky = mix(sky, grass, smoothstep(-0.8, 0.8, px.y - hill));
	}
	// The gold line under the strip, warmer at night.
	float edge = step(mix(size.y, size.x, side) - line, mix(px.y, px.x, side));
	if (corner_sky) {
		edge = px.x > notch.x - line && px.y > notch.y - line && (px.x < notch.x || px.y < notch.y) ? 1.0 : 0.0;
	}
	sky = mix(sky, mix(line_colour.rgb, vec3(1.0, 0.75, 0.35), dark * 0.6), edge);
	// The frame's own round corners: the top's, or the left side's.
	vec2 inner = mix(vec2(clamp(px.x, corner, size.x - corner), max(px.y, corner)),
		vec2(max(px.x, corner), clamp(px.y, corner, size.y - corner)), side);
	if (corner_sky) {
		inner = clamp(px, vec2(corner), size - corner);
	}
	float inside = 1.0 - smoothstep(corner - 1.0, corner, distance(px, inner));
	COLOR = vec4(sky, inside);
}

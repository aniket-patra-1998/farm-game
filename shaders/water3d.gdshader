shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// PROTOTYPE (owner, 16 Dec: water "anime like ... way better light reflections, way better water reflections, and
// smoother water animations"; claude/water-reflections-design-2026-12-16). Still water that mirrors the farm: the
// world above it (WaterMirror's kept picture, from under the water's plane) seen through slow soft ripples, painted into a few
// bands and tinted by the water's depth; more sky across a pond, more depth looking down (Fresnel). At night every
// lit lamp near it lays a long warm streak on it, broken by the ripples. Rain rings it as rain rings the ground,
// and their ripples bend the mirror. Calm (owner, 2 Dec: no hard foam line, no blinking sparks, no pool blue).

global uniform float wind;
global uniform float rain;
global uniform float water_ice;
global uniform float snowfall;   // 0..1, how hard it snows (SurfaceWeather)
global uniform float dark;
uniform float ripple = 1.0;
uniform float shore_fade = 0.0;
uniform vec3 pale : source_color = vec3(0.60, 0.86, 0.84);
uniform vec3 mid : source_color = vec3(0.24, 0.64, 0.80);
uniform vec3 depths : source_color = vec3(0.10, 0.40, 0.64);
uniform vec3 ice : source_color = vec3(0.80, 0.90, 0.96);
uniform float basin_depth = 0.55;
// The mirror (WaterMirror): a kept picture of the farm above, seen from under the water's plane by an eye at
// `eye_at` whose picture runs along `eye_right` and `eye_up` for `eye_span` tiles; alpha 0 is open sky.
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirror_on = 0.0;
uniform vec3 eye_at;
uniform vec3 eye_right = vec3(1.0, 0.0, 0.0);
uniform vec3 eye_up = vec3(0.0, 0.0, 1.0);
uniform vec2 eye_span = vec2(1.0);
uniform float ripple_bend = 0.05;      // how far a ripple carries what the water shows (tiles)
uniform float bands = 4.0;             // the reflection painted in this many tones (anime: painted, not a photo)
uniform float band_share = 0.45;        // ..this much painted, the rest smooth
uniform float shine_amount = 0.35;      // the painted shine lines
uniform float soft = 0.7;               // the mirror's blur, in its own pixels
global uniform sampler2D night_lights;   // the lights near the view at night (LightPools, as finish.gdshaderinc)
global uniform int night_light_count;
uniform vec3 warm : source_color = vec3(1.0, 0.78, 0.45);

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A raindrop's ring here: the ground's ring look (shaders/rain_ring3d: a crisp bright line spreading and fading),
// returning its line and how much it bends the surface.
#include "res://shaders/rain_rings.gdshaderinc"

// The ripples each drop sends out (its ring is the ground's own: rain_rings): they bend the mirror.
vec2 drop_rings(vec2 p, float t) {
	float line = 0.0;
	float bend = 0.0;
	vec2 cell = floor(p);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float h = hash(c);
			float age = fract(t * 0.9 + h);
			float r = length(p - c - vec2(hash(c + 3.1), hash(c + 7.7)));
			float at = r - age * 0.7;
			line += smoothstep(0.05, 0.0, abs(at)) * (1.0 - age);
			bend += sin(at * 40.0) * smoothstep(0.18, 0.0, abs(at)) * (1.0 - age);
		}
	}
	return vec2(line, bend);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float frozen = water_ice;
	float lively = ripple * (0.55 + 0.6 * wind) * (1.0 - frozen);
	float t = TIME * (0.45 + 0.35 * wind);   // (slower than before: smooth, unhurried)
	float d = shore_fade > 0.0 ? 1.0 - UV.x : basin_depth;
	vec3 body = mix(mix(pale, mid, smoothstep(0.0, 0.5, d)), depths, smoothstep(0.3, 1.0, d));
	body *= 1.0 - 0.3 * dark;
	// Slow smooth ripples: long gentle swells, a finer shimmer on top; they bend the mirror softly.
	vec2 slope = vec2(sin(p.x * 3.1 + p.y * 1.3 + t * 0.9) + 0.5 * sin(p.x * 7.3 - p.y * 5.1 + t * 1.7),
		sin(p.y * 2.7 - p.x * 1.7 + t * 0.7) + 0.5 * sin(p.y * 6.9 + p.x * 4.3 - t * 1.5));
	slope *= 0.5 * lively;
	vec2 rain_rings = vec2(0.0);
	// (snow falls on it as rain does, the same rings: owner, 17 Dec, "treat it exactly the same as rain")
	float fall = max(rain, snowfall);
	if (fall > 0.01 && frozen < 0.99) {
		rain_rings = drop_rings(p * 5.0, TIME) * fall * (1.0 - frozen);
		slope += vec2(rain_rings.y) * 0.6;
	}
	vec3 n = normalize(vec3(-slope.x * 0.03, 1.0, -slope.y * 0.03));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// The sky it would show where nothing stands above: pale by day, warm at dusk, deep blue at night.
	// (anime: a clear painted sky-blue, paler toward the far side; at night a deep moonlit blue, never black)
	float far_side = clamp(1.0 - SCREEN_UV.y, 0.0, 1.0);
	vec3 sky = mix(mix(vec3(0.40, 0.78, 0.98), vec3(0.82, 0.95, 1.0), far_side * 0.6),
		mix(vec3(0.06, 0.20, 0.50), vec3(0.22, 0.44, 0.80), far_side), dark);   // (moonlit: brighter toward the far bank)
	vec3 seen = sky;
	// (the mirror holds only for water at the ground's level: a birdbath, a trough or a well shows the painted sky)
	float level = 1.0 - smoothstep(0.06, 0.12, world.y);
	if (mirror_on > 0.5 && level > 0.0) {
		vec3 from_eye = world - vec3(slope.x, 0.0, slope.y) * ripple_bend - eye_at;
		vec2 uv = vec2(0.5 + dot(from_eye, eye_right) / eye_span.x, 0.5 - dot(from_eye, eye_up) / eye_span.y);
		vec2 out_by = abs(uv - 0.5) - 0.5;   // (a water the picture isn't framed on shows its painted sky)
		float framed = step(max(out_by.x, out_by.y), 0.0);
		// five soft taps: a calm, slightly blurred mirror (a sharp one shows its small picture's pixels)
		vec2 px = soft / vec2(textureSize(mirror, 0));
		vec4 above = texture(mirror, clamp(uv, vec2(0.001), vec2(0.999))) * 0.4;
		above += texture(mirror, clamp(uv + vec2(px.x, 0.0), vec2(0.001), vec2(0.999))) * 0.15;
		above += texture(mirror, clamp(uv - vec2(px.x, 0.0), vec2(0.001), vec2(0.999))) * 0.15;
		above += texture(mirror, clamp(uv + vec2(0.0, px.y), vec2(0.001), vec2(0.999))) * 0.15;
		above += texture(mirror, clamp(uv - vec2(0.0, px.y), vec2(0.001), vec2(0.999))) * 0.15;
		above.rgb /= max(above.a, 0.001);   // (the colour of what is there, not darkened by the sky's empty texels)
		vec3 q = above.rgb * bands;
		vec3 painted = (floor(q) + smoothstep(0.35, 0.65, fract(q))) / bands;   // soft-edged tones, no hard steps
		vec3 world_above = mix(above.rgb, painted, band_share);
		world_above = mix(world_above, world_above * vec3(0.72, 0.9, 1.08) + vec3(0.0, 0.03, 0.08), 0.45);   // (seen through blue water)
		seen = mix(sky, world_above, above.a * level * framed);
		// the soft glint where a reflected roof meets the sky: a bright line on its edge, not a hard foam line
		float edge = clamp(abs(dFdx(above.a)) + abs(dFdy(above.a)), 0.0, 1.0) * framed;
		seen += vec3(0.25) * edge * (1.0 - dark);
	}
	// Fresnel: more of the mirror across the water, more of its depth looking down into it.
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float fres = mix(mix(0.22, 0.4, dark), mix(0.62, 0.85, dark), pow(1.0 - facing, 2.0));
	float mirrored = fres * mix(0.7, 1.0, d) * mix(0.55, 1.0, level);   // (a small raised basin: mostly its own blue)
	vec3 col = body * (1.0 - mirrored);        // (its own colour: lit by the scene)
	vec3 shown = seen * mirrored;               // (the mirror is already lit: shown as it is, not lit twice)
	// Night: each lit lamp lays a long warm streak toward the eye, broken by the ripples.
	if (dark > 0.05) {
		vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world);
		vec2 toward = normalize(to_eye.xz);
		float glow = 0.0;
		float pools = 0.0;
		for (int k = 0; k < 16; k++) {
			if (k >= night_light_count) {
				break;
			}
			vec4 at = texelFetch(night_lights, ivec2(k, 0), 0);
			vec3 tint = texelFetch(night_lights, ivec2(k, 1), 0).rgb;
			float high = max(at.y, 1.1);   // (a lamp's glass, a window, a flame: above its pool on the ground)
			// where its reflection lies on the water, from the eye: under it, toward the eye
			vec2 base = at.xz + toward * high * (to_eye.y > 0.01 ? length(to_eye.xz) / to_eye.y : 0.0);
			vec2 off = p - base;
			float along = dot(off, toward);
			float across = abs(off.x * toward.y - off.y * toward.x);
			float wobble = 0.5 + 0.5 * sin(along * 26.0 - TIME * 2.2 + across * 9.0);
			float streak = exp(-pow(across / (0.05 + 0.02 * lively), 2.0)) * exp(-abs(along) / 0.55)
				* mix(0.55, 1.0, wobble);
			// and a soft pool of its light on any water near it (anime: a lamp by a pond always lights it)
			float pool = exp(-length(p - at.xz) / 0.6) * 0.3;
			glow += streak * smoothstep(0.0, 1.0, at.w);
			pools = max(pools, pool * smoothstep(0.0, 1.0, at.w));   // (the nearest lamp's, not all summed: no wash)
		}
		shown += warm * (min(glow, 0.8) + pools) * dark;   // (capped: many lamps by one pond never wash it out)
	}
	// Painted shine: soft wavy light lines drifting slowly across the surface (anime water), never a hard foam line.
	float wave_line = sin(p.x * 2.2 + p.y * 3.4 + sin(p.y * 1.7 + t * 0.6) * 1.4 + t * 0.35);
	float shine = smoothstep(0.9, 0.99, wave_line) * (0.5 + 0.5 * sin(p.x * 1.3 - p.y * 0.9 + t * 0.4));
	shown += mix(vec3(1.0), vec3(0.55, 0.65, 0.9), dark) * shine * shine_amount * (1.0 - frozen) * (1.0 - 0.3 * dark);
	// Rain: the ground's ring look on the water.
	float ground_rings = fall > 0.01 ? smoothstep(0.25, 0.6, clamp(rings(p * 5.0, TIME), 0.0, 1.0)) * fall * (1.0 - frozen) : 0.0;
	col = mix(col, vec3(0.95, 0.97, 1.0), ground_rings);
	shown *= 1.0 - ground_rings;
	// The bank: the water clears softly as it meets it.
	float clear_edge = shore_fade > 0.0 ? smoothstep(0.86, 1.0, UV.x) : 0.0;
	// Frozen over: as before.
	float cloud = 0.5 + 0.5 * sin(p.x * 3.1 + sin(p.y * 2.3) * 1.7) * sin(p.y * 2.7 + sin(p.x * 1.9));
	float crack = smoothstep(0.03, 0.0, abs(sin(p.x * 2.1 + p.y * 3.3 + sin(p.y * 4.0) * 0.6)))
		* step(0.5, hash(floor(p * 1.3)));
	vec3 sheet = mix(ice * (0.9 + 0.1 * cloud), vec3(1.0), crack * 0.6) * (1.0 - 0.5 * dark);
	col = mix(col, sheet, frozen);
	shown *= 1.0 - frozen;
	ALBEDO = col;
	EMISSION = shown;
	ALPHA = mix(mix(0.92, 0.55, clear_edge), 1.0, frozen);
	ROUGHNESS = mix(0.08, 0.5, frozen);
	SPECULAR = mix(0.6, 0.4, frozen);
}

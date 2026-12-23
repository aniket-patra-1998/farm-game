shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;
// The farm's still water (docs/WATER.md; owner, 23 Dec: "too pale and it looks too thick not elegant and lively at
// all", his pick the bright blue of three). It is clear: a pale bed seen through water that takes the red out of the
// light first, then the green, so its shallows are turquoise and its middle a deep blue. Two sheets of ripples slide
// across each other (one small picture, art/textures/water_ripples.png), gather light in a web on the bed, carry the
// sky's clouds and the farm it mirrors, and glint where they face the sun. At night each lit lamp near it lays a long
// warm streak on it. Rain rings it as it rings the ground, and the rings bend what it shows.
// It lights itself by the light that falls on level ground (`daylight`, WaterMirror.set_sky): the engine's light cost
// more and came out grey on phones, bright in the tools (their renderers mix light differently; 23 Dec).
// Without the mirror (Quality `water_mirror`, low) it is the same water by one look-up of the picture, not three.

#include "res://shaders/gust.gdshaderinc"
global uniform float rain;
global uniform float water_ice;
global uniform float snowfall;   // 0..1, how hard it snows (SurfaceWeather)
global uniform float dark;
global uniform sampler2D night_lights;   // the lights near the view at night (LightPools, as finish.gdshaderinc)
global uniform int night_light_count;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;   // RG its slope, B the web of light, A clouds
uniform float shore_fade = 0.0;      // 1: a pond, its UV.x running from the middle to the shore..
uniform float basin_depth = 0.45;    // ..0: a basin, this deep all over (of a pond's middle)
uniform vec3 bed : source_color = vec3(0.55, 0.86, 0.72);
uniform vec3 depths : source_color = vec3(0.02, 0.33, 0.62);
uniform vec3 takes = vec3(6.0, 2.6, 1.4);   // how fast its depth takes the bed's red, green and blue
uniform vec3 ice : source_color = vec3(0.80, 0.90, 0.96);
uniform vec3 warm : source_color = vec3(1.0, 0.78, 0.45);
uniform vec3 daylight = vec3(1.0);   // the light on level ground by the hour
uniform float web_light = 0.8;       // the light the ripples gather on the bed
uniform float sky_share = 0.34;      // how much of what it shows is the sky..
uniform float farm_share = 0.46;     // ..and the farm, where something stands above it
uniform float ripple_bend = 0.022;   // how far a ripple carries what it shows (tiles)

#include "res://shaders/easy_light.gdshaderinc"
#include "res://shaders/water_look.gdshaderinc"

// The phones' renderer brings bright colours out paler than the tools' one (its tone mapping): this much more colour, and
// this much deeper, makes the water there the one the owner picked.
const float PHONE_VIVID = 1.45;
const float PHONE_DEEP = 0.82;
const float PHONE_NIGHT = 0.6;    // (at night)
const float PHONE_SKY = 1.12;     // what it shows of the sky and the farm: a sunset is strong enough already

// A gust's own ripples: how steep, how close together (radians a tile) and how fast they run before it.
const float RUFFLE = 0.3;
const float RUFFLE_FINE = 44.0;
const float RUFFLE_PACE = 11.0;
const float RUFFLE_LIGHT = 0.12;   // ..and how much light their crests catch

varying vec3 world;
varying flat vec3 to_eye;
varying float blown;   // how hard a gust blows over it here: it ruffles as the trees beside it lean

vec3 vivid(vec3 c, float by) {
	return max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, by), 0.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

#include "res://shaders/rain_rings.gdshaderinc"

// The lamps in it: each lays a streak toward the eye from where its reflection lies, and a soft pool about its foot.
float lamps(vec2 p, vec2 slope) {
	vec2 toward = normalize(to_eye.xz);
	float lean = length(to_eye.xz) / max(to_eye.y, 0.05);
	float glow = 0.0;
	for (int k = 0; k < night_light_count && k < 16; k++) {
		vec4 at = texelFetch(night_lights, ivec2(k, 0), 0);
		vec2 near = p - at.xz;
		vec2 off = near - toward * max(at.y, 1.1) * lean;   // (a lamp's glass is well above its pool on the ground)
		float along = dot(off, toward) / 0.55;
		float side = (off.x * toward.y - off.y * toward.x + slope.x * 0.05) / 0.07;
		glow += (exp(-side * side - abs(along)) + 0.18 * exp(-dot(near, near) * 2.0)) * smoothstep(0.0, 1.0, at.w);
	}
	return min(glow, 0.55) * (0.65 + 0.35 * slope.y);   // (capped: many lamps by one pond never wash it out)
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	to_eye = INV_VIEW_MATRIX[2].xyz;   // (the farm's camera looks the same way at every point)
	blown = gust_here(world.xz).x;
}

void fragment() {
	vec2 p = world.xz;
	float t = TIME * (0.6 + 0.6 * wind);
	float open = 1.0 - water_ice;
	bool full = mirror_on > 0.5;
	// Two sheets of ripples across each other: never still, and never the same twice.
	vec4 one = texture(ripples, p * 0.42 + vec2(0.021, 0.013) * t);
	vec2 tips = one.rg * 2.0 - 1.0;
	float web = one.b * 0.8;
	float cloud = one.a;
	float glint = 0.0;
	if (full) {
		vec4 two = texture(ripples, vec2(p.y, -p.x) * 1.15 + vec2(-0.034, 0.05) * t);
		tips = tips * 0.7 + vec2(1.0 - two.g * 2.0, two.r * 2.0 - 1.0);
		web = one.b * two.b * 1.6;
		glint = smoothstep(0.45, 0.8,
			texture(ripples, vec2(p.x + p.y, p.y - p.x) * 2.1 + vec2(0.05, -0.03) * t).r * 2.0 - 1.0);
	}
	float crests = 0.0;
	if (blown > 0.01) {   // (never through `t`: a pace that changes with the hour's TIME behind it makes them jump)
		float along = dot(p, GUST_WAY);
		float runs = sin(along * RUFFLE_FINE - TIME * RUFFLE_PACE + one.r * 5.0);
		runs *= 0.5 + 0.5 * sin((p.x + p.y) * 9.0 + one.g * 14.0 + along * 5.0);   // (in short pieces, not lines right across)
		tips = tips * (1.0 + 0.2 * blown) + GUST_WAY * runs * blown * RUFFLE;
		crests = smoothstep(0.35, 0.95, runs) * blown * open;
	}
	float faces = dot(tips, sun_way);
	vec2 slope = tips * (0.8 + 0.4 * wind) * (1.0 - 0.45 * dark) * open;
	float ringed = 0.0;
	float fall = max(rain, snowfall) * open;   // (snow falls on it as rain does: owner, 17 Dec)
	if (fall > 0.01) {
		vec3 drops = water_rings(p * 5.0, TIME);
		slope += drops.yz * 1.4 * fall;
		ringed = smoothstep(0.25, 0.7, drops.x) * fall * 0.55;
	}
	// The bed through the water.
	float d = shore_fade > 0.0 ? 1.0 - UV.x : basin_depth;
	d = clamp(d + slope.x * 0.03 * smoothstep(0.0, 0.25, d), 0.0, 1.0);
	vec3 through = exp(-takes * d);
	vec3 col = mix(depths, bed * (0.82 + web * web_light * (1.0 - dark) * through.g), through);
	// The sky in it, and the farm that stands about it (at the ground's level only: a birdbath or a trough has sky).
	vec3 seen = sky_in(clamp(0.2 + cloud * (1.0 - 0.6 * dark), 0.0, 1.0), dark);
	float shows = sky_share;
	float level = 1.0 - smoothstep(0.06, 0.12, world.y);
	if (full && level > 0.0) {
		vec4 above = farm_in(world, slope * ripple_bend);
		seen = mix(seen, above.rgb, above.a);
		shows = mix(shows, farm_share, above.a);
	}
	shows *= mix(0.35, 1.0, smoothstep(0.0, 0.5, d)) * mix(0.6, 1.0, level);   // (its shallows are clear)
	shows = mix(shows, 0.75, dark * 0.6);
	col *= (1.0 - shows) * (1.0 - 0.16 * smoothstep(0.1, 0.9, -faces));   // (a slope turned from the sun is deeper)
	vec3 shown = seen * shows * (1.0 - 0.25 * dark);   // (the mirror is already lit: shown as it is, not lit twice)
	glint *= smoothstep(0.35, 1.1, faces) * smoothstep(0.05, 0.3, d) * (1.0 - 0.7 * max(rain, snowfall));
	shown += mix(vec3(1.0, 0.98, 0.9), vec3(0.36, 0.43, 0.6), dark) * glint;
	shown += daylight * crests * RUFFLE_LIGHT * (1.0 - 0.7 * dark) * smoothstep(0.02, 0.2, d);
	if (dark > 0.05) {
		shown += warm * lamps(p, slope) * dark;
	}
	col = mix(col, vec3(0.95, 0.97, 1.0), ringed);
	shown *= 1.0 - ringed;
	// The bank: a thin light lap comes and goes along it, and the water clears as it meets it.
	float edge = shore_fade > 0.0 ? UV.x + slope.y * 0.012 : 0.0;
	shown += seen * smoothstep(0.935, 0.965, edge) * (1.0 - smoothstep(0.965, 0.995, edge)) * (0.15 + 0.35 * one.a);
	ALPHA = 1.0 - 0.7 * smoothstep(0.965, 1.0, edge) * open;
	if (water_ice > 0.0) {   // frozen over
		float haze = 0.5 + 0.5 * sin(p.x * 3.1 + sin(p.y * 2.3) * 1.7) * sin(p.y * 2.7 + sin(p.x * 1.9));
		float crack = smoothstep(0.03, 0.0, abs(sin(p.x * 2.1 + p.y * 3.3 + sin(p.y * 4.0) * 0.6)))
			* step(0.5, hash(floor(p * 1.3)));
		col = mix(col, mix(ice * (0.9 + 0.1 * haze), vec3(1.0), crack * 0.6) * (1.0 - 0.5 * dark), water_ice);
		shown *= open;
	}
	col *= daylight;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	col = vivid(col, PHONE_VIVID);
	shown = vivid(shown, mix(PHONE_SKY, PHONE_VIVID, dark));
	col = (col + shown) * mix(PHONE_DEEP, PHONE_NIGHT, dark);
#else
	col += shown;
#endif
	ALBEDO = easy_hazed(col, INV_VIEW_MATRIX, VERTEX);   // (on low; elsewhere the engine's fog is over it)
}

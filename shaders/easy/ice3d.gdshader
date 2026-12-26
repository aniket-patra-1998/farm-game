shader_type spatial;
render_mode cull_back, unshaded;
// Clear ice: a plate on the Polar Lodge's lake (IceKit; owner, 25 Dec: "the ice reflection to light has the potential to
// be more gorgeous"; his pick B of two: snow on its middle, its edges clear). It shows the same sky, clouds and farm the
// water does (water_look, told by WaterMirror), by the same picture of ripples; the sun glints on it, light from the
// water plays up its sides, and snow lies on its middle.
// COLOR.r: how far out from the plate's middle (1: its rim); COLOR.g: how high above the water (0..1).
// On the low level (EASY_LIGHT) it is one look-up of the picture and no reflection.

#include "res://shaders/water_look.gdshaderinc"
#include "res://shaders/value_noise.gdshaderinc"
global uniform float dark;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 daylight = vec3(1.0);
uniform float snow_share = 0.7;     // how much of its top the snow covers

const vec3 DEEP_ICE = vec3(0.03, 0.34, 0.64);
const vec3 ICE = vec3(0.16, 0.62, 0.86);
const vec3 VEINS = vec3(0.50, 0.86, 0.97);
const vec3 CRACKS = vec3(0.88, 0.98, 1.0);
const vec3 ICE_RIM = vec3(0.66, 0.92, 0.99);
const vec3 FOOT = vec3(0.03, 0.58, 0.76);
const vec3 BROW = vec3(0.62, 0.90, 0.98);
const vec3 SNOW_DIM = vec3(0.68, 0.79, 0.94);
const vec3 SNOW_BRIGHT = vec3(0.98, 0.99, 1.0);
const float STARS = 15.0;           // places for a glint, a tile

varying vec3 world;
varying vec3 n_world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_world = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	float top = smoothstep(0.55, 0.85, n_world.y);
	vec2 p = world.xz;
	float rim = COLOR.r;
	float high = COLOR.g;
	vec3 sun = normalize(vec3(sun_way.x, 0.9, sun_way.y));
	// Inside it: deep blue where it is thick, fine white cracks at two depths, paler to the rim.
	vec4 near = texture(ripples, p * 0.62 + 0.13);
#ifdef EASY_LIGHT
	vec4 far = near.barg;
#else
	vec4 far = texture(ripples, vec2(p.y, -p.x) * 1.35 + INV_VIEW_MATRIX[2].xz * 0.06 + 0.41);
#endif
	vec3 body = mix(DEEP_ICE, ICE, smoothstep(0.25, 0.75, near.a * 0.6 + far.a * 0.4));
	body = mix(body, VEINS, smoothstep(0.35, 0.8, far.b) * 0.55);
	body = mix(body, CRACKS, smoothstep(0.42, 0.75, near.b) * 0.68);
	body = mix(body, ICE_RIM, smoothstep(0.72, 1.0, rim) * 0.75);
	// Snow on its middle, thinner to an uneven edge.
	float lies = (1.0 - rim) + (value_noise(p * 7.0) - 0.5) * 0.42 + (value_noise(p * 19.0) - 0.5) * 0.16;
	float snow = smoothstep(0.0, 0.10, lies - (1.0 - snow_share)) * top;
	float grain = 0.65 * value_noise(p * 13.0 + 5.0) + 0.35 * value_noise(p * 29.9 + 3.0);
	vec3 powder = mix(SNOW_DIM, SNOW_BRIGHT, clamp(grain * 0.5 + max(dot(n_world, sun), 0.0) * 0.75, 0.0, 1.0));
	// Its sides are lit from in the water: turquoise at the foot.
	vec3 colour = mix(mix(FOOT, BROW, smoothstep(0.0, 0.85, high)), body, top);
	vec3 gives = (1.0 - top) * daylight * vec3(0.02, 0.30, 0.36) * (1.0 - high);
	float shows = 0.0;
#ifndef EASY_LIGHT
	// The water's web of light plays up its sides.
	vec2 along = vec2(world.x - world.z, world.y * 2.2 + (world.x + world.z) * 0.3);
	float web = texture(ripples, along * 0.7 + vec2(0.03, 0.05) * TIME).b
		* texture(ripples, along.yx * 1.1 - vec2(0.04, 0.02) * TIME).b;
	gives += (1.0 - top) * daylight * vec3(0.55, 0.95, 1.0) * smoothstep(0.12, 0.42, web) * 0.5 * (1.0 - 0.5 * high);
	// What it shows of the sky and the farm: clouds drift over it as over the water beside it.
	vec2 tips = near.rg * 2.0 - 1.0;
	float cloud = texture(ripples, p * 0.42 + vec2(0.021, 0.013) * TIME).a;
	vec3 seen = sky_in(clamp(0.15 + cloud * 1.1, 0.0, 1.0), dark);
	if (mirror_on > 0.5) {
		vec4 above = farm_in(vec3(p.x, 0.03, p.y), tips * 0.05);
		seen = mix(seen, above.rgb, above.a * 0.85);
	}
	shows = (0.34 + 0.12 * smoothstep(0.5, 0.8, cloud)) * top * (1.0 - snow);
	gives += seen * shows * 0.85 + top * (1.0 - snow) * daylight * body * 0.04;
	// The sun on it: small stars that glint in turn, and a bright line along the rim turned to the sun.
	vec2 cell = floor(p * STARS);
	vec2 pick = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	vec2 off = abs(fract(p * STARS) - 0.25 - 0.5 * pick.yx);
	float star = clamp(1.0 - 60.0 * off.x * off.y - 3.6 * (off.x + off.y), 0.0, 1.0);
	float glint = star * step(0.80, pick.x) * pow(0.5 + 0.5 * sin(TIME * 1.5 + pick.y * 43.0), 5.0) * top;
	float line = smoothstep(0.84, 0.93, rim) * (1.0 - step(0.985, n_world.y))
		* smoothstep(0.35, 0.9, dot(normalize(vec3(n_world.x, 0.25, n_world.z)), sun));
	gives += daylight * mix(vec3(1.0, 0.98, 0.9), vec3(0.5, 0.62, 0.9), dark) * (glint * 0.9 + line * 0.55)
		* (1.0 - 0.55 * dark);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tips.x, 0.0, tips.y, 0.0)).xyz * 0.10 * top * (1.0 - snow));
#endif
	ALBEDO = mix(colour * (1.0 - shows), powder, snow);
	EMISSION = gives;
	ROUGHNESS = mix(0.16, 0.9, max(snow, 1.0 - top));
	SPECULAR = mix(0.6, 0.2, snow);
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

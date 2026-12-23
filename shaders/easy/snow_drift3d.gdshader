shader_type spatial;
render_mode cull_back, unshaded;
// A drift of winter's powder (SnowDrifts; owner, 14 Dec: "grainy like sand accumulating"): a low lumpy mound
// that rises with the snow that lies and sinks with its thaw (`snow_cover` of `full`), its grains lit or in shade
// as the powder on the ground is (ground3d.gdshaderinc), cooler on the side turned from the sun.

global uniform float snow_cover;   // 0..1 (SurfaceWeather)
global uniform float snow_ground;   // the share of the lying snow the ground keeps (data/weather.json snow.budget)
uniform float full = 0.22;         // the cover at which a drift stands its full height (data/weather.json snow.most)
uniform float least_width = 0.7;   // a drift's width at the first of the snow, of its full width
uniform vec3 sun_way = vec3(-0.5, 0.8, -0.3);   // where the light comes from, for the shaded side

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	float f = clamp(snow_cover * snow_ground / full, 0.0, 1.0);
	VERTEX.y *= f;
	VERTEX.xz *= mix(least_width, 1.0, f);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec2 q = world_pos.xz + world_pos.y * 1.7;
	vec2 grain_px = fwidth(q) * 47.0;   // (afar, a grain under a pixel: its average, no flicker)
	float far = smoothstep(0.3, 0.8, max(grain_px.x, grain_px.y));
	float grain = mix(0.65 * noise(q * 13.0 + 5.0) + 0.35 * noise(q * 29.9 + 3.0), 0.5, far);
	float sun = clamp(dot((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, normalize(sun_way)), 0.0, 1.0);
	vec3 c = mix(vec3(0.62, 0.71, 0.88), vec3(0.98, 0.99, 1.0), clamp(grain * 0.5 + sun * 0.75, 0.0, 1.0));
	ALBEDO = c + vec3(0.18) * step(0.975, noise(q * 47.0)) * (1.0 - far);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALBEDO = ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION;
}

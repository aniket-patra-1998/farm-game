shader_type spatial;
render_mode cull_back, unshaded;
// A drift of winter's powder (SnowDrifts; owner, 14 Dec: "grainy like sand accumulating"): a low lumpy mound
// that rises with the snow that lies and sinks with its thaw (`snow_cover` of `full`), its grains lit or in shade
// as the powder on the ground is (ground3d.gdshaderinc), cooler on the side turned from the sun.

global uniform float snow_cover;   // 0..1 (SurfaceWeather)
global uniform float snow_ground;   // the share of the lying snow the ground keeps (data/weather.json snow.budget)
uniform float always = 0.0;        // 1: it lies whatever the weather (the Polar Lodge's ground)
uniform float full = 0.22;         // the cover at which a drift stands its full height (data/weather.json snow.most)
uniform float least_width = 0.7;   // a drift's width at the first of the snow, of its full width
uniform vec3 shade = vec3(0.62, 0.71, 0.88);
uniform vec3 sun_way = vec3(-0.5, 0.8, -0.3);   // where the light comes from, for the shaded side

varying vec3 world_pos;

#include "res://shaders/value_noise.gdshaderinc"
float noise(vec2 p) {
	return value_noise(p);
}

void vertex() {
	float f = max(always, clamp(snow_cover * snow_ground / full, 0.0, 1.0));
	VERTEX.y *= f;
	VERTEX.xz *= mix(least_width, 1.0, f);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec2 q = world_pos.xz + world_pos.y * 1.7;
	vec2 grain_px = fwidth(q) * 47.0;   // (afar, a grain under a pixel: its average, no flicker)
	float far = smoothstep(0.3, 0.8, max(grain_px.x, grain_px.y));
	float grain = mix(0.65 * noise(q * 13.0 + 5.0) + 0.35 * noise(q * 29.9 + 3.0), 0.5, far);
	float sun = clamp(dot((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, normalize(sun_way)), 0.0, 1.0);
	vec3 c = mix(shade, vec3(0.98, 0.99, 1.0), clamp(grain * 0.5 + sun * 0.75, 0.0, 1.0));
	ALBEDO = c + vec3(0.18) * step(0.975, noise(q * 47.0)) * (1.0 - far);
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

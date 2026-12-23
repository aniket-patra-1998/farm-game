shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// A ring spreading on water (WaterRings: a swimmer's wake, a splash where the water is tapped, a fish's leap): a low
// ridge of water going out, its side to the sun light and its far side deep, carrying the farm mirrored in it a little
// out of place. It comes up gently and fades as it widens. One quad per ring in one MultiMesh; the quad's size is the
// ring's, and the instance's custom red channel how much of its life it has lived (0..1).

global uniform float dark;   // 0..1: how far into the night it is
#include "res://shaders/water_look.gdshaderinc"
varying float age;
varying vec3 world;

void vertex() {
	age = INSTANCE_CUSTOM.r;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 from = UV * 2.0 - 1.0;
	float d = length(from);
	float ring = smoothstep(0.55, 0.84, d) * (1.0 - smoothstep(0.84, 1.0, d));
	vec2 tips = from / max(d, 0.01) * clamp((d - 0.8) * 8.0, -1.0, 1.0);   // (up its inner side, down its outer one)
	vec3 col = sky_in(0.7, dark);
	if (mirror_on > 0.5) {
		vec4 above = farm_in(world, tips * 0.12);
		col = mix(col, above.rgb, above.a * 0.7);
	}
	ALBEDO = col * (1.0 + 0.45 * dot(tips, sun_way)) + 0.1 * (1.0 - dark);
	ALPHA = ring * 0.42 * (1.0 - age) * smoothstep(0.0, 0.14, age);
}

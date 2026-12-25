shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
// The foot of an ice plate seen down through the water round it (IceKit): a turquoise glow that thins away (COLOR.a),
// with the water's web of light moving over it.
#include "res://shaders/water_look.gdshaderinc"
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform vec3 daylight = vec3(1.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 one = texture(ripples, world.xz * 0.8 + vec2(0.021, 0.013) * TIME);
	ALBEDO = mix(vec3(0.16, 0.80, 0.88), vec3(0.72, 1.0, 1.0), one.b * 0.8) * daylight;
	ALPHA = smoothstep(0.0, 1.0, COLOR.a + (one.r - 0.5) * 0.25 * COLOR.a) * 0.62;
}

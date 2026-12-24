shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The soft glow that hangs in the air round a lamp and before a lit door at night (LightPools; owner's pick B, 25 Dec):
// a round haze turned to the camera, as big as its instance is scaled, brightest in its middle. One batch for the
// whole farm; `strength` follows the hour with every other light (ModelKit.set_window_glow).

uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.66, 0.28);
uniform float falloff = 2.6;   // how fast it fades from its middle
uniform float gain = 0.6;      // how bright its middle is

void vertex() {
	float across = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * across, INV_VIEW_MATRIX[1] * across, INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]);
}

void fragment() {
	float d = clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	float a = pow(1.0 - d, falloff) * gain * strength;
	ALBEDO = tint * a;
	ALPHA = a;
}

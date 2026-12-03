shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Warm light spilling onto the ground at night: from a lit window or door, a lamp, a lantern, a torch or a fire
// (ModelKit.glow_pools). A soft pool that fades out toward its edge. Shared materials; `strength` is set once a
// frame from the time of day (0 by day, 1 at night), so every pool glows with no per-thing script. A fire's pool
// (`flicker`) wavers as flames do, each fire on its own beat (from where it stands), and reaches a little
// further and warmer.

uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.3);
uniform float flicker = 0.0;   // 0: a lamp's steady light; 1: a fire's wavering one
uniform float falloff = 2.2;   // how fast it fades from its middle (a fire's spreads wide round the stones)
uniform float gain = 1.0;      // how bright at its middle

varying float beat;   // this pool's own place in the flicker (where it stands)

void vertex() {
	beat = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
}

void fragment() {
	float d = clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	float waver = 1.0;
	if (flicker > 0.0) {
		float t = TIME + beat;
		waver = 1.0 - flicker * (0.14 + 0.1 * sin(t * 7.3) + 0.06 * sin(t * 13.1 + 1.7) + 0.04 * sin(t * 23.0));
		d /= mix(1.0, 1.0 + 0.05 * sin(t * 5.1), flicker);   // (the pool's edge breathes in and out a little)
	}
	float a = min(1.0, pow(1.0 - clamp(d, 0.0, 1.0), falloff) * gain) * strength * waver;
	ALBEDO = tint * a;
	ALPHA = a;
}

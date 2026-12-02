shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// A ring spreading on water (WaterRings: a swimmer's wake, a splash where the water is tapped, a fish's leap):
// a soft pale band lying on the surface that comes up gently, fades as it widens and dims at night (it was a
// thin pure white circle at full strength from its first frame: a white outline round every duck). One quad per ring in one MultiMesh; the
// quad's size is the ring's, and the instance's custom red channel how much of its life it has lived (0..1).

global uniform float dark;   // 0..1: how far into the night it is
varying float age;

void vertex() {
	age = INSTANCE_CUSTOM.r;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float ring = smoothstep(0.6, 0.86, d) * (1.0 - smoothstep(0.86, 1.0, d));
	ALBEDO = vec3(0.86, 0.95, 0.97) * (1.0 - 0.55 * dark);
	ALPHA = ring * 0.34 * (1.0 - age) * smoothstep(0.0, 0.14, age);
}

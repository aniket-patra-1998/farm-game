shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_front, depth_draw_always, blend_mix, fog_disabled;
// A swimmer in the water it swims on: its own mesh, in the pose it is in, drawn a second time (Animal3D, its mesh's
// material_overlay while it is afloat) turned upside down under the water and laid on the surface where the eye sees
// it there, so what floats or stands before it still covers it. It fades with height and wavers in the ripples.

global uniform float dark;   // 0..1: how far into the night it is
uniform float plane;         // the height it is laid at: just over the water (DecorMotion.swimmer)
uniform float strength = 0.5;
varying float high;

void vertex() {
	vec3 to_eye = INV_VIEW_MATRIX[2].xyz;
	high = max(VERTEX.y - plane, 0.0);
	vec3 under = vec3(VERTEX.x, plane - high, VERTEX.z);
	VERTEX = under + to_eye * (high / max(to_eye.y, 0.05));   // (along the eye's line up to the surface)
	VERTEX.x += sin(VERTEX.z * 34.0 + TIME * 2.6) * 0.012 * smoothstep(0.0, 0.2, high);
	VERTEX.y += 0.004 - 0.008 * high;   // (nearer parts over farther ones)
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(0.62, 0.76, 0.86), vec3(0.20, 0.26, 0.42), dark);
	ALPHA = strength * (1.0 - smoothstep(0.05, 0.75, high)) * step(0.002, high);   // (not what is under the water)
}

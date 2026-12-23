shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// A firework's spark (Fireworks3D: over a building that has just grown): a small star with a white heart and a
// soft glow in its colour, twinkling and fading as it dies; or (custom blue 1) a slip of coloured paper turning
// over as it flutters down, light on one side and dark on the other. Always facing the camera and drawn over what stands in front.
// One quad per spark in one MultiMesh; the instance's colour is the spark's, its custom red channel how much
// of its life it has lived (0..1) and its custom green channel its size in tiles,
// its alpha where it is in its twinkle or its turning.

varying float age;
varying float paper;
varying float turn;

void vertex() {
	age = INSTANCE_CUSTOM.r;
	paper = INSTANCE_CUSTOM.b;
	turn = INSTANCE_CUSTOM.a * 6.283 + age * mix(9.0, 16.0, paper);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= INSTANCE_CUSTOM.g;
	float lean = INSTANCE_CUSTOM.a * 6.283 + age * 3.0;   // (a slip of paper also spins slowly as it falls)
	vec2 slip = vec2(VERTEX.x * 0.62, VERTEX.y * cos(turn));
	slip = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * slip;
	VERTEX.xy = mix(VERTEX.xy, slip, paper);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float d = length(p);
	float star = 1.0 - smoothstep(0.24, 0.34, sqrt(p.x) * sqrt(p.y) + d * 0.3);   // (four points)
	float heart = 1.0 - smoothstep(0.12, 0.3, d);
	float glow = pow(max(1.0 - d, 0.0), 2.0) * 0.5;
	float lit = 0.75 + 0.25 * sin(turn * 2.0);
	vec3 spark = mix(COLOR.rgb, vec3(1.0), heart * 0.9);
	vec3 slip = COLOR.rgb * (cos(turn) > 0.0 ? 1.0 : 0.72);
	ALBEDO = mix(spark, slip, paper);
	ALPHA = mix(max(max(star, heart), glow) * lit * (1.0 - age * age), 1.0 - smoothstep(0.8, 1.0, age), paper);
}

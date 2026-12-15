shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// A falling raindrop (RainFall; owner, 15 Dec: the rain sheet's C, soft cozy dashes): a short soft dash along its
// fall on the screen, sized in screen pixels (never thinner than MIN_PX, so it cannot flicker), falling through
// the farm in front of and behind things; bright as on the sheet, dimmed by night (`light`, set by RainFall).

uniform float width_px = 2.2;      // across, at a 720-pixel-tall screen (scaled to the real one)
uniform float length_px = 12.0;    // along its fall
uniform vec3 fall_dir = vec3(0.12, -1.0, 0.0);   // which way it falls (its lean with the wind)
uniform float alpha = 0.7;
uniform vec3 tint : source_color = vec3(0.85, 0.92, 1.0);
uniform float light = 1.1;         // how bright it shows (RainFall: by night and by day; lit by the scene, it read grey)
const float MIN_PX = 1.0;
const float SCREEN = 720.0;


void vertex() {
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float per_px = 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);   // (orthographic: the same everywhere)
	float k = VIEWPORT_SIZE.y / SCREEN * length(MODEL_MATRIX[0].xyz);
	vec2 along = normalize((VIEW_MATRIX * vec4(normalize(fall_dir), 0.0)).xy);
	vec2 across = vec2(-along.y, along.x);
	vec2 a = along * max(length_px * k, MIN_PX) * per_px;
	vec2 c = across * max(width_px * k, MIN_PX) * per_px;
	MODELVIEW_MATRIX = mat4(vec4(c, 0.0, 0.0), vec4(a, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), at);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	float side = 1.0 - abs(UV.x - 0.5) * 2.0;
	float tail = smoothstep(0.0, 0.6, UV.y) * smoothstep(1.0, 0.85, UV.y);   // (soft at both ends, fuller below)
	ALBEDO = tint * light;
	ALPHA = alpha * smoothstep(0.0, 0.6, side) * tail * COLOR.a;
}

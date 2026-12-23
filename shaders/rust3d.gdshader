shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
// The rust sign over a rusty vehicle (docs/RUST.md; our own touch): a round bubble with the repair icon in it
// (art/icons/ui/repair.svg: a broken gear and a spanner),
// a small point under it, and a pip for each level of rust below that. Amber, then orange, then red all
// through when the vehicle will not work. Always facing the camera and drawn over what stands in front. One
// quad per sign in one MultiMesh (RustMarks); the instance's custom red channel is its rust as a share of the
// most there is. `zoom` grows it as the camera pulls back, so it stays the same size on screen. A building being
// repaired keeps its sign (docs/WEAR.md): the custom green channel is how far the repair is (0: none), and then
// the sign is blue, with the gear icon, whole and turning, and its pips fill as the repair goes.

uniform float zoom = 1.0;
uniform float levels = 5.0;    // the most rust there is: how many pips
uniform vec3 mild : source_color = vec3(0.95, 0.66, 0.11);
uniform vec3 worse : source_color = vec3(0.93, 0.45, 0.13);
uniform vec3 seized : source_color = vec3(0.86, 0.18, 0.18);
uniform vec3 paper : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 ink : source_color = vec3(0.17, 0.18, 0.21);
uniform vec3 unlit : source_color = vec3(0.85, 0.87, 0.89);
uniform vec3 mending : source_color = vec3(0.22, 0.56, 0.86);
uniform sampler2D broken : source_color, filter_linear_mipmap, repeat_disable;   // the icon (RustMarks)..
uniform sampler2D whole : source_color, filter_linear_mipmap, repeat_disable;    // ..and the one while it is mended
uniform float icon_size = 0.53;   // half the icon's width in the bubble
uniform float turn_speed = 1.6;   // the mended gear's turn, radians a second
varying float share;
varying float mend;

void vertex() {
	share = INSTANCE_CUSTOM.r;
	mend = INSTANCE_CUSTOM.g;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= zoom;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;                              // y down
	float fixing = step(0.001, mend);
	float stopped = step(0.9, share) * (1.0 - fixing);
	vec3 col = mix(mix(mix(mild, worse, step(0.5, share)), seized, stopped), mending, fixing);
	float aa = fwidth(p.x) * 1.5;
	// The bubble, and the point under it.
	vec2 b = p - vec2(0.0, -0.24);
	float disc = length(b) - 0.6;
	float point = max(abs(p.x) * 1.7 + p.y - 0.6, 0.2 - p.y);
	float body = min(disc, point);
	vec3 c = ink;
	c = mix(c, col, 1.0 - smoothstep(-aa, aa, disc + 0.05));
	c = mix(c, paper, 1.0 - smoothstep(-aa, aa, disc + 0.13));
	c = mix(c, col, 0.22 * stopped * (1.0 - smoothstep(-aa, aa, disc + 0.13)));   // (one that has stopped: blushing red)
	// The icon: broken, or while it is being repaired whole and turning.
	float spin = TIME * turn_speed;
	vec2 turned = vec2(b.x * cos(spin) - b.y * sin(spin), b.x * sin(spin) + b.y * cos(spin));
	vec2 at = (mend > 0.001 ? turned : b) / icon_size * 0.5 + 0.5;
	vec4 icon = mend > 0.001 ? texture(whole, at) : texture(broken, at);
	float inside = step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
	c = mix(c, icon.rgb, icon.a * inside);
	// A pip for each level, lit for each it has.
	float k = clamp(round(p.x / 0.21), -2.0, 2.0);
	float pip = length(p - vec2(k * 0.21, 0.86)) - 0.09;
	float lit = step(k + 2.5, mix(share, mend, fixing) * levels + 0.01);
	c = mix(c, mix(unlit, col, lit), (1.0 - smoothstep(-aa, aa, pip + 0.032)) * step(0.7, p.y));
	ALBEDO = c;
	ALPHA = 1.0 - smoothstep(-aa, aa, min(body, pip));
}

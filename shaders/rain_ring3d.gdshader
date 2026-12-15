shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// A ring where a raindrop lands (RainFall; owner, 15 Dec: the rain sheet's C): flat on the ground, spreading and
// fading over its life (its age is its colour's red, counted by the particles' colour ramp), hidden by whatever
// stands in front of it, so rain only rings where it lands in view. Bright as on the sheet, dimmed by night
// (`light`, set by RainFall).

uniform float ring_size = 0.108;   // across at its widest, in tiles (on the ground: nearer the camera is bigger)
uniform float alpha = 0.95;
uniform vec3 tint : source_color = vec3(0.92, 0.96, 1.0);
uniform float light = 1.2;         // how bright it shows (RainFall: by night and by day)
const float LINE = 0.12;           // the ring's line, of its radius

varying float age;

void vertex() {
	age = COLOR.r;
	float size = ring_size * (0.3 + age * 1.2);
	VERTEX = vec3(VERTEX.x * size, 0.0, VERTEX.y * size);   // (flat on the ground, in its own place)
}

void fragment() {
	float r = length((UV - 0.5) * 2.0);
	ALBEDO = tint * light;
	ALPHA = alpha * smoothstep(LINE, 0.0, abs(r - 0.85)) * (1.0 - age);
}

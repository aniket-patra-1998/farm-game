// The guide's capsule spotlight (GuideArrow): dark everywhere but within `radius` of the segment a-b, soft edged.
shader_type canvas_item;
uniform vec2 a; uniform vec2 b; uniform float radius; uniform float dim;
varying vec2 pos;
void vertex() { pos = VERTEX; }
void fragment() {
	vec2 p = pos;
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	float d = length(p - (a + ab * t));
	COLOR = vec4(0.0, 0.0, 0.0, dim * smoothstep(radius - 6.0, radius + 10.0, d));
}

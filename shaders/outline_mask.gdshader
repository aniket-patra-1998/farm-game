shader_type canvas_item;
render_mode unshaded;
// The glowing line round the buildings that can take what is carried (Outline3D): `mask` is those buildings
// alone as the farm's camera sees them, and the line is drawn just outside their shapes, so it follows each
// building's own silhouette (roof, walls, yard), never a box round it.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec4 line_colour : source_color = vec4(0.86, 1.0, 0.80, 1.0);
uniform vec4 glow_colour : source_color = vec4(0.16, 0.62, 0.20, 1.0);
uniform float line = 0.0052;     // the bright line's reach outside the shape, of the view's height
uniform float glow = 0.0125;     // and the soft band behind it, which keeps the line clear on pale grass
uniform float aspect = 1.78;     // the view's width over its height
uniform float strength = 1.0;    // the whole of it (breathes a little)
uniform float tint = 0.07;       // how much the shape itself is washed with the line's colour
uniform vec4 hot = vec4(0.0);    // the part of the view (left, top, right, bottom) round the one under the finger
uniform float hot_more = 0.0;    // how much more that one shows (0..1)

const int RING = 12;

void fragment() {
	float inside = texture(mask, UV).a;
	float near = 0.0;
	float wide = 0.0;
	for (int i = 0; i < RING; i++) {
		float a = float(i) * 6.2831853 / float(RING);
		vec2 dir = vec2(cos(a) / aspect, sin(a));
		near = max(near, texture(mask, UV + dir * line).a);
		wide += texture(mask, UV + dir * glow).a;
	}
	wide /= float(RING);
	float outside = 1.0 - smoothstep(0.35, 0.65, inside);
	float core = smoothstep(0.2, 0.7, near) * outside;
	float halo = smoothstep(0.02, 0.5, wide) * outside;
	float more = (UV.x > hot.x && UV.y > hot.y && UV.x < hot.z && UV.y < hot.w) ? hot_more : 0.0;
	float wash = inside * (tint + 0.13 * more);
	float alpha = max(max(core * 0.96, halo * (0.62 + 0.3 * more)), wash) * strength;
	vec3 rgb = mix(glow_colour.rgb, line_colour.rgb, max(core, smoothstep(0.3, 0.7, inside)));
	COLOR = vec4(rgb, alpha);
}

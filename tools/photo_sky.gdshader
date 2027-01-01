shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec4 top = vec4(0.22, 0.56, 0.93, 1.0);
uniform vec4 low = vec4(0.74, 0.90, 1.0, 1.0);
uniform vec4 cloud = vec4(1.0);
uniform vec4 under = vec4(0.78, 0.87, 0.97, 1.0);
uniform float aspect = 2.0;
float puff(vec2 p, vec2 at, float r) { return length((p - at) * vec2(1.0, 1.25)) - r; }
float heap(vec2 p, vec2 at, float s) {
	vec2 q = (p - at) / s;
	float d = puff(q, vec2(0.0, -0.22), 0.34);
	d = min(d, puff(q, vec2(-0.42, -0.08), 0.24));
	d = min(d, puff(q, vec2(0.44, -0.1), 0.27));
	d = min(d, puff(q, vec2(-0.78, 0.02), 0.14));
	d = min(d, puff(q, vec2(0.82, 0.02), 0.15));
	d = min(d, puff(q, vec2(0.2, -0.38), 0.22));
	return max(d, q.y - 0.1);
}
void fragment() {
	vec2 uv = vec2(UV.x, clamp(UV.y / 0.42, 0.0, 1.0));
	vec2 p = vec2(uv.x * aspect, uv.y);
	vec3 c = mix(top.rgb, low.rgb, pow(uv.y, 0.8));
	for (int k = 0; k < 5; k++) {
		vec2 at = vec2[](vec2(0.16, 0.34), vec2(0.62, 0.20), vec2(0.93, 0.46), vec2(0.40, 0.62), vec2(0.78, 0.74))[k];
		float s = float[](0.34, 0.24, 0.36, 0.22, 0.2)[k];
		float d = heap(p, vec2(at.x * aspect, at.y), s);
		float in_it = smoothstep(0.05, -0.05, d);
		float h = clamp((p.y - at.y) / s + 0.55, 0.0, 1.0);
		c = mix(c, mix(cloud.rgb, under.rgb, smoothstep(0.35, 0.75, h)), in_it * 0.95);
	}
	ALBEDO = pow(c, vec3(1.7)) * 1.05;
}

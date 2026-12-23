// Raindrop rings for any wet surface (ponds, puddles): needs a `hash(vec2)` defined before it.

// Rings spreading from raindrops that fall here and there, each fading as it widens.
float rings(vec2 p, float t) {
	float sum = 0.0;
	vec2 cell = floor(p);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float h = hash(c);
			float age = fract(t * 0.9 + h);
			float d = length(p - c - vec2(hash(c + 3.1), hash(c + 7.7)));
			sum += smoothstep(0.09, 0.0, abs(d - age * 0.7)) * (1.0 - age);
		}
	}
	return sum;
}

// The same rings on open water: x the bright line, yz how the ring tips the surface, away from where the drop fell.
vec3 water_rings(vec2 p, float t) {
	vec3 sum = vec3(0.0);
	vec2 cell = floor(p);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			float age = fract(t * 0.9 + hash(c));
			vec2 from = p - c - vec2(hash(c + 3.1), hash(c + 7.7));
			float d = length(from);
			float at = d - age * 0.7;
			float near = smoothstep(0.09, 0.0, abs(at)) * (1.0 - age);
			sum.x += near;
			sum.yz += from / max(d, 0.01) * sin(at * 40.0) * near;
		}
	}
	return sum;
}

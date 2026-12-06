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

// The ground's own look, everywhere it doesn't change: grass patches at a few scales, hollows, dry and bare
// patches, the farm lawn's mowing, border and earth lip, the foot of the farm's wall and the forest floor, and the
// tile checker. Shared by ground3d.gdshader (live, as a fallback) and ground_bake.gdshader (painted once into a
// texture that the ground then reads, so a phone does one lookup a pixel instead of some forty noise samples).
// The shader that includes this declares the uniforms it reads.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Snow powder's grains at world point `p` (tiles), kept about POWDER_GRAIN_PX pixels across at every zoom: the
// grain's size picks between two octaves of the noise and blends them, so it neither grows into blobs up close
// (the owner, 14 Dec) nor falls under a pixel and flickers afar (a phone, 14 Dec). `far`: how far even the finest
// octave is under a pixel (then drawn as its average). 0..1, its spread kept as the octaves blend.
const float POWDER_GRAIN_PX = 3.0;
const float POWDER_FREQ_LEAST = 8.0;   // grains a tile, at the most and least (close up, far off)
const float POWDER_FREQ_MOST = 96.0;
float powder_grain(vec2 p, out float far) {
	vec2 w = fwidth(p);
	float per_px = max(max(w.x, w.y), 1e-5);
	float f = clamp(1.0 / (per_px * POWDER_GRAIN_PX), POWDER_FREQ_LEAST, POWDER_FREQ_MOST);
	far = smoothstep(0.4, 0.8, per_px * f);
	float l = log2(f);
	float l0 = floor(l);
	float t = l - l0;
	float m = mix(noise(p * exp2(l0) + l0 * 7.31), noise(p * exp2(l0 + 1.0) + l0 * 7.31 + 7.31), t);
	return 0.5 + (m - 0.5) / sqrt((1.0 - t) * (1.0 - t) + t * t);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// The static colour of the ground at world point `p` (in tiles), and its fine grain in `fine`.
vec3 ground_static(vec2 p, out float fine) {
	float broad = fbm(p * 0.18);
	fine = noise(p * 3.1) * 0.5 + noise(p * 7.3) * 0.5;
	vec3 col = mix(grass_dark, grass_light, smoothstep(0.25, 0.75, broad));
	// Hollows: cooler, deeper green, so the lawn isn't one hue with lighter and darker patches.
	col = mix(col, cool * (0.75 + 0.5 * broad), hollows * smoothstep(0.45, 0.8, fbm(p * 0.13 + 50.0)));
	col = mix(col, dry, dryness * smoothstep(0.55, 0.85, fbm(p * 0.37 + 11.0)));
	// A mottle in between the broad patches and the grain, so a stretch of lawn has a texture to it.
	col *= 0.94 + 0.12 * fbm(p * 1.1 + 70.0);
	// Patches a few tiles across lean sunlit yellow-green or cool blue-green, so the green is alive.
	float drift = fbm(p * 0.22 + 300.0);
	col = mix(col, col * vec3(1.12, 1.06, 0.78), hue_drift * smoothstep(0.5, 0.75, drift));
	col = mix(col, col * vec3(0.86, 1.0, 1.12), hue_drift * smoothstep(0.5, 0.25, drift));
	// Bare earth where the meadow is trodden thin: ragged-edged patches, rare.
	float earth = smoothstep(0.66, 0.74, fbm(p * 0.5 + 7.0) + (fine - 0.5) * 0.12);
	col = mix(col, bare * (0.85 + 0.3 * fine), earth * bare_amount);
	col *= 0.92 + 0.16 * fine;
	// Blade tips catching the light, and the dark gaps between them.
	float blade = noise(p * 26.0 + 3.0);
	col = mix(col, col * vec3(1.25, 1.22, 0.95), blades * step(0.82, blade) * 0.7);
	col = mix(col, col * 0.78, blades * step(blade, 0.12) * 0.6);
	col *= 1.0 + patchy * (fbm(p * 0.09 + 31.0) - 0.5);
	if (farm_n > 0.0) {
		// The kept lawn's own detail: soft drifts of fresher, lighter grass, and clover: small round darker
		// leaves gathered in patches, a few of them in flower (white specks).
		col = mix(col, col * vec3(1.1, 1.13, 0.98) + vec3(0.01, 0.02, 0.0), 0.6 * smoothstep(0.52, 0.66, fbm(p * 0.75 + 23.0)));
		float clover = smoothstep(0.6, 0.7, fbm(p * 0.55 + 140.0));
		float leaf = smoothstep(0.55, 0.8, noise(p * 9.0 + 5.0));
		col = mix(col, col * vec3(0.8, 0.94, 0.86), clover * leaf * 0.7);
		col = mix(col, vec3(0.9, 0.93, 0.85), clover * step(0.955, noise(p * 21.0 + 9.0)) * 0.85);
		// Mown in bands along the tile rows, lighter and darker by the way the mower went, with soft edges. (Bands
		// along the diagonal stood straight up and down on the screen, the camera's own axis, and read as pale
		// light columns over everything, not mowing: 6 Dec.)
		col *= 1.0 + mow * (smoothstep(0.42, 0.58, abs(fract(p.x / mow_width) - 0.5) * 2.0) - 0.5);
		float d = min(min(p.x, p.y), min(farm_n - p.x, farm_n - p.y));
		float ragged = (fine - 0.5) * 0.2 + (noise(p * 1.7) - 0.5) * 0.12;
		// A mown border a tile wide just in from the edge (lighter, cut short), a lip of bare earth along the
		// very edge with a ragged inner side, and a dark line where the two meet.
		float border = smoothstep(0.25, 0.4, d + ragged) * smoothstep(1.15, 0.9, d + ragged);
		col = mix(col, col * vec3(1.1, 1.1, 0.95) + vec3(0.02, 0.03, 0.0), border * 0.8);
		float lip = smoothstep(0.38, 0.22, d + ragged);
		col = mix(col, verge * (0.88 + 0.24 * fine), lip * 0.95);
		col *= 1.0 - 0.22 * smoothstep(0.1, 0.0, abs(d + ragged - 0.3));
	}
	if (edge_n > 0.0) {
		// Outside the raised farm: the foot of its wall, in shadow and bare where the grass can't grow.
		float out_d = max(max(-p.x, p.x - edge_n), max(-p.y, p.y - edge_n));
		if (out_d > 0.0) {
			float foot = smoothstep(1.6, 0.0, out_d + (fine - 0.5) * 0.5);
			col = mix(col, bare * 0.8, foot * 0.35 * smoothstep(0.9, 0.1, out_d));
			col *= 1.0 - 0.3 * foot;
		}
	}
	if (forest_amount > 0.0) {
		vec2 fuv = (p - forest_rect.xy) / forest_rect.zw;
		if (fuv.x > 0.0 && fuv.y > 0.0 && fuv.x < 1.0 && fuv.y < 1.0) {
			// The woods' edge is ragged, not a circle round each tree.
			float f = smoothstep(0.3, 0.6, texture(forest_map, fuv).r + (fbm(p * 1.3 + 90.0) - 0.5) * 0.4);
			vec3 floor_col = mix(forest_dark, forest_moss, smoothstep(0.35, 0.7, fbm(p * 0.9 + 17.0)));
			// Fallen leaves: big dim drifts, and the odd single leaf.
			floor_col = mix(floor_col, litter, 0.55 * smoothstep(0.55, 0.75, fbm(p * 2.2 + 5.0)));
			floor_col = mix(floor_col, litter * 1.25, step(0.9, noise(p * 11.0)) * 0.6);
			col = mix(col, floor_col * (0.9 + 0.2 * fine), f * forest_amount);
		}
	}
	float tile = mod(floor(p.x) + floor(p.y), 2.0);
	col *= 1.0 + checker * (tile - 0.5);
	return col;
}

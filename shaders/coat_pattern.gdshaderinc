// A breeding coat (CoatLook, docs/BREEDING.md): any pattern in any colours on a breeding animal's own file, from
// what the file says of each point (tools/animal_art export.py _coat_points). A coat is a material's values: every
// animal of a file wearing the same coat shares one material (no value per animal: the renderer has room for few
// of those), and every coat is the master material's own shader, so there is nothing new to compile. Worked out
// per pixel, and only where a coat is set (coat_look.w): everything else this material draws pays one comparison.
//
// The file's points: UV.x how far behind the middle of the coat, UV.y the part (COAT_PART_*) plus 0..0.98 how far
// round from the top line to the belly; UV2.x how far round from the middle of the flank, UV2.y how high up.
// Lengths are in the animal's heights.

uniform vec4 coat_look = vec4(0.0);    // the pattern (COAT_*), its mark's shape (SHAPE_*), its size, on (1)
uniform vec3 coat_tint = vec3(1.0);    // the coat's colour over the file's coat colour (channel by channel)
uniform vec3 mark_tint = vec3(1.0);    // the pattern's colour over the file's coat colour
uniform vec3 second_tint = vec3(1.0);  // the second part's colour (a horse's mane) over the file's

const int COAT_PART_SECOND = 1;      // the second trait's part: a horse's mane, tail and points
const int COAT_PART_PATTERNED = 2;   // the body's coat: the pattern is drawn on it
const int COAT_PART_PLAIN = 3;       // coat that takes the colour, not the pattern: the head and legs

const int COAT_PLAIN = 0;
const int COAT_SPOTS = 1;      // small marks all over, in staggered rows (dots, stars, hearts...)
const int COAT_BIG = 2;        // one big mark on each flank
const int COAT_STRIPES = 3;    // bands down from the back that waver and thin towards the belly (a tiger's)
const int COAT_BELT = 4;       // a band round the middle
const int COAT_HALF = 5;       // the back half
const int COAT_PATCHES = 6;    // big soft-edged patches
const int COAT_RACING = 7;     // a stripe along the top line
const int COAT_CANDY = 8;      // slanted stripes (a candy cane's)
const int COAT_HOOD = 9;       // the head another colour
const int COAT_SOCKS = 10;     // the legs another colour
const int COAT_BOLT = 11;      // a zigzag along each flank
const int COAT_DAPPLE = 12;    // a net of the mark's colour round rounds of the coat's (a dapple grey's)
const int COAT_SPECKLE = 13;   // flecks of different sizes, scattered (a speckled hen's)

const int SHAPE_DOT = 0;
const int SHAPE_STAR = 1;
const int SHAPE_HEART = 2;
const int SHAPE_FLOWER = 3;
const int SHAPE_SNOWFLAKE = 4;
const int SHAPE_DROP = 5;
const int SHAPE_LEAF = 6;
const int SHAPE_DIAMOND = 7;
const int SHAPE_SUN = 8;

const float SPOT_SIZE = 0.34;      // a small mark's size, of its cell
const float STRIPE_THIN = 0.25;    // a stripe's share of its repeat on the back..
const float STRIPE_THICK = 0.62;   // ..and how much it thins by the belly
const float RACING_WIDE = 0.12;    // a racing stripe's width (of the way round, top line to belly)
const float PATCH_SHARE = 0.47;    // patches: the noise below which the coat is the mark's colour (about half of it)
const float DAPPLE_ROUND = 0.3;    // dapple: how big the rounds are, of their cell
const float BIG_RAISE = 0.05;      // one big mark sits this far above the flank's middle (heights)

float coat_hash(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

float coat_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(coat_hash(i), coat_hash(i + vec2(1.0, 0.0)), f.x),
			mix(coat_hash(i + vec2(0.0, 1.0)), coat_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float coat_heart(vec2 p) {   // (p from about -1 to 1, the point down)
	p = p * 0.55 + vec2(0.0, 0.5);
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) {
		return (length(p - vec2(0.25, 0.75)) - 0.3535534) / 0.55;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y) / 0.55;
}

float coat_star(vec2 p, float inner) {
	const vec2 k1 = vec2(0.809016994, -0.587785252);
	const vec2 k2 = vec2(-0.809016994, -0.587785252);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= 1.0;
	vec2 ba = inner * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, 1.0);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float coat_rays(vec2 p, int n, float from, float to, float wide) {   // n arms out from the middle
	float step_a = 6.2831853 / float(n);
	float a = mod(atan(p.y, p.x) + step_a * 0.5, step_a) - step_a * 0.5;
	vec2 v = length(p) * vec2(cos(a), sin(a));
	return max(abs(v.y) - wide, max(from - v.x, v.x - to));
}

float coat_drop(vec2 p) {   // (the round end down)
	p.y += 0.45;
	p.x = abs(p.x);
	float r1 = 0.62;
	float r2 = 0.06;
	float h = 1.35;
	float b = (r1 - r2) / h;
	float a = sqrt(1.0 - b * b);
	float k = dot(p, vec2(-b, a));
	if (k < 0.0) {
		return length(p) - r1;
	}
	if (k > a * h) {
		return length(p - vec2(0.0, h)) - r2;
	}
	return dot(p, vec2(a, b)) - r1;
}

float coat_leaf(vec2 p) {
	p = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * p;
	p = abs(p);
	float d = 0.5;
	float r = 1.0;
	float b = sqrt(r * r - d * d);
	return ((p.y - b) * d > p.x * b) ? length(p - vec2(0.0, b)) : length(p - vec2(-d, 0.0)) - r;
}

// How far `p` (the mark's middle at 0, its size 1, up +y) is outside the shape: negative inside.
float coat_shape(int shape, vec2 p) {
	if (shape == SHAPE_STAR) {
		return coat_star(p, 0.45);
	}
	if (shape == SHAPE_HEART) {
		return coat_heart(p);
	}
	if (shape == SHAPE_FLOWER) {
		float a = atan(p.y, p.x);
		return length(p) - (0.62 + 0.38 * cos(5.0 * a));
	}
	if (shape == SHAPE_SNOWFLAKE) {
		return min(coat_rays(p, 6, 0.0, 1.0, 0.13), length(p) - 0.3);
	}
	if (shape == SHAPE_DROP) {
		return coat_drop(p);
	}
	if (shape == SHAPE_LEAF) {
		return coat_leaf(p);
	}
	if (shape == SHAPE_DIAMOND) {
		return (abs(p.x) * 1.5 + abs(p.y)) / 1.8 - 0.55;
	}
	if (shape == SHAPE_SUN) {
		return min(length(p) - 0.55, coat_rays(p, 8, 0.7, 1.0, 0.1));
	}
	return length(p) - 1.0;
}

// How much of the pattern's colour a point of the coat shows (0..1, soft at its edge by one pixel).
float coat_mark(int layout, int shape, float size, int part, float round_share, vec2 at, float up) {
	vec2 p = vec2(at.x, -at.y);   // (across the flank: x towards the tail, y up)
	float d = 1.0;                // (how far outside the mark, in its own units; negative inside)
	if (part == COAT_PART_PLAIN) {
		if (layout == COAT_HOOD) {
			d = 0.55 - up;
		} else if (layout == COAT_SOCKS) {
			d = up - 0.4;
		}
	} else if (layout == COAT_SPOTS || layout == COAT_SPECKLE) {
		vec2 cell = p / size;
		float row = floor(cell.y);
		cell.x += 0.5 * mod(row, 2.0);
		vec2 id = floor(cell);
		vec2 q = fract(cell) - 0.5;
		float own = coat_hash(id);
		if (layout == COAT_SPECKLE) {
			q += (vec2(own, coat_hash(id + 7.0)) - 0.5) * 0.5;
			d = (length(q) - SPOT_SIZE * (0.25 + 0.75 * own)) / SPOT_SIZE + step(0.75, coat_hash(id + 3.0)) * 9.0;
		} else {
			d = coat_shape(shape, q / SPOT_SIZE);
		}
	} else if (layout == COAT_BIG) {
		d = coat_shape(shape, (p - vec2(0.0, BIG_RAISE)) / size);
	} else if (layout == COAT_STRIPES) {
		float wave = p.x / size + 0.18 * sin(p.y * 9.0 + p.x * 4.0) + 0.6 * round_share;
		float wide = STRIPE_THIN * (1.0 - STRIPE_THICK * round_share);
		d = (abs(fract(wave) - 0.5) - wide) / max(wide, 0.05);
	} else if (layout == COAT_BELT) {
		d = (abs(p.x + 0.04 * sin(p.y * 14.0)) - size * 0.5) / (size * 0.5);
	} else if (layout == COAT_HALF) {
		d = -(p.x + 0.05 * sin(p.y * 12.0)) / size;
	} else if (layout == COAT_PATCHES) {
		float n = coat_noise(p / size + 3.1) * 0.7 + coat_noise(p / size * 2.3) * 0.3;
		d = (PATCH_SHARE - n) * 8.0;
	} else if (layout == COAT_RACING) {
		d = (round_share - RACING_WIDE) / RACING_WIDE;
	} else if (layout == COAT_CANDY) {
		d = (abs(fract((p.x - p.y) / size) - 0.5) - 0.22) * 4.0;
	} else if (layout == COAT_BOLT) {
		float zig = abs(fract(p.x / size + 0.25) - 0.5) * 2.0 - 0.5;
		d = (abs(p.y - zig * size * 0.7) - size * 0.16) / (size * 0.16) + step(size * 2.2, abs(p.x)) * 9.0;
	} else if (layout == COAT_DAPPLE) {
		vec2 cell = p / size;
		vec2 id = floor(cell);
		float nearest = 9.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 o = vec2(float(i), float(j));
				vec2 c = o + vec2(coat_hash(id + o), coat_hash(id + o + 5.0)) * 0.7 + 0.15;
				nearest = min(nearest, length(fract(cell) - c));
			}
		}
		d = (nearest - DAPPLE_ROUND) * 7.0;
	}
	float soft = max(fwidth(d), 1e-4);
	return 1.0 - smoothstep(-soft, soft, d);
}

// A point's colour (`col` its painted colour, with its light) with the animal's coat on: unchanged for an animal
// with no coat set and for anything that is not coat.
vec3 coat_dress(vec3 col, vec2 uv, vec2 uv2) {
	if (coat_look.w < 0.5) {
		return col;
	}
	int part = int(floor(uv.y));
	if (part == 0) {
		return col;
	}
	if (part == COAT_PART_SECOND) {
		return col * second_tint;
	}
	float m = coat_mark(int(coat_look.x + 0.5), int(coat_look.y + 0.5), coat_look.z, part, fract(uv.y) / 0.98,
			vec2(uv.x, uv2.x), uv2.y);
	return col * mix(coat_tint, mark_tint, m);
}

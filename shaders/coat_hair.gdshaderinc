// An animal's coat in the wind (owner, 22 Dec: "sway slowly with wind"): each lock's root stays on the skin and its
// end leans with the farm's one wind, long hair (a mane, a tail, a highland cow's coat) far more than short; a ripple
// runs along the body, so it never moves as one piece; and the gust that crosses the crops (painted3d.gdshader)
// crosses the animals at the same moment. Rain lays the coat flat and stills it. All in the vertex stage: a pixel pays
// one multiply. Needs gust.gdshaderinc and `wetness` before it.
//
// A point's alpha (tools/animal_art export.py): up to a half, how much coat the skin wears there (twice it); over a
// half, how far a lock's point is from its root, as a share of HAIR_LONGEST.

const float HAIR_LONGEST = 0.25;            // tiles from root to end at an alpha of 1 (locks.LONGEST)
const vec3 HAIR_WIND = vec3(0.707, 0.0, -0.707);   // the way it leans: across the screen, as the crops do
const float HAIR_CALM = 0.12;               // how far it leans with hardly a wind, of its length..
const float HAIR_BLOWN = 0.26;              // ..and with each unit of wind on top
const float HAIR_MOST_WIND = 2.2;           // a gust or storm past this bends it no further
const float HAIR_GUST = 0.6;                // of the lean, the gust's share..
const float HAIR_RIPPLE = 0.34;             // ..and the ripple's, each way
const vec2 HAIR_WAVES = vec2(6.0, 3.0);     // ripples along the body and up it, in its heights
const float HAIR_PACE = 1.7;                // how fast they run (radians a second)
const float HAIR_DIP = 0.5;                 // how far a leaning lock also goes down (it swings, it does not stretch)
const float HAIR_WET_FLAT = 0.12;           // how much closer it lies when wet, of its length..
const float HAIR_WET_STILL = 0.7;           // ..and how much less it moves
const float HAIR_SHEEN = 0.07;              // how much the ripple lightens the coat it passes, as wind does wheat

// How much coat a point wears (0..1), from its alpha.
float hair_coat(float a) {
	return min(a * 2.0, 1.0);
}

// How far the wind leans the coat at a point just now, of a lock's length: `root` the animal's own place, `at` the
// point's place on it (CUSTOM0).
float hair_lean(vec3 root, vec3 at, float time) {
	float gust = 0.5 + 0.5 * sin(time * 0.8 - (root.x + root.z) * 0.45);
	float ripple = sin(time * HAIR_PACE + root.x * 1.3 + root.z * 0.9 - at.x * HAIR_WAVES.x + at.y * HAIR_WAVES.y);
	return (HAIR_CALM + HAIR_BLOWN * min(wind + gust_here(root.xz).x * 0.5, HAIR_MOST_WIND)) * (gust * HAIR_GUST + ripple * HAIR_RIPPLE)
			* (1.0 - HAIR_WET_STILL * wetness);
}

// Where a lock's point goes for that lean, from where it rests, in the model's own space.
vec3 hair_moved(float a, float lean, vec3 normal, mat3 model) {
	float far = max(a * 2.0 - 1.0, 0.0) * HAIR_LONGEST;
	vec3 way = HAIR_WIND * model;   // (into the model's space; its size is taken out below)
	return normalize(way) * far * lean - normal * far * (HAIR_DIP * lean * lean + HAIR_WET_FLAT * wetness);
}

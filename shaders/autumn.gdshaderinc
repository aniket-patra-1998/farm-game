// Autumn's leaves (Autumn, data/autumn.json; owner's look C, 27 Dec 2026). A crown's clumps carry which hue they turn to,
// in steps of AUTUMN_MARK over their own beat (0: a tree that keeps its leaves); `autumn` is how far the season has
// turned them, `autumn_hues` the colours (a column a hue; its second row what a clump in four leans to).
global uniform float autumn;
global uniform sampler2D autumn_hues : filter_nearest, repeat_disable;
const float AUTUMN_MARK = 4.0;        // (Autumn.MARK)
const float AUTUMN_LATE = 1.1;        // how much later the farm's last tree turns than its first, of a tree's own turning
const float AUTUMN_FOOT = 0.45;       // ..and a crown's foot than its top
const float AUTUMN_LEANS = 0.28;      // the share of clumps that lean to the second colour..
const float AUTUMN_LEAN = 0.6;        // ..and how far
const float AUTUMN_VIVID = 1.08;      // how much richer a turned leaf is shown than its paint (a green one: `vivid`)
const float AUTUMN_RIPENS = 0.35;     // how much of the crop's own change of colour shows on turned leaves
const vec3 AUTUMN_SHADE = vec3(0.66, 0.44, 0.56);       // a red leaf's shade is warm; a green one's (shade_tint) turns it brown
const vec3 AUTUMN_SUN_ROSY = vec3(1.20, 1.10, 1.02);    // full sun on a pink leaf..
const vec3 AUTUMN_SUN_WARM = vec3(1.18, 1.10, 0.78);    // ..and on an orange or gold one

// How far leaves of hue `hue` at `at` (the farm's space) have turned, `up` how far they face the sky. Trees turn one
// after another across the farm, each from its top. (By where it stands and not by the tree's own foot: the still trees
// are joined into one mesh, and have none.)
float autumn_turned(float hue, vec3 at, float up) {
	if (hue < 0.5 || autumn <= 0.0) {
		return 0.0;
	}
#ifdef CROWN_PICTURE
	float late = 0.5;
#else
	float late = 0.5 + 0.25 * sin(at.x * 0.61 + at.z * 0.23 + hue * 1.9) + 0.25 * sin(at.z * 0.57 - at.x * 0.31 + hue);
#endif
	float whole = 1.0 + AUTUMN_LATE + AUTUMN_FOOT;
	return clamp(autumn * whole - late * AUTUMN_LATE - (0.5 - 0.5 * up) * AUTUMN_FOOT, 0.0, 1.0);
}

// A leaf painted `paint`, as turned as `turned`: its hue, keeping how light or dark this leaf was painted.
vec3 autumn_leaf(vec3 paint, float hue, float beat, float up, float turned) {
	if (turned <= 0.0) {
		return paint;
	}
	int k = int(hue + 0.5);
	vec3 to = texelFetch(autumn_hues, ivec2(k, 0), 0).rgb;
	to = mix(to, texelFetch(autumn_hues, ivec2(k, 1), 0).rgb, AUTUMN_LEAN * step(1.0 - AUTUMN_LEANS, fract(beat * 13.7)));
	to = mix(to * vec3(0.90, 0.86, 0.92), to * 1.04 + 0.02, clamp(up * 0.5 + 0.5, 0.0, 1.0));
	to *= clamp(0.62 + dot(paint, vec3(0.299, 0.587, 0.114)) * 0.85, 0.8, 1.12);
	return mix(paint, to, turned);
}

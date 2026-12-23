// How a crown's leaves follow the tree's crop (owner's pick C, stronger, 12 Dec): crown3d draws the leaves with it,
// crown_card3d the picture of them.
global uniform float crop_clock;
const float GROWING_COLOUR = 0.72;   // a growing tree's colour, of today's (the rest grey)
const float RIPE_COLOUR = 1.26;      // ..and a ripe one's
const float GROWING_LIGHT = 0.92;    // how bright a growing tree is..
const float RIPE_LIGHT = 1.06;       // ..and a ripe one
const vec3 GROWING_TINT = vec3(0.93, 0.96, 1.0);   // a growing tree's leaves a touch cool..
const vec3 RIPE_SUN = vec3(1.05, 1.02, 0.94);      // ..a ripe one's warm where the sun is on them

// `col`, a crown's leaf colour lit `lit` (0..1), at this moment of a cycle begun `from` and `len` seconds long.
vec3 crown_ripened(vec3 col, float lit, float from, float len) {
	float ripe = clamp((crop_clock - from) / max(len, 0.001), 0.0, 1.0);
	ripe *= ripe;   // (the change shows most as the fruit comes in)
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, mix(GROWING_COLOUR, RIPE_COLOUR, ripe));
	col *= mix(GROWING_TINT, mix(vec3(1.0), RIPE_SUN, smoothstep(0.4, 0.9, lit)), ripe);
	return col * mix(GROWING_LIGHT, RIPE_LIGHT, ripe);
}

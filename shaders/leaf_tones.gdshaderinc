// How everything leafy on a tree is coloured, in one place (review of PR 228): its crown (crown3d), its fruit and the leaves
// over them (fruit3d), a palm's fronds (frond3d). Turned here, they turn together. The owner's picks: 15 Dec (bold), 26 Dec
// (sunlit, gentle: the tones run softly into each other, the sun warmer, the shade deeper).
// A leaf colour is painted as the screen shows it, and shown in three tones: full sun leans to warm yellow, shade to cool
// blue, and a leaf's own lightness moves the line between them, so the tones meet along leaf edges.
#include "res://shaders/autumn.gdshaderinc"
uniform float curve = 2.2;           // the painted tones are screen colours: this brings them to the light's own scale..
uniform float depth = 0.56;          // ..and this much of that is the leaf's colour in full sun
uniform float fresh = 1.2;           // the whole of it, brighter than its paint by this
uniform float vivid = 1.25;          // ..and this much richer
uniform float pale = 0.028;          // the middle tone: the leaf's colour, this far to white (15 Dec: was 0.14)
uniform vec3 sun_tint = vec3(1.16, 1.10, 0.70);   // full sun: the middle tone paler still, and warmer by this
uniform float sun_mix = 0.16;
uniform vec3 shade_tint = vec3(0.44, 0.60, 0.80);
uniform float leaf_edge = 0.7;       // how far a leaf's own lightness moves the lines between the tones
const float LEAF_SHARPEN = -0.75;    // the leaf pictures' level of detail, this much sharper (crisp at a distance)
const vec2 CROWN_SHADE = vec2(0.32, 0.54);   // how lit a crown's leaf is where shade gives way to its middle tone..
const vec2 CROWN_SUN = vec2(0.56, 0.84);     // ..and that to full sun

// A painted colour in the light's own scale, a little pale.
vec3 leaf_colour(vec3 paint) {
	return mix(pow(max(paint, vec3(0.0)), vec3(curve)), vec3(1.0), pale);
}

// Leaf colour `paint` as lit as `lit`, its shade tinted `shade` and its sun `sun`.
vec3 leaf_tone_in(vec3 paint, float lit, vec2 shade_edge, vec2 sun_edge, vec3 shade, vec3 sun) {
	vec3 own = leaf_colour(paint);
	vec3 tone = mix(own * shade, own, smoothstep(shade_edge.x, shade_edge.y, lit));
	return mix(tone, mix(own, vec3(1.0), sun_mix) * sun, smoothstep(sun_edge.x, sun_edge.y, lit)) * depth * fresh;
}

uniform float rosy_leaves = 0.0;   // 1: a pink leaf keeps its pink (ModelKit.built_crown); 0: lit as a green one is

// How pink `paint` is: blossom keeps its own hue in the sun and the shade (a green leaf's would turn it orange and violet).
const vec3 ROSY_SUN = vec3(1.08, 1.02, 1.0);
const vec3 ROSY_SHADE = vec3(0.80, 0.52, 0.62);
float leaf_rosy(vec3 paint) {
	return rosy_leaves * smoothstep(0.004, 0.03, paint.b - paint.g) * smoothstep(0.0, 0.05, paint.r - paint.b);
}

// Leaf colour `paint` as lit as `lit` (0..1), its tones meeting at `shade_edge` and `sun_edge`.
vec3 leaf_tone(vec3 paint, float lit, vec2 shade_edge, vec2 sun_edge) {
	float rosy = leaf_rosy(paint);
	return leaf_tone_in(paint, lit, shade_edge, sun_edge, mix(shade_tint, ROSY_SHADE, rosy), mix(sun_tint, ROSY_SUN, rosy));
}

// ..as turned as `turned` (autumn.gdshaderinc): a red or gold leaf has a sun and a shade of its own.
vec3 leaf_tone_turned(vec3 paint, float lit, float turned) {
	vec3 sun = mix(AUTUMN_SUN_ROSY, AUTUMN_SUN_WARM, step(paint.b * 1.08, paint.g));
	float rosy = leaf_rosy(paint);
	return leaf_tone_in(paint, lit, CROWN_SHADE, CROWN_SUN, mix(mix(shade_tint, ROSY_SHADE, rosy), AUTUMN_SHADE, turned), mix(mix(sun_tint, ROSY_SUN, rosy), sun, turned));
}

// `col`, richer by `by` (1: as it is).
vec3 leaf_rich(vec3 col, float by) {
	return mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, by);
}

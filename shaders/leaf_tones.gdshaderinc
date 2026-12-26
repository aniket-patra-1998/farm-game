// How everything leafy on a tree is coloured, in one place (review of PR 228): its crown (crown3d), its fruit and the leaves
// over them (fruit3d), a palm's fronds (frond3d). Turned here, they turn together. The owner's picks: 15 Dec (bold), 26 Dec.
// A leaf colour is painted as the screen shows it, and shown in three tones: full sun leans to warm yellow, shade to cool
// blue, and a leaf's own lightness moves the line between them, so the tones meet along leaf edges.
uniform float curve = 2.2;           // the painted tones are screen colours: this brings them to the light's own scale..
uniform float depth = 0.56;          // ..and this much of that is the leaf's colour in full sun
uniform float fresh = 1.2;           // the whole of it, brighter than its paint by this
uniform float vivid = 1.3;           // ..and this much richer (owner, 15 Dec: the trees sheet's bold)
uniform float pale = 0.028;          // the middle tone: the leaf's colour, this far to white (15 Dec: was 0.14)
uniform vec3 sun_tint = vec3(1.06, 1.08, 0.76);   // full sun: the middle tone paler still, and warmer by this
uniform float sun_mix = 0.12;        // (15 Dec: was 0.3)
uniform vec3 shade_tint = vec3(0.5, 0.62, 0.86);
uniform float leaf_edge = 0.7;       // how far a leaf's own lightness moves the lines between the tones
const float LEAF_SHARPEN = -0.75;    // the leaf pictures' level of detail, this much sharper (crisp at a distance)
const vec2 CROWN_SHADE = vec2(0.40, 0.47);   // how lit a crown's leaf is where shade gives way to its middle tone..
const vec2 CROWN_SUN = vec2(0.66, 0.73);     // ..and that to full sun

// A painted colour in the light's own scale, a little pale.
vec3 leaf_colour(vec3 paint) {
	return mix(pow(max(paint, vec3(0.0)), vec3(curve)), vec3(1.0), pale);
}

// Leaf colour `paint` as lit as `lit` (0..1), its tones meeting at `shade_edge` and `sun_edge`.
vec3 leaf_tone(vec3 paint, float lit, vec2 shade_edge, vec2 sun_edge) {
	vec3 own = leaf_colour(paint);
	vec3 tone = mix(own * shade_tint, own, smoothstep(shade_edge.x, shade_edge.y, lit));
	return mix(tone, mix(own, vec3(1.0), sun_mix) * sun_tint, smoothstep(sun_edge.x, sun_edge.y, lit)) * depth * fresh;
}

// `col`, richer by `by` (1: as it is).
vec3 leaf_rich(vec3 col, float by) {
	return mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, by);
}

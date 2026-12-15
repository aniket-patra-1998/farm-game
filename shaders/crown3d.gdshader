shader_type spatial;
// A tree's crown, covered in soft clumps of leaves (TreeModel._sprayed): each clump is a cut-out card
// that turns to face the eye (UV2.x: minus its size, 0 on the plain shape under them; UV2.y: its own beat),
// and its leaf colour and how lit it is are in the vertex colours, so the sun lights the whole crown nearly alike and nothing shades it a second time
// (no shadows fall on it, its own least of all). Bends in the wind and wears a limited tree's touch
// as the other leaf shaders do.
render_mode shadows_disabled, cull_disabled;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness = 1.0;
uniform float specular = 0.1;
uniform float ground_ao = 0.32;
uniform float ao_reach = 0.22;
uniform float sway = 0.0;
uniform float lean = 0.3;         // how much of that the crown as a whole leans
uniform float flutter = 0.09;     // how far a clump of leaves trembles (radians) in a breeze
uniform sampler2D clump : source_color, filter_linear_mipmap, repeat_disable;   // art/textures/leaf_clump.png
uniform float vivid = 1.3;      // the crown's colour, this much richer (owner, 15 Dec: the trees sheet's bold)
const float LEAF_SHARPEN = -0.75;   // the leaf picture's level of detail, this much sharper (crisp at a distance)
uniform float leaf_dark = 0.6;   // the clump's darkest leaves, of its lightest (owner, 15 Dec: bold, was 0.8)
// A crown is three tones of its leaf colour (the vertex colour; its alpha is how lit that clump is): full sun
// leans to warm yellow, shade to cool blue, and a leaf's own lightness moves the line between them, so the tones
// meet along leaf edges.
uniform float pale = 0.028;          // the middle tone: the leaf's colour, this far to white (owner, 15 Dec: bold, was 0.14)
uniform vec3 sun_tint = vec3(1.06, 1.08, 0.76);   // full sun: the middle tone paler still, and warmer by this
uniform float sun_mix = 0.12;   // (owner, 15 Dec: bold, was 0.3)
uniform vec3 shade_tint = vec3(0.5, 0.62, 0.86);
uniform float fresh = 1.2;        // the whole crown, brighter than its paint by this
uniform vec2 shade_edge = vec2(0.40, 0.47);
uniform vec2 sun_edge = vec2(0.66, 0.73);
uniform float leaf_edge = 0.7;    // how far a leaf's own lightness moves those lines
varying float lit_by;
uniform vec2 hang_shape = vec2(0.6, 1.7);   // a hanging clump, against a round one: narrower and longer
uniform float snow_from = 0.62;   // how far up a clump must face before snow lies on it
uniform float snow_leaf = 0.55;   // ..and how light a leaf of it must be (its upper leaves)
uniform float cut = 0.5;          // alpha under this is not drawn
uniform float leaf_mid = 0.85;    // a clump's middle lightness: its lighter leaves are lit more, its darker less
uniform float beat_spread = 31.4; // how far apart two clumps' rustles fall (by their own beats)
uniform vec2 breath_wave = vec2(2.4, 1.3);   // how fast a breath of wind crosses a crown, along x and z
uniform float swing = 1.5;        // how far a hanging clump swings at its foot, of its tremble
uniform float snow_rise = 1.6;    // how quickly snow thickens on a clump as it faces up past `snow_from`
// How the leaves' colour follows the tree's crop (owner's pick C, stronger, 12 Dec; FarmVille's way): a tree
// growing its fruit is duller and cooler, one coming ripe richer and warm in the sun. `ripe_from`, `ripe_len`
// are its cycle on the farm's clock (Objects3D.ripen, as its fruit's); a tree that says nothing is ripe.
uniform float ripe_from = -1000000.0;
uniform float ripe_len = 1.0;
global uniform float crop_clock;
const float GROWING_COLOUR = 0.72;   // a growing tree's colour, of today's (the rest grey)
const float RIPE_COLOUR = 1.26;      // ..and a ripe one's
const float GROWING_LIGHT = 0.92;    // how bright a growing tree is..
const float RIPE_LIGHT = 1.06;       // ..and a ripe one
const vec3 GROWING_TINT = vec3(0.93, 0.96, 1.0);   // a growing tree's leaves a touch cool..
const vec3 RIPE_SUN = vec3(1.05, 1.02, 0.94);      // ..a ripe one's warm where the sun is on them
const float LEAST_CARDS = 0.1;    // the smallest share drawn (Farm3D.LEAST_LEAF_CARDS)
const float CARD_PICK = 7.31;     // scatters the clumps' own numbers before a share of them is picked
global uniform float leaf_cards;  // the share of clumps drawn (Quality `leaf_cards`): fewer, a little bigger, on a weak phone
uniform float curve = 2.2;        // the painted tones are screen colours: this brings them to the light's own scale
uniform float depth = 0.56;       // ..and this much of that is the leaf's colour in full sun
uniform float flat_light = 0.75;  // how far every leaf's facing is turned towards the sky: painted, not modelled
global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather): darker, glossier
global uniform float wind;

varying float height;
varying vec3 tint;
varying float card;
varying float faces_up;

#include "res://shaders/leaf_touch.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
uniform int touch = 0;   // a limited tree's touch on its leaves (leaf_touch.gdshaderinc); 0: none

void vertex() {
	tint = COLOR.rgb;
	if (touch != 0) {
		tint = leaf_touch(touch, tint, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz, TIME);
	}
	lit_by = COLOR.a;
	if (sway > 0.0) {
		vec3 root = MODEL_MATRIX[3].xyz;   // this instance's own foot: a MultiMesh's pieces each sway on their own beat
		float beat = TIME * 1.4 + root.x * 1.7 + root.z * 1.1;
		// (the crown as a whole barely leans: in a breeze it is the leaves that move, below)
		float bend = max(VERTEX.y, 0.0) * max(VERTEX.y, 0.0) * sway * (0.4 + wind) * lean;
		VERTEX.x += sin(beat) * bend;
		VERTEX.z += cos(beat * 0.8) * bend * 0.6;
	}
	card = UV2.x < 0.0 ? 1.0 : 0.0;   // (a clump; the plain shape under them has none)
	faces_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (card > 0.5) {
		// A clump faces the eye, however its tree or hedge is turned: its size is in its second UV (the view's
		// own right and up, in the model's space, at the model's own scale).
		float hangs = step(1.5, UV2.y);   // (a willow's falling leaves: long, and all hanging the same way)
		float turn = fract(UV2.y) * 6.2832 * (1.0 - hangs);
		// A weak phone draws a share of the clumps (picked by each one's own number, scattered so the share is
		// even over a crown), each kept one a little wider (by the fourth root of the share), so the crown keeps
		// its look in fewer cards with less leaf to fill; the rest fold to a point and draw nothing.
		float kept = step(fract(UV2.y * CARD_PICK + 0.17), leaf_cards) / sqrt(sqrt(max(leaf_cards, LEAST_CARDS)));
		vec2 corner = (UV - vec2(0.5)) * -UV2.x * kept * mix(vec2(1.0), hang_shape, hangs);
		if (sway > 0.0 && kept > 0.0) {   // (a clump folded away has no wind to work out)
			// The leaves rustle: each clump trembles about its middle on its own beat, more as a breath of wind
			// passes over it (the breath crosses the crown, so the rustle runs through the leaves), and a
			// hanging one swings at its foot.
			float own_beat = UV2.y * beat_spread + MODEL_MATRIX[3].x;
			float breath = 0.35 + 0.65 * smoothstep(-0.2, 0.9, sin(TIME * 0.9 - (MODEL_MATRIX[3].x + VERTEX.x) * breath_wave.x
				- VERTEX.z * breath_wave.y));
			float tremble = (sin(TIME * 5.3 + own_beat) + 0.5 * sin(TIME * 8.7 + own_beat * 1.7)) * flutter
				* (0.5 + wind) * breath;
			turn += tremble * (1.0 - hangs);
			corner.x += tremble * hangs * (0.5 - UV.y) * -UV2.x * kept * swing;
		}
		corner = vec2(corner.x * cos(turn) - corner.y * sin(turn), corner.x * sin(turn) + corner.y * cos(turn));
		VERTEX += (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	}
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

void fragment() {
	vec4 leaf = texture(clump, UV, LEAF_SHARPEN);   // (a little sharper than the distance asks: crisp leaves)
	if (card > 0.5 && leaf.a < cut) {
		discard;
	}
	float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
	float lit = lit_by + (leaf.r - leaf_mid) * leaf_edge * card;
	// (the tones are mixed in the light's own scale)
	vec3 leaf_col = mix(pow(max(tint, vec3(0.0)), vec3(curve)), vec3(1.0), pale);
	vec3 tone = mix(leaf_col * shade_tint, leaf_col, smoothstep(shade_edge.x, shade_edge.y, lit));
	tone = mix(tone, mix(leaf_col, vec3(1.0), sun_mix) * sun_tint, smoothstep(sun_edge.x, sun_edge.y, lit)) * depth * fresh;
	ALBEDO = finish_lean(albedo * tone, its_own) * ao * mix(1.0, mix(leaf_dark, 1.0, leaf.r), card);
	ALBEDO = mix(vec3(dot(ALBEDO, vec3(0.299, 0.587, 0.114))), ALBEDO, vivid);   // (owner, 15 Dec: bold)
	float ripe = clamp((crop_clock - ripe_from) / max(ripe_len, 0.001), 0.0, 1.0);
	ripe *= ripe;   // (the change shows most as the fruit comes in)
	ALBEDO = mix(vec3(dot(ALBEDO, vec3(0.299, 0.587, 0.114))), ALBEDO, mix(GROWING_COLOUR, RIPE_COLOUR, ripe));
	ALBEDO *= mix(GROWING_TINT, mix(vec3(1.0), RIPE_SUN, smoothstep(0.4, 0.9, lit)), ripe);
	ALBEDO *= mix(GROWING_LIGHT, RIPE_LIGHT, ripe);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	// (a clump's own facing, as built: its card may show either face. Only a crown's top holds snow, and there
	// it lies on a clump's upper leaves, so the crown is capped and not buried.)
	float up = (faces_up - snow_from) * snow_rise;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(-0.3, 0.9, 0.3, 0.0)).xyz, flat_light));
	float snow_amt = snow_lying((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, up, 1.0);
	snow_amt *= mix(1.0, smoothstep(snow_leaf, snow_leaf + 0.08, leaf.r), card);
	ALBEDO = mix(ALBEDO * (1.0 - 0.22 * wetness), snow_colour_at(snow_amt, up, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), snow_amt);
	ROUGHNESS = mix(ROUGHNESS * (1.0 - 0.45 * wetness), 0.9, snow_amt);
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
}

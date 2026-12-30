shader_type spatial;
// A tree's crown, covered in soft clumps of leaves (TreeModel._sprayed): each clump is a cut-out card
// that turns to face the eye (UV2.x: minus its size, 0 on the plain shape under them; UV2.y: its own beat,
// and over it which hue it turns to in autumn: autumn.gdshaderinc),
// and its leaf colour and how lit it is are in the vertex colours, so the sun lights the whole crown nearly alike and nothing shades it a second time
// (no shadows fall on it, its own least of all). Bends in the wind and wears a limited tree's touch
// as the other leaf shaders do.
render_mode shadows_disabled, cull_disabled, unshaded;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness = 1.0;
uniform float specular = 0.1;
uniform float ground_ao = 0.32;
uniform float ao_reach = 0.22;
uniform float sway = 0.0;
uniform float flutter = 0.09;     // how far a clump of leaves trembles (radians) in a breeze (LeafCull.SPARE allows for it)
uniform sampler2D clump : source_color, filter_linear_mipmap, repeat_disable;   // art/textures/leaf_clump.png
uniform float leaf_dark = 0.6;   // the clump's darkest leaves, of its lightest (owner, 15 Dec: bold, was 0.8)
// Its leaf colour is the vertex colour; its alpha is how lit that clump is.
#include "res://shaders/leaf_tones.gdshaderinc"
#include "res://shaders/leaf_strips.gdshaderinc"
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
#include "res://shaders/crown_ripe.gdshaderinc"
const float LEAST_CARDS = 0.1;    // the smallest share drawn (Farm3D.LEAST_LEAF_CARDS)
const float CARD_PICK = 7.31;     // scatters the clumps' own numbers before a share of them is picked
global uniform float leaf_cards;  // the share of clumps drawn (Quality `leaf_cards`): fewer, a little bigger, on a weak phone
#ifdef CROWN_PICTURE
#define CARDS_DRAWN 1.0
#else
#define CARDS_DRAWN leaf_cards
#endif
uniform float flat_light = 0.75;  // how far every leaf's facing is turned towards the sky: painted, not modelled
global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather): darker, glossier
#include "res://shaders/gust.gdshaderinc"

varying float height;
varying vec3 tint;
varying float card;
varying float faces_up;
varying float in_autumn;          // how far autumn has turned these leaves (autumn.gdshaderinc)

#include "res://shaders/leaf_touch.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
#ifdef CROWN_PICTURE
#define CROWN_OWN(col) (col)
#else
#define CROWN_OWN(col) finish_lean(col, its_own)
#endif
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
uniform int touch = 0;   // a limited tree's touch on its leaves (leaf_touch.gdshaderinc); 0: none

// A crown in the wind: each clump of leaves trembles, and ripples run over them (tiles, seconds, light).
const float LEAF_PACE = 2.9;
const float RIPPLE_PACE = 1.9;
const float RIPPLE_CLOSE = 5.5;
const float RIPPLE_FAR = 0.016;
const float RIPPLE_LIGHT = 0.045;

void vertex() {
	float gives = 0.0;
	float hue = floor(UV2.y / AUTUMN_MARK);
	float beat = UV2.y - hue * AUTUMN_MARK;
	in_autumn = autumn_turned(hue, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, NORMAL.y);
	tint = autumn_leaf(COLOR.rgb, hue, beat, NORMAL.y, in_autumn);
	if (touch != 0) {
		tint = leaf_touch(touch, tint, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz, TIME);
	}
	lit_by = COLOR.a;
	float blows = wind;
	if (sway > 0.0) {
		// (the tree stands still: in a breeze and in a gust it is its leaves that move, below. Owner, 11 and 30 Dec)
		blows = wind + gust_here(MODEL_MATRIX[3].xz).x;
	}
	card = UV2.x < 0.0 ? 1.0 : 0.0;   // (a clump; the plain shape under them has none)
	faces_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (card > 0.5) {
		// A card is trimmed to what the farm's view can see of it (LeafCull). Its shadow is thrown towards the sun, which
		// sees other parts, and where only a share of the cards is drawn, the one that hid it may be gone: there its
		// first strip is the whole card again, and its other strips fold away.
		vec3 strip = strip_on_card(UV, IN_SHADOW_PASS || CARDS_DRAWN < 1.0);
		UV = strip.xy;
		// A clump faces the eye, however its tree or hedge is turned: its size is in its second UV (the view's
		// own right and up, in the model's space, at the model's own scale).
		float hangs = step(1.5, beat);   // (a willow's falling leaves: long, and all hanging the same way)
		float turn = fract(beat) * 6.2832 * (1.0 - hangs);
		// A weak phone draws a share of the clumps (picked by each one's own number, scattered so the share is
		// even over a crown), each kept one a little wider (by the fourth root of the share), so the crown keeps
		// its look in fewer cards with less leaf to fill; the rest fold to a point and draw nothing.
		float kept = step(fract(beat * CARD_PICK + 0.17), CARDS_DRAWN) / sqrt(sqrt(max(CARDS_DRAWN, LEAST_CARDS))) * (1.0 - strip.z);
		vec2 corner = (UV - vec2(0.5)) * -UV2.x * kept * mix(vec2(1.0), hang_shape, hangs);
		if (sway > 0.0 && kept > 0.0) {   // (a clump folded away has no wind to work out)
			// The leaves rustle: each clump trembles about its middle on its own beat, more as a breath of wind
			// passes over it (the breath crosses the crown, so the rustle runs through the leaves), and a
			// hanging one swings at its foot.
			float own_beat = beat * beat_spread + MODEL_MATRIX[3].x;
			float breath = 0.35 + 0.65 * smoothstep(-0.2, 0.9, sin(TIME * 0.9 - (MODEL_MATRIX[3].x + VERTEX.x) * breath_wave.x
				- VERTEX.z * breath_wave.y));
			float tremble = (sin(TIME * LEAF_PACE + own_beat) + 0.5 * sin(TIME * LEAF_PACE * 1.7 + own_beat * 1.7)) * flutter
				* (0.5 + blows) * breath;
			turn += tremble * (1.0 - hangs);
			// ..and gives a little before each ripple that runs over the crown the way the wind blows, then comes back.
			vec2 on_farm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
			float ripple = sin(TIME * RIPPLE_PACE - dot(on_farm, GUST_WAY) * RIPPLE_CLOSE + VERTEX.y * 2.0 + beat * 0.5);   // (neighbours go nearly together)
			gives = ripple * breath * (0.35 + blows);
			corner.x += tremble * hangs * (0.5 - UV.y) * -UV2.x * kept * swing;
		}
		corner = vec2(corner.x * cos(turn) - corner.y * sin(turn), corner.x * sin(turn) + corner.y * cos(turn));
		corner += vec2(gives, gives * -0.4) * RIPPLE_FAR * kept;
		lit_by += gives * RIPPLE_LIGHT;
		VERTEX += (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	}
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec4 leaf = texture(clump, UV, LEAF_SHARPEN);   // (a little sharper than the distance asks: crisp leaves)
	if (card > 0.5 && leaf.a < cut) {
		discard;
	}
	float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
	float lit = lit_by + (leaf.r - leaf_mid) * leaf_edge * card;
	vec3 tone = leaf_tone_turned(tint, lit, in_autumn);
	ALBEDO = CROWN_OWN(albedo * tone) * ao * mix(1.0, mix(leaf_dark, 1.0, leaf.r), card);
	ALBEDO = leaf_rich(ALBEDO, mix(vivid, AUTUMN_VIVID, in_autumn));
#ifdef CROWN_PICTURE
	// (taken once for a weak phone's picture of this crown: its own leaves alone, what changes comes on the card)
#else
	ALBEDO = mix(ALBEDO, crown_ripened(ALBEDO, lit, ripe_from, ripe_len), mix(1.0, AUTUMN_RIPENS, in_autumn));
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
#endif
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

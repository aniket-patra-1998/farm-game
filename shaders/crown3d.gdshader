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
uniform float leaf_dark = 0.8;   // the clump's darkest leaves, of its lightest
// A crown is three tones of its leaf colour (the vertex colour; its alpha is how lit that clump is): full sun
// leans to warm yellow, shade to cool blue, and a leaf's own lightness moves the line between them, so the tones
// meet along leaf edges.
uniform float pale = 0.14;          // the middle tone: the leaf's colour, this far to white
uniform vec3 sun_tint = vec3(1.06, 1.08, 0.76);   // full sun: the middle tone paler still, and warmer by this
uniform float sun_mix = 0.3;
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
	card = step(0.5, abs(UV2.x) * 1000.0);
	faces_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	if (UV2.x < 0.0) {
		// A clump faces the eye, however its tree or hedge is turned: its size is in its second UV (the view's
		// own right and up, in the model's space, at the model's own scale).
		float hangs = step(1.5, UV2.y);   // (a willow's falling leaves: long, and all hanging the same way)
		float turn = fract(UV2.y) * 6.2832 * (1.0 - hangs);
		vec2 corner = (UV - vec2(0.5)) * -UV2.x * mix(vec2(1.0), hang_shape, hangs);
		if (sway > 0.0) {
			// The leaves rustle: each clump trembles about its middle on its own beat, more as a breath of wind
			// passes over it (the breath crosses the crown, so the rustle runs through the leaves), and a
			// hanging one swings at its foot.
			float own_beat = UV2.y * 31.4 + MODEL_MATRIX[3].x;
			float breath = 0.35 + 0.65 * smoothstep(-0.2, 0.9, sin(TIME * 0.9 - (MODEL_MATRIX[3].x + VERTEX.x) * 2.4
				- VERTEX.z * 1.3));
			float tremble = (sin(TIME * 5.3 + own_beat) + 0.5 * sin(TIME * 8.7 + own_beat * 1.7)) * flutter
				* (0.5 + wind) * breath;
			turn += tremble * (1.0 - hangs);
			corner.x += tremble * hangs * (0.5 - UV.y) * -UV2.x * 1.5;
		}
		corner = vec2(corner.x * cos(turn) - corner.y * sin(turn), corner.x * sin(turn) + corner.y * cos(turn));
		VERTEX += (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	}
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

void fragment() {
	vec4 leaf = texture(clump, UV);
	if (card > 0.5 && leaf.a < cut) {
		discard;
	}
	float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
	float lit = lit_by + (leaf.r - 0.85) * leaf_edge * card;
	// (the tones are mixed in the light's own scale)
	vec3 leaf_col = mix(pow(max(tint, vec3(0.0)), vec3(curve)), vec3(1.0), pale);
	vec3 tone = mix(leaf_col * shade_tint, leaf_col, smoothstep(shade_edge.x, shade_edge.y, lit));
	tone = mix(tone, mix(leaf_col, vec3(1.0), sun_mix) * sun_tint, smoothstep(sun_edge.x, sun_edge.y, lit)) * depth * fresh;
	ALBEDO = finish_lean(albedo * tone, its_own) * ao * mix(1.0, mix(leaf_dark, 1.0, leaf.r), card);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	// (a clump's own facing, as built: its card may show either face. Only a crown's top holds snow, and there
	// it lies on a clump's upper leaves, so the crown is capped and not buried.)
	float up = (faces_up - snow_from) * 1.6;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(-0.3, 0.9, 0.3, 0.0)).xyz, flat_light));
	float snow_amt = snow_lying((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, up, 1.0);
	snow_amt *= mix(1.0, smoothstep(snow_leaf, snow_leaf + 0.08, leaf.r), card);
	ALBEDO = mix(ALBEDO * (1.0 - 0.22 * wetness), snow_colour(snow_amt, up), snow_amt);
	ROUGHNESS = mix(ROUGHNESS * (1.0 - 0.45 * wetness), 0.9, snow_amt);
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
}

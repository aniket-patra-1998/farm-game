shader_type spatial;
render_mode cull_disabled, unshaded;
// A palm's frond or a banana tree's leaf: a strip bent along its arch and seen from both sides, its leaflets cut out of a
// picture (art/textures/frond_leaves.png) drawn as the trees' clumps of leaves are, in the crown's own tones (owner, 26 Dec:
// beside the trees the palms "look pretty bad"; they had been left out when the crowns were made bold, 15 Dec). A tree's
// fronds are one draw. It bends with its tree in the wind and, on top of that, each frond bobs from its base on its own beat,
// its tip moving most, with a quick shiver in a wind. COLOR: its leaf colour and how lit it is there; UV.x: how far along
// its frond a point is (0 at the base, 1 at the tip), UV.y: the frond's own beat; UV2: its place in the picture (FrondMesh).

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness = 0.9;
uniform float specular = 0.15;
uniform float ground_ao = 0.32;   // how dark it gets where it nears the ground (as every painted part)
uniform float ao_reach = 0.22;
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform float cut = 0.5;
#include "res://shaders/leaf_tones.gdshaderinc"
const vec2 FROND_SHADE = vec2(0.36, 0.48);   // (its tones meet softer than a crown's: a frond is one long leaf)
const vec2 FROND_SUN = vec2(0.60, 0.74);
uniform float leaf_mid = 0.8;      // its picture's middle lightness
uniform float leaf_dark = 0.4;    // its darkest leaflets, of its lightest
uniform float ripe_from = -1000000.0;   // (its leaves follow the tree's crop as a crown's do)
uniform float ripe_len = 1.0;
#include "res://shaders/crown_ripe.gdshaderinc"
uniform float flat_light = 0.7;   // how far its light is evened out (1: every leaf lit as if facing up)
uniform float sway = 0.0;         // how far its tree bends, by height above its foot; 0: still
uniform float bob = 0.9;          // how far a frond's tip bobs, of the tree's bend a unit up
uniform float bob_pace = 2.2;     // ..and how fast (radians a second)
uniform float shiver = 0.25;      // a quicker shake on top, by the wind's strength
global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather)
#include "res://shaders/gust.gdshaderinc"

varying float height;
varying vec3 tint;
varying float lit_by;

#include "res://shaders/leaf_touch.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
uniform int touch = 0;   // a limited tree's touch on its leaves (leaf_touch.gdshaderinc); 0: none

const float FROND_BOBS = 2.2;      // how much more it bobs than its tree used to lean
const float FROND_STREAMS = 7.0;   // how far a gust carries a frond's tip, of its tree's sway

void vertex() {
	tint = COLOR.rgb;
	lit_by = COLOR.a;
	if (touch != 0) {
		tint = leaf_touch(touch, tint, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz, TIME);
	}
	if (sway > 0.0) {
		vec2 gust = gust_here(MODEL_MATRIX[3].xz);
		float blows = wind + gust.x * 0.6;
		float own = sin(TIME * bob_pace + UV.y * 6.2832) * bob + sin(TIME * bob_pace * 2.6 + UV.y * 12.0) * shiver * blows;
		VERTEX.y += own * FROND_BOBS * sway * (0.4 + blows) * UV.x * UV.x;
		// A gust streams its fronds out from their base the way it blows, each a little after the next; the trunk stands.
		vec3 way = vec3(GUST_WAY.x, 0.0, GUST_WAY.y) * gust.y * (0.8 + 0.2 * sin(TIME * 3.1 + UV.y * 9.0)) * sway * FROND_STREAMS * UV.x * UV.x;
		VERTEX += vec3(dot(MODEL_MATRIX[0].xyz, way), dot(MODEL_MATRIX[1].xyz, way), dot(MODEL_MATRIX[2].xyz, way))
			/ max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
	}
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
	vec4 leaf = texture(leaves, UV2, LEAF_SHARPEN);
	if (leaf.a < cut) {
		discard;
	}
	float lit = lit_by + (leaf.r - leaf_mid) * leaf_edge;
	vec3 tone = leaf_tone(tint, lit, FROND_SHADE, FROND_SUN);
	ALBEDO = finish_lean(albedo * tone, its_own) * ao * mix(leaf_dark, 1.0, leaf.r);
	ALBEDO = crown_ripened(leaf_rich(ALBEDO, vivid), lit, ripe_from, ripe_len);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	// Its tones are painted (FrondMesh), so the sun lights every leaf nearly alike, as a leafy crown.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, flat_light));
	float snow_amt = snow_lying((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, up, 1.0);
	ALBEDO = mix(ALBEDO * (1.0 - 0.22 * wetness), snow_colour_at(snow_amt, up, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz), snow_amt);
	ROUGHNESS = mix(ROUGHNESS * (1.0 - 0.45 * wetness), 0.9, snow_amt);
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

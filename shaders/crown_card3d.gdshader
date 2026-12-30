shader_type spatial;
// A tree's crown as one picture on one card (CrownPictures: the low level). The picture was taken from the crown
// itself (crown3d with CROWN_PICTURE), from where the farm's camera looks, and the camera never turns, so the card is
// the crown: hundreds of overlapping leaf cards become one. What changes comes on here: the tree's own lean of
// colour, its ripening, the light, the snow on its top, the wind.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform float ripe_from = -1000000.0;
uniform float ripe_len = 1.0;
uniform float cutoff = 0.5;
uniform float across = 1.0;        // crowns to a side of the picture
uniform float flat_light = 0.75;   // (crown3d's: how far the crown's facing is turned towards the sky)
uniform float round_at = 0.94;     // how much of the card's half the round of the crown fills
uniform float snow_from = 0.62;    // (crown3d's: how far up a crown must face before snow lies on it)
uniform float snow_rise = 1.6;
global uniform float wetness;
#include "res://shaders/gust.gdshaderinc"
const float LEAVES_STIR = 0.005;   // how far its leaves stir in the wind, of its own picture
const vec2 CLUMP_SIZES = vec2(1.5, 5.0);   // a clump of leaves is told from its crown: the picture this many sizes
                                           // smaller, against this many
const float SNOW_RAGGED = 2.2;     // how far the clumps break the line the snow lies to
const float SNOW_LEAFY = 1.6;      // how much of the leaves' own light and shade shows on the snow over them

#include "res://shaders/crown_ripe.gdshaderinc"
#include "res://shaders/autumn.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"

varying vec2 on_card;   // -1..1 across the card and up it
varying float its_own;
varying float blows;
varying float in_autumn;   // how far autumn has turned it (COLOR.b: whether it turns at all)

void vertex() {
	// (all four corners stand at the crown's middle; UV2 is how far out each goes, across and up the view)
	vec2 corner = UV2;
	in_autumn = COLOR.b * autumn;
	on_card = COLOR.rg * 2.0 - 1.0;
	vec3 root = MODEL_MATRIX[3].xyz;
	blows = wind + gust_here(root.xz).x;
	VERTEX += (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	its_own = finish_own(root);
}

void fragment() {
	// (its leaves stir, in ripples over the crown; the tree itself stands still, as crown3d's)
	vec2 stirs = vec2(sin(TIME * 2.9 + on_card.y * 9.0 + on_card.x * 5.0), cos(TIME * 2.3 + on_card.x * 8.0));
	vec4 leaf = texture(picture, UV + stirs * LEAVES_STIR * (0.4 + blows) / across);
	if (leaf.a < cutoff) {
		discard;
	}
	// The crown's own roundness: what it faces here.
	vec2 on = on_card / round_at;
	vec3 facing = normalize(vec3(on, sqrt(max(1.0 - dot(on, on), 0.05))));
	float rise = (INV_VIEW_MATRIX * vec4(facing, 0.0)).y;
	vec3 col = finish_lean(leaf.rgb / leaf.a, its_own);
	col = mix(col, crown_ripened(col, rise, ripe_from, ripe_len), mix(1.0, AUTUMN_RIPENS, in_autumn)) * (1.0 - 0.22 * wetness);
	if (snow_cover > 0.001) {
		vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec4 clump = textureLod(picture, UV, CLUMP_SIZES.x);
		vec4 crown = textureLod(picture, UV, CLUMP_SIZES.y);
		float stands = dot(clump.rgb / max(clump.a, 0.1) - crown.rgb / max(crown.a, 0.1), vec3(0.333));
		float snow = snow_lying(at, (rise + stands * SNOW_RAGGED - snow_from) * snow_rise, 1.0);
		float shaded = clamp(1.0 + dot(leaf.rgb / leaf.a - crown.rgb / max(crown.a, 0.1), vec3(0.333)) * SNOW_LEAFY, 0.8, 1.0);
		col = mix(col, snow_colour_at(snow, rise, at) * shaded, snow);
	}
	vec3 n = normalize(mix(facing, (VIEW_MATRIX * vec4(-0.3, 0.9, 0.3, 0.0)).xyz, flat_light));
	ALBEDO = easy_hazed(col * (easy_finish(INV_VIEW_MATRIX, n) + finish_night(INV_VIEW_MATRIX, VERTEX, n)),
		INV_VIEW_MATRIX, VERTEX);
}

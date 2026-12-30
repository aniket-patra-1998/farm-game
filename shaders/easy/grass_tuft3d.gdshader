shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded;
// A soft tuft of grass (Ground3D's tufts, 11 Dec): a cut-out card standing on its foot and turned to the eye. It is
// the colour of the painted grass under it (the lawn's or the meadow's painting, shade, wear and season with it),
// in three tones as a tree's crown: cool at its foot, the grass's own green, warm at its tips. Its blades tremble
// in the wind; its instance colour is its clump's own shade; snow whitens its tips.
uniform sampler2D tuft : source_color, filter_linear_mipmap, repeat_disable;   // art/textures/grass_tuft.png
uniform sampler2D lawn : source_color, filter_linear, repeat_disable;
uniform vec4 lawn_rect = vec4(0.0);      // where the lawn's painting lies (tiles); no size: none yet
uniform sampler2D meadow : source_color, filter_linear, repeat_disable;
uniform vec4 meadow_rect = vec4(0.0);
uniform vec3 plain : source_color = vec3(0.44, 0.58, 0.29);   // its colour with no painting to read
uniform vec2 size = vec2(0.22, 0.2);     // a tuft at its own scale 1, across and tall (tiles): fine (owner, 12 Dec)
uniform vec3 foot_tone = vec3(0.6, 0.72, 0.78);
uniform vec3 tip_tone = vec3(0.98, 1.0, 0.86);
uniform float flutter = 0.05;
uniform float unpulled = 1.0;  // all of it: 0 is gone into the ground (Overgrowth: grass pulled up)
uniform bool feet_in_mesh = false;   // many tufts in one mesh (Tufts: a decoration's grass): each card's four corners
                                     // sit at its foot, and its size (of a lawn tuft) rides in UV2.x
#include "res://shaders/gust.gdshaderinc"
const float TUFT_LEANS = 1.1;     // how far a gust lays a tuft over, of its flutter
global uniform float snow_cover;
global uniform float farm_span;   // the farm's side in tiles: snow thins past it (as the ground's)
global uniform float snow_ground;   // the share of the lying snow the ground keeps (data/weather.json snow.budget)
global uniform float snow_around;   // ..past the farm's edge, of that
global uniform float snow_edge_fade;   // ..fading over this many tiles
global uniform float grass_tufts;   // the share of tufts drawn (Quality `grass_tufts`): fewer on a weak phone
const float TUFT_PICK = 13.7;      // scatters each tuft's own number before a share of them is picked
varying vec3 base;
varying float up;
varying float mirrored;
varying float snow_here;   // the share of the snow at its foot: thinner past the farm's edge

void vertex() {
	vec3 foot = feet_in_mesh ? VERTEX : vec3(0.0);
	vec3 at = (MODEL_MATRIX * vec4(foot, 1.0)).xyz;
	base = plain;
	vec2 beyond = max(max(-at.xz, at.xz - vec2(farm_span)), vec2(0.0));
	snow_here = farm_span > 0.0 ? mix(1.0, snow_around, smoothstep(0.0, snow_edge_fade, length(beyond))) : 1.0;
	vec2 luv = (at.xz - lawn_rect.xy) / max(lawn_rect.zw, vec2(0.001));
	vec2 muv = (at.xz - meadow_rect.xy) / max(meadow_rect.zw, vec2(0.001));
	if (lawn_rect.z > 0.0 && luv.x > 0.0 && luv.y > 0.0 && luv.x < 1.0 && luv.y < 1.0) {
		base = textureLod(lawn, luv, 0.0).rgb;
	} else if (meadow_rect.z > 0.0 && muv.x > 0.0 && muv.y > 0.0 && muv.x < 1.0 && muv.y < 1.0) {
		base = textureLod(meadow, muv, 0.0).rgb;
	}
	base *= COLOR.rgb;
	up = 1.0 - UV.y;
	// (no two alike: some face the other way, some stand taller)
	float own = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float beat = TIME * 4.1 + own * 31.0;
	float breath = 0.4 + 0.6 * smoothstep(-0.2, 0.9, sin(TIME * 0.9 - at.x * 2.4 - at.z * 1.3));
	mirrored = step(own, 0.5);
	// (a weak phone draws a share of them, picked by each one's own number; the rest fold to a point and draw nothing)
	float drawn = step(fract(own * TUFT_PICK + 0.31), grass_tufts);
	vec2 corner = vec2((UV.x - 0.5) * size.x, up * size.y * (0.8 + 0.45 * fract(own * 7.0))) * drawn * unpulled
		* (feet_in_mesh ? UV2.x / max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001) : 1.0);
	// (turned to the eye through the model's own matrix, a card is sized twice by the thing's scale: a decoration
	// fitted to its tile keeps its tufts the lawn's size)
	vec2 blown = gust_here(at.xz) + vec2(0.0, tap_here(at.xz) * 0.4);   // (it lies down before a gust, across the view, and shivers in it)
	corner.x += (sin(beat) * flutter * (0.5 + wind + blown.x * 0.5) * breath + blown.y * flutter * TUFT_LEANS) * up * up;
	// (turned to the eye at its own scale: each one's size, Ground3D `_tile_tufts`, makes no two alike)
	VERTEX = foot + (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);   // (lit as the grass it stands on)
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec4 t = texture(tuft, vec2(mix(UV.x, 1.0 - UV.x, mirrored), UV.y));
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;   // (lit as the grass it stands on, whichever face shows)
	if (t.a < 0.5) {
		discard;
	}
	float lit = up + (t.r - 0.55) * 0.35;
	vec3 col = mix(base * foot_tone, base * 0.86, smoothstep(0.16, 0.26, lit));
	col = mix(col, base * tip_tone, smoothstep(0.5, 0.6, lit));
	ALBEDO = mix(col, vec3(0.93, 0.95, 0.98), snow_cover * snow_ground * snow_here * smoothstep(0.35, 0.7, lit));
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

shader_type spatial;
// A crop or a flower painted as a flat picture (PaintedCrops, PaintedBloom): a card facing the camera, which never turns, so the card is the
// plant. The picture's tones are its shading: the sun lights the whole card alike (as crown3d does a tree's crown),
// so it still dims at night and darkens in rain. It bends in the wind from its foot, and a withered crop is the
// ripe picture gone dry and sunk.
render_mode cull_disabled, shadows_disabled, unshaded;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 card = vec2(1.3, 1.0);   // the card's size, in tiles
uniform bool feet_in_mesh = false;    // many cards in one mesh (PaintedBloom.add: a decoration's flowers): each card's
                                      // corners sit at its flower's foot and are turned to the eye here, so a turned
                                      // decoration still shows them; its size (of `card`) rides in UV2.x
uniform vec2 foot_at = vec2(0.0);     // ..and where the card's middle is from the flower's foot (tiles, at size 1)
uniform float snow_dust = 0.0;       // how much a dusting of snow shows: 0 for a crop on plowed land (owner, 14 Dec), 1 for flowers
uniform float cutoff = 0.5;
uniform float depth = 0.6;        // how much of the picture's colour shows in full sun (crown3d's `depth`, 0.56)
uniform float vivid = 0.94;       // its colours' strength, of the painted ones (1: as painted). Shown at 1.2 the
                                  // crops and flowers outshone everything else on the farm (owner, 2 Dec)
uniform vec3 dry : source_color = vec3(0.60, 0.48, 0.26);   // a withered plant (CropModels.DRY)
uniform float droop = 0.16;       // how much lower a withered plot stands
uniform float rich_size = 1.08;   // a fertilised plot's size, of an ordinary one's
uniform float sway = 0.05;        // how far the top of a card leans in the wind, in tiles (0.018 was too little to
                                  // see at the playing zoom: 6 Dec)
uniform float gust_share = 0.6;   // of that lean, how much is the gust rolling across the field (the rest: each
                                  // plant's own flutter)
uniform float dried = 0.0;        // 1: the whole picture is withered (a card on its own: a flower; a plot says so itself)
#include "res://shaders/gust.gdshaderinc"
const float STEM_GIVES = 0.25;   // how much of the old lean its stem keeps: the leaves do the moving
const float LEAF_STIRS = 0.0045; // how far its leaves stir, of the picture
varying float stirs;
varying float beat;
const float GUST_LAYS = 0.9;   // how far a gust leans a crop before it, of its sway
global uniform float wetness;

#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"

varying vec2 pic;         // where on the picture this point is: its UV, or within the picture's top alone (a head)
varying float withered;   // 0 a living plot .. 1 a withered one
varying float gold;       // 0..1: how far this crop is mastered: a golden cast
varying float its_own;    // a number of this plot's own (finish_own): two plots of a kind differ a little, as trees do

void vertex() {
	vec3 flower_foot = vec3(0.0);
	pic = UV;
	vec2 from_foot = foot_at;
	if (feet_in_mesh) {   // the card's corner, as a lone card's quad has it
		flower_foot = VERTEX;
		VERTEX = vec3((UV.x - 0.5) * card.x, (0.5 - UV.y) * card.y, 0.0);
		if (UV2.y > 0.0) {
			// A flower's head alone (PaintedBloom.add_head: one set on something): the picture's top UV2.y share,
			// its foot where the flower was placed; no stem or soil under it.
			pic = vec2(UV.x, UV.y * UV2.y);
			VERTEX.y = -0.5 * card.y + (1.0 - UV.y) * UV2.y * card.y;
			from_foot = vec2(0.0, 0.5 * card.y);
		}
	}
	withered = max(INSTANCE_CUSTOM.r, dried);
	gold = INSTANCE_CUSTOM.b;
	its_own = finish_own((MODEL_MATRIX * vec4(flower_foot, 1.0)).xyz);
	float foot = -0.5 * card.y;
	float up = (VERTEX.y - foot) / card.y;   // 0 at the card's foot .. 1 at its top
	float size = mix(1.0, rich_size, INSTANCE_CUSTOM.g);
	VERTEX.x *= size;
	VERTEX.y = foot + (VERTEX.y - foot) * size * (1.0 - droop * withered);
	vec3 root = (MODEL_MATRIX * vec4(flower_foot, 1.0)).xyz;   // this plot's own place: each sways on its own beat
	// A breeze rolls across the field (its phase follows the ground, so neighbours lean one after another, as wind
	// moves through wheat), with each plant's own flutter on it; calm air leaves a little of both.
	float roll = 0.5 + 0.5 * sin(TIME * 0.8 - (root.x + root.z) * 0.45);
	float flutter = sin(TIME * 1.9 + root.x * 1.3 + root.z * 0.9);
	float lean = mix(flutter, roll, gust_share);
	vec2 gust = gust_here(root.xz);
	VERTEX.x += ((lean * (0.3 + wind) + gust.y * GUST_LAYS) * STEM_GIVES + tap_here(root.xz)) * up * up * sway * (1.0 - 0.6 * withered);
	stirs = (0.35 + wind + gust.x) * (1.0 - 0.6 * withered);
	beat = root.x * 1.3 + root.z * 0.9;
	if (feet_in_mesh) {
		// Turned to the eye through the model's own matrix (which sizes it twice by the model's scale: undone).
		vec2 corner = (VERTEX.xy + from_foot) * UV2.x;
		VERTEX = flower_foot + (vec4(corner, 0.0, 0.0) * MODELVIEW_MATRIX).xyz
			/ max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
		NORMAL = normalize((vec4(0.0, 0.0, 1.0, 0.0) * MODELVIEW_MATRIX).xyz);
	}
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	// Its leaves stir each on their own, more towards the top, in ripples that run the way the wind blows; its stem stands.
	float high = clamp(1.0 - pic.y, 0.0, 1.0);
	float run = TIME * 2.1 - pic.x * 9.0 - beat;
	vec2 leaf = vec2(sin(run + pic.y * 17.0) + 0.6 * sin(run * 1.6 + pic.x * 31.0), 0.5 * cos(run * 1.2 + pic.x * 23.0 + pic.y * 9.0));
	vec4 paint = texture(picture, pic + leaf * LEAF_STIRS * stirs * high);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	vec3 col = paint.rgb;
	col = max(mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, vivid), vec3(0.0));
	col = mix(col, dry * (0.45 + 0.9 * dot(col, vec3(0.3, 0.55, 0.15))), withered);
	col = mix(col, col * vec3(1.14, 1.05, 0.78), 0.5 * gold);
	ALBEDO = finish_lean(col, its_own) * depth * (1.0 - 0.2 * wetness);
	// A dusting of snow in winter: on the picture's lit tops (its tones are its shading), in the ground's patches,
	// never more than half: a crop under snow still reads as the crop.
	float dust = snow_lying((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 1.0, 0.0) * smoothstep(0.12, 0.45, dot(col, vec3(0.3, 0.55, 0.15)));
	ALBEDO = mix(ALBEDO, SNOW_LIT * 0.8, 0.55 * dust * snow_dust);
	NORMAL = normalize((VIEW_MATRIX * vec4(-0.3, 0.9, 0.3, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

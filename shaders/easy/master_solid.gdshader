shader_type spatial;
render_mode unshaded;
// The master material every asset made as a file draws with (docs/ASSETS.md §3, docs/ART_BIBLE.md "Light"):
// its colour from its vertex colours (painted light baked in by the builder) times an optional palette or
// texture; the finish every solid thing shares (finish.gdshaderinc: sun and shade, painted); a darker silhouette
// edge; contact shade near the ground; and the weather and night every surface shares (the global values).

uniform vec3 albedo : source_color = vec3(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform float roughness = 0.9;
uniform float specular = 0.15;
uniform float ground_ao = 0.28;   // how dark it gets where it meets the ground
uniform float ao_reach = 0.22;    // and how far up that shade fades (world units)
uniform float edge = 0.35;        // how dark the silhouette edge goes
uniform float sway = 0.0;         // bends in the wind by height (foliage parts); 0: still
// What each part's vertex alpha carries, for a model merged into one surface of mixed finishes:
// 0 nothing; 1 its shine (ModelKit.paint); 2 its surface pattern and ground shade (ModelKit.wall_pack).
uniform int alpha_holds = 0;
uniform float snow_keep = 1.0;    // how much of the snow it keeps (an animal: none, AssetRegistry.NAMED)
global uniform float wetness;
#include "res://shaders/gust.gdshaderinc"

#include "res://shaders/surface_patterns.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"
// A limited animal's coat touch (CoatTouch): 0 for everything else, which then pays nothing for it.
uniform int touch = 0;
uniform vec3 touch_colour = vec3(0.0);   // the coat's own colour (what a star fades into), as the file's colours are
#include "res://shaders/coat_touch.gdshaderinc"
// A breeding animal's coat (CoatLook): off for everything else, which then pays one comparison.
#include "res://shaders/coat_pattern.gdshaderinc"
#include "res://shaders/coat_hair.gdshaderinc"

// An animal's fine coat (AssetRegistry.NAMED; docs/ASSETS.md): hair, wool or feathers drawn over its painted colour
// from one small tile, where the animal was built with it (CUSTOM0: how far back, how high, how far to the side, all
// in its heights; and how much the point faces sideways), so it stays on the skin as the animal moves. The tile's
// smaller copies are plain grey: far off there is no coat to flicker. Off for everything else.
uniform vec4 weave = vec4(0.0);        // which channel of the tile; repeats a height (0: none)
uniform float weave_deep = 0.5;        // how strongly it lightens and darkens
uniform sampler2D coat_grain : filter_linear_mipmap, repeat_enable, hint_default_black;   // art/textures/coat_grain.png
const vec2 WEAVE_LIES = vec2(0.8, 0.6);   // on a flank the coat lies back and down, this much of each
const float WEAVE_SHARP = -0.7;           // the tile's smaller copies are taken this much later: crisp strands
const float WEAVE_FUZZ = 0.22;            // how much lighter a coat's outline is
const float WEAVE_PALE = 0.85;            // how much of the coat's shading a white one shows
varying vec4 weave_at;                 // where in the tile, from the side (xy) and from above (zw)
varying float weave_side;
varying float breeze;                  // how the wind leans the coat here (hair_lean)

varying float height;
varying vec3 local_pos;
varying vec3 local_normal;
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
varying vec3 world_pos;

#include "res://shaders/paint_true.gdshaderinc"

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	if (alpha_holds != 0) {
		COLOR.rgb = paint_true(COLOR.rgb);   // (a building's paint and walls; a coat keeps its own look)
	}
	if (touch != 0) {
		COLOR.rgb = coat_touch(touch, touch_colour, COLOR.rgb, UV, UV2, TIME);
	}
	if (weave.w > 0.0) {
		vec3 at = CUSTOM0.xyz * weave.w;
		weave_at = vec4(at.x * WEAVE_LIES.y + at.y * WEAVE_LIES.x, at.x * WEAVE_LIES.x - at.y * WEAVE_LIES.y, at.z, at.x - at.y);
		weave_side = CUSTOM0.w;
		breeze = hair_lean(MODEL_MATRIX[3].xyz, CUSTOM0.xyz, TIME);
		VERTEX += hair_moved(COLOR.a, breeze, NORMAL, mat3(MODEL_MATRIX));
	}
	if (sway > 0.0) {
		VERTEX += wind_bend(VERTEX.y, sway, MODEL_MATRIX, 1.0, TIME);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = world_pos.y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float snow_amt = snow_keep * snow_lying(world_pos, up, snow_hold(height));
	if (alpha_holds == 2) {
		// A patterned surface (walls, roofs, stone): the pattern and the shade at its foot ride in the alpha.
		int k = int(round(COLOR.a * 255.0));
		int style_k = k / 32;
		vec3 col = surface_pattern(albedo * COLOR.rgb, style_k, local_pos, local_normal, 1.0);
		col *= mix(0.9, 1.06, smoothstep(0.0, 1.3, height));   // (lighter towards the top, as the sky lights it)
		col *= mix(1.0 - float(k % 32) * 0.02, 1.0, smoothstep(0.0, 0.35, height));
		col = finish_painted(col, world_pos, its_own, height, FOOT_REACH_WALL);
		ALBEDO = mix(wet_colour(col, up, world_pos), snow_colour_at(snow_amt, up, world_pos), snow_amt);
		ROUGHNESS = mix((style_k == 5 ? 0.45 : 0.9) * (1.0 - 0.45 * wetness), 0.9, snow_amt);
		METALLIC = style_k == 5 ? 0.3 : 0.0;
		SPECULAR = style_k == 5 ? 0.35 : 0.08;
	} else {
		vec3 base = albedo * coat_dress(COLOR.rgb, UV, UV2);
		if (use_texture) {
			base *= texture(albedo_texture, UV).rgb;
		}
		if (weave.w > 0.0) {
			vec3 tile = mix(texture(coat_grain, weave_at.zw, WEAVE_SHARP).rgb,
					texture(coat_grain, weave_at.xy, WEAVE_SHARP).rgb, weave_side);
			float strand = dot(tile, weave.rgb) - 0.5;
			// (a pale coat is lined less darkly, or white reads as dirty)
			base *= 1.0 + strand * weave_deep * hair_coat(COLOR.a) * mix(1.0, WEAVE_PALE, smoothstep(0.5, 0.9, dot(base, vec3(0.333))))
					+ HAIR_SHEEN * breeze * hair_coat(COLOR.a);
		}
		base = finish_painted(base, world_pos, its_own, height, FOOT_REACH);
		float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
		float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		// (a coat is matte, and its outline catches the light in its hairs, where a hard thing's darkens)
		ALBEDO = base * ao * (weave.w > 0.0 ? mix(1.0 + WEAVE_FUZZ * hair_coat(COLOR.a), 1.0, smoothstep(0.0, 0.7, facing))
				: mix(1.0 - edge, 1.0, smoothstep(0.0, 0.5, facing)));
		// (wet hair goes dark, and holds no gloss as a roof does)
		float bare = weave.w > 0.0 ? 1.0 - hair_coat(COLOR.a) : 1.0;
		ALBEDO = mix(wet_colour(ALBEDO, up * bare, world_pos), snow_colour_at(snow_amt, up, world_pos), snow_amt);
		// (a part's own shine: the same curve as ModelKit.paint's)
		float rough = alpha_holds == 1 ? 1.0 - COLOR.a * 0.6 : roughness;
		ROUGHNESS = mix(rough * (1.0 - 0.45 * wetness * bare), 0.9, snow_amt);
		SPECULAR = alpha_holds == 1 ? 0.1 + COLOR.a * 0.4 : specular * bare;
		float shine = alpha_holds == 1 ? COLOR.a : (1.0 - roughness) / 0.6;
		if (shine >= GOLD_FROM) {   // (gold: metal, not paint: finish_gold)
			float calm = gold_calm(shine);
			ROUGHNESS = mix(mix(0.22, 0.74, calm), 0.9, snow_amt);
			SPECULAR = mix(0.9, 0.3, calm);
			EMISSION = finish_gold(albedo * COLOR.rgb, shine, facing, world_pos, its_own, dark, calm) * (1.0 - snow_amt);
			EMISSION *= gold_carved(INV_VIEW_MATRIX, NORMAL, calm * dark);
		}
	}
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

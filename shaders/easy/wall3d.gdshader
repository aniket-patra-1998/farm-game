shader_type spatial;
render_mode unshaded;
// Walls and roofs of the farm's buildings, in local object space so patterns stay put as buildings move:
// 0 boards (clapboard with shadowed laps), 1 logs, 2 stone, 3 plaster, 4 shingles (roofs), 5 corrugated
// metal, 6 planks (a barn's upright boards and battens). Every surface also darkens toward the ground (ambient occlusion), which is what makes a building
// look like it sits on the earth rather than floating over it.

uniform vec3 base_color : source_color = vec3(0.8, 0.3, 0.2);
uniform int style = 0;
uniform float scale = 1.0;      // pattern size: 1 is a board about a twelfth of a tile high
uniform float ground_ao = 0.45; // how dark the foot of the wall gets
uniform bool packed_in_alpha = false;  // each part's style and ground shade ride in its vertex alpha (ModelKit.wall_pack)

global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather): darker, glossier

varying vec3 local_pos;
varying vec3 local_normal;
varying float height;
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
varying vec3 world_pos;

#include "res://shaders/surface_patterns.gdshaderinc"
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"

varying vec3 tint;  // the part's colour when baked into a merged mesh (white if none)
varying float pack; // and its style and ground shade, when they ride in the vertex alpha

#include "res://shaders/paint_true.gdshaderinc"

void vertex() {
	tint = paint_true(COLOR.rgb);
	pack = COLOR.a;
	local_pos = VERTEX;
	local_normal = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = world_pos.y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec3 col = base_color * tint;
	int style_k = style;
	float ao_k = ground_ao;
	if (packed_in_alpha) {
		int k = int(round(pack * 255.0));
		style_k = k / 32;
		ao_k = float(k % 32) * 0.02;
	}
	col = surface_pattern(col, style_k, local_pos, local_normal, scale);
	// Lighter towards the top, as the sky lights it: a wall is never one flat colour.
	col *= mix(0.9, 1.06, smoothstep(0.0, 1.3, height));
	col *= mix(1.0 - ao_k, 1.0, smoothstep(0.0, 0.35, height));
	ALBEDO = finish_painted(col, world_pos, its_own, height, FOOT_REACH_WALL);
	ROUGHNESS = style_k == 5 ? 0.45 : 0.9;
	// Weather on the surface: wet things are darker and glossier; snow lies on what faces up.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float snow_amt = snow_lying(world_pos, up, snow_hold(height));
	ALBEDO = mix(wet_colour(ALBEDO, up, world_pos), snow_colour_at(snow_amt, up, world_pos), snow_amt);
	ROUGHNESS = mix(ROUGHNESS * (1.0 - 0.45 * wetness), 0.9, snow_amt);

	METALLIC = style_k == 5 ? 0.3 : 0.0;
	SPECULAR = style_k == 5 ? 0.35 : 0.08;
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

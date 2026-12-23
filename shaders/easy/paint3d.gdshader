shader_type spatial;
render_mode unshaded;
// A plain painted surface (posts, trim, wheels, animals' coats...), matte unless `shine`. Like the walls
// (wall3d), it darkens toward the ground, so every part of every model meets the earth with contact shade
// instead of full brightness: what makes a thing look stood on the farm rather than pasted over it.

uniform vec3 albedo : source_color = vec3(0.8);
uniform float roughness = 1.0;
uniform float specular = 0.1;
uniform float ground_ao = 0.32;   // how dark a part gets where it touches the ground
uniform float ao_reach = 0.22;    // and how far up the shade fades out (world units)
uniform float edge = 0.4;         // how dark the silhouette edge goes
uniform bool shine_in_alpha = false;  // each part's shine rides in its vertex alpha (a skinned animal: one surface, mixed finishes)
uniform float sway = 0.0;         // bends in the wind by height above its foot (trees, scarecrows); 0: still
global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather): darker, glossier
global uniform float wind;        // the weather's wind, set once for everything (Farm3D)

varying float height;
varying float its_own;       // a number of this thing's own (finish_own): two of a kind differ a little
varying vec3 world_pos;
uniform float edge_rim = 1.0;     // how much of the sun-side edge light it takes (ModelKit.machine: little)
uniform float snow_keep = 1.0;    // how much of the snow a part keeps (ModelKit.machine: a vehicle's paint, little)
uniform float patches = 1.0;      // how much of the brushy light and dark patches (a machine's paint: little)
#define FINISH_RIM edge_rim
#define FINISH_PATCHES patches
#include "res://shaders/finish.gdshaderinc"
#include "res://shaders/snow.gdshaderinc"
#include "res://shaders/wet.gdshaderinc"

varying vec3 tint;  // the part's colour when baked into a merged mesh (white if none)
varying float shine_v;

void vertex() {
	tint = COLOR.rgb;
	shine_v = COLOR.a;
	if (sway > 0.0) {
		// Bends from the foot: the higher, the more; each thing on its own beat (from where it stands).
		vec3 root = MODEL_MATRIX[3].xyz;   // this instance's own foot: a MultiMesh's pieces each sway on their own beat
		float beat = TIME * 1.4 + root.x * 1.7 + root.z * 1.1;
		float bend = max(VERTEX.y, 0.0) * max(VERTEX.y, 0.0) * sway * (0.4 + wind);
		VERTEX.x += sin(beat) * bend;
		VERTEX.z += cos(beat * 0.8) * bend * 0.6;
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = world_pos.y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	float ao = mix(1.0 - ground_ao, 1.0, smoothstep(0.0, ao_reach, height));
	ALBEDO = finish_painted(albedo * tint, world_pos, its_own, height, FOOT_REACH_LOW) * ao;
	ROUGHNESS = shine_in_alpha ? 1.0 - shine_v * 0.6 : roughness;   // (the same curve as ModelKit.paint's `shine`)
	SPECULAR = shine_in_alpha ? 0.1 + shine_v * 0.4 : specular;
	// Edges darken toward the silhouette: an inked outline without extra geometry, so shapes pop against the
	// ground the way FarmVille's did.
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO *= mix(1.0 - edge, 1.0, smoothstep(0.0, 0.5, facing));
	// Weather on the surface: wet things are darker and glossier; snow lies on what faces up.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float snow_amt = snow_keep * snow_lying(world_pos, up, snow_hold(height));
	ALBEDO = mix(wet_colour(ALBEDO, up, world_pos), snow_colour_at(snow_amt, up, world_pos), snow_amt);
	ROUGHNESS = mix(ROUGHNESS * (1.0 - 0.45 * wetness), 0.9, snow_amt);
	float shine = shine_in_alpha ? shine_v : (1.0 - roughness) / 0.6;
	if (shine >= GOLD_FROM) {   // (gold: metal, not paint)
		ROUGHNESS = mix(0.22, 0.9, snow_amt);
		SPECULAR = 0.9;
		EMISSION = finish_gold(albedo * tint, shine, facing, world_pos, its_own, dark) * (1.0 - snow_amt);
	}
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

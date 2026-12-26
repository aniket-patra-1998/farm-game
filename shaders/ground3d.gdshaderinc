const vec3 CONTACT_TINT = vec3(0.78, 0.72, 0.66);   // the trampled earth round a thing's foot: worn grass, browner
const float CONTACT = 0.7;                           // ..and how much of it shows
// The ground's grass, shared by ground3d.gdshader (lit per pixel) and ground3d_vertex.gdshader (lit per
// corner, the low quality level's: data/quality.json `ground_vertex_light`).
// Grass seen from above: patches of lighter and darker green at a few scales, a soft tile checker on the
// farm (FarmVille's grid you could read without lines), and a sunlit warmth. All procedural, in world
// space, so it never stretches or repeats visibly. The parts that never change (ground_common.gdshaderinc) are
// painted once into `baked`; per pixel the ground then reads that, adds a grain, the shade and wear of what
// stands on it, and rain or snow only when there is any.

uniform vec3 grass_light : source_color = vec3(0.33, 0.44, 0.22);
uniform vec3 grass_dark : source_color = vec3(0.22, 0.33, 0.14);
uniform vec3 dry : source_color = vec3(0.74, 0.74, 0.38);
uniform float checker = 0.035;  // how much alternate tiles differ; 0 for the meadow
uniform float dryness = 0.18;   // how much straw-coloured grass shows through
uniform float puddle_from = 0.68;   // how deep a hollow fills with a puddle (higher: fewer, smaller puddles)
uniform float wet_darken = 0.12;    // how much darker the ground is when wet
uniform vec3 puddle_sky : source_color = vec3(0.40, 0.48, 0.58);   // the cool sky a puddle holds
// The farm lawn (farm_n > 0, in tiles): mown in bands, with a lip of bare earth along its edge, so the farm
// reads as a place cut out of the countryside.
uniform float farm_n = 0.0;
uniform vec3 verge : source_color = vec3(0.50, 0.37, 0.22);
uniform float mow = 0.06;       // how much alternate bands differ
uniform float mow_width = 4.0;  // tiles across one mown band (the farm's lawn: stripes along the tile rows)
uniform float hue_drift = 0.0;  // how far big patches lean sunlit yellow-green or cool blue-green
uniform float blades = 0.0;     // how much the tiny light blade tips and dark gaps show
uniform float patchy = 0.0;     // the meadow: how strongly patches of lush and thin grass differ
uniform float bare_amount = 0.0; // the meadow: how much bare earth shows in worn patches (0 on the farm lawn)
uniform vec3 bare : source_color = vec3(0.47, 0.37, 0.22);
uniform vec3 cool : source_color = vec3(0.22, 0.45, 0.28); // damp hollows lean blue-green
uniform float hollows = 0.4;    // how much the damp hollows darken the grass (less on the farm's kept lawn)
// What stands on the farm (Ground3D): R darkens the grass round things that block the sky, G wears it to
// trodden straw and earth. shade_rect is the map's corner and size in tiles.
uniform sampler2D shade_map : filter_linear, repeat_disable;
uniform vec4 shade_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 worn : source_color = vec3(0.62, 0.58, 0.36);
uniform vec3 soil : source_color = vec3(0.56, 0.42, 0.26);   // the bare earth a building stands on
const float SOIL_FROM = 0.62;   // wear past this shows soil (a building's own tiles wear 0.9, an animal's 0.55)..
const float SOIL_FULL = 0.8;    // ..and past this nothing else
uniform float shade_strength = 0.42;

// The meadow's own: the woods (Ground3D paints where the trees are into forest_map, in tiles from forest_rect's
// corner) get a forest floor, and the ground just outside the farm's raised edge is shaded where it meets it.
uniform float forest_amount = 0.0;
uniform sampler2D forest_map : filter_linear, repeat_disable;
uniform vec4 forest_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 forest_dark : source_color = vec3(0.13, 0.23, 0.10);
uniform vec3 forest_moss : source_color = vec3(0.22, 0.36, 0.14);
uniform vec3 litter : source_color = vec3(0.42, 0.28, 0.13);
uniform float edge_n = 0.0;     // the meadow: the farm's size in tiles (0: none), for the contact shade at its edge

global uniform float wetness;     // 0..1: how wet everything is (SurfaceWeather): darker, glossier
global uniform float rain;        // 0..1: how hard it rains now (SurfaceWeather): rings in the puddles
const float PUDDLE_MIRROR = 1.3;  // how bright the sky in a puddle, of puddle_sky
const float PUDDLE_HOLDS = 0.92;  // how much of a puddle is that sky (the rest the ground under it)
global uniform float snow_cover;  // 0..1: how much snow lies on what faces up (SurfaceWeather)

// The still look painted once into a texture (Ground3D.bake), its colour; bake_rect is the
// texture's corner and size in tiles. Off (and the look worked out live) until the bake is ready.
uniform bool use_bake = false;
uniform bool shade_baked = false;   // the painting carries the shade and wear too (the farm lawn's: Ground3D.bake)
uniform sampler2D baked : source_color, filter_linear_mipmap, repeat_disable;   // (the meadow's has mipmaps)
uniform vec4 bake_rect = vec4(0.0, 0.0, 1.0, 1.0);
// A fine grain of blade marks over the painted lawn (Ground3D), one texture read a pixel: off on a weak phone
// (Quality `ground_grain`).
uniform sampler2D grain : filter_linear_mipmap, repeat_enable, hint_default_white;   // art/textures/grass_grain.png
const float GRAIN_MARKS = 0.55;
global uniform float ground_grain;
const float GRAIN = 0.1;   // the live grain over the baked look

varying vec3 world_pos;

global uniform float farm_span;   // the farm's side in tiles (Ground3D): snow thins past it
global uniform float snow_ground;   // the share of the lying snow the ground keeps (data/weather.json snow.budget)
global uniform float snow_around;   // ..past the farm's edge, of that
global uniform float snow_edge_fade;   // ..fading over this many tiles
#include "res://shaders/ground_common.gdshaderinc"
#include "res://shaders/rain_rings.gdshaderinc"

const float GROUND_DUST = 2.4;   // how fast the lawn's grains whiten as snow lies
// How much of the ground's snow lies at `xz` (tiles): all of it on the farm, thinning past its edge (the owner,
// 14 Dec: the same snow on the land around the farm looked bad).
float ground_snow_share(vec2 xz) {
	if (farm_span <= 0.0) {
		return 1.0;
	}
	vec2 beyond = max(max(-xz, xz - vec2(farm_span)), vec2(0.0));
	return mix(1.0, snow_around, smoothstep(0.0, snow_edge_fade, length(beyond)));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://shaders/soft_light.gdshaderinc"
void fragment() {
	vec2 p = world_pos.xz;
	vec3 col;
	float fine;
	vec2 buv = (p - bake_rect.xy) / bake_rect.zw;
	bool painted = use_bake && buv.x > 0.0 && buv.y > 0.0 && buv.x < 1.0 && buv.y < 1.0;
	if (painted) {
		// The still look, painted once (Ground3D's bake), with a crisp grain on top that the texture is too
		// coarse to hold up close.
		col = texture(baked, buv).rgb;
		fine = noise(p * 7.3);
		col *= 1.0 + GRAIN * (fine - 0.5);
		// (11 Dec trial: blade marks the painting is too coarse to hold, so the lawn is crisp close up)
		if (ground_grain > 0.5) {
			col *= 1.0 + GRAIN_MARKS * (texture(grain, p * 0.35).r - 0.5);
		}
	} else {
		col = ground_static(p, fine);
	}
	vec2 suv = (p - shade_rect.xy) / shade_rect.zw;
	if (!(painted && shade_baked) && suv.x > 0.0 && suv.y > 0.0 && suv.x < 1.0 && suv.y < 1.0) {
		vec2 sw = texture(shade_map, suv).rg;
		if (sw.g > 0.004) {
			// Wear comes in ragged, so it reads as trodden ground and not a painted stain.
			float ragged = smoothstep(0.2, 0.8, sw.g * (0.6 + 0.8 * fbm(p * 1.7 + 3.0)));
			col = mix(col, worn * (0.9 + 0.2 * fine), ragged * 0.75);
			// Where it is worn right through (under and hard against a building: its plot was cleared to build
			// on), the bare soil shows, ragged at its edge, with the straw as its fringe.
			float cleared = smoothstep(SOIL_FROM, SOIL_FULL, sw.g * (0.85 + 0.3 * fbm(p * 2.3 + 7.0)));
			col = mix(col, soil * (0.9 + 0.2 * fine), cleared);
		}
		// Where a thing meets the grass the ground is trampled to darker earth, a ragged ring in the shade's falloff
		// (owner's pick B, 12 Dec: things stood on the grass, not in it).
		float ring = smoothstep(0.05, 0.22, sw.r) * (1.0 - smoothstep(0.45, 0.8, sw.r));
		ring *= smoothstep(0.35, 0.65, fbm(p * 3.1 + 11.0) + 0.25);
		col = mix(col, worn * CONTACT_TINT * (0.82 + 0.2 * fine), ring * CONTACT);
		col *= 1.0 - shade_strength * sw.r;
	}
	// Rain darkens the ground and leaves puddles in the hollows; snow settles in patches first, then everywhere.
	// (Worked out only when it is wet or snowy: on a dry day the ground costs no noise for them.)
	float puddle = 0.0;
	float snowy = 0.0;
	if (wetness > 0.001) {
		// A puddle reads as water, not a stain: it holds the sky's cool light and, while it rains, the rings of
		// the drops, inside a darker rim of wet earth; the ground around is only a little darker.
		float hollow = fbm(p * 0.8 + 41.0);
		puddle = smoothstep(puddle_from, puddle_from + 0.06, hollow) * wetness;
		float rim = smoothstep(puddle_from - 0.07, puddle_from, hollow) * wetness - puddle;
		col *= 1.0 - wet_darken * wetness - 0.3 * rim;
		// (the rain surfaces sheet's B, owner 15 Dec: a puddle nearly mirrors the sky, broken by crisp bright rings)
		vec3 held = puddle_sky * PUDDLE_MIRROR * (0.85 + 0.2 * fine);
		if (rain > 0.01 && puddle > 0.0) {   // (only in a puddle: nine cells of rings a pixel)
			float r = smoothstep(0.25, 0.6, clamp(rings(p * 5.0, TIME), 0.0, 1.0));
			held = mix(held, vec3(0.95, 0.97, 1.0), r * rain);
		}
		col = mix(col, held, puddle * PUDDLE_HOLDS);
	}
	float cover = snow_cover * snow_ground * ground_snow_share(p);
	if (cover > 0.001) {
		// Powder (owner, 14 Dec): the finest grains of the whole lawn white, more as more falls, the grass showing
		// through between them; thick where the patches lie (where snow collects); each grain lit or in shade.
		float thick = smoothstep(0.0, 0.2, cover * 1.25 - (1.0 - fbm(p * 0.5 + 23.0)) * 0.4);
		float far;   // (grains a few pixels across at every zoom: powder_grain)
		float fine_grain = powder_grain(p, far);
		float dust = mix(step(1.0 - cover * GROUND_DUST, fine_grain), smoothstep(0.25, 0.75, cover * GROUND_DUST), far);
		snowy = max(dust * 0.9, thick);
		float lit = clamp((0.65 * noise(p * 13.0 + 5.0) + 0.35 * noise(p * 29.9 + 3.0)) * 1.4 - 0.15, 0.0, 1.0);
		lit = mix(lit, 0.7, far);
		vec3 snow = mix(vec3(0.78, 0.84, 0.94), vec3(0.98, 0.99, 1.0), lit)
			+ vec3(0.18) * step(0.975, noise(p * 47.0)) * (1.0 - far);
		col = mix(col, snow, snowy);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95 - 0.35 * wetness - 0.5 * puddle, 0.85, snowy);
	SPECULAR = 0.15 + 0.3 * puddle;
#ifndef EASY_LIGHT
	EMISSION += ALBEDO * soft_light(VIEW_MATRIX, NORMAL, VIEW, METALLIC, CAMERA_VISIBLE_LAYERS);
#else
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL), INV_VIEW_MATRIX, VERTEX);   // (EasyLight: the low level)
#endif
}

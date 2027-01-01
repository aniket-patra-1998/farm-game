// The finish every solid thing on the farm shares (docs/WORLD.md "One finish"; the owner's pick of 26 Nov, sheet
// option C): animals, buildings, decorations, fences and trees are lit and painted by the same rule, so they sit
// in one world.
//   Sun and shade (`light`): the sun's side is warm, the side turned from it is filled with cool sky light, and
//     there is less flat all-round light (`FINISH_AMBIENT`, set as AO by each shader), so a thing has a lit side
//     and a shaded one. Other lights (a lamp, a fire) light it plainly.
//   Painted (`finish_painted`): broad brushy patches of lighter and darker, each thing leaning a little warm or
//     cool of its own (two of a kind are never the same colour), darker towards its foot.
// A shader that includes this gets `light()` and calls `finish_painted` (or `finish_lean`, for leaves, which have
// a pattern of their own) on its colour, and sets `AO = FINISH_AMBIENT`.

// A shader may set how much of the warm sun-side edge light and of the brushy patches its things take (a machine's
// paint: little of either, or they read as a white glaze on every curve: owner, 12 Dec), by defining these
// before it includes this file.
#ifndef FINISH_RIM
#define FINISH_RIM 1.0
#endif
#ifndef FINISH_PATCHES
#define FINISH_PATCHES 1.0
#endif

#define FINISHED   // (soft_light.gdshaderinc: lit by the rule below)
global uniform float finish_grain;   // 0: no brushy patches (Quality `finish_grain`: they are worked out per pixel)
global uniform float dark;           // 0 by day .. 1 at night (gold's lustre, the night's lights)
global uniform sampler2D night_lights;   // the lights near the view at night (LightPools): a column each, its place
                                         // and reach above, its colour and whether it is a fire below
global uniform int night_light_count;    // how many of them (0 by day, and on a quality level without them)

const float FINISH_AMBIENT = 0.56;                    // how much of the all-round light is left (owner, 12 Dec:
                                                      // deeper shade, so things look solid, not washed)
const vec3 FINISH_SUN = vec3(1.16, 1.06, 0.9);        // the sun's light, a little warm (softer than it was: light
                                                      // colours went white)
const vec3 FINISH_SKY = vec3(0.044, 0.064, 0.156);    // the sky's cool light on a side turned from the sun
const vec3 FINISH_EDGE = vec3(0.27, 0.24, 0.18);      // a warm light edge on the sun's side (faint: stronger, it
                                                      // read as a white glaze on every curve)
const float FINISH_EDGE_SHARP = 3.0;
const float HELD_WHITE = 0.86;   // a painted white is drawn this much of itself, so it never glares in the sun..
const float PALE_FROM = 0.62;    // ..from this light a colour..
const float PALE_TO = 0.95;      // ..fully by this
const float FINISH_GLINT_WIDE = 8.0;                  // how wide the sun's shine is on a dull surface
const float FINISH_GLINT = 120.0;                     // ..and how much tighter on the glossiest
const vec3 PATCH_BROAD = vec3(2.2, 1.1, 2.2);         // a patch is about half a tile across, taller than wide
const float PATCH_FINE = 6.5;                         // ..with a finer grain in it
const float PATCH_BROAD_SHARE = 0.65;
const float PATCH_DARK = 0.86;
const float PATCH_LIGHT = 1.06;
const vec3 LEAN_WARM = vec3(1.035, 1.0, 0.95);        // what a thing's own number leans its colour between
const vec3 LEAN_COOL = vec3(0.96, 1.0, 1.045);
const float FOOT_DARK = 0.8;                          // how dark a thing is where it stands
const float FOOT_LIGHT = 1.05;                        // ..and how light above `reach`
const float FOOT_REACH = 0.55;                        // how far up the dark of its foot fades (tiles)
const float FOOT_REACH_WALL = 1.1;                    // ..on a wall or a roof, which stands taller
const float FOOT_REACH_LOW = 0.18;                    // ..on a thing built low (a fence, a decoration), which would
                                                      // else be dark all the way up

// A number of a thing's own, 0 to 1, from where it stands (`foot`: MODEL_MATRIX[3].xyz).
float finish_own(vec3 foot) {
	return fract(sin(dot(foot.xz, vec2(12.9898, 78.233))) * 43758.5453);
}

#include "res://shaders/value_noise.gdshaderinc"
float finish_noise(vec3 p) {
	return value_noise_3(p);
}

// `col` leaning warm or cool by the thing's own number.
vec3 finish_lean(vec3 col, float number) {
	return col * mix(LEAN_WARM, LEAN_COOL, number);
}

// `col` as painted: at world place `at`, `above` the ground, on a thing whose own number is `number`.
vec3 finish_painted(vec3 col, vec3 at, float number, float above, float reach) {
	if (finish_grain > 0.0) {
		float patch = finish_noise(at * PATCH_BROAD) * PATCH_BROAD_SHARE
			+ finish_noise(at * PATCH_FINE) * (1.0 - PATCH_BROAD_SHARE);
		col *= mix(1.0, mix(PATCH_DARK, PATCH_LIGHT, patch), FINISH_PATCHES);
	}
	col *= mix(1.0, HELD_WHITE, smoothstep(PALE_FROM, PALE_TO, max(col.r, max(col.g, col.b))));   // (white held off white)
	return finish_lean(col, number) * mix(FOOT_DARK, FOOT_LIGHT, smoothstep(0.0, reach, above));
}

// Gold (ModelKit.gold: paint at the top of the shine scale, `shine` 0..1 as ModelKit.paint gives it): what it
// glows with besides the light that falls on it, given its colour `col`, how squarely it faces the eye `facing`,
// where it stands `at` (each piece's gleam on its own beat: `number`) and how dark the night is `night`. A bright
// rim where it turns away, a narrow gleam sweeping across it now and then, and at night a warm lustre of its own,
// so it reads as gold, not yellow paint, from across the farm (owner, 3 Dec). Nothing for any other paint.
const float GOLD_FROM = 0.97;         // a shine at least this is gold (8-bit vertex alpha: 255 is 1.0)
const float GOLD_RIM = 0.55;          // how bright its rim is
const float GOLD_LUSTRE = 0.45;       // the share of its colour it glows with at full night
const float GOLD_GLEAM_EVERY = 5.0;   // seconds between gleams
const float GOLD_CALM = 0.99;         // ..and under this it is calm gold (ModelKit.GOLD_CALM): carved finely, or turning

// 1 for calm gold: no gleam sweeping over it, a softer edge and shine.
float gold_calm(float shine) {
	return shine < GOLD_CALM ? 1.0 : 0.0;
}

// Carved gold at night is lit from one side, or its glow would fill in every feather. `share`: how much.
float gold_carved(mat4 from_view, vec3 normal, float share) {
	float lamp = 0.5 + 0.5 * dot((from_view * vec4(normal, 0.0)).xyz, vec3(0.37, -0.28, 0.886));
	return mix(1.0, 0.12 + 1.5 * lamp * lamp * lamp, share);
}

vec3 finish_gold(vec3 col, float shine, float facing, vec3 at, float number, float night, float calm) {
	if (shine < GOLD_FROM) {
		return vec3(0.0);
	}
	float rim = pow(1.0 - facing, 3.0);
	float sweep = fract(dot(at, vec3(0.5, 0.65, 0.5)) - TIME / GOLD_GLEAM_EVERY - number * 7.0);
	float gleam = smoothstep(0.0, 0.03, sweep) * (1.0 - smoothstep(0.03, 0.07, sweep));
	vec3 warm = mix(col, vec3(1.0, 0.93, 0.7), 0.35);
	return warm * (rim * GOLD_RIM * (1.0 - 0.7 * calm) + gleam * 0.5 * (1.0 - calm)) * mix(0.55, 1.0, night) + col * GOLD_LUSTRE * night * (0.75 + 0.25 * rim);
}

// The night's lights on this surface (owner, 3 Dec: a lit building's windows, a lamp, a fire light what stands
// near them): each warms it by how near it is (fading to nothing at its reach) and how squarely it faces it, a
// fire's wavering. Given the shader's own VERTEX and NORMAL (the eye's space) and INV_VIEW_MATRIX; what it gives
// is light: a shader adds ALBEDO times it to its EMISSION. Nothing by day.
const int NIGHT_LIGHTS_MOST = 16;    // LightPools.NIGHT_MOST
vec3 finish_night(mat4 inv_view, vec3 vertex, vec3 normal) {
	if (night_light_count <= 0 || dark < 0.02) {
		return vec3(0.0);
	}
	vec3 p = (inv_view * vec4(vertex, 1.0)).xyz;
	vec3 n = normalize((inv_view * vec4(normal, 0.0)).xyz);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < NIGHT_LIGHTS_MOST; i++) {
		if (i >= night_light_count) {
			break;
		}
		vec4 at = texelFetch(night_lights, ivec2(i, 0), 0);
		vec3 to = at.xyz - p;
		float d = length(to);
		if (d >= at.w) {
			continue;
		}
		vec4 colour = texelFetch(night_lights, ivec2(i, 1), 0);
		float fall = 1.0 - d / at.w;
		float face = clamp(dot(n, to / max(d, 0.001)) * 0.65 + 0.35, 0.0, 1.0);
		float waver = 1.0 - colour.a * (0.14 + 0.1 * sin(TIME * 7.3 + at.x * 1.7 + at.z * 2.3)
			+ 0.05 * sin(TIME * 13.1 + at.z));
		sum += colour.rgb * fall * fall * face * waver;
	}
	return sum * dark;
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = facing * ATTENUATION;
		float edge_light = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), FINISH_EDGE_SHARP) * lit * FINISH_RIM;
		DIFFUSE_LIGHT += LIGHT_COLOR * (FINISH_SUN * lit + FINISH_SKY * (1.0 - lit) + FINISH_EDGE * edge_light) / PI;
	} else {
		DIFFUSE_LIGHT += facing * ATTENUATION * LIGHT_COLOR / PI;
	}
	// (the shine a wet or polished surface had from the engine's own lighting, which this replaces: none on a
	// rough one, a tight glint on a glossy one)
	float gloss = (1.0 - ROUGHNESS) * (1.0 - ROUGHNESS);
	float glint = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), FINISH_GLINT_WIDE + FINISH_GLINT * gloss);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * glint * gloss * SPECULAR_AMOUNT;
}

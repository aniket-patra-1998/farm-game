shader_type spatial;
// A tree's fruit, drawn as its leaves are (owner, 26 Dec: "we are doing something fundamentally different by treating fruits
// different than trees"): a cut-out card (FruitClumps, art/textures/fruit_clump.png) turned to the eye, in flat matte tones,
// with leaves of the crown's own colour lapping over it, lit as the leaves round it.
// It ripens on the tree: each card comes at its own turn in the tree's cycle, small and as green as the leaves, swells, and
// takes its colour. The tree says when its cycle began and how long it lasts (`ripe_from`, `ripe_len`, seconds on the
// farm's clock); one that says nothing shows all its fruit ripe (pictures, the shop).
// A card's vertices: its middle; COLOR the fruit's colour and how lit it is; UV its corner (0 or 1) and, over that, its
// leaves' colour (FruitClumps.card); UV2 minus its size, and its kind (whole) and turn (the rest).
render_mode shadows_disabled, cull_disabled, unshaded;

uniform vec3 albedo : source_color = vec3(1.0);
uniform sampler2D clump : filter_linear_mipmap, repeat_disable;
uniform vec3 unripe = vec3(0.42, 0.62, 0.22);   // a fruit just come: leaf green (as the screen shows it)
uniform float roughness = 1.0;
uniform float specular = 0.1;
uniform float span = 0.4;          // the part of the cycle one fruit takes to grow from nothing to full
uniform float small = 0.3;         // the size a fruit appears at, of its full size
uniform float sway = 0.0;          // how far its tree bends, by height above its foot; 0: still
uniform float lean = 0.3;          // (crown3d's: how much of that the crown as a whole leans)
uniform float flutter = 0.045;     // how far it trembles (radians) in a breeze
uniform float curve = 2.2;         // the painted tones are screen colours: this brings them to the light's own scale..
uniform float depth = 0.56;        // ..and this much of that is a colour in full sun (crown3d's)
uniform float fresh = 1.2;         // (its leaves: crown3d's tones)
uniform float vivid = 1.3;
uniform float fruit_vivid = 1.06;
uniform vec3 sun_tint = vec3(1.06, 1.08, 0.76);
uniform vec3 shade_tint = vec3(0.5, 0.62, 0.86);
uniform vec2 shade_edge = vec2(0.40, 0.47);
uniform vec2 sun_edge = vec2(0.66, 0.73);
uniform vec3 fruit_shade = vec3(0.42, 0.34, 0.44);   // a fruit's shaded rim, of its colour..
uniform float fruit_sun = 1.22;                      // ..and its sunny side
uniform float flat_light = 0.75;
uniform float ripe_from = -1000000.0;
uniform float ripe_len = 1.0;
uniform float cut = 0.5;
#include "res://shaders/crown_ripe.gdshaderinc"
#include "res://shaders/gust.gdshaderinc"
global uniform float wetness;      // 0..1: how wet everything is (SurfaceWeather)
const float SHARPEN = -0.75;       // (crown3d's LEAF_SHARPEN)
const float ACROSS = 3.0;          // kinds to a side of the picture
const float HANGS_FROM = 4.0;      // from this kind on it hangs on a stalk, and hardly tilts
const float TURN_MOST = 0.98;      // (FruitClumps.TURN_MOST: a turn is stored within its kind's whole number)

varying vec3 skin;     // the fruit's colour now, as the screen shows it
varying vec3 leaf_paint;
varying float lit_by;
varying float height;
varying vec2 at_uv;
varying float its_own;

#include "res://shaders/finish.gdshaderinc"

void vertex() {
	float kind = floor(UV2.y);
	float turn = fract(UV2.y) / TURN_MOST;
	float ripeness = clamp((crop_clock - ripe_from) / max(ripe_len, 0.001), 0.0, 1.0);
	float mine = clamp((ripeness - turn * (1.0 - span)) / span, 0.0, 1.0);   // how far this one has grown
	float size = mine <= 0.0 ? 0.0 : mix(small, 1.0, smoothstep(0.0, 1.0, mine));
	skin = mix(unripe, COLOR.rgb, smoothstep(0.3, 1.0, mine));
	lit_by = COLOR.a;
	vec2 corner = mod(UV, 2.0);
	vec2 packed = floor(UV * 0.5);
	leaf_paint = vec3(mod(packed.x, 256.0), floor(packed.x / 256.0), packed.y) / 255.0;
	at_uv = (vec2(corner.x, 1.0 - corner.y) + vec2(mod(kind, ACROSS), floor(kind / ACROSS))) / ACROSS;
	float own = turn * 13.7;
	float tilt = (fract(own) - 0.5) * (kind < HANGS_FROM ? 0.5 : 0.16);
	vec2 out_by = (corner - vec2(0.5)) * -UV2.x * size;
	out_by.x *= fract(turn * 5.3) > 0.5 ? 1.0 : -1.0;   // (one in two is the other way round)
	if (sway > 0.0) {
		float blows = wind + gust_here(MODEL_MATRIX[3].xz).x;
		tilt += sin(TIME * 2.6 + own * 6.2832 + MODEL_MATRIX[3].x) * flutter * (0.5 + blows);
		VERTEX += wind_bend(VERTEX.y, sway, MODEL_MATRIX, lean, TIME);
	}
	out_by = vec2(out_by.x * cos(tilt) - out_by.y * sin(tilt), out_by.x * sin(tilt) + out_by.y * cos(tilt));
	VERTEX += (vec4(out_by, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	its_own = finish_own(MODEL_MATRIX[3].xyz);
}

#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec4 drawn = texture(clump, at_uv, SHARPEN);
	if (drawn.a < cut) {
		discard;
	}
	float fruit = step(0.5, drawn.g);
	// (its leaves: crown3d's three tones)
	float lit = lit_by + (drawn.r - 0.85) * 0.7;
	vec3 leaf = mix(pow(leaf_paint, vec3(curve)), vec3(1.0), 0.028);
	vec3 tone = mix(leaf * shade_tint, leaf, smoothstep(shade_edge.x, shade_edge.y, lit));
	tone = mix(tone, mix(leaf, vec3(1.0), 0.12) * sun_tint, smoothstep(sun_edge.x, sun_edge.y, lit)) * depth * fresh;
	tone *= mix(0.6, 1.0, drawn.r);
	// (the fruit: its shaded rim, its own colour, its sunny side, each flat; never a shine)
	vec3 own_colour = mix(pow(max(skin, vec3(0.0)), vec3(curve)), vec3(1.0), 0.028);
	vec3 flesh = own_colour * mix(fruit_shade, vec3(0.98), smoothstep(0.72, 0.78, drawn.r));
	flesh = mix(flesh, own_colour * fruit_sun, smoothstep(0.88, 0.92, drawn.r));
	flesh *= depth * mix(0.78, 1.08, smoothstep(0.25, 0.75, lit_by));
	vec3 col = finish_lean(albedo * mix(tone, flesh, fruit), its_own);
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, mix(vivid, fruit_vivid, fruit));
	ALBEDO = crown_ripened(col, mix(lit, lit_by, fruit), ripe_from, ripe_len) * (1.0 - 0.22 * wetness);
	ROUGHNESS = roughness * (1.0 - 0.45 * wetness);
	SPECULAR = specular;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(-0.3, 0.9, 0.3, 0.0)).xyz, flat_light));
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

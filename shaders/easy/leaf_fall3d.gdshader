shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform, blend_mix, depth_draw_always, unshaded;
// A leaf falling off a tree (FallingLeaves; art/textures/fallen_leaves.png; the owner approved the motion from a film, 27
// Dec 2026, and the glide, the light and the shadow from another, 2 Jan 2027). Each is a flat card whose whole life is
// worked out here from when it let go, so nothing is moved a frame but this shader's `clock`; with it, in the one draw, goes
// its shadow over the ground (UV2.x), which is why this one blends and leaf3d, for those that lie, does not.
// What a card carries: COLOR its colour as the screen shows it, and its own number; MODEL_MATRIX's middle is where it let
// go, [0][0] its size, [1] how fast it was pushed; INSTANCE_CUSTOM its birth, its shape and motion (shape + 4 x motion),
// how fast it falls, where it lands.
uniform float clock = 0.0;
#include "res://shaders/leaf_card.gdshaderinc"
#include "res://shaders/gust.gdshaderinc"
#include "res://shaders/soft_light.gdshaderinc"

const float MOTIONS = 4.0;           // (FallingLeaves.MOTIONS)
const float DRAG = 1.05;             // how fast the push it left with dies away (FallingLeaves.DRAG)..
const float RISE_DRAG = 3.0;         // ..and the part of it that was upward
const float DRIFT = 0.17;            // tiles a second the calm air carries it
const float SWING = 0.21;            // a rocking leaf: how far it swings to each side (tiles)..
const float SWING_PACE = 2.1;        // ..how quickly (radians a second)..
const float SWING_TILT = 0.78;       // ..how far it tips, its outer edge up (radians)..
const float SWING_LIFT = 0.075;      // ..and how it lifts at each end, dropping quickest through the middle (tiles)
const float SPIN_ROUND = 0.11;       // a spinning leaf: how wide its spiral is..
const float SPIN_TILT = 0.62;
const float SPIN_PACE = 5.2;         // ..and how fast it turns (radians a second)
const float ROLL_PACE = 1.25;        // a leaf the wind tears off rolls over once, slowing by this
const float CALMS = 0.42;            // it flattens out this far above where it lands (tiles)
const float TOUCH = 0.42;            // one edge touches first (radians), and the rest settles in as many seconds
const float WHIRLS = 4.0;            // seconds a whirl carries its leaves (FallingLeaves.WHIRLS)..
const float WHIRL_GOES = 0.8;        // ..how fast it crosses the grass (tiles a second)..
const float WHIRL_TURNS = 4.6;       // ..how fast it turns (radians a second)..
const vec2 WHIRL_WIDE = vec2(0.16, 0.52);   // ..and how far from its middle its leaves go round
const float GLIDES = 0.62;           // a gliding leaf: how fast the breath of air carries it (FallingLeaves.GLIDES)..
const float GLIDE_PACE = 1.75;       // ..its long swoops (radians a second): it dips and gathers speed, rises and slows..
const float GLIDE_RISE = 0.13;       // ..how far up and down (tiles), and on ahead..
const float GLIDE_ON = 0.2;
const float GLIDE_ASIDE = 0.24;      // ..how far it wanders to the sides..
const float GLIDE_TILT = 0.62;       // ..and how far it noses down and up (radians)
const float ALOFT_LARGER = 0.45;     // a leaf in the air is this much larger than one that lies..
const float SHADOW_DEEP = 0.62;      // ..and its shadow this strong near the ground, less as it is higher
const float SHADOW_UNDER = 0.006;    // the shadow lies this far under a fallen leaf (tiles)
const float LIES = 2.6;              // seconds a fallen one lies before it goes..
const float GOES = 0.6;              // ..and takes to go
const float BACK_DULL = 0.86;
const vec3 SHADOW = vec3(0.02, 0.06, 0.03);

varying vec3 tint;
varying flat float shadow;           // 1: the card is the leaf's shadow (FallingLeaves.cards)
varying float aloft;                 // 1 in the air .. 0 as it lands; of a shadow, how strong it is
varying float faces;                 // how squarely it faces the sun as it turns

void vertex() {
	float own = COLOR.a;
	tint = COLOR.rgb;
	float size = MODEL_MATRIX[0][0];
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 e1 = vec3(GUST_WAY.x, 0.0, GUST_WAY.y);
	float tilt = 0.0;
	float yaw = 0.0;
	float shape = INSTANCE_CUSTOM.y;
	float motion = floor(shape / MOTIONS + 0.01);
	shape -= motion * MOTIONS;
	float t = clock - INSTANCE_CUSTOM.x;
	float pace = INSTANCE_CUSTOM.z;
	vec3 push = MODEL_MATRIX[1].xyz;
	float high = max(at.y + push.y / RISE_DRAG - INSTANCE_CUSTOM.w, 0.02);
	float falls = high / pace;
	bool glides = motion > 3.5;
	bool whirls = motion > 2.5 && !glides;
	float round_for = whirls ? clamp(t, 0.0, WHIRLS) : 0.0;
	float seen = step(0.0, t);
	t -= whirls ? WHIRLS : 0.0;
	float ft = clamp(t, 0.0, falls);
	float left = high - pace * ft;
	float calm = smoothstep(0.0, CALMS, left);
	float live = smoothstep(0.0, 0.9, ft) * calm;
	float hard = length(push.xz);
	if (motion > 1.5 && hard > 0.01 && !glides) {
		e1 = vec3(push.x, 0.0, push.z) / hard;
	} else {
		float a = (own - 0.5) * (glides ? 0.9 : 2.2);
		e1 = vec3(e1.x * cos(a) - e1.z * sin(a), 0.0, e1.x * sin(a) + e1.z * cos(a));
	}
	vec3 e2 = vec3(-e1.z, 0.0, e1.x);
	at.y = INSTANCE_CUSTOM.w + left - push.y / RISE_DRAG * exp(-RISE_DRAG * ft) * calm;
	at.xz += push.xz * (1.0 - exp(-DRAG * ft)) / DRAG + GUST_WAY * DRIFT * ft;
	if (whirls) {
		float a = own * 6.2832 * 3.0 + round_for * WHIRL_TURNS;
		at.xz += GUST_WAY * WHIRL_GOES * round_for
			+ vec2(cos(a), sin(a)) * mix(WHIRL_WIDE.x, WHIRL_WIDE.y, fract(own * 5.3)) * smoothstep(0.0, 1.2, round_for);
		at.y = mix(INSTANCE_CUSTOM.w, at.y, smoothstep(0.1, 0.8, round_for / WHIRLS));
	}
	float phase = SWING_PACE * mix(0.86, 1.18, fract(own * 7.3)) * ft + own * 6.2832;
	yaw = own * 6.2832 + 0.35 * ft;
	if (motion > 0.5 && motion < 1.5) {
		phase *= 0.8;
		vec3 to = e1 * cos(phase) + e2 * sin(phase);
		at += to * SPIN_ROUND * live;
		tilt = SPIN_TILT * live;
		yaw += SPIN_PACE * ft;
		e1 = to;
	} else if (glides) {
		phase = GLIDE_PACE * mix(0.85, 1.2, fract(own * 7.3)) * ft + own * 6.2832;
		at.xz += GUST_WAY * GLIDES * ft;
		at += e1 * GLIDE_ON * cos(phase) * live + e2 * GLIDE_ASIDE * sin(phase * 0.53 + own * 9.0) * live;
		at.y += GLIDE_RISE * sin(phase) * live;
		tilt = GLIDE_TILT * cos(phase) * live;
		yaw = own * 6.2832 + 0.6 * sin(phase * 0.5);
	} else {
		float rocks = live * (motion > 1.5 && !whirls ? smoothstep(0.7, 1.8, ft) : 1.0);
		at += e1 * SWING * mix(0.8, 1.2, fract(own * 3.7)) * sin(phase) * rocks;
		at.y -= SWING_LIFT * sin(2.0 * phase) * rocks;
		tilt = SWING_TILT * sin(phase) * rocks;
		if (whirls) {
			tilt += sin(round_for * 5.0 + own * 6.2832) * 0.9 * (1.0 - smoothstep(0.8, 1.0, round_for / WHIRLS));
			yaw += round_for * 2.0;
		} else if (motion > 1.5) {
			tilt -= 6.2832 * (1.0 - exp(-ROLL_PACE * ft)) / max(1.0 - exp(-ROLL_PACE * falls), 0.01);
		}
	}
	float down = t - falls;
	float touch = TOUCH * smoothstep(0.35, 0.0, left) * (1.0 - smoothstep(0.0, TOUCH, down));
	tilt += touch * (own > 0.5 ? 1.0 : -1.0);
	at.y += size * 0.32 * abs(sin(touch));
	size *= seen * (1.0 - smoothstep(LIES, LIES + GOES, down));
	aloft = smoothstep(0.0, 0.5, left);
	size *= 1.0 + ALOFT_LARGER * aloft;
	shadow = UV2.x;
	if (shadow > 0.5) {
		float up = max(at.y - INSTANCE_CUSTOM.w, 0.0);
		aloft *= SHADOW_DEEP * mix(1.0, 0.55, smoothstep(0.3, 2.4, up));
		size *= step(0.01, aloft);
		at.y = INSTANCE_CUSTOM.w - SHADOW_UNDER;
		tilt = 0.0;
	}
	faces = leaf_faces(e1, tilt);
	UV.x = (UV.x + shape) * 0.25;
	VERTEX = (VIEW_MATRIX * vec4(at + leaf_corner(VERTEX.xz, size, e1, tilt, yaw), 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec4 leaf = texture(shapes, UV);
	if (leaf.a < 0.45) {
		discard;
	}
	vec3 col = leaf_colour(tint, leaf);
	if (!FRONT_FACING) {
		col = mix(col, vec3(dot(col, vec3(0.333))), 0.22) * BACK_DULL;
	}
	float dark_here = step(0.5, shadow);
	ALPHA = mix(1.0, aloft, dark_here);
	ALBEDO = mix(col * mix(mix(0.72, 0.85, aloft), mix(1.12, 1.5, aloft), faces) * (1.0 - 0.32 * wetness), SHADOW, dark_here);
	ROUGHNESS = 0.9 * (1.0 - 0.45 * wetness);
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

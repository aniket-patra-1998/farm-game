shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform, unshaded;
// A leaf off a tree (art/textures/fallen_leaves.png; the owner approved the motion from a film, 27 Dec 2026): one that
// falls (FallingLeaves), lies on the grass or floats on water (FallenLeaves), by `does`. Each is a flat card whose whole
// life is worked out here from when it let go, so nothing is moved a frame but this shader's `clock`.
// What a card carries: COLOR its colour as the screen shows it, and its own number. A falling one: MODEL_MATRIX's middle
// is where it let go, [0][0] its size, [1] how fast it was pushed; INSTANCE_CUSTOM its birth, its shape and
// motion (shape + 4 x motion), how fast it falls, where it lands. A still one: INSTANCE_CUSTOM its turn, shape and tilt,
// and how far autumn is shown when it comes (its tree has turned by then: Autumn.lies_from).
uniform int does = 0;                // 0 falls, 1 lies, 2 floats
uniform float clock = 0.0;
uniform float there = 1.0;           // how many of those that lie or float are there yet (by their own numbers)
uniform vec4 passing[4];             // who goes through them: where over the ground, and how fast (z; 0: nobody)
uniform sampler2D shapes : filter_linear_mipmap, repeat_disable;
global uniform float autumn;         // 0..1: how far the farm's trees are shown turned (SurfaceWeather)
global uniform float wetness;        // 0..1: how wet everything is (SurfaceWeather): wet leaves are dark, and stick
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
const float LIES = 2.6;              // seconds a fallen one lies before it goes..
const float GOES = 0.6;              // ..and takes to go
const vec3 SUN = vec3(-0.35, 0.80, 0.48);
const vec2 HOP = vec2(0.04, 0.17);   // how high a gust lifts a lying leaf, from the least to the most (tiles)
const vec2 SLIDE = vec2(0.05, 0.22); // ..and how far it carries it
const float PUFF_NEAR = 0.62;        // how close to a leaf someone passes to stir it (tiles)
const float PUFF_HIGH = 0.26;
const float BACK_DULL = 0.86;

varying vec3 tint;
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
	if (does == 0) {
		float motion = floor(shape / MOTIONS + 0.01);
		shape -= motion * MOTIONS;
		float t = clock - INSTANCE_CUSTOM.x;
		float pace = INSTANCE_CUSTOM.z;
		vec3 push = MODEL_MATRIX[1].xyz;
		float high = max(at.y + push.y / RISE_DRAG - INSTANCE_CUSTOM.w, 0.02);
		float falls = high / pace;
		bool whirls = motion > 2.5;
		float round_for = whirls ? clamp(t, 0.0, WHIRLS) : 0.0;
		float seen = step(0.0, t);
		t -= whirls ? WHIRLS : 0.0;
		float ft = clamp(t, 0.0, falls);
		float left = high - pace * ft;
		float calm = smoothstep(0.0, CALMS, left);
		float live = smoothstep(0.0, 0.9, ft) * calm;
		float hard = length(push.xz);
		if (motion > 1.5 && hard > 0.01) {
			e1 = vec3(push.x, 0.0, push.z) / hard;
		} else {
			float a = (own - 0.5) * 2.2;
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
	} else {
		yaw = INSTANCE_CUSTOM.x;
		tilt = INSTANCE_CUSTOM.z;
		size *= smoothstep(0.0, 0.04, there - own * 0.96)
			* (INSTANCE_CUSTOM.w > 0.0 ? smoothstep(INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.w + 0.06, autumn) : 1.0);
		if (does == 2) {
			float p = own * 6.2832;
			at.xz += vec2(sin(clock * 0.31 + p), cos(clock * 0.27 + p * 1.7)) * 0.05 + GUST_WAY * 0.03 * sin(clock * 0.19 + p);
			at.y += 0.005 * sin(clock * 1.9 + p + at.x * 3.0);
			yaw += 0.35 * sin(clock * 0.23 + p);
			tilt = 0.07 * sin(clock * 1.7 + p);
		}
		float loose = 1.0 - smoothstep(0.15, 0.5, wetness);   // (a wet leaf sticks where it lies)
		float g = gust_here(at.xz).x * loose;
		if (g > 0.05) {
			float s = smoothstep(0.35 + 0.55 * own, 1.75, g);
			float light = fract(own * 9.7);
			float beat = clock * mix(5.0, 7.5, fract(own * 5.1)) + own * 6.2832;
			if (does == 2) {
				at.xz += GUST_WAY * 0.10 * s;
			} else {
				at.y += s * abs(sin(beat * 0.5)) * mix(HOP.x, HOP.y, light);
				at.xz += GUST_WAY * s * mix(SLIDE.x, SLIDE.y, light);
				tilt += s * 0.75 * sin(beat);
			}
			yaw += 0.9 * s * (fract(own * 3.3) - 0.5);
		}
		if (does == 1) {
			for (int k = 0; k < 4; k++) {
				vec2 off = at.xz - passing[k].xy;
				float near = passing[k].z * loose * (1.0 - smoothstep(0.15, PUFF_NEAR, length(off)));
				if (near > 0.01) {
					at.xz += normalize(off + vec2(0.001)) * near * 0.22;
					at.y += near * PUFF_HIGH * (0.4 + 0.6 * abs(sin(clock * 6.0 + own * 6.2832)));
					tilt += near * sin(clock * 7.0 + own * 6.2832);
				}
			}
		}
		at.y += abs(sin(tilt)) * size * 0.3;
	}
	vec3 side = vec3(-e1.z, 0.0, e1.x);
	vec3 along = e1 * cos(tilt) + vec3(0.0, sin(tilt), 0.0);
	vec2 q = VERTEX.xz * size;
	q = vec2(q.x * cos(yaw) - q.y * sin(yaw), q.x * sin(yaw) + q.y * cos(yaw));
	faces = abs(dot(vec3(0.0, cos(tilt), 0.0) - e1 * sin(tilt), SUN));
	UV.x = (UV.x + shape) * 0.25;
	VERTEX = (VIEW_MATRIX * vec4(at + along * q.x + side * q.y, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec4 leaf = texture(shapes, UV);
	if (leaf.a < 0.45) {
		discard;
	}
	vec3 col = pow(tint, vec3(2.2)) * mix(0.78, 1.0, leaf.r) * leaf.r;
	if (does == 0 && !FRONT_FACING) {
		col = mix(col, vec3(dot(col, vec3(0.333))), 0.22) * BACK_DULL;
	}
	ALBEDO = col * mix(0.72, 1.12, faces) * (1.0 - 0.32 * wetness);
	ROUGHNESS = 0.9 * (1.0 - 0.45 * wetness);
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

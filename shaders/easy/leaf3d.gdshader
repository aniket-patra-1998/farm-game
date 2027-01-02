shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform, unshaded;
// A fallen leaf (art/textures/fallen_leaves.png; the owner approved the look and the motion from a film, 27 Dec 2026): one
// that lies on the grass or floats on water (FallenLeaves), by `does`; one still falling is leaf_fall3d's. Each is a flat
// card, and nothing is moved a frame but this shader's `clock`.
// What a card carries: COLOR its colour as the screen shows it, and its own number; INSTANCE_CUSTOM its turn, shape and
// tilt, and how far autumn is shown when it comes (its tree has turned by then: Autumn.lies_from).
uniform int does = 1;                // 1 lies, 2 floats
uniform float clock = 0.0;
uniform float there = 1.0;           // how many of those that lie or float are there yet (by their own numbers)
uniform vec4 passing[4];             // who goes through them: where over the ground, and how fast (z; 0: nobody)
global uniform float autumn;         // 0..1: how far the farm's trees are shown turned (SurfaceWeather)
#include "res://shaders/leaf_card.gdshaderinc"
#include "res://shaders/gust.gdshaderinc"
#include "res://shaders/soft_light.gdshaderinc"

const vec2 HOP = vec2(0.04, 0.17);   // how high a gust lifts a lying leaf, from the least to the most (tiles)
const vec2 SLIDE = vec2(0.05, 0.22); // ..and how far it carries it
const float PUFF_NEAR = 0.62;        // how close to a leaf someone passes to stir it (tiles)
const float PUFF_HIGH = 0.26;

varying vec3 tint;
varying float faces;                 // how squarely it faces the sun

void vertex() {
	float own = COLOR.a;
	tint = COLOR.rgb;
	float size = MODEL_MATRIX[0][0];
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 e1 = vec3(GUST_WAY.x, 0.0, GUST_WAY.y);
	float shape = INSTANCE_CUSTOM.y;
	float yaw = INSTANCE_CUSTOM.x;
	float tilt = INSTANCE_CUSTOM.z;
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
	ALBEDO = leaf_colour(tint, leaf) * mix(0.72, 1.12, faces) * (1.0 - 0.32 * wetness);
	ROUGHNESS = 0.9 * (1.0 - 0.45 * wetness);
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

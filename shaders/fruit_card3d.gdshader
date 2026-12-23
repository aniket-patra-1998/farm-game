shader_type spatial;
// A tree's fruit on the low level (CrownPictures): each a flat disc turned to the farm's camera and shaded as the ball
// it stands for, 8 triangles where fruit3d's has 48 to 80, at a few pixels across the same to the eye. It grows,
// colours and swings as fruit3d's does, and is told the same (its `ripe_from`, `ripe_len` and look).
// A corner's VERTEX is its fruit's middle, UV2 how far out it goes across and up the view, NORMAL which way that is
// on the unit disc, UV.x the fruit's turn to grow.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 unripe : source_color = vec3(0.36, 0.58, 0.22);
uniform float edge = 0.4;
uniform float span = 0.4;
uniform float small = 0.3;
global uniform float crop_clock;
global uniform float wetness;
global uniform float wind;
uniform float sway = 0.0;
uniform float swing = 0.17;
uniform float swing_pace = 2.6;
uniform float ripe_from = -1000000.0;
uniform float ripe_len = 1.0;

varying vec3 tint;
varying vec2 on_disc;   // -1..1 across the fruit and up it
varying float mine;

#include "res://shaders/finish.gdshaderinc"
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"

void vertex() {
	tint = COLOR.rgb;
	on_disc = NORMAL.xy;
	vec3 middle = VERTEX;
	float ripeness = clamp((crop_clock - ripe_from) / max(ripe_len, 0.001), 0.0, 1.0);
	mine = clamp((ripeness - UV.x * (1.0 - span)) / span, 0.0, 1.0);
	float size = mine <= 0.0 ? 0.0 : mix(small, 1.0, smoothstep(0.0, 1.0, mine));
	VERTEX += (vec4(UV2 * size, 0.0, 0.0) * MODELVIEW_MATRIX).xyz / length(MODELVIEW_MATRIX[0].xyz);
	if (sway > 0.0) {   // (fruit3d's own)
		vec3 root = MODEL_MATRIX[3].xyz;
		float beat = TIME * 1.4 + root.x * 1.7 + root.z * 1.1;
		float bend = max(middle.y, 0.0) * max(middle.y, 0.0) * sway * (0.4 + wind);
		float own = sin(TIME * swing_pace + middle.x * 9.0 + middle.z * 7.0) * swing * sway * (0.4 + wind);
		VERTEX.x += sin(beat) * bend + own;
		VERTEX.y -= abs(own) * 0.4;
		VERTEX.z += cos(beat * 0.8) * bend * 0.6 + own * 0.6;
	}
}

void fragment() {
	vec3 n = vec3(on_disc, sqrt(max(1.0 - dot(on_disc, on_disc), 0.0)));
	vec3 col = mix(unripe, albedo * tint, smoothstep(0.3, 1.0, mine));
	col *= mix(1.0 - edge, 1.0, smoothstep(0.0, 0.5, n.z)) * (1.0 - 0.22 * wetness);
	ALBEDO = col * (easy_finish(INV_VIEW_MATRIX, n) + finish_night(INV_VIEW_MATRIX, VERTEX, n));
}

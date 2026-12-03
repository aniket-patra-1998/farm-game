shader_type canvas_item;
// The line of light inside a box's frame (FrameLine): a glint travels round it, and at night the line itself
// burns warmer, as a lantern would. Drawn round the box's middle, so the place on the line is its angle.

global uniform float dark;   // 0..1

uniform float seconds = 9.0;                    // one trip round the frame
uniform float reach = 0.5;                      // how much of the frame the glint spans (radians, each way)
uniform vec4 glint : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.75, 0.35, 1.0);   // the line's colour at night
uniform float travels = 1.0;                    // 0: a still line (boxes that stay up on the farm)

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 line = mix(COLOR.rgb, lamp.rgb, dark * 0.6);
	float head = fract(TIME / seconds) * TAU - PI;
	float away = abs(mod(atan(at.y, at.x) - head + PI, TAU) - PI);
	COLOR = vec4(mix(line, glint.rgb, travels * smoothstep(reach, 0.0, away)), COLOR.a);
}

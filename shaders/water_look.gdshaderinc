// What a water shows of the world above it, for the water itself (water3d) and the rings on it (ring3d): the sky as
// the hour has it (WaterMirror.set_sky) and the farm in the mirror's kept picture (WaterMirror: seen from under the
// water's plane by an eye at `eye_at` whose picture runs along `eye_right` and `eye_up` for `eye_span` tiles).
uniform vec3 sky_high : source_color = vec3(0.30, 0.62, 0.92);
uniform vec3 sky_low : source_color = vec3(0.75, 0.90, 0.98);
uniform vec2 sun_way = vec2(0.6, -0.8);   // toward the sun, over the ground
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float mirror_on = 0.0;
uniform vec3 eye_at;
uniform vec3 eye_right = vec3(1.0, 0.0, 0.0);
uniform vec3 eye_up = vec3(0.0, 0.0, 1.0);
uniform vec2 eye_span = vec2(1.0);
const vec3 NIGHT_HIGH = vec3(0.07, 0.17, 0.42);   // the night's sky in it: a deep moonlit blue, never black
const vec3 NIGHT_LOW = vec3(0.20, 0.36, 0.66);

// The sky in it, `cloud` (0..1) how much of a cloud passes there.
vec3 sky_in(float cloud, float night) {
	return mix(mix(sky_high, NIGHT_HIGH, night), mix(sky_low, NIGHT_LOW, night), cloud);
}

// The farm in it at `at`, looked up `bend` tiles away: its colour, and in alpha how much of it there is (0: open sky).
vec4 farm_in(vec3 at, vec2 bend) {
	vec3 from_eye = at - vec3(bend.x, 0.0, bend.y) - eye_at;
	vec2 uv = vec2(0.5 + dot(from_eye, eye_right) / eye_span.x, 0.5 - dot(from_eye, eye_up) / eye_span.y);
	vec2 out_by = abs(uv - 0.5) - 0.5;   // (a water the picture isn't framed on shows its sky)
	vec4 above = texture(mirror, uv) * step(max(out_by.x, out_by.y), 0.0);
	return vec4(above.rgb / max(above.a, 0.001), above.a);
}

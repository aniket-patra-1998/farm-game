#ifndef VALUE_NOISE
#define VALUE_NOISE
// Smooth random patches for every shader of the farm, read from one small table of random numbers
// (tools/make_value_noise.py): one read where each cell's corners were worked out by a sine or a hash apiece. On an A05s
// the snow's nine noises a pixel were most of what the ground cost over plain green (19 of 59 ms, 23 Dec).
global uniform sampler2D noise_table : filter_linear, repeat_enable;
const float NOISE_SIDE = 256.0;                // the table's side: the noise repeats after as many cells
const vec2 NOISE_LAYER = vec2(37.0, 17.0);     // how far on in it the next layer up lies

// 0..1 at `p`, a cell to each whole step.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_table, (i + f * f * (3.0 - 2.0 * f) + 0.5) / NOISE_SIDE, 0.0).r;
}

// ..and in three directions.
float value_noise_3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec2 layers = textureLod(noise_table, (i.xy + NOISE_LAYER * i.z + f.xy + 0.5) / NOISE_SIDE, 0.0).rg;
	return mix(layers.r, layers.g, f.z);
}
#endif

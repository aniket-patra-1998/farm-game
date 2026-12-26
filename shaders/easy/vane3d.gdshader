shader_type spatial;
render_mode cull_disabled, unshaded;
// An animal home's gold weathervane (GoldVane): a flat plate cut to the animal's Market picture and shown in gold
// (the picture's light parts bright gold, its dark parts deep), turning with the shared wind as a weathervane
// does, a band of light crossing it every few seconds. It wears the finish every solid thing does.

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec3 gold : source_color = vec3(1.0, 0.79, 0.16);
uniform vec3 deep : source_color = vec3(0.72, 0.47, 0.05);
uniform float fills = 1.25;        // how big the picture is drawn against the plate (a picture has a margin of its own)
uniform float cut = 0.5;           // the picture's own edge: less of it there than this is no plate
uniform float swing = 0.7;         // radians it turns either way in a stiff wind
uniform float pace = 0.45;         // how fast (radians a second)
uniform float band_every = 4.5;    // seconds between the bands of light
uniform float band_wide = 0.16;    // a band's width against the plate's
uniform float band_bright = 0.55;
uniform float glint_bright = 0.9;  // its glints: three points of light on the gold, each swelling and fading in turn
uniform float glint_size = 0.07;
uniform float glint_pace = 0.6;    // glints a second
uniform float own_light = 0.22;    // how much of its colour it gives off itself (gold is found at dusk too)
#include "res://shaders/gust.gdshaderinc"

varying float its_own;

#include "res://shaders/finish.gdshaderinc"

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float a = sin(TIME * pace + root.x * 0.37 + root.z * 0.23) * swing * (0.5 + 0.5 * (wind + gust_here(root.xz).x));
	float ca = cos(a);
	float sa = sin(a);
	VERTEX = vec3(VERTEX.x * ca + VERTEX.z * sa, VERTEX.y, -VERTEX.x * sa + VERTEX.z * ca);
	NORMAL = vec3(NORMAL.x * ca + NORMAL.z * sa, NORMAL.y, -NORMAL.x * sa + NORMAL.z * ca);
	its_own = finish_own(root);
}

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#define EASY_FINISH
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	vec2 at = (UV - 0.5) / fills + 0.5;
	vec4 drawn = texture(picture, at);
	if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0 || drawn.a < cut) {
		discard;
	}
	vec3 col = mix(deep, gold, dot(drawn.rgb, vec3(0.299, 0.587, 0.114)));
	float sweep = fract(TIME / band_every) * (1.0 + 4.0 * band_wide) - 2.0 * band_wide;
	col += band_bright * smoothstep(band_wide, 0.0, abs(UV.x + UV.y * 0.3 - sweep)) * vec3(1.0, 0.95, 0.8);
	for (int k = 0; k < 3; k++) {
		// (each glint has its own place on the plate and its own turn; a four-pointed star, thin along its arms)
		vec2 spot = vec2(0.32 + 0.2 * float(k), 0.3 + 0.22 * fract(float(k) * 0.618 + 0.4));
		float lit = pow(max(0.0, sin(TIME * glint_pace * 6.2832 / 3.0 + float(k) * 2.094)), 6.0);
		vec2 d = abs(UV - spot) / glint_size;
		col += glint_bright * lit * max(0.0, 1.0 - (d.x + d.y) - 3.0 * min(d.x, d.y)) * vec3(1.0, 0.98, 0.9);
	}
	ALBEDO = finish_lean(col, its_own);
	EMISSION = col * own_light;
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	AO = FINISH_AMBIENT;
	EMISSION += ALBEDO * finish_night(INV_VIEW_MATRIX, VERTEX, NORMAL);   // (the night's lights near it)
	ALBEDO = easy_hazed(ALBEDO * easy_finish(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

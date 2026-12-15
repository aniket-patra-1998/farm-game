// The wet look of a solid surface in the rain (owner, 15 Dec: the rain surfaces sheet's B, anime rain): wet
// things get richer, not only darker; what faces up holds the overcast sky as a gloss in patches; and in heavy
// rain fine bright specks of drops bounce off roofs and paths over a soft white shimmer. One place for every
// solid shader (paint, the master material, walls; foliage keeps its own). Needs `wetness` and snow.gdshaderinc
// (its noise) before it.

global uniform float rain;         // 0..1: how hard it rains now (SurfaceWeather)
const vec3 WET_SKY = vec3(0.62, 0.70, 0.82);   // the overcast sky a wet surface holds
const float WET_DARK = 0.22;       // how much darker a wet surface is
const float WET_RICH = 0.35;       // ..and how much richer its colour
const float WET_GLOSS = 0.5;       // the sky's gloss in a wet patch, at most
const float GLOSS_PATCH = 0.9;     // the size of the gloss's patches (smaller: bigger patches)
const vec2 HEAVY_FROM = vec2(0.8, 1.0);   // how hard it rains before the drops bounce, to the full of it
const float SPRAY = 0.85;          // how bright the bounce is at the full of a downpour
const float SPECK_FINE = 70.0;     // how fine its specks (a drop's bounce)..
const float SPECK_RATE = 14.0;     // ..and how many times a second they move on
const float SHIMMER = 0.22;        // the soft white under them

vec3 wet_colour(vec3 col, float up, vec3 at) {
	if (wetness <= 0.001) {
		return col;
	}
	float grey = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 o = mix(vec3(grey), col, 1.0 + WET_RICH * wetness) * (1.0 - WET_DARK * wetness);
	float wet_patch = smoothstep(0.35, 0.75, snow_noise(at.xz * GLOSS_PATCH + 7.0));
	o = mix(o, WET_SKY * (0.9 + 0.2 * grey), WET_GLOSS * wetness * smoothstep(0.3, 0.9, up) * wet_patch);
	float heavy = smoothstep(HEAVY_FROM.x, HEAVY_FROM.y, rain);
	if (heavy > 0.0) {
		float specks = smoothstep(0.82, 0.92, snow_noise(at.xz * SPECK_FINE
			+ vec2(floor(TIME * SPECK_RATE) * 7.31, 0.0)));
		float soft = SHIMMER * smoothstep(0.3, 0.7, snow_noise(at.xz * 3.0 + TIME * 0.6));
		o = mix(o, vec3(0.92, 0.95, 1.0), (specks + soft) * heavy * smoothstep(0.4, 0.9, up) * SPRAY);
	}
	return o;
}

// Snow that lies where it can sit (owner, 5 Dec; docs/WEATHER.md, "Winter snow"): on what faces up, in patches
// laid out by the farm's own position, the ground's patches (ground3d: fbm(p * 0.5 + 23.0)), so a patch on the
// grass carries on over the roof, the tree and the fence beside it, and no two trees of an orchard look alike.
// Tops hold more than the open ground (SNOW_TOP_HOLD), yet never all: the cover itself is capped (SurfaceWeather).
// Powder (owner, 14 Dec: "powder like, grainy like sand accumulating", the sheet's B): a top is dusted all over
// with the finest grains, white more of them as more falls, and full where a patch lies; each grain is lit or in
// shade and the odd one glints (`snow_colour_at`). The heaps along the edges are SnowDrifts'.
// On a quality level without `snow_patches` the tops are simply white (no noise per pixel).
// Including it declares the globals `snow_cover` and `snow_patches`.

global uniform float snow_cover;    // 0..1: how much snow lies on the open ground (SurfaceWeather)
global uniform float farm_span;     // the farm's side in tiles (Ground3D): snow thins past it
global uniform float snow_around;   // the share kept past the farm's edge (data/weather.json snow.budget)..
global uniform float snow_edge_fade;   // ..fading over this many tiles
global uniform float snow_ground;   // the share the open ground keeps: things lying on it (paths, flagstones) keep that too
global uniform float snow_tops;     // the share of the lying snow roofs, crowns and rails keep
global uniform float snow_patches;  // 0: no patches (Quality `snow_patches`: they are worked out per pixel)

// The snow a thing of the ice always wears, whatever falls (the Polar Lodge: AssetRegistry.NAMED, IceKit): how much of
// it lies up to SNOW_OWN_HIGH tiles, and over that, on its roofs. 0: none of its own.
uniform vec2 snow_own = vec2(0.0);
const float SNOW_OWN_HIGH = 0.95;

const float SNOW_TOP_HOLD = 1.5;    // roofs, crowns and rails hold this much more than the open ground
// tiles up: below the first a surface lies on the ground and keeps the ground's share; above the second, a top's
const vec2 SNOW_ON_GROUND = vec2(0.06, 0.16);
// how far a surface must face up (1: flat) to hold any, and to hold all it may
const vec2 SNOW_STEEP = vec2(0.15, 0.6);
const vec3 SNOW_LIT = vec3(0.95, 0.97, 1.0);
const vec3 SNOW_SHADE = vec3(0.80, 0.86, 0.95);   // the cool blue of snow on a slope and at a patch's edge
const float POWDER_DUST = 1.6;   // how fast the powder's dust whitens a top's grains as the cover grows
const float POWDER_SHOW = 0.9;   // how white a dusted grain is (a little of what is under it shows)
const float GLINT_FROM = 0.975;  // grains brighter than this glint..
const vec3 GLINT = vec3(0.18);   // ..this much
const float POWDER_FAR_FROM = 0.3;   // grains a pixel where the powder starts to be drawn as its average..
const float POWDER_FAR_TO = 0.8;     // ..and where it is that wholly
const float POWDER_LIT_AFAR = 0.7;   // how lit the powder's average grain is (its far frosting)

#include "res://shaders/value_noise.gdshaderinc"
float snow_noise(vec2 p) {
	return value_noise(p);
}

// The ground's snow patches at world point `p` (in tiles): its two broad octaves, the two fine ones at their mean.
float snow_patch(vec2 p) {
	p = p * 0.5 + 23.0;
	return 0.5 * snow_noise(p) + 0.25 * snow_noise(p * 2.03) + 0.1875;
}

// How much of the snow lies at `xz` (tiles): all of it on the farm, thinning past its edge (the owner, 14 Dec).
float snow_share_at(vec2 xz) {
	if (farm_span <= 0.0) {
		return 1.0;
	}
	vec2 beyond = max(max(-xz, xz - vec2(farm_span)), vec2(0.0));
	return mix(1.0, snow_around, smoothstep(0.0, snow_edge_fade, length(beyond)));
}

// Snow powder's grains at world point `p` (tiles), kept about SNOW_GRAIN_PX pixels across at every zoom: the
// grain's size picks between two octaves of the noise and blends them, so it neither grows into blobs up close
// (the owner, 14 Dec) nor falls under a pixel and flickers afar (a phone, 14 Dec). `far`: how far even the finest
// octave is under a pixel (then drawn as its average). 0..1, its spread kept as the octaves blend.
const float SNOW_GRAIN_PX = 3.0;
const float SNOW_FREQ_LEAST = 8.0;   // grains a tile, at the most and least (close up, far off)
const float SNOW_FREQ_MOST = 96.0;
// `w`: how far `p` goes in a pixel (fwidth, which must be asked for before any branch).
float snow_powder_grain(vec2 p, vec2 w, out float far) {
	float per_px = max(max(w.x, w.y), 1e-5);
	float f = clamp(1.0 / (per_px * SNOW_GRAIN_PX), SNOW_FREQ_LEAST, SNOW_FREQ_MOST);
	far = smoothstep(0.4, 0.8, per_px * f);
	float l = log2(f);
	float l0 = floor(l);
	float t = l - l0;
	float m = mix(snow_noise(p * exp2(l0) + l0 * 7.31), snow_noise(p * exp2(l0 + 1.0) + l0 * 7.31 + 7.31), t);
	return 0.5 + (m - 0.5) / sqrt((1.0 - t) * (1.0 - t) + t * t);
}

// How far the powder's grains are under one pixel, 0 (a grain covers pixels) to 1 (many grains a pixel). Seen
// from afar the grains are drawn as their even average, a smooth frosting: one at a time they flickered as grey
// static over the whole farm (a phone, zoomed out, 14 Dec).
float powder_far(vec2 w, float grains) {
	return smoothstep(POWDER_FAR_FROM, POWDER_FAR_TO, max(w.x, w.y) * grains);
}

// Powder's grains: two sizes of grain, about ten and twenty-three to a tile (0..1).
float snow_grain(vec2 p) {
	return 0.65 * snow_noise(p * 10.0) + 0.35 * snow_noise(p * 23.0 + 11.0);
}

// How much snow lies on a surface (0..1): `up` how far it faces up (1: straight up), `at` where it is (world),
// `hold` how much it keeps of the tops' share (1: a roof or a crown; less: a crop's leaves).
float snow_lying(vec3 at, float up, float hold) {
	vec2 w = fwidth(at.xz);
	float cover = max(snow_cover, at.y > SNOW_OWN_HIGH ? snow_own.y : snow_own.x);
	if (cover <= 0.001 || up <= SNOW_STEEP.x) {   // (a wall, or what looks down: half of all that is drawn)
		return 0.0;
	}
	// The steeper, the fewer patches hold, each still crisp (never a faded wash): a roof's pitch keeps some, a
	// steep spire little, a wall none.
	float c = cover * snow_tops * snow_share_at(at.xz) * mix(1.0, SNOW_TOP_HOLD, hold) * 1.25 * smoothstep(SNOW_STEEP.x, SNOW_STEEP.y, up);
	c *= mix(snow_ground, 1.0, smoothstep(SNOW_ON_GROUND.x, SNOW_ON_GROUND.y, at.y));   // (owner, 15 Dec: none on the ground)
	if (c <= 0.0) {
		return 0.0;
	}
	if (snow_patches <= 0.0) {
		return smoothstep(0.0, 0.15, c - 0.15);   // (no noise per pixel: tops simply white)
	}
	float thick = smoothstep(0.0, 0.15, c - (1.0 - snow_patch(at.xz)) * 0.6);   // full where a patch lies
	float far;
	float dust = step(1.0 - c * POWDER_DUST, snow_powder_grain(at.xz, w, far));
	dust = mix(dust, smoothstep(0.25, 0.75, c * POWDER_DUST), far);   // (afar: its average)
	return max(dust * POWDER_SHOW, thick);
}

// How much of the tops' share a surface `above` the ground (in tiles) holds: a floor, a yard or a step
// near the ground holds as the open ground does (thin, in patches); a roof, a wall's top or a crate's lid more.
float snow_hold(float above) {
	return smoothstep(0.12, 0.5, above);
}

// The snow's colour: lit where it lies thick and flat, cool blue where it thins or the surface turns away.
vec3 snow_colour(float amount, float up) {
	return mix(SNOW_SHADE, SNOW_LIT, smoothstep(0.3, 0.9, amount) * smoothstep(0.6, 0.95, up));
}

// Snow's colour at world point `at`: each grain of the powder lit or in shade, and the odd one glinting (as
// `snow_colour` where the quality level works out no noise per pixel).
vec3 snow_colour_at(float amount, float up, vec3 at) {
	vec2 w = fwidth(at.xz);
	if (amount <= 0.0) {
		return SNOW_LIT;   // (none lies here: the caller mixes none of it in)
	}
	if (snow_patches <= 0.0) {
		return snow_colour(amount, up);
	}
	float far = powder_far(w, 47.0);
	float g = mix(clamp(snow_grain(at.xz * 1.3 + 5.0) * 1.4 - 0.15, 0.0, 1.0), POWDER_LIT_AFAR, far);
	vec3 c = mix(SNOW_SHADE, SNOW_LIT, g * smoothstep(0.3, 0.9, up));
	return c + GLINT * step(GLINT_FROM, snow_noise(at.xz * 47.0)) * (1.0 - far);
}

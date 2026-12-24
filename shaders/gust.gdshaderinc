// The farm's wind, for everything that bends in it. `wind` is the weather's own, the same all over; a gust is a front
// that crosses the farm the way the wind blows (TreeLife): what it reaches leans away with it, holds, springs back a
// little past upright and settles, while what it has not reached still stands (owner, 23 Dec: every tree used to be
// blown at the same instant, rocking as far one way as the other). `gust_front`: how far along the front is, in tiles, and
// how hard it blows (0: none, and nothing here is worked out).

global uniform float wind;
global uniform vec2 gust_front;
// A finger on the farm (TapReactions): where over the ground, and how far what grows there is pushed over now (it swings
// back and forth and dies away; 0: nobody has tapped).
global uniform vec3 tap_wave;

const vec2 GUST_WAY = vec2(0.7071, -0.7071);   // the way the wind blows, over the ground: across the screen
const float GUST_DIES = 0.2;     // how quickly it dies away behind the front, a tile
const float GUST_SPRING = 0.62;  // how quickly what it bent swings back, radians a tile
const float TAP_NEAR = 1.3;      // how close to the finger a thing stands to feel it (more: closer)
const float GUST_LEAN = 2.2;    // how far it leans a thing, of how far the wind rocks it

// How far a tap has what grows at `at` pushed over now: crops, flowers and grass (a tree has its own shake).
float tap_here(vec2 at) {
	if (tap_wave.z == 0.0) {
		return 0.0;
	}
	vec2 off = at - tap_wave.xy;
	return tap_wave.z * exp(-dot(off, off) * TAP_NEAR);
}

// Over the ground at `at`: how hard the gust blows here (x), and how far it has a thing leaning (y: below 0, back).
vec2 gust_here(vec2 at) {
	if (gust_front.y <= 0.0) {
		return vec2(0.0);
	}
	float behind = gust_front.x - dot(at, GUST_WAY);
	float blows = gust_front.y * smoothstep(-1.4, 1.4, behind) * exp(-GUST_DIES * max(behind, 0.0));
	return vec2(blows, blows * cos(GUST_SPRING * max(behind - 1.0, 0.0)));
}

// How far a point `high` over the foot of `stands` is bent, in the model's own space: rocking about upright (`rocks`: how
// much of that, a crown barely does), and leaning before the gust. `bendy`: how much it gives. (The way is turned into the
// model's space as for one size all ways: near enough for a thing squashed a little.)
vec3 wind_bend(float high, float bendy, mat4 stands, float rocks, float now) {
	vec3 root = stands[3].xyz;   // (this instance's own foot: a MultiMesh's pieces each sway on their own beat)
	vec2 here = gust_here(root.xz);
	float bend = max(high, 0.0) * max(high, 0.0) * bendy;
	float beat = now * 1.4 + root.x * 1.7 + root.z * 1.1;
	float rock = bend * (0.4 + wind + here.x * 0.35) * rocks;
	vec3 way = vec3(GUST_WAY.x, 0.0, GUST_WAY.y) * bend * here.y * GUST_LEAN;
	return vec3(sin(beat) * rock, 0.0, cos(beat * 0.8) * rock * 0.6)
		+ vec3(dot(stands[0].xyz, way), dot(stands[1].xyz, way), dot(stands[2].xyz, way)) / max(dot(stands[0].xyz, stands[0].xyz), 0.0001);
}

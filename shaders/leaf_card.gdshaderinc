// What a leaf's card has in common, whether it falls (leaf_fall3d) or lies (leaf3d): its picture, its colour, and where
// its corner is when it is tipped and turned. The caller gives the sun's light.
uniform sampler2D shapes : filter_linear_mipmap, repeat_disable;
global uniform float wetness;        // 0..1: how wet everything is (SurfaceWeather): wet leaves are dark, and stick
const vec3 LEAF_SUN = vec3(-0.35, 0.80, 0.48);

// Where the card's corner `v` is, off the leaf's middle: the card `size` across, turned `yaw` in its own plane and
// tipped `tilt` up along `e1` (over the ground).
vec3 leaf_corner(vec2 v, float size, vec3 e1, float tilt, float yaw) {
	vec3 side = vec3(-e1.z, 0.0, e1.x);
	vec3 along = e1 * cos(tilt) + vec3(0.0, sin(tilt), 0.0);
	vec2 q = v * size;
	q = vec2(q.x * cos(yaw) - q.y * sin(yaw), q.x * sin(yaw) + q.y * cos(yaw));
	return along * q.x + side * q.y;
}

// How squarely a leaf so tipped faces the sun.
float leaf_faces(vec3 e1, float tilt) {
	return abs(dot(vec3(0.0, cos(tilt), 0.0) - e1 * sin(tilt), LEAF_SUN));
}

// A leaf's colour at a point of its picture `leaf` (its vein's shade in r).
vec3 leaf_colour(vec3 tint, vec4 leaf) {
	return pow(tint, vec3(2.2)) * mix(0.78, 1.0, leaf.r) * leaf.r;
}

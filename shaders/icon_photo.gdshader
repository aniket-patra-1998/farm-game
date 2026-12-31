shader_type canvas_item;
render_mode unshaded, blend_disabled;   // (written as is: straight alpha, the picture kept)
// An item photographed from its own 3D model (IconStyle; the owner's pick C, 30 Dec 2026): the cut-out a little richer,
// whole on a soft shadow at its feet, or an animal's face in a round frame. Sizes are shares of the picture's side.

uniform bool portrait = false;
uniform vec4 used = vec4(0.0, 0.0, 1.0, 1.0);   // where the item is in the cut-out: its corner, its size
uniform float held = 0.55;              // (icon_maker.gd HELD)
uniform float exposed = 1.32;           // how much lighter than on the farm
uniform float richer = 1.22;
uniform float deeper = 0.55;            // how far its darks go down again (a small picture reads by them)
uniform float fills = 0.87;             // how much of the picture the item fills..
uniform float foot = 0.061;             // ..and how far over the picture's foot it stands
uniform vec4 shadow : source_color = vec4(0.275, 0.176, 0.078, 0.46);
uniform vec2 shadow_wide = vec2(0.40, 0.040);   // its half width (of the item's) and height
uniform vec4 ring : source_color = vec4(1.0);   // round a face
uniform float ring_wide = 0.026;

// The farm's own tone curve (Farm3D: filmic, white at 6): bright colours roll off softly, so a white coat keeps its fur.
vec3 filmic(vec3 c) {
	const float SHOULDER = 0.22 * 4.0;
	const float LINEAR = 0.30 * 2.0;
	const float ANGLE = 0.10;
	const float TOE = 0.20;
	const float TOE_UP = 0.01;
	const float TOE_DOWN = 0.30;
	return (c * (SHOULDER * c + ANGLE * LINEAR) + TOE * TOE_UP) / (c * (SHOULDER * c + LINEAR) + TOE * TOE_DOWN)
		- TOE_UP / TOE_DOWN;
}

vec3 rich(vec3 c) {
	c = pow(c, vec3(2.2)) / held * exposed;
	// (by its brightest channel, so a colour keeps its own hue: channel by channel, a yellow chick came out lime)
	float most = max(max(c.r, c.g), max(c.b, 0.0001));
	float shown = pow(max(filmic(vec3(most)).r / filmic(vec3(6.0)).r, 0.0), 1.0 / 2.2);
	shown = mix(shown, shown * shown * (3.0 - 2.0 * shown), deeper);
	vec3 own = pow(c / most, vec3(1.0 / 2.2)) * shown;
	vec3 each = pow(max(filmic(c) / filmic(vec3(6.0)), vec3(0.0)), vec3(1.0 / 2.2));
	each = mix(each, each * each * (3.0 - 2.0 * each), deeper);
	c = mix(own, each, 0.4);   // (some of it all the same: it is what lets a white coat go white in the light)
	return clamp(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, richer), 0.0, 1.0);
}

void fragment() {
	if (portrait) {
		vec4 c = texture(TEXTURE, UV);
		float far = length(UV - 0.5);
		float px = TEXTURE_PIXEL_SIZE.x;
		// (cut out in its ring: the sky is laid behind it in the game, PictureSky)
		float rim = smoothstep(-px, px, far - (0.495 - ring_wide));
		COLOR = vec4(mix(rich(c.rgb), ring.rgb, rim), max(c.a, rim) * (1.0 - smoothstep(-px, px, far - 0.495)));
	} else {
		float side = max(used.z, used.w) / fills;
		vec2 corner = vec2(used.x + used.z * 0.5 - side * 0.5, used.y + used.w - side * (1.0 - foot));
		vec2 at = corner + UV * side;
		vec4 c = all(greaterThan(at, vec2(0.0))) && all(lessThan(at, vec2(1.0))) ? texture(TEXTURE, at) : vec4(0.0);
		vec2 off = (UV - vec2(0.5, 1.0 - foot - 0.022)) / vec2(shadow_wide.x * used.z / side, shadow_wide.y);
		float under = shadow.a * smoothstep(1.35, 0.35, length(off)) * (1.0 - c.a);
		float a = c.a + under;
		COLOR = vec4((rich(c.rgb) * c.a + shadow.rgb * under) / max(a, 0.001), a);
	}
}

shader_type canvas_item;
render_mode unshaded, blend_disabled;   // (written as is: straight alpha, the picture kept)
// A thing of the farm photographed on the phone (IconStyle): the cut-out as rich as the photos made ahead, which it is
// shown beside (IconFrame.laid puts it on the empty corner of the farm).

uniform float held = 0.55;              // (icon_maker.gd HELD)
uniform float exposed = 1.32;           // how much lighter than on the farm
uniform float richer = 1.22;
uniform float deeper = 0.55;            // how far its darks go down again (a small picture reads by them)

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
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(rich(c.rgb), c.a);
}

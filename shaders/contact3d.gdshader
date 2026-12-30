shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The soft dark patch right under an animal or a standing thing, where its body blocks the sky (ambient
// occlusion): what gives it weight on the ground. It is all but black, so it darkens whatever lies under it by
// the same share (wet earth and night grass as much as sunlit lawn), most right under the body (`CORE`) and
// fading out at its rim; `strength` drops as an animal leaves the ground. By night, with no cast shadow to hold
// a thing down, it is drawn stronger (`NIGHT_MORE`).
// An instance whose colour's red is 0 is a sun shade instead (ContactShades.put_sun): an animal's shadow on
// the side away from the sun, for graphics levels where animals cast no real shadow; flat across its middle
// with a soft rim, like the real shadows around it, and weaker than the contact patch.

uniform float strength = 0.38;

global uniform float dark;         // 0..1: how far into the night it is

const vec3 SHADE = vec3(0.012, 0.02, 0.01);
const float CORE = 0.5;            // of the patch's reach, the part right under the body..
const float CORE_SHARE = 0.4;      // ..and its share of the darkness
const float NIGHT_MORE = 0.9;      // how much stronger the shade is drawn in full night
const float MOST = 0.85;           // it never blots the ground out
const float SUN_SHARE = 0.6;       // a sun shade's darkness, of the contact patch's
const float FOOT_DARK = 0.6;       // a foot's shade..
const float FOOT_EDGE = 0.5;       // ..and from where, of its reach, it fades
const float SUN_EDGE = 0.55;       // of its reach, where a sun shade's rim starts

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = SHADE;
	if (COLOR.r < 0.5) {
		ALPHA = min(strength * SUN_SHARE * COLOR.a * (1.0 - smoothstep(SUN_EDGE, 1.0, r)), MOST);
	} else if (COLOR.g < 0.5) {   // (a foot's: dark to its edge, gone a little past it)
		ALPHA = min(FOOT_DARK * COLOR.a * (1.0 - smoothstep(FOOT_EDGE, 1.0, r)) * (1.0 + NIGHT_MORE * dark), MOST);
	} else {
		float soft = 1.0 - smoothstep(0.15, 1.0, r);
		float core = 1.0 - smoothstep(0.0, CORE, r);
		ALPHA = min(strength * COLOR.a * mix(soft, core, CORE_SHARE) * (1.0 + NIGHT_MORE * dark), MOST);
	}
}

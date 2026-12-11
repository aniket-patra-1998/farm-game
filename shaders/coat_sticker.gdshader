shader_type canvas_item;
// An animal's sticker in a coat's colour (the breeding page: scripts/hud/hud_breeding.gd). The part of the picture
// drawn in its kind's own body colour (`body`: white on a hen, pink on a pig, brown on a horse) takes the coat, as
// light or shaded as it was drawn, and a patterned animal wears patches of its mark's colour; outlines, combs,
// beaks, eyes and anything of another colour stay.

uniform vec3 body = vec3(1.0);   // the colour the kind's sticker paints its body (as the file gives it: no hint,
// so it is compared with the picture's own values, which a canvas does not turn to linear light)
uniform vec3 coat = vec3(1.0);
uniform vec3 mark = vec3(1.0);
uniform float marked = 0.0;   // 1: patches of `mark` on the coat

const float NEAR = 0.2;          // how far a pixel's colour may stand from the body's and still be body
const float NEAR_SOFT = 0.6;     // ..fully body within this share of it
const vec2 LIT = vec2(0.6, 0.75);   // of the body's brightness: darker is an outline, not body
const float BRIGHTEST = 1.12;    // a highlight is at most this much lighter than the coat
const vec2 PATCHES = vec2(13.0, 10.0);   // how many patches across and down
const float PATCH_FROM = 0.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float hi = max(c.r, max(c.g, c.b));
	float body_hi = max(body.r, max(body.g, body.b));
	float away = distance(c.rgb / max(hi, 0.001), body / max(body_hi, 0.001));
	float is_body = (1.0 - smoothstep(NEAR * NEAR_SOFT, NEAR, away)) * smoothstep(LIT.x * body_hi, LIT.y * body_hi, hi);
	float patch = smoothstep(PATCH_FROM, PATCH_FROM + 0.1, sin(UV.x * PATCHES.x + 1.3) * sin(UV.y * PATCHES.y + 0.7));
	vec3 wear = mix(coat, mark, patch * marked) * min(hi / max(body_hi, 0.001), BRIGHTEST);
	// (COLOR arrives as the picture's own colour already: only its alpha, which carries any fading, is kept)
	COLOR = vec4(mix(c.rgb, wear, is_body), COLOR.a);
}

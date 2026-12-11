shader_type canvas_item;
// An animal's sticker in a coat's colour (the breeding page: scripts/hud/hud_breeding.gd): its pale body takes the
// coat, and a patterned one wears patches of its mark's colour; outlines, comb, beak and anything coloured stay.

uniform vec3 coat : source_color = vec3(1.0);
uniform vec3 mark : source_color = vec3(1.0);
uniform float marked = 0.0;   // 1: patches of `mark` on the coat

const float PALE_FROM = 0.34;    // a pixel this saturated or more is not body
const float PALE_SOFT = 0.16;
const float LIGHT_FROM = 0.42;   // ..nor one this dark (outlines)
const float LIGHT_FULL = 0.68;
const vec2 PATCHES = vec2(13.0, 10.0);   // how many patches across and down
const float PATCH_FROM = 0.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float sat = hi > 0.0 ? (hi - lo) / hi : 0.0;
	float body = smoothstep(PALE_FROM, PALE_SOFT, sat) * smoothstep(LIGHT_FROM, LIGHT_FULL, hi);
	float patch = smoothstep(PATCH_FROM, PATCH_FROM + 0.1, sin(UV.x * PATCHES.x + 1.3) * sin(UV.y * PATCHES.y + 0.7));
	vec3 wear = mix(coat, mark, patch * marked);
	COLOR = vec4(mix(c.rgb, c.rgb * wear, body), c.a) * COLOR;
}

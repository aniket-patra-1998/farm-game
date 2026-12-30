shader_type canvas_item;
render_mode unshaded, blend_disabled;   // (written as is: straight alpha, the picture kept)
// An item photographed from its own 3D model (IconStyle; the owner's pick C, 30 Dec 2026): the cut-out a little richer,
// whole on a soft shadow at its feet, or an animal's face in a round frame. Sizes are shares of the picture's side.

uniform bool portrait = false;
uniform vec4 used = vec4(0.0, 0.0, 1.0, 1.0);   // where the item is in the cut-out: its corner, its size
uniform float richer = 1.22;
uniform float contrast = 1.06;
uniform float bright = 1.04;
uniform float fills = 0.87;             // how much of the picture the item fills..
uniform float foot = 0.061;             // ..and how far over the picture's foot it stands
uniform vec4 shadow : source_color = vec4(0.275, 0.176, 0.078, 0.46);
uniform vec2 shadow_wide = vec2(0.40, 0.040);   // its half width (of the item's) and height
uniform vec4 back : source_color = vec4(1.0, 0.886, 0.627, 1.0);    // behind a face..
uniform vec4 ring : source_color = vec4(0.910, 0.667, 0.235, 1.0);  // ..and round it
uniform float ring_wide = 0.026;

vec3 rich(vec3 c) {
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, richer);
	return clamp(((c - 0.6) * contrast + 0.6) * bright, 0.0, 1.0);
}

void fragment() {
	if (portrait) {
		vec4 c = texture(TEXTURE, UV);
		float far = length(UV - 0.5);
		float px = TEXTURE_PIXEL_SIZE.x;
		vec3 col = mix(back.rgb, rich(c.rgb), c.a);
		col = mix(col, ring.rgb, smoothstep(-px, px, far - (0.495 - ring_wide)));
		COLOR = vec4(col, 1.0 - smoothstep(-px, px, far - 0.495));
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

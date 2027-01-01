shader_type canvas_item;
// A photo filling its place with round corners (PhotoView): `size` in pixels, a radius for each corner.

uniform vec2 size = vec2(100.0);
uniform vec4 corners = vec4(0.0);   // top left, top right, bottom right, bottom left
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);   // the part of the photo shown: its corner, its size

varying vec2 at;
varying vec4 tint;

void vertex() {
	tint = COLOR;   // (in fragment() it has the picture in it already)
	at = UV * size;
}

void fragment() {
	vec2 c = at - size * 0.5;
	float r = c.x < 0.0 ? (c.y < 0.0 ? corners.x : corners.w) : (c.y < 0.0 ? corners.y : corners.z);
	vec2 q = abs(c) - size * 0.5 + r;
	float out_by = min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
	vec4 shown = texture(TEXTURE, part.xy + UV * part.zw);
	COLOR = tint * vec4(shown.rgb, shown.a * clamp(0.5 - out_by, 0.0, 1.0));
}

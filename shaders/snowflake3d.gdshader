shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;
// A flake of falling powder snow (SnowFall; owner, 14 Dec: the snow sheet's C, "fine powder, steady", and right at
// every time of day). It faces the camera and is sized in screen pixels, never under MIN_PX, so it cannot fall
// under a pixel and flicker as the powder on the ground once did; it is lit as everything is (the sun, the moon,
// the lamps), so it is white by day, gold at dusk and dim moonlit blue by night.

uniform float flake_share = 0.0035;   // a flake's size, of the screen's height (the sheet's C: 2.5 px of 720)
uniform float softness = 0.45;     // how soft its edge is, of its radius
uniform float sway = 0.15;         // how far a flake sways side to side as it falls, in tiles
const float SWAY_RATE = 1.3;       // its sways a second (each flake starts at its own point of the sway)
uniform vec3 own_light = vec3(0.16, 0.18, 0.24);   // a little light of its own: snow catches what light there is
                                                   // (lit only by the moon, a flake read as grey dust at night)
const float MIN_PX = 2.0;          // never drawn smaller than this, whatever the zoom

varying vec3 up_view;

void vertex() {
	// face the camera square on (a quad built in view space), keeping the particle's own place and scale
	float scale = length(MODEL_MATRIX[0].xyz);
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	at.x += sin(TIME * SWAY_RATE + float(INSTANCE_ID) * 2.399) * sway;
	// world units in a screen pixel (the camera is orthographic: the same everywhere in the view)
	float per_px = 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float size = max(flake_share * VIEWPORT_SIZE.y * scale, MIN_PX) * per_px;
	MODELVIEW_MATRIX = mat4(vec4(size, 0, 0, 0), vec4(0, size, 0, 0), vec4(0, 0, 1, 0), at);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	up_view = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

#include "res://shaders/soft_light.gdshaderinc"
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.96, 0.97, 1.0);
	ALPHA = (1.0 - smoothstep(1.0 - softness, 1.0, r)) * COLOR.a;
	NORMAL = normalize(up_view);   // lit as the snow lying on the ground is (turned to the camera it read as grey dust)
	ROUGHNESS = 1.0;
	EMISSION = own_light;
	EMISSION += ALBEDO * soft_light(VIEW_MATRIX, NORMAL, VIEW, METALLIC, CAMERA_VISIBLE_LAYERS);
}

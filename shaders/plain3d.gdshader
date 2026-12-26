shader_type spatial;
render_mode cull_disabled;
// A plain solid surface in one colour (or its corners' own): window glass, which glows as the lamps are lit
// (ModelKit.set_window_glow), the farm's earth where its edge is seen (Ground3D), what falls from a tree (FallingBits). As the engine's own plain
// material, and lit from the side away from the sun as all the farm is (soft_light.gdshaderinc).

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.0);   // the light it gives itself..
uniform float strength = 0.0;                   // ..this strongly
uniform float roughness = 1.0;
uniform float specular = 0.5;
uniform bool by_corner = false;                 // coloured by its corners..
uniform bool as_shown = false;                  // ..given as the screen shows a colour

#include "res://shaders/soft_light.gdshaderinc"
void fragment() {
	vec3 own = as_shown ? pow(COLOR.rgb, vec3(2.2)) : COLOR.rgb;
	ALBEDO = by_corner ? albedo * own : albedo;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	EMISSION = glow * strength;
	EMISSION += ALBEDO * soft_light(VIEW_MATRIX, NORMAL, VIEW, METALLIC, CAMERA_VISIBLE_LAYERS);
}

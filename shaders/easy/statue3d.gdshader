shader_type spatial;
render_mode cull_back, unshaded;
// A statue carved from one of the farm's own animals (DecorModel._animal_statue): the animal's colours give way
// to one stone, darker where its coat was dark, so its markings still read. Matt and still; one shared material.

uniform vec3 deep : source_color = vec3(0.42, 0.42, 0.44);   // the stone where the animal was dark..
uniform vec3 pale : source_color = vec3(0.7, 0.71, 0.72);    // ..and where it was light

#include "res://shaders/soft_light.gdshaderinc"
#define EASY_LIGHT
#include "res://shaders/easy_light.gdshaderinc"
void fragment() {
	float light = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(deep, pale, 0.3 + 0.7 * smoothstep(0.05, 0.9, light));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	ALBEDO = easy_hazed(ALBEDO * easy_plain(INV_VIEW_MATRIX, NORMAL) + EMISSION, INV_VIEW_MATRIX, VERTEX);
}

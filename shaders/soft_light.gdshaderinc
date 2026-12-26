// The farm's soft second light, sky-coloured, from the side away from the sun (Farm3D `fill`), added by each lit shader
// itself in its last line: as a light of the engine's it cost a middle phone 4 to 5 ms of a frame's 27 to 32 (an A069,
// 26 Dec), for the same look. (On the low level the shader works out the sun too: easy_light.gdshaderinc.)
#ifndef SOFT_LIGHT
#define SOFT_LIGHT
global uniform vec3 easy_fill_from;   // where it comes from (EasyLight.tell)
global uniform vec3 easy_fill;        // its colour times its strength, in the light's own scale
const uint STUDIO_UNSEEN = 0x80000u;  // a layer an item picture's camera does not see: its studio has its own (IconMaker)

// The light it gives a surface facing `n`, seen from `v` (the eye's space), of which `metal` is metal.
vec3 soft_light(mat4 view, vec3 n, vec3 v, float metal, uint layers) {
	if ((layers & STUDIO_UNSEEN) == 0u) {
		return vec3(0.0);
	}
	float lit = clamp(dot(n, mat3(view) * easy_fill_from), 0.0, 1.0);
#ifdef FINISHED   // (as the shared finish lights: finish.gdshaderinc `light`)
	float turned = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	return easy_fill * (1.0 - metal) * (FINISH_SUN * lit + FINISH_SKY * (1.0 - lit)
		+ FINISH_EDGE * turned * turned * turned * lit * FINISH_RIM);
#else
	return easy_fill * (1.0 - metal) * lit;
#endif
}
#endif

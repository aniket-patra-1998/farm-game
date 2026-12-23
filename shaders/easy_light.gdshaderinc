// The farm's light worked out by the shader itself (EasyLight: the low level): the sun, the fill from the other
// side and the sky's own light, as Farm3D sets them, and nothing else. An unshaded material with this costs a weak
// phone far less than the engine's lighting for the same look (A05s, 23 Dec: about 65 ms of 163 a frame).
global uniform vec3 easy_sun_from;    // where the sun (by night the moon) is, from the farm
global uniform vec3 easy_sun;         // its light: colour times strength, in the light's own scale
global uniform vec3 easy_fill_from;
global uniform vec3 easy_fill;
global uniform vec3 easy_sky;         // the light from all round

global uniform vec4 easy_fog;         // the haze's colour, and how thick it is at most
global uniform vec4 easy_fog_reach;   // how far off it begins and is full; the mist's height, and how thick by its foot

// A shader's colours are in the light's own scale on the phones' renderer, but as the screen shows them on the
// Compatibility one (computers without Vulkan, the tools' pictures), which brings ALBEDO to the light's scale itself:
// there the light is given as the screen shows it too.
vec3 easy_scaled(vec3 light) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(light, vec3(1.0 / 2.2));
#else
	return light;
#endif
}

// The light on a surface facing `n` (the eye's space), as the engine lights a plain matte one.
vec3 easy_plain(mat4 inv_view, vec3 n) {
	vec3 w = normalize((inv_view * vec4(n, 0.0)).xyz);
	return easy_scaled(easy_sky + easy_sun * max(dot(w, easy_sun_from), 0.0) + easy_fill * max(dot(w, easy_fill_from), 0.0));
}

// `col` in the weather's haze, as the engine's depth fog draws it (`v` in the eye's space). The engine's own costs a
// weak phone 12 ms a frame, and turning it on as rain begins made every material anew: a second at 200 ms a frame.
vec3 easy_hazed(vec3 col, mat4 inv_view, vec3 v) {
	if (easy_fog.a <= 0.0) {
		return col;
	}
	float mist = (easy_fog_reach.z - (inv_view * vec4(v, 1.0)).y) * easy_fog_reach.w;
	float haze = easy_fog.a * smoothstep(easy_fog_reach.x, easy_fog_reach.y, length(v));
	float share = clamp(max(haze, mist), 0.0, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(mix(pow(max(col, vec3(0.0)), vec3(2.2)), easy_fog.rgb, share), vec3(1.0 / 2.2));   // (mixed as light, as there)
#else
	return mix(col, easy_fog.rgb, share);
#endif
}

#ifdef EASY_FINISH
// ..and as the shared finish lights it (finish.gdshaderinc `light`).
vec3 easy_finish(mat4 inv_view, vec3 n) {
	vec3 w = normalize((inv_view * vec4(n, 0.0)).xyz);
	float sun = clamp(dot(w, easy_sun_from), 0.0, 1.0);
	float fill = clamp(dot(w, easy_fill_from), 0.0, 1.0);
	return easy_scaled(easy_sky * FINISH_AMBIENT + easy_sun * mix(FINISH_SKY, FINISH_SUN, sun)
		+ easy_fill * mix(FINISH_SKY, FINISH_SUN, fill));
}
#endif

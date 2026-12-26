// A colour painted into a mesh (its vertices) is as the screen shows it. The game's renderer (Mobile, on phones and
// computers alike) works in the light's own scale, and the engine brings a material's own colour (`source_color`) over to
// it but not a vertex's, so everything merged came out washed: a tree's trunk grey, its fruit pale (found 26 Dec; the
// owner picked the colours as painted, for trees first and then for everything). (2.2 is near enough the screen's own
// curve; the very darks differ a little.)
vec3 paint_true(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;   // (it takes colours as the screen shows them)
#else
	return pow(max(c, vec3(0.0)), vec3(2.2));
#endif
}

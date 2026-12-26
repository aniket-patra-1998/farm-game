shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Water running over a rim in a sheet into the water below (a fountain's bowl spilling into its basin), and the
// rings it sends out over that water (DecorMotion.falls, .landing; owner, 13 Dec: the fountain's water stood still).
// Moved wholly here from the time: the sheet is strands running down, whole at the lip and breaking into drops as
// they fall, foaming where they land; the rings go out from where it lands and fade. Opaque, cut out where there is
// no water (cheaper than blending on a phone, and nothing see-through can paint over it). Frozen water has none.
uniform bool rings = false;       // the rings on the water below (UV.y: 0 where the sheet lands .. 1 their reach);
                                  // else the sheet (UV.y: 0 at the lip .. 1 its foot; UV.x: round it)
uniform float speed = 1.5;        // how many of its lengths the sheet runs down a second
uniform float strands = 44.0;     // how many strands round it
uniform float ring_count = 3.0;   // rings out at once
uniform float ring_speed = 0.5;   // how many ring gaps they go out a second
uniform vec3 deep : source_color = vec3(0.36, 0.66, 0.80);
uniform vec3 pale : source_color = vec3(0.80, 0.93, 0.97);
global uniform float water_ice;   // 0..1: still water frozen over (SurfaceWeather: deep winter)
global uniform float dark;        // 0..1: how far into the night it is

const float LIP = 0.14;           // the top of the sheet, still whole before it breaks into strands
const float FOAM = 0.82;          // where the foam begins, down the sheet

float own_of(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

#include "res://shaders/soft_light.gdshaderinc"
void fragment() {
	if (water_ice > 0.5) {
		discard;
	}
	vec3 col;
	if (rings) {
		float wave = fract(UV.y * ring_count - TIME * ring_speed + own_of(floor(UV.x * 7.0)) * 0.08);
		float ring = smoothstep(0.0, 0.1, wave) * (1.0 - smoothstep(0.12, 0.3, wave));
		if (ring * (1.0 - UV.y) < 0.3) {
			discard;
		}
		col = pale;
	} else {
		float lane = floor(UV.x * strands);
		float own = own_of(lane);
		float across = abs(fract(UV.x * strands) - 0.5) * 2.0;   // 0 in a strand's middle .. 1 at its edge
		float wide = mix(1.0, 0.45 + 0.4 * own, smoothstep(LIP, 0.5, UV.y));   // whole at the lip, strands below
		float run = fract(UV.y * (1.6 + own) - TIME * speed * (0.85 + 0.3 * own) + own);
		float breaks = smoothstep(0.35, 1.0, UV.y) * 0.45;   // lower down, a strand breaks into drops
		if (across > wide || run < breaks) {
			discard;
		}
		col = mix(deep, pale, 0.25 + 0.5 * smoothstep(0.5, 1.0, run) + 0.25 * (1.0 - across));
		col = mix(col, pale, smoothstep(FOAM, 1.0, UV.y));   // white where it lands
	}
	ALBEDO = col;
	EMISSION = col * 0.12 * (1.0 - dark);   // (water catches the sky: never as dull as stone beside it)
	ROUGHNESS = 0.2;
	SPECULAR = 0.45;
	EMISSION += ALBEDO * soft_light(VIEW_MATRIX, NORMAL, VIEW, METALLIC, CAMERA_VISIBLE_LAYERS);
}

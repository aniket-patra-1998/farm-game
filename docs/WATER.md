# Water (our own touch, beyond FarmVille's flat blue)

Every water on the farm is one material (`DecorMotion.water`, `pond_water`; shaders/water3d.gdshader), so it
all looks and behaves alike and costs nothing to script.

- **Look** (owner, 23 Dec: the old one was "too pale and it looks too thick not elegant and lively at all"; his pick,
  the bright blue of three): clear water over a pale bed. The deeper it is (a pond mesh's UV.x runs from middle to
  shore) the more of the bed's red, then green, it takes away (`takes`), so shallows are turquoise and the middle a
  deep blue. Two sheets of ripples slide across each other, from one small picture (art/textures/water_ripples.png,
  tools/make_water_ripples.py: slope, the web of light on the bed, clouds); they gather soft light on the bed, bend
  what it shows, and glint in fine flecks where they face the sun (still: no hard foam line, no blinking sparks). A
  basin with no shore (well, fountain, birdbath, trough) is one depth all over.
- **Low** (Quality `water_mirror` off): the same water by one look-up of the picture instead of three, with no mirror
  and no swimmers' images.
- **Weather** (global shader values, set only through `ShaderGlobals`): `rain` (how hard it rains this moment:
  `SurfaceWeather`) fills every water with small rings; `wind` hurries its light and ripples; a gust passing over ruffles it (`blown`); `snow_cover` over
  about a half freezes it to pale ice; `dark` turns its glints into the moon's glitter.
- **Rings** (`WaterRings`, one draw for all of them, asleep while the water is still): a swimmer's wake, a
  splash where water is tapped (`Objects3D.splash`, from the tap that pokes the thing).
- **Where a thing's water is**: `Objects3D.water_in` finds the biggest sheet of the kit's water in what is drawn
  for a building or a decoration (files, built models and batched decorations alike), once, when its view is
  built. Nothing lists waters by name: a new thing with water just works.
- **A pond's life** (`PondLife`, one for each pond standing on the farm, never for a picture of one): fireflies by
  night, one draw, none by day. (Its dragonflies, frog and leaping fish went on 23 Dec: balls and boxes, each its own
  draws; owner: "do we really need the dragon flies? Also they don't look very nice".)
- **Birds that swim**: (each floats by its back's height, `Animal3D._draught`, whatever its neck) the animals of a home with a pond (the Duck Pond) float while they are over its water
  (`BuildingFill._swim` sets `Animal3D.afloat`): they sit low, legs under the surface, leave a ring now and
  then, and when they feed they dabble, tipping forward with head under and tail up. Asleep they stay level.
  Now and then one rises in the water and beats its wings, a splash of rings at each stroke (owner, 23 Dec;
  `AnimalBehaviour.WATER_FLAPS`). Each shows in the water as it is: its own mesh drawn once more, upside down on the
  surface (`DecorMotion.swimmer`, its material_overlay while afloat and near). On a frozen pond they stand on the ice. The small pond's two ducks dabble too (shaders/orbit3d `dip`).
- **Animals that drink**: an animal standing near its yard's water trough (`BuildingModel.troughs`) now and
  then walks up to it and lowers its head to the water (`AnimalBehaviour.drink_at`, `drinking`).

Not the one water, by the draw budget: a harvesting building's yard trough and the Spa's pool are painted
water in the same blue (`BuildingModel.STILL_WATER`). They do not move, take rain or freeze; the real water
would be a draw more than a building's eight.

## Mirror (owner's pick, 17 Dec: "I like the water")
Every water shows the sky as the hour and the clouds have it (`WaterMirror.set_sky`, told by Farm3D.set_daylight; a
moonlit blue at night), the farm above it, a warm streak and a small pool of light from each lamp near it at night,
and the ground's own rain rings (rain_rings.gdshaderinc), which bend what it shows. The rings on it (ring3d) carry the
same picture out of place, light toward the sun and deep away from it: shaders/water_look.gdshaderinc is what both
share. The water is unshaded and lights itself by `daylight` (`Farm3D._on_level_ground`), cheaper than the engine's light and
the same in both renderers; the phones' one brings bright colours out paler, which `PHONE_VIVID` and `PHONE_DEEP` make
up for. **Judge its look with the phones' renderer**: `apt-get install mesa-vulkan-drivers`, then godot with
`--rendering-driver vulkan --rendering-method mobile` (the tools' pictures are the Compatibility one's).
The mirror (WaterMirror, on Farm3D) is a kept picture (owner, 22 Dec: "looks even
better but also is way cheaper"): the farm's camera never turns, so what a water shows does not change as the view
slides and zooms. One camera under the water's plane (PondModel.WATER_LEVEL), framed on the waters in view
(`Objects3D.still_waters`), draws one picture, and every water finds its place in it by where it is in the world. It
is drawn again when other waters come into view, a second after the farm changes, when the light has moved on, and
every twenty seconds (at four, trees caught at another sway made it jump); with no water in view, nothing is drawn. It shows only what stands still near the water
(`WaterMirror.show_still` puts it on the mirror's layer): never an animal, a sign or the ground. Raised water (a
birdbath, a trough, a well) shows the sky, not the mirror, which holds only at the ground's level. Quality
`water_mirror`: off on low (the picture is not drawn; the water keeps its sky). Puddles are still the ground's own (next).

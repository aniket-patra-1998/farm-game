class_name PictureSky
extends RefCounted
## The sky behind an animal's portrait (ItemIcons): the farm's own, at this hour and in this weather, as the panels'
## strip of sky has it (SkyBand; the owner's idea, 31 Dec). Each look is drawn ahead of time by that strip's own shader
## (tools/make_photos), so a card costs nothing while it is shown; nothing in it moves (a dozen small skies all moving
## would draw the eye off the animals). A portrait is kept as a cut-out in its white ring, and laid on the sky here.

## A look -> how dark, how wet and how snowy the farm is in it (what sky_band.gdshader is given).
const LOOKS := {
	"day": [0.0, 0.0, 0.0], "dusk": [0.5, 0.0, 0.0], "night": [1.0, 0.0, 0.0],
	"rain": [0.0, 1.0, 0.0], "rain_night": [1.0, 1.0, 0.0],
	"snow": [0.0, 0.0, 1.0], "snow_night": [1.0, 0.0, 1.0],
}
const NAMED := "sky.%s"          # a look's picture among the photos
const FALLING := 0.5             # this much rain or snow shows it..
const DUSK_FROM := 0.27          # ..and this dark is evening (or early morning)..
const NIGHT_FROM := 0.72         # ..and this dark night (where the strip's own colours are half way)
const UNITS := 100.0             # the strip is drawn this many units across (its stars, streaks and flakes by it)..
const SUN := 0.29                # ..its sun and moon here along it, clear of the ring..
const SCALE := 47.0              # ..and its sun, moon and clouds as on a strip this tall
const ROUND := 0.482             # the sky's own edge, under the ring

static var _skies := {}          # "look side" -> Image


## The look of the farm's sky now.
static func now() -> String:
	var dark := float(ShaderGlobals.value(&"dark"))
	var late := "_night" if dark > NIGHT_FROM else ""   # not-ui
	if float(Game.weather().get("snow", 0.0)) > FALLING:
		return "snow" + late
	if float(ShaderGlobals.value(&"rain")) > FALLING:
		return "rain" + late
	return "night" if late != "" else ("dusk" if dark > DUSK_FROM else "day")


## Whether item `id`'s picture is a portrait, with a sky behind it.
static func behind(id: String) -> bool:
	if id.begins_with(ItemIcons.PEN) or id.begins_with(ItemIcons.UI):
		return false
	return bool(IconFrame.rule_of(ItemIcons.base_of(id)).get("portrait", false))


## The portrait `cut` on the sky of `look`, `side` pixels across.
static func laid(cut: Image, look: String, side: int) -> Image:
	var sky := _sky(look, cut.get_width())
	if sky == null:
		return cut
	var out := sky.duplicate() as Image
	out.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), Vector2i.ZERO)
	if side != out.get_width():   # (sized with its sky: a cut-out's own edges would darken)
		out.resize(side, side, Image.INTERPOLATE_CUBIC if side > out.get_width() else Image.INTERPOLATE_TRILINEAR)
	return out


static func _sky(look: String, side: int) -> Image:
	var key := "%s %d" % [look, side]
	if not _skies.has(key):
		var img := Image.new()
		if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(ItemIcons.photo_file(NAMED % look))) != OK:
			return null
		img.convert(Image.FORMAT_RGBA8)
		if img.get_width() != side:
			img.resize(side, side, Image.INTERPOLATE_CUBIC)
		# (on clear white, not clear black: a small card's ring keeps its white edge)
		var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
		out.fill(Color(1, 1, 1, 0))
		out.blend_rect(img, Rect2i(0, 0, side, side), Vector2i.ZERO)
		_skies[key] = out
	return _skies[key]


static func release_statics() -> void:
	_skies.clear()

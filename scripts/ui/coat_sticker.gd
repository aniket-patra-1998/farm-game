class_name CoatSticker
extends RefCounted
## An animal's sticker wearing its coat: the part of its kind's picture drawn in the kind's body colour (white on a
## hen, pink on a pig, brown on a horse: data/breeding.json `sticker`) takes the coat, as light or shaded as it was
## drawn, and a patterned animal wears patches of its mark's colour; outlines, combs, beaks and eyes stay.
##
## The one way a bred (or breeding) animal's picture is coloured, for the whole game: ItemIcons.sticker_of gives it
## to every card (breeding, the fathers for sale, the Stud Book), and a bred animal's photo shows it until the photo
## is made (ItemIcons._meanwhile). Before, the breeding page painted its own cards with a shader and every other
## place showed the plain kind: the fathers for sale all looked alike (the owner, 14 Dec).

const NEAR := 0.2          # how far a pixel's colour may stand from the body's and still be body
const NEAR_SOFT := 0.6     # ..fully body within this share of it
const LIT := Vector2(0.6, 0.75)   # of the body's brightness: darker is an outline, not body
const BRIGHTEST := 1.12    # a highlight is at most this much lighter than the coat
const PATCHES := Vector2(13.0, 10.0)   # how many patches across and down
const PATCH_FROM := 0.2

static var _bodies := {}   # kind -> the colour its sticker draws its body


## The coat `id` wears: a bred animal's own; a plain one's from its line (a plain horse is chestnut, a plain hen
## white: BreedingSystem.look); {} for an animal no line breeds.
static func look(id: String) -> Dictionary:
	if BreedId.is_bred(id):
		return BreedId.look_of(id)
	var line := Game.breeding.line_of(id)
	return Game.breeding.look(line, id) if line != "" else {}


## [coat, mark] that `id` wears (mark "" when plain).
static func worn(id: String) -> Array[String]:
	var l := look(id)
	if l.is_empty():
		return ["", ""] as Array[String]
	var plain := str(l.get("pattern", "")) == BreedId.PLAIN
	return [str(l.get("coat", "")), "" if plain else str(l.get("mark", ""))] as Array[String]


## The colour `kind`'s sticker draws its body in, or null when no line gives one (its picture is shown as drawn).
static func body_of(kind: String) -> Variant:
	if _bodies.is_empty():
		for line: String in Game.breeding.lines():
			_bodies.merge(Game.breeding.line(line).get("sticker", {}))
	return Color(str(_bodies[kind])) if _bodies.has(kind) else null


## `plain` (the kind's sticker) wearing `id`'s coat; `plain` itself when the kind has no body colour or `id` no coat.
static func painted(plain: Image, id: String) -> Image:
	var kind := BreedId.kind_of(id)
	var body: Variant = body_of(kind)
	var on := worn(id)
	if body == null or on[0] == "" or plain == null or plain.is_empty():
		return plain
	return paint(plain, body, CoatLook.colour(on[0]), CoatLook.colour(on[1]) if on[1] != "" else Color.WHITE,
		on[1] != "")


## How much pixel `c` is of the body drawn in `body` (0..1): near its hue, and not darker than an outline.
static func body_share(c: Color, body: Color) -> float:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var body_hi := maxf(body.r, maxf(body.g, body.b))
	var hue := Vector3(c.r, c.g, c.b) / maxf(hi, 0.001)
	var away := hue.distance_to(Vector3(body.r, body.g, body.b) / maxf(body_hi, 0.001))
	return (1.0 - smoothstep(NEAR * NEAR_SOFT, NEAR, away)) * smoothstep(LIT.x * body_hi, LIT.y * body_hi, hi)


## The painting itself (shaders/coat_sticker.gdshader did it per card before; one picture a look now, kept).
static func paint(plain: Image, body: Color, coat: Color, mark: Color, marked: bool) -> Image:
	var img := plain.duplicate() as Image
	var mipmapped := img.has_mipmaps()
	img.clear_mipmaps()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var body_hi := maxf(body.r, maxf(body.g, body.b))
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		var v := (y + 0.5) / h
		var row_patch := sin(v * PATCHES.y + 0.7)
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var hi := maxf(c.r, maxf(c.g, c.b))
			var is_body := body_share(c, body)
			if is_body <= 0.0:
				continue
			var wear := coat
			if marked:
				var u := (x + 0.5) / w
				var patch := smoothstep(PATCH_FROM, PATCH_FROM + 0.1, sin(u * PATCHES.x + 1.3) * row_patch)
				wear = coat.lerp(mark, patch)
			var lit := minf(hi / maxf(body_hi, 0.001), BRIGHTEST)
			var out := Color(c.r, c.g, c.b).lerp(Color(wear.r * lit, wear.g * lit, wear.b * lit), is_body)
			img.set_pixel(x, y, Color(out.r, out.g, out.b, c.a))
	if mipmapped:
		img.generate_mipmaps()
	return img

class_name CardFace
extends BaseButton
## One card of a CardList, light enough for thousands of items: a single node that draws itself (its picture, its
## mastery stars, its name, a line and its price), reused for whatever item scrolls into its place (`show_face`).
## Each card is a framed tile, as Hay Day's and Township's shops are (owner, 29 Nov: "borders around each icon"):
## a white rounded face with a warm edge and a soft drop, a pale one when locked, darker while pressed; the price is
## its coin, gem or lock and a bold number. Only that small icon is a child (the sticker icon).
## A face is a Dictionary: name, line (and line_colour, a theme colour), badge ([icon kind, words, short]) or bar
## ([share, words]: a pill filled that far) or neither, locked, stars ([earned, progress] or empty), long (words for
## a long press), buyable (kept as meta for tests and the panel). In the picture's place a card may show a ring
## (`ring`: [share, words], a collection's progress) or a sticker icon (`icon`: [kind, tint, faded], a ribbon).

const NAME_LEAST := 0.86   # a card's name may shrink to fit to this share of the floor (12 dp of 14 on a phone)
const SLIVER := 4.0   # the least a pill's fill shows (px), once anything is done
const LEAD_RADIUS := 3   # the rounding of a filling pill's leading edge (px)
const TIDIED := ["line", "long", "count"]   # a face's words whose numbers are written short (a name has none)
const NAME_LINES := 2     # a long name wraps to at most this many lines
const SPACE := 2.0        # px between the parts of a card, top to bottom
const LOCKED_PICTURE := Color(1, 1, 1, 0.45)
const ICON_INSET := 8.0   # the badge's icon is this much smaller than the badge is high
const PRICE_GAP := 0.2    # between the price's icon and its number, of the price's height
const STARS_WIDE := 3.4   # the stars' width, in stars (MasteryStars)
const LINE_JOIN := " · "  # between the parts of a card's line
const TILE_DROP_ALPHA := 0.9   # the tile's drop below it: its edge colour, nearly solid
const RING_PICTURE_INSET := 0.2   # a set's picture inside its ring: this share of the ring in from each side

static var _badge: StyleBoxFlat
static var _gold: StyleBoxFlat   # a progress pill's fill
static var _soft: StyleBoxFlat   # the highlight while pressed
static var _tiles := {}          # "normal" / "locked" / "pressed" -> the tile's box

var id := ""
var face: Dictionary = {}
var picture: Texture2D
var picture_top := 0.0   # where the picture was last drawn from the top (cards in a row hold it level)

var _pic: RID        # the picture on its own canvas item (drawn under the words)
var _icon: UiIcon    # the badge's icon
var _big: UiIcon     # a sticker icon in the picture's place, made when a face first asks for one


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(UiTheme.size("card_width"), UiTheme.size("card_icon") + UiTheme.size("card_words"))
	size = custom_minimum_size
	_pic = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_pic, get_canvas_item())
	_icon = UiIcon.make("coin", UiTheme.size("badge_height") - ICON_INSET)
	_icon.visible = false
	add_child(_icon)
	UiFx.press_bounce(self)
	UiKit.long_press_name(self, "")
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RenderingServer.free_rid(_pic)


## The height this card's face needs to draw whole: its padding, picture, a name's full NAME_LINES (the room
## `_draw` keeps so a row's pictures stand level), stars, line and badge. A card list grows its cards to the
## tallest face shown, so a seed's stars and price never run into the card below. (No text is measured: cheap.)
func needed_height() -> float:
	var font := get_theme_default_font()
	var total := UiTheme.size("card_icon") + SPACE + font.get_height(UiTheme.text_px("font_card")) * NAME_LINES + SPACE
	total += UiTheme.size("badge_height") if _badged(face) or face.has("bar") else 0.0
	if not (face.get("stars", []) as Array).is_empty():
		total += SPACE + UiTheme.size("mastery_star") + MasteryStars.BAR_GAP + UiTheme.size("mastery_bar")
	total += (SPACE + font.get_height(UiTheme.text_px("font_card_small"))) if str(face.get("line", "")) != "" else 0.0
	return total + 2.0 * UiTheme.size("card_pad")


## Shows item `new_id` with `new_face` and its `new_picture` on this card.
func show_face(new_id: String, new_face: Dictionary, new_picture: Texture2D) -> void:
	id = new_id
	face = new_face
	for k in TIDIED:   # (numbers in a card's words the one way, UiTheme.tidy; copied only when one changes)
		if face.has(k):
			var said := str(face[k])
			var tidied := UiTheme.tidy(said)
			if tidied != said:
				if is_same(face, new_face):
					face = new_face.duplicate()
				face[k] = tidied
	picture = new_picture
	tooltip_text = str(face.get("long", "")) if str(face.get("long", "")) != "" else str(face.get("name", ""))
	set_meta(&"buyable", bool(face.get("buyable", false)))
	var locked := bool(face.get("locked", false))
	queue_redraw()


func _draw() -> void:
	var locked := bool(face.get("locked", false))
	var mode := get_draw_mode()
	var state := "pressed" if mode in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else ("hover" if mode == DRAW_HOVER else "normal")
	var drop := UiTheme.size("tile_drop")
	draw_style_box(_tile("pressed" if state != "normal" else ("locked" if locked else "normal")),
		Rect2(Vector2.ZERO, size - Vector2(0, drop)))
	var font := get_theme_default_font()
	var pad := UiTheme.size("card_pad")
	var inside := size.x - 2.0 * pad
	var pic_side := UiTheme.size("card_icon")
	var stars: Array = face.get("stars", [])
	var stars_high := UiTheme.size("mastery_star") + MasteryStars.BAR_GAP + UiTheme.size("mastery_bar")
	var line_px := UiTheme.text_px("font_card_small")
	var name := str(face.get("name", ""))
	var name_px := fitted_px(font, name, inside, UiTheme.text_px("font_card"))
	name = fitted_name(font, name, inside, name_px)
	var line := str(face.get("line", ""))
	var name_high := font.get_multiline_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, inside, name_px, NAME_LINES).y
	var badge_high := UiTheme.size("badge_height") if _badged(face) or face.has("bar") else 0.0
	var total := pic_side + SPACE + name_high + SPACE + badge_high
	total += (SPACE + stars_high) if not stars.is_empty() else 0.0
	total += (SPACE + font.get_height(line_px)) if line != "" else 0.0
	# Where the card has the room, it keeps a name's full NAME_LINES, so in a row of cards the pictures, lines and
	# badges stand level whether a name takes one line or two (a one-line name sits in the middle of its room).
	var name_room := clampf(font.get_height(name_px) * NAME_LINES, name_high, maxf(name_high,
		size.y - 2.0 * pad - (total - name_high)))
	total += name_room - name_high
	# Likewise a badge's or bar's room is kept where there is room, so a card with a bar (a ribbon on its way)
	# stands level with its neighbours that have none (the content is centred, and the bar made it taller).
	var footer_room := clampf(UiTheme.size("badge_height"), badge_high, maxf(badge_high, size.y - 2.0 * pad - total))
	total += footer_room - badge_high
	# And the mastery stars' room: in a shelf where some cards have stars (a tree mastered) and some none, the
	# pictures, names and prices stand level along the row (the stars' place left empty).
	var stars_room := (SPACE + stars_high) if not stars.is_empty() else 0.0
	stars_room = clampf(SPACE + stars_high, stars_room, maxf(stars_room, size.y - 2.0 * pad - total))
	total += stars_room - ((SPACE + stars_high) if not stars.is_empty() else 0.0)
	var y := maxf(pad, (size.y - total) / 2.0)
	picture_top = y
	# The picture, on its own canvas item (the shine).
	RenderingServer.canvas_item_clear(_pic)
	var spot := Rect2((size.x - pic_side) / 2.0, y, pic_side, pic_side)
	if _big != null:
		_big.visible = face.has("icon")
	if face.has("ring") and face.get("ring_picture") is Texture2D:
		# A set's own picture in its ring, its count on it (owner, 28-29 Nov: "where are the collection icons?").
		ProgressRing.paint(self, spot, float(face["ring"][0]), "", font)
		var inner := spot.grow(-spot.size.x * RING_PICTURE_INSET)
		draw_texture_rect(face["ring_picture"], inner, false)
	elif face.has("ring"):
		ProgressRing.paint(self, spot, float(face["ring"][0]), str(face["ring"][1]), font)
	elif face.has("icon"):
		_show_big(spot)
	elif picture != null:
		RenderingServer.canvas_item_add_texture_rect(_pic, spot, picture.get_rid(), false,
			LOCKED_PICTURE if locked else Color.WHITE)
	if str(face.get("count", "")) != "":
		_draw_count(font, spot)
	y += pic_side + SPACE
	if not stars.is_empty():
		var wide := UiTheme.size("mastery_star") * STARS_WIDE
		MasteryStars.paint(self, Rect2((size.x - wide) / 2.0, y, wide, stars_high), int(stars[0]), float(stars[1]))
	y += stars_room
	draw_multiline_string(font, Vector2(pad, y + (name_room - name_high) / 2.0 + font.get_ascent(name_px)), name,
		HORIZONTAL_ALIGNMENT_CENTER, inside, name_px, NAME_LINES, UiTheme.color("ink"))
	y += name_room + SPACE
	if line != "":
		line = fitted_line(font, line, size.x, line_px)   # (never cut mid-word: "200 coin", "53 coins ·")
		var room := inside if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, line_px).x <= inside else size.x
		draw_string(font, Vector2((size.x - room) / 2.0, y + font.get_ascent(line_px)), line,
			HORIZONTAL_ALIGNMENT_CENTER, room, line_px, _colour(face.get("line_colour", "tool_label")))
		y += font.get_height(line_px) + SPACE
	_icon.visible = false
	if face.has("bar"):
		_draw_bar(font, y)
	elif _badged(face):
		_draw_badge(font, y)


## Whether this card's name is cut: more lines than NAME_LINES even at the least size (the fit sweep, test 775).
func name_cut() -> bool:
	var font := get_theme_default_font()
	var inside := size.x - 2.0 * UiTheme.size("card_pad")
	var name := str(face.get("name", ""))
	var px := fitted_px(font, name, inside, UiTheme.text_px("font_card"))
	name = fitted_name(font, name, inside, px)
	return font.get_multiline_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, inside, px).y \
		> font.get_height(px) * NAME_LINES + 0.5


## The size `name` is drawn at on a card `wide` px inside: `px`, or smaller until its longest word fits whole
## ("Strawberries" was cut to "Strawber" on a phone, 2 Dec), never under NAME_LEAST of the screen's floor.
static func fitted_px(font: Font, name: String, wide: float, px: int) -> int:
	var longest := ""
	for word in name.split(" "):
		if word.length() > longest.length():
			longest = word
	var least := int(ceil(UiTheme.min_font() * NAME_LEAST))
	while px > least and (font.get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide
			or font.get_multiline_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, wide, px).y
			> font.get_height(px) * NAME_LINES + 0.5):
		px -= 1   # (smaller until its longest word fits and it wraps to NAME_LINES: a third line was cut, 14 Dec)
	return px


## `name` as a card shows it at `px`: whole, or its too-long word cut with "…" (never cut mid-letter by the edge).
static func fitted_name(font: Font, name: String, wide: float, px: int) -> String:
	var words := name.split(" ")
	for i in words.size():
		var w := words[i]
		if font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= wide:
			continue
		while w.length() > 1 and font.get_string_size(w + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			w = w.left(-1)
		words[i] = w + "…"
	return " ".join(words)


## A card's line as it fits `wide` px: whole, or with its last " · " parts left off (they come least important
## first: "4h · 53 coins · off-season" shows "4h · 53 coins"; the long press still says it all).
static func fitted_line(font: Font, line: String, wide: float, px: int) -> String:
	var parts := line.split(LINE_JOIN)
	while parts.size() > 1 and font.get_string_size(LINE_JOIN.join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
		parts.remove_at(parts.size() - 1)
	return LINE_JOIN.join(parts)


## The sticker icon in the picture's place (a ribbon's medal in its tier's colour, faded while still to win).
func _show_big(spot: Rect2) -> void:
	if _big == null:
		_big = UiIcon.make("ribbon", spot.size.x)
		add_child(_big)
	var icon: Array = face["icon"]
	_big.visible = true
	_big.kind = str(icon[0])
	_big.tint = icon[1] if icon.size() > 1 else Color(0, 0, 0, 0)
	_big.modulate.a = LOCKED_PICTURE.a if icon.size() > 2 and bool(icon[2]) else 1.0
	_big.position = spot.position
	_big.size = spot.size


## How many, in the picture's bottom corner as a count tile shows it (UiKit.count_tile: ink on a paper outline),
## so a stored thing's card reads picture, name, action, the same as every count elsewhere ("×3" over the corner).
func _draw_count(font: Font, spot: Rect2) -> void:
	var words := str(face["count"])
	var px := UiTheme.text_px("font_badge")
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(spot.end.x - wide, spot.end.y - font.get_descent(px))
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(UiTheme.size("count_outline")),
		UiTheme.color("paper"))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.color("ink"))


## A progress pill where the badge goes: filled `share` of the way, its words in the middle ("12 / 25").
func _draw_bar(font: Font, y: float) -> void:
	var bar: Array = face["bar"]
	var px := UiTheme.text_px("font_badge")
	var rect := Rect2(UiTheme.size("card_pad"), y, size.x - 2.0 * UiTheme.size("card_pad"), UiTheme.size("badge_height"))
	draw_style_box(_badge_box(), rect)
	var share := clampf(float(bar[0]), 0.0, 1.0)
	if share > 0.0:
		if _gold == null:
			_gold = _badge_box().duplicate() as StyleBoxFlat
			_gold.bg_color = UiTheme.color("mastery_gold")
		# A little progress is a thin sliver from the left, never a round dot as wide as the pill is high (which read
		# as a coin beside the numbers; owner, 19 Nov).
		var wide := maxf(rect.size.x * share, SLIVER)
		var box := _gold
		if share < 1.0:   # (its leading edge nearly square: a bar filling, not a ball)
			box = _gold.duplicate() as StyleBoxFlat
			var r := mini(int(rect.size.y / 2.0), int(wide / 2.0))
			box.corner_radius_top_left = r
			box.corner_radius_bottom_left = r
			box.corner_radius_top_right = mini(r, LEAD_RADIUS)
			box.corner_radius_bottom_right = mini(r, LEAD_RADIUS)
		draw_style_box(box, Rect2(rect.position, Vector2(wide, rect.size.y)))
	var words := str(bar[1])
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, Vector2(rect.get_center().x - w / 2.0, y + (rect.size.y - font.get_height(px)) / 2.0
		+ font.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.color("ink"))


## Whether a face has a badge to draw: an empty one is none (a card list that leaves its badge empty for some cards
## crashed drawing it: owner, 5 Dec, the Breed tab's mothers).
static func _badged(f: Dictionary) -> bool:
	return not (f.get("badge", []) as Array).is_empty()


## The price badge: a pill with the coin, gem or lock and the words (red when there isn't enough).
func _draw_badge(_font: Font, y: float) -> void:
	# The price as the modern shops show it: its coin, gem or lock and the number in bold, no pill round it; words
	# with no icon ("Free: 3 left", "Limit reached") in the softer ink.
	var badge: Array = face.get("badge", ["", ""])
	var kind := str(badge[0])
	var words := str(badge[1])
	var short := badge.size() > 2 and bool(badge[2])
	var bold := UiTheme.bold()
	var px := UiTheme.text_px("font_badge")
	var high := UiTheme.size("badge_height")
	var icon_side := high if kind != "" else 0.0
	var gap := high * PRICE_GAP if kind != "" else 0.0
	# (never cut mid-word inside the tile: "880 · toda"; its least part goes first, the long press says it all)
	words = fitted_line(bold, words, size.x - icon_side - gap - 2.0 * UiTheme.size("card_pad"), px)
	var words_wide := bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := maxf(0.0, (size.x - icon_side - gap - words_wide) / 2.0)
	_icon.visible = kind != ""
	if kind != "":
		_icon.kind = kind
		_icon.position = Vector2(x, y)
		_icon.size = Vector2.ONE * icon_side
		x += icon_side + gap
	var ink := "price_short" if short else ("ink" if kind != "" else "tool_label")
	var col := UiTheme.color(ink)
	draw_string(bold, Vector2(x, y + (high - bold.get_height(px)) / 2.0 + bold.get_ascent(px)), words,
		HORIZONTAL_ALIGNMENT_LEFT, size.x - x, px, col)


## The soft round highlight a card shows while it is pressed or hovered.
static func _highlight() -> StyleBoxFlat:
	if _soft == null:
		_soft = StyleBoxFlat.new()
		_soft.bg_color = UiTheme.color("divider")
		_soft.set_corner_radius_all(int(UiTheme.size("card_pad") * 3.0))
	return _soft


## A colour given as a Color or a theme colour's name.
static func _colour(c: Variant) -> Color:
	return c if c is Color else UiTheme.color(str(c))


static func _badge_box() -> StyleBoxFlat:
	if _badge == null:
		_badge = StyleBoxFlat.new()
		_badge.bg_color = UiTheme.color("badge_face")
		_badge.border_color = UiTheme.color("card_edge")
		_badge.set_border_width_all(int(UiTheme.size("badge_border")))
		_badge.set_corner_radius_all(int(UiTheme.size("badge_height") / 2.0))
	return _badge


## A card's tile: its face (white, pale when locked, darker while pressed), its warm edge and its soft drop below.
static func _tile(kind: String) -> StyleBoxFlat:
	if not _tiles.has(kind):
		var box := StyleBoxFlat.new()
		box.bg_color = UiTheme.color({"normal": "card_face", "locked": "tile_locked", "pressed": "divider"}[kind])
		box.border_color = UiTheme.color("card_edge")
		box.set_border_width_all(int(UiTheme.size("tile_border")))
		box.set_corner_radius_all(int(UiTheme.size("tile_radius")))
		box.shadow_color = Color(UiTheme.color("card_edge"), TILE_DROP_ALPHA)
		box.shadow_offset = Vector2(0, UiTheme.size("tile_drop"))
		box.shadow_size = 1
		box.anti_aliasing = true
		_tiles[kind] = box
	return _tiles[kind]


## Lets go of the looks kept in statics (Game, on quit), so none is still held when the engine shuts down.
static func release_statics() -> void:
	_tiles.clear()
	_badge = null
	_gold = null
	_soft = null

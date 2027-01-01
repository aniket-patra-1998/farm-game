class_name PageKit
extends RefCounted
## What the book's pages are made of, so Orders, Quests, Collections, Ribbons, the Inbox and the daily gift are one
## family with the Market and the building panel (owner's pick of the pages' sheet, 31 Dec): a page's facts stand in its
## header on paper pills over the sky (BookPanel.set_head), its things on roomy white cards with one main button each,
## how far along something is on a ring or a bar. Colours and sizes from the theme, as everything (UiKit).

const PAD := 1.0          # a card's room inside, of a row's gap
const LIP := 3            # px of the soft lip under a card
const LIP_SHADE := 0.55   # ..of its edge's colour
const RING := 1.2        # a good's ring, of a count tile
const RING_LINE := 0.085  # ..its line, of its side
const INSIDE := 0.60      # ..and its picture
const TICK := 0.32        # ..the tick on a full one


## A roomy white card with a soft lip under it. `inside`: its room, of a row's gap (0: none, for a card with a band).
static func card(inside := PAD, face := "card_face") -> PanelContainer:
	var c := PanelContainer.new()
	var box := UiKit.card_box(face)
	box.set_corner_radius_all(int(UiTheme.size("panel_radius")))
	box.set_content_margin_all(UiTheme.size("row_gap") * inside + box.border_width_left)
	box.shadow_color = Color(UiTheme.color("card_edge").darkened(1.0 - LIP_SHADE), 0.5)
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, LIP)
	c.add_theme_stylebox_override("panel", box)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## The coloured band across the top of a card with no room inside, `parts` in a row on it.
static func band(colour: Color, parts: Array) -> PanelContainer:
	var b := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	var round_px := int(UiTheme.size("panel_radius")) - int(UiTheme.size("button_border"))
	box.corner_radius_top_left = round_px
	box.corner_radius_top_right = round_px
	box.set_content_margin_all(UiTheme.size("hud_gap"))
	b.add_theme_stylebox_override("panel", box)
	b.add_child(row(parts))
	return b


## A quiet strip inside a card (what an order pays).
static func strip(parts: Control) -> PanelContainer:
	var b := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = UiTheme.color("count_tile")
	box.set_content_margin_all(UiTheme.size("hud_gap"))
	b.add_theme_stylebox_override("panel", box)
	b.add_child(parts)
	return b


## Parts side by side, each in the middle of the row's height.
static func row(parts: Array, gap := "hud_gap") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(UiTheme.size(gap)))
	for p: Control in parts:
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(p)
	return h


## A paper pill for a page's header: what stands on the live sky stands on paper (docs/UI.md).
static func pill(parts: Array) -> PanelContainer:
	var p := UiKit.title_plate()
	p.add_child(row(parts))
	return p


## A picture `px` square.
static func picture(tex: Texture2D, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2.ONE * px
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## One line of words that never wraps; `fills`: it takes the room its row has, trimmed with "…".
static func line(words: String, role: int, colour := BookPanel.INK, fills := false) -> Label:
	var l := BookPanel.text(UiTheme.tidy(words), role, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if fills:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## One line in the middle of its column (`fills`: trimmed to its width, never widening its card).
static func middle(words: String, role: int, colour := BookPanel.INK, fills := false) -> Label:
	var l := line(words, role, colour, fills)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A picture and its number, side by side.
static func bit(what: Control, words: String) -> HBoxContainer:
	return row([what, line(words, UiTheme.BODY)], "card_pad")


## A good asked for: its picture in a ring that fills as it comes, a tick when it is all there, its name (`called`
## for what is no item: coins) and count.
static func good(id: String, have: int, need: int, called := "") -> Control:
	called = Game.name_of(id) if called == "" else called
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var side := UiTheme.size("count_tile") * RING
	var ring := Control.new()
	ring.custom_minimum_size = Vector2.ONE * side
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var full := have >= need
	ring.draw.connect(func() -> void:
		var c := ring.size / 2.0
		var wide := side * RING_LINE
		var r := side / 2.0 - wide
		ring.draw_circle(c, r, UiTheme.color("paper"), true, -1.0, true)
		ring.draw_arc(c, r, 0.0, TAU, 48, UiTheme.color("track"), wide, true)
		if have > 0:
			ring.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * minf(float(have) / maxf(need, 1.0), 1.0), 48,
				UiTheme.color("accent"), wide, true))
	var pic := picture(ItemIcons.of(id), side * INSIDE)
	pic.position = Vector2.ONE * side * (1.0 - INSIDE) / 2.0
	pic.size = Vector2.ONE * side * INSIDE
	ring.add_child(pic)
	if full:
		var tick := done_tick(side * TICK)
		tick.position = Vector2(side * (1.0 - TICK), 0)
		ring.add_child(tick)
	col.add_child(ring)
	var room := side * UiKit.NAME_SPILL
	var font := UiKit.theme_font()
	var px := CardFace.fitted_px(font, called, room, UiTheme.font(UiTheme.BODY))
	var name := BookPanel.text(CardFace.fitted_name(font, called, room, px))
	name.add_theme_font_size_override("font_size", px)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_OFF   # (fitted to its room already: never a second line)
	name.custom_minimum_size.x = clampf(font.get_string_size(name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2.0,
		side * 1.1, room)
	col.add_child(name)
	col.add_child(middle(tr_of("PAGE_OF") % [UiTheme.number(mini(have, need)), UiTheme.number(need)], UiTheme.CAPTION,
		BookPanel.SOFT))
	col.tooltip_text = called
	return col


## How many of a thing, on a small dark pill in the corner of its tile (a PanelContainer's child).
static func corner_count(n: int) -> Label:
	var l := Label.new()
	l.text = UiTheme.number(n)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pill_box := StyleBoxFlat.new()
	pill_box.bg_color = UiTheme.color("frame")
	pill_box.set_corner_radius_all(int(UiTheme.size("panel_radius")))
	pill_box.content_margin_left = UiTheme.size("card_pad")
	pill_box.content_margin_right = UiTheme.size("card_pad")
	l.add_theme_stylebox_override("normal", pill_box)
	l.add_theme_font_size_override("font_size", UiTheme.text_px("font_count_name"))
	l.add_theme_color_override("font_color", UiTheme.color("card_face"))
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.size_flags_vertical = Control.SIZE_SHRINK_END
	return l


## A green disc with a white tick: done, claimed, all there.
static func done_tick(px: float) -> Control:
	var t := Control.new()
	t.custom_minimum_size = Vector2.ONE * px
	t.size = t.custom_minimum_size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.draw.connect(func() -> void:
		t.draw_circle(Vector2.ONE * px / 2.0, px / 2.0, UiTheme.color("card_face"), true, -1.0, true)
		t.draw_circle(Vector2.ONE * px / 2.0, px * 0.42, UiTheme.color("done"), true, -1.0, true)
		t.draw_polyline(PackedVector2Array([Vector2(0.3, 0.52) * px, Vector2(0.45, 0.66) * px, Vector2(0.71, 0.37) * px]),
			UiTheme.color("card_face"), px * 0.11, true))
	return t


static func tr_of(key: String) -> String:
	return TranslationServer.translate(key)

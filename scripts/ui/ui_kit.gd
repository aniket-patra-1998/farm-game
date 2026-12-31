class_name UiKit
extends RefCounted
## The interface's parts, built from the theme: a wooden panel, a glossy meter with an icon (coins, cash), a
## name plaque, a square icon button, the XP bar with its star. The HUD and the panels use these and nothing
## else, so every screen looks like one game.


## A wooden panel's style (the frame of the HUD's bars and of every panel).
const SWITCH_HIGH := 0.72     # a switch's track, of a chip's height
const TILE_ICON := 0.68       # a tile's picture, of its side..
const TILE_ROUND := 0.30      # ..its corners..
const TILE_LIP := 0.5         # ..how plain the lip under it..
const TILE_WORDS_GAP := 2.0   # ..and the room over its words
const FINGERS := {   # not-ui (a plain button's class: the script that gives it a fingertip's tap)
	"Button": preload("res://scripts/ui/finger_button.gd"), "LinkButton": preload("res://scripts/ui/finger_link.gd"),
	"CheckButton": preload("res://scripts/ui/finger_check.gd")}
const CLOSE_SIZE := 1.0    # the close button, of a panel button's height (a fingertip's 48 dp, held by menus_test)
const CLOSE_RIM := 0.07     # its white rim, of its size
const CLOSE_MARK := 0.46    # its cross, of its size
const CLOSE_SHADOW := 0.28  # how dark the shadow under it
const CORNER_OUT := 0.35    # how much of a corner close button stands out past its card's edge
const PRICE_GAP := 0.3     # a priced button's gap between its words, gem and number, of its text size
const PRICE_GEM := 1.2     # the gem on a priced button, of its text size
const DISABLED_ALPHA := 0.5   # a disabled priced button's gem
const KEEP_PLACE_FRAMES := 4   # a kept scroll box has this many frames to lay out before its place is given up
const AD_ROUND := 1.15    # a round ad button, of a panel button's height
const AD_ROUND_ICON := 0.6   # its clapperboard, of its size
const AD_ICON := 1.35   # an ad button's clapperboard, of its words' size
const NAME_SPILL := 1.5   # a count tile's name may be this many tiles wide before it is cut
const LONG_PRESS := 0.45     # seconds held before a button's name shows (and the press is let go)
const BUBBLE_SECONDS := 1.2   # how long a name bubble stays
const PAPER_RADIUS := 26       # a sheet's or a panel's corners
const PAPER_SHADOW := 16       # ..and its soft shadow,
const PAPER_SHADE := 0.4       # ..that dark (the frame's own blue, not black)
const PRIMARY_EDGE := 2        # the main button's darker gold edge,
const PRIMARY_SHADOW := 6      # ..its soft warm shadow's size
const PRIMARY_SHADE := 0.3     # ..and how dark that is
const METER_SHADOW := 0.14   # the soft shadow under a HUD pill or round button
const WORD_BAR_LABEL := "Words"   # not-ui (a node name)
const WORD_BAR_HIGH := 1.7   # a word bar's height, in its words' size
const HALO := 0.5            # a HUD button's paper disc under a finger (its alpha)..
const HALO_ON := 0.85        # ..and round the tool in hand
const HALO_RING := 1.6       # the tool in hand's green ring, against a button's edge
const FLOAT_ICON := 0.94     # a floating button's icon, of its size (no disc round it to leave room for)
const LAID_OUT := 10   # frames a panel just filled may take to find its sizes (a sheet of recipes took four)

static var _places := {}   # keep_place: where each kept scroll box was last scrolled to, by its key
static var _paper_theme: Theme

## A button or card inside a scroll lets a drag through to it, so a list moves wherever a finger drags, as on any
## phone (a Button stops input by default: the Market's row of cards would not scroll on a phone, 6 Dec). A tap
## still presses it; a drag that scrolls presses nothing. Called for every node that joins the tree (FarmHud).
static func let_drag_through(node: Node) -> void:
	if not (node is BaseButton or node is Panel or node is PanelContainer):
		return
	var c := node as Control
	if c.mouse_filter == Control.MOUSE_FILTER_STOP and scroll_parent(node) != null:
		c.mouse_filter = Control.MOUSE_FILTER_PASS


## The nearest ScrollContainer above `node`, or null when nothing above it scrolls.
static func scroll_parent(node: Node) -> ScrollContainer:
	var up := node.get_parent() if node != null else null
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	return up as ScrollContainer


## Scrolls `scroll` so `c` shows whole: at once, and again each time `c` is moved in it while a panel just filled
## finds its sizes (scrolled only at once, a craft's Stop button was left far above the view, 25 Dec). The
## player's own scrolling moves nothing in it, so it is never fought.
static func bring_into_view(scroll: ScrollContainer, c: Control) -> void:
	scroll.ensure_control_visible.call_deferred(c)
	var was := Vector2.INF
	for k in LAID_OUT:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if not is_instance_valid(scroll) or not is_instance_valid(c) or not scroll.is_ancestor_of(c):
			return
		var at := c.global_position - scroll.global_position + Vector2(scroll.scroll_horizontal, scroll.scroll_vertical)
		if not at.is_equal_approx(was):
			was = at
			scroll.ensure_control_visible(c)


## Gives a plain button its fingertip's reach on a phone (FingerButton): its tap lands on `touch_rect`, not only
## on what is drawn. Called for every node that joins the tree (FarmHud); nothing changes off a phone.
static func fit_finger(node: Node) -> void:
	if not node is BaseButton or node.get_script() != null or UiTheme.touch() <= 0.0:
		return   # (first the cheap asks: every node of the farm passes here)
	var kind := node.get_class()
	if FINGERS.has(kind):
		node.set_script(FINGERS[kind])


## Where a tap on `c` lands, in its own units: its rect, grown about its middle to a fingertip across on a phone.
static func touch_rect(c: Control) -> Rect2:
	var rect := Rect2(Vector2.ZERO, c.size)
	var room := UiTheme.touch() / maxf(c.get_global_transform().get_scale().x, 0.01)
	return rect.grow_individual(maxf(0.0, (room - c.size.x) * 0.5), maxf(0.0, (room - c.size.y) * 0.5),
		maxf(0.0, (room - c.size.x) * 0.5), maxf(0.0, (room - c.size.y) * 0.5))


## Tiles in `grid` as many to a row as fit the room it is given (at most `most`): never a row wider than its
## panel, whatever the text size (a week's jobs three to a row ran off a 1024-wide screen at the largest, 6 Dec).
static func fit_columns(grid: GridContainer, most: int) -> void:
	grid.columns = 1   # (until it knows its room: a wide grid would widen its panel first)
	var fit := func() -> void:
		var room := grid.get_parent_control()
		if room == null or room.size.x <= 0.0:
			return
		var widest := 0.0
		for c in grid.get_children():
			widest = maxf(widest, (c as Control).get_combined_minimum_size().x)
		var gap := float(grid.get_theme_constant("h_separation"))
		var n := int((room.size.x + gap) / maxf(widest + gap, 1.0))
		grid.columns = clampi(n, 1, maxi(mini(most, grid.get_child_count()), 1))
	grid.ready.connect(func() -> void:
		grid.get_parent_control().resized.connect(fit)
		fit.call_deferred())


## The one surface of the interface (the look "Barnlight", docs/UI.md; the owner's pick A, 3 Dec): a warm page
## with round corners in a dusk-blue frame, a soft shadow under it. Every panel, sheet and card that floats stands
## on it; `paper` also gives a box the gold line inside its frame.

static func panel_box(radius := -1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("paper")
	sb.border_color = UiTheme.color("frame")
	sb.set_border_width_all(int(UiTheme.size("frame_border")))
	sb.set_corner_radius_all(radius if radius >= 0 else int(UiTheme.size("panel_radius")))
	sb.shadow_color = Color(UiTheme.color("frame"), PAPER_SHADE)
	sb.shadow_size = PAPER_SHADOW
	sb.shadow_offset = Vector2(0, 3)
	return sb


## A panel or sheet's own paper (`panel_box` at the large radius, with `margin` inside, the frame and its line
## counted in it: a box keeps the size it had).
static func paper_box(margin: float) -> StyleBoxFlat:
	var sb := panel_box(PAPER_RADIUS)
	sb.set_content_margin_all(maxf(margin, UiTheme.size("frame_room")))   # (never on the frame's own line)
	return sb


## Makes `box` one of the interface's boxes: the page in its frame (`paper_box`) and the gold line inside the
## frame (FrameLine). `travels`: a glint goes round the line (a box that takes the screen; one that stays up
## over the farm keeps a still line).
static func paper(box: Control, margin: float, travels := true) -> void:
	box.add_theme_stylebox_override("panel", paper_box(margin))
	FrameLine.add_to(box, PAPER_RADIUS, travels)


## What stands on paper reads the paper way: dark ink words, flat boxes (no box in a box), a light track with
## the accent fill for bars. Set on a panel's or sheet's root; its buttons keep the interface's own.
static func paper_theme() -> Theme:
	if _paper_theme == null:
		var t := Theme.new()
		t.set_color("font_color", "Label", UiTheme.color("ink"))
		var flat := StyleBoxEmpty.new()
		t.set_stylebox("panel", "PanelContainer", flat)
		var track := StyleBoxFlat.new()
		track.bg_color = UiTheme.color("track")
		track.set_corner_radius_all(7)
		var fill := StyleBoxFlat.new()
		fill.bg_color = UiTheme.color("accent")
		fill.set_corner_radius_all(7)
		t.set_stylebox("background", "ProgressBar", track)
		t.set_stylebox("fill", "ProgressBar", fill)
		_paper_theme = t
	_paper_theme.default_font_size = UiTheme.font(UiTheme.BODY)   # (a button's words are body text, never the
	return _paper_theme                                           #  engine's 16 under a phone's floor, 2 Dec)


## The close button of every panel and sheet: the same round cross everywhere.
static func close_button(share := 1.0, quiet := false) -> Button:
	var px := maxf(UiTheme.size("toggle_size") * 0.8, UiTheme.size("panel_button_height")) * CLOSE_SIZE * share
	var b := Button.new()
	b.custom_minimum_size = Vector2(px, px)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = TranslationServer.translate("CLOSE")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := StyleBoxFlat.new()   # (the owner's pick A, 7 Dec: a round red button with a white rim and cross)
		var down := (state as String).contains("pressed")
		sb.bg_color = UiTheme.color(("track" if quiet else "close_face_down") if down else ("card_face" if quiet
			else "close_face"))
		sb.border_color = UiTheme.color("close_rim")
		sb.set_border_width_all(maxi(2, int(px * CLOSE_RIM)))
		sb.set_corner_radius_all(int(px / 2.0))
		sb.shadow_color = Color(0, 0, 0, CLOSE_SHADOW)
		sb.shadow_size = int(px * 0.06)
		sb.shadow_offset = Vector2(0, px * 0.05)
		b.add_theme_stylebox_override(state, sb)
	var icon := UiIcon.make("cross" if quiet else "close", px * CLOSE_MARK)
	icon.size = icon.custom_minimum_size
	icon.position = (Vector2(px, px) - icon.size) / 2.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	b.set_meta("icon", icon)
	UiFx.press_bounce(b)
	return b


## The close button in a card's top right corner, standing a little over its edge (every popup has one, the owner
## 7 Dec: a popup with only "Later" or "Collect" read as one you can't leave). `card` is a PanelContainer; the
## button rides an overlay over its whole face, so the card's own layout is untouched.
static func corner_close(card: PanelContainer, on_close: Callable) -> Button:
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(over)
	var b := close_button()
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var px := b.custom_minimum_size.x
	b.offset_left = -px * (1.0 - CORNER_OUT) - card.get_theme_stylebox("panel").content_margin_right
	b.offset_right = b.offset_left + px
	b.offset_top = -px * CORNER_OUT - card.get_theme_stylebox("panel").content_margin_top * 0.0
	b.offset_bottom = b.offset_top + px
	b.pressed.connect(on_close)
	over.add_child(b)
	return b


## A button that costs gems: its words, then the gem itself and the price (the owner, 7 Dec: a price shows the gem,
## never a "◆" or the word "gems"). The words, gem and number ride a row over the button, sized to it once it is up.
static func priced(b: Button, words: String, gems: int) -> Button:
	b.text = ""
	var row := HBoxContainer.new()
	row.name = "Price"   # not-ui (a node's name)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var said := Label.new()
	said.text = UiTheme.tidy(words)
	said.visible = words != ""
	var price := Label.new()
	price.text = UiTheme.number(gems)
	row.add_child(said)   # (in the button from the start: freed with it even if it never shows)
	row.add_child(price)
	b.add_child(row)
	b.set_meta("price", gems)
	var widen := func() -> void:   # (the button as big as its words and price: they never run past its edge; a
		var sb := b.get_theme_stylebox("normal")   # button with no height of its own was once 4 px tall under them)
		var need := row.get_combined_minimum_size()
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, need.x + sb.content_margin_left
			+ sb.content_margin_right), maxf(b.custom_minimum_size.y, need.y))   # (the row fills its height)
	var fit := func() -> void:
		var px := b.get_theme_font_size("font_size")
		var colour := b.get_theme_color("font_disabled_color" if b.disabled else "font_color")
		for l: Label in [said, price]:
			l.add_theme_font_override("font", b.get_theme_font("font"))
			l.add_theme_font_size_override("font_size", px)
			l.add_theme_color_override("font_color", colour)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", int(px * PRICE_GAP))
		if row.get_child_count() == 2:
			var gem := UiIcon.make("gem", px * PRICE_GEM)
			gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			gem.modulate.a = DISABLED_ALPHA if b.disabled else 1.0
			row.add_child(gem)
			row.move_child(gem, 1)
		widen.call()
	b.ready.connect(fit, CONNECT_ONE_SHOT)
	row.minimum_size_changed.connect(widen)   # (its words grew later, a larger text size: the button with them)
	return b


## A small round button with the ad's clapperboard on it: an ad offered quietly, inside a card (the owner, 7 Dec:
## "the ad options can be small icons, not a big box"). Its words are its tip.
static func ad_round(words: String, side := -1.0) -> Button:
	var px := side if side > 0.0 else UiTheme.size("panel_button_height") * AD_ROUND
	var b := Button.new()
	b.custom_minimum_size = Vector2(px, px)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = UiTheme.tidy(words)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color("primary_face_down" if (state as String).contains("pressed") else "primary_face")
		sb.border_color = UiTheme.color("close_rim")
		sb.set_border_width_all(maxi(2, int(px * CLOSE_RIM)))
		sb.set_corner_radius_all(int(px / 2.0))
		sb.shadow_color = Color(0, 0, 0, CLOSE_SHADOW)
		sb.shadow_size = int(px * 0.06)
		sb.shadow_offset = Vector2(0, px * 0.05)
		b.add_theme_stylebox_override(state, sb)
	var clap := TextureRect.new()
	clap.texture = UiSvg.of("ad", px * AD_ROUND_ICON)
	clap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clap.size = Vector2.ONE * px * AD_ROUND_ICON
	clap.position = (Vector2(px, px) - clap.size) / 2.0
	b.add_child(clap)
	UiFx.press_bounce(b)
	return b


## A quiet text button (Move, Turn, Sell): there, but not what the panel is about. The same everywhere.
static func quiet_button(words: String, px: int) -> Button:
	var b := Button.new()
	b.text = UiTheme.tidy(words)
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_color", UiTheme.color("soft"))
	b.add_theme_color_override("font_hover_color", UiTheme.color("ink"))
	b.add_theme_color_override("font_pressed_color", UiTheme.color("ink"))
	b.add_theme_color_override("font_disabled_color", UiTheme.color("track").darkened(0.15))
	UiFx.press_bounce(b)
	return tappable(b)


## Makes `b` at least a finger's size to tap (panel_button_height each way), however short its words: a quiet
## button or a pill drew only as tall as its text (29 units: under 3 mm on a phone).
static func tappable(b: Control) -> Control:
	var least := UiTheme.size("panel_button_height")
	b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, least), maxf(b.custom_minimum_size.y, least))
	return b


## The plate a box's title stands on, over its strip of sky (SkyBand): a paper pill with a soft shadow, so the
## words read the same whatever the sky is doing. The title's Label goes in it.
static func title_plate() -> PanelContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", plate_box())
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return plate


## The title plate's paper: what stands on the live sky of a header stands on this, so it reads in any weather.
static func plate_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("paper")
	sb.set_corner_radius_all(int(UiTheme.size("panel_button_height")))
	sb.content_margin_left = UiTheme.size("section_gap")
	sb.content_margin_right = UiTheme.size("section_gap")
	sb.content_margin_top = UiTheme.size("card_pad") * 0.5
	sb.content_margin_bottom = UiTheme.size("card_pad") * 0.5
	sb.shadow_color = Color(UiTheme.color("frame"), METER_SHADOW * 2.0)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


## A small action on a header's sky (a sheet's Move, Turn, Sell): ink words on a paper pill, never grey on the sky
## (the quiet button's grey vanished on a rainy or night sky, 6 Dec).
static func sky_button(words: String, px: int) -> Button:
	var b := quiet_button(words, px)
	b.flat = false   # (a flat button draws no paper)
	var pill := plate_box()
	pill.content_margin_left = UiTheme.size("hud_gap") * 2.0
	pill.content_margin_right = pill.content_margin_left
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, pill)
	b.add_theme_color_override("font_color", UiTheme.color("ink"))
	return b


## Makes `b` the one main action of what it stands in (Collect, Make, Buy...): lantern gold with a darker gold
## edge and a soft warm shadow, bold ink words (no hard dark line under it: the owner, 3 Dec). A panel or sheet
## has at most one. `green`: what is ready to be taken (a building's Collect: the owner's pick, 31 Dec).
static func primary(b: Button, green := false) -> Button:
	var edge := UiTheme.color("done" if green else "primary_edge")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		var down := state.contains("pressed")
		sb.bg_color = UiTheme.color("primary_face_down" if down else "primary_face")
		if green:
			sb.bg_color = edge.lightened(0.1) if down else UiTheme.color("accent")
		sb.border_color = edge
		sb.set_border_width_all(PRIMARY_EDGE)
		if state == "hover":
			sb.bg_color = sb.bg_color.lightened(0.1)
		if state == "disabled":
			sb.bg_color = UiTheme.color("track")
			sb.border_color = UiTheme.color("track").darkened(0.08)
		elif not down:
			sb.shadow_color = Color(edge, PRIMARY_SHADE)
			sb.shadow_size = PRIMARY_SHADOW
			sb.shadow_offset = Vector2(0, 3)
		sb.set_corner_radius_all(int(UiTheme.size("button_radius")) + 6)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		b.add_theme_stylebox_override(state, sb)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, UiTheme.color("accent_text" if green else "primary_text"))
	b.add_theme_color_override("font_disabled_color", UiTheme.color("soft"))
	b.add_theme_font_override("font", UiTheme.heavy())
	return b


## A glossy rounded bar: a face colour, a darker edge, and a light sheen over its top half.
static func meter_box(face: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.border_color = edge
	sb.set_border_width_all(int(UiTheme.size("bar_border")))
	sb.set_corner_radius_all(int(UiTheme.size("bar_height") / 2.0))   # (a pill)
	sb.shadow_color = Color(UiTheme.color("frame"), METER_SHADOW * 2.0)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 1)
	return sb


## A counter with its icon on the left and a number (the coins, the cash): a paper pill, the number in bold ink
## (the modern look: one surface, no coloured boxes). `kind` is "coin" or "gem". With `plus` a small round green
## "+" sits at its right end (what opens the Market); `value_label` and `plus_button` are found by those meta names
## on the returned control.
static func meter(kind: String, plus := false) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", meter_box(UiTheme.color("paper"), UiTheme.color("plate_edge")))
	box.custom_minimum_size.y = UiTheme.size("bar_height")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("bar_padding")))
	box.add_child(row)
	row.add_child(UiIcon.make(kind))
	var value := Label.new()
	value.add_theme_font_override("font", UiTheme.bold())
	value.add_theme_font_size_override("font_size", UiTheme.text_px("font_bar"))
	value.add_theme_color_override("font_color", UiTheme.color("ink"))
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	box.set_meta("value_label", value)
	if plus:
		var add := icon_button("plus", maxf(UiTheme.size("bar_height") - 8.0, UiTheme.size("panel_button_height")))
		add.add_theme_stylebox_override("normal", meter_box(UiTheme.color("primary_face"), UiTheme.color("primary_edge")))
		add.add_theme_stylebox_override("pressed", meter_box(UiTheme.color("primary_face_down"),
			UiTheme.color("primary_edge")))
		add.add_theme_stylebox_override("hover", meter_box(UiTheme.color("primary_face").lightened(0.15),
			UiTheme.color("primary_edge")))
		row.add_child(add)
		box.set_meta("plus_button", add)
	return box


## A round button with an icon: a cream face, a dark edge, the icon centred.
static func icon_button(kind: String, side := 0.0) -> Button:
	var px := side if side > 0.0 else UiTheme.size("button_size")
	var b := Button.new()
	b.custom_minimum_size = Vector2(px, px)
	b.focus_mode = Control.FOCUS_NONE
	_float_states(b, px, px)
	var icon := UiIcon.make(kind, px * FLOAT_ICON)
	icon.size = icon.custom_minimum_size
	icon.position = (Vector2(px, px) - icon.size) / 2.0
	b.add_child(icon)
	b.set_meta("icon", icon)
	UiFx.press_bounce(b)
	return b


## A bar with its words on it (our own look: one thing, not a line of words over a bar saying the same): a
## rounded track filled in the accent, its words (caption size, ink) in the middle. `set_bar` fills it.
static func word_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	var px := UiTheme.font(UiTheme.CAPTION)
	bar.custom_minimum_size.y = px * WORD_BAR_HIGH
	var radius := int(bar.custom_minimum_size.y / 2.0)
	for part: Array in [["background", "track"], ["fill", "accent_soft"]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color(str(part[1]))
		sb.set_corner_radius_all(radius)
		bar.add_theme_stylebox_override(str(part[0]), sb)
	var words := Label.new()
	words.name = WORD_BAR_LABEL
	words.add_theme_font_size_override("font_size", px)
	words.add_theme_color_override("font_color", UiTheme.color("ink"))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar


## A thin bar with no words on it (a fuel tank, a trough, a nursery's feed), in the word bar's look and the theme's
## height (owner, 19 Nov: sizes from the theme, never fixed pixels; one bar look everywhere).
static func thin_bar(value: float, most: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = UiTheme.size("thin_bar")
	var radius := int(bar.custom_minimum_size.y / 2.0)
	for part: Array in [["background", "track"], ["fill", "accent_soft"]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color(str(part[1]))
		sb.set_corner_radius_all(radius)
		bar.add_theme_stylebox_override(str(part[0]), sb)
	bar.max_value = maxf(most, 1.0)
	bar.value = value
	return bar


## Fills a `word_bar` to `value` of `most` and writes `words` on it (its numbers the one way: UiTheme.tidy).
static func set_bar(bar: ProgressBar, value: int, most: int, words: String) -> void:
	bar.max_value = maxi(most, 1)
	bar.value = value
	(bar.get_node(WORD_BAR_LABEL) as Label).text = UiTheme.tidy(words)


## A HUD button's look (the modern look: the icon is the button, a flat sticker floating over the farm): nothing
## drawn at rest, a soft paper disc under a finger, and a fuller one ringed green while it is the one in hand.
static func _float_states(b: Button, w: float, h: float) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if state in ["normal", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			continue
		var on := (state as String).contains("pressed")
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UiTheme.color("paper"), HALO_ON if on else HALO)
		if on:   # (green on the grass would vanish: the paper disc carries it, its ring says "in hand")
			sb.border_color = UiTheme.color("accent")
			sb.set_border_width_all(int(UiTheme.size("button_border") * HALO_RING))
		sb.set_corner_radius_all(int(minf(w, h) / 2.0))
		b.add_theme_stylebox_override(state, sb)


## A brown name plaque (the farm's name).
static func plaque(text: String) -> PanelContainer:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("paper")   # (a paper pill like the counters)
	sb.border_color = UiTheme.color("plate_edge")
	sb.set_border_width_all(int(UiTheme.size("bar_border")))
	sb.set_corner_radius_all(int(UiTheme.size("plaque_height") / 2.0))
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size.y = UiTheme.size("plaque_height")
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", UiTheme.text_px("font_plaque"))
	label.add_theme_color_override("font_color", UiTheme.color("ink"))
	box.add_child(label)
	box.set_meta("label", label)
	return box


## A tile over the farm (the owner's pick, 31 Dec: every button there is one kind of thing): a warm rounded square with
## a gold edge and a soft lip under it, its picture, and `words` under that ("" for none). `big` for the one used most.
## Its button is the meta "button" and its words the meta "words"; hiding the button hides it all.
static func tile(kind: String, name_of: String, words := "", big := false) -> VBoxContainer:
	var side := UiTheme.size("tile_big" if big else "tile")
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", int(TILE_WORDS_GAP))
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := tool_button(kind, name_of, side, side, 0.0, UiIcon.make(kind, side * TILE_ICON), false)
	tile_face(b, side)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(b)
	stack.set_meta("button", b)
	b.visibility_changed.connect(func() -> void: stack.visible = b.visible)
	if words != "":
		var label := BookPanel.text(words, UiTheme.CAPTION, UiTheme.color("hud_hint"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.add_theme_color_override("font_shadow_color", UiTheme.color("bar_text_shadow"))
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(label)
		stack.set_meta("words", label)
	return stack


## A tile's face on button `b`, `side` across; the one in hand has a green edge.
static func tile_face(b: Button, side: float) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var on := state.contains("pressed")
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color("card_face" if on or state == "hover" else "tile_face")
		sb.border_color = UiTheme.color("accent" if on else "frame_line")
		sb.set_border_width_all(int(UiTheme.size("bar_border") + (1.0 if on else 0.0)))
		sb.set_corner_radius_all(int(side * TILE_ROUND))
		sb.shadow_color = Color(UiTheme.color("tile_lip"), TILE_LIP)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, sb)


## The edge of a rounded square as points, clockwise from the middle of its top, `most` or so of them.
static func round_edge(box: Rect2, radius: float, most: int) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(box.get_center().x, box.position.y)])
	var inner := box.grow(-radius)
	var corners := [Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y),
		inner.position]
	for k in 4:
		for s in 7:
			line.append((corners[k] as Vector2) + Vector2.from_angle(-PI / 2.0 + k * PI / 2.0 + s * PI / 12.0) * radius)
	line.append(line[0])
	var long := 0.0
	for k in line.size() - 1:
		long += line[k].distance_to(line[k + 1])
	var out := PackedVector2Array()   # (evenly apart, so a share of the points is that share of the way round)
	var at := 0
	var gone := 0.0
	for n in most + 1:
		var want := long * n / most
		while at < line.size() - 2 and gone + line[at].distance_to(line[at + 1]) < want:
			gone += line[at].distance_to(line[at + 1])
			at += 1
		var step := maxf(line[at].distance_to(line[at + 1]), 0.001)
		out.append(line[at].lerp(line[at + 1], clampf((want - gone) / step, 0.0, 1.0)))
	return out


## VIP's level as a small tag (its words are put in by whoever shows it).
static func vip_tag() -> Label:
	var tag := BookPanel.text("", UiTheme.CAPTION, UiTheme.color("accent_text"))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = UiTheme.color("vip")
	box.set_corner_radius_all(int(UiTheme.size("button_radius")))
	box.content_margin_left = UiTheme.size("hud_gap")
	box.content_margin_right = UiTheme.size("hud_gap")
	tag.add_theme_stylebox_override("normal", box)
	return tag


## A tool or menu button: an icon over a short label, floating (no face; a green halo round the tool in hand).
## `w` and `h` default to the theme's tool size.
static func tool_button(kind: String, words: String, w := 0.0, h := 0.0, icon_px := 0.0,
		picture: UiIcon = null, labelled := true) -> Button:
	var bw := w if w > 0.0 else UiTheme.size("tool_size")
	var bh := h if h > 0.0 else UiTheme.size("tool_size")
	var b := Button.new()
	b.custom_minimum_size = Vector2(bw, bh)
	b.focus_mode = Control.FOCUS_NONE
	_float_states(b, bw, bh)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var px := icon_px if icon_px > 0.0 else UiTheme.size("tool_icon")
	if not labelled:   # no words under it: the picture takes the room
		px = minf(bw, bh) * UiTheme.size("icon_alone_share")
	var icon := picture if picture != null else UiIcon.make(kind, px)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	FloatText.style(label, int(UiTheme.design("font_tool")))   # (over the farm: white with an outline, as all its words)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = labelled
	box.add_child(label)
	if labelled:   # (a longer word, "Fertilize", widens its button rather than being cut or shrunk)
		var font := label.get_theme_default_font()
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.text_px("font_tool")).x
		b.custom_minimum_size.x = maxf(bw, wide + UiTheme.size("button_pad"))
	b.set_meta("icon", icon)
	b.set_meta("label", label)
	long_press_name(b, words)
	UiFx.press_bounce(b)
	return b


## Holding `button` a moment shows its name in a small bubble above it (an icon-only button's name, on a phone
## where nothing hovers), and that hold doesn't press it.
static func long_press_name(button: BaseButton, words: String) -> void:
	button.tooltip_text = words
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = LONG_PRESS
	button.add_child(timer)
	button.button_down.connect(timer.start)
	button.button_up.connect(timer.stop)
	timer.timeout.connect(func() -> void:
		# Off for a moment: that drops the press under way, so letting go doesn't press it; on again next frame.
		button.disabled = true
		button.set_deferred("disabled", false)
		name_bubble(button, button.tooltip_text if button.tooltip_text != "" else words))


## A small name bubble over `control` that goes after a moment.
static func name_bubble(control: Control, words: String) -> void:
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", panel_box())
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", UiTheme.text_px("font_tool"))
	label.add_theme_color_override("font_color", UiTheme.color("tool_label"))
	bubble.add_child(label)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.top_level = true
	control.add_child(bubble)
	bubble.reset_size()
	bubble.global_position = control.global_position + Vector2((control.size.x - bubble.size.x) / 2.0,
		-bubble.size.y - UiTheme.size("hud_gap"))
	UiFx.open(bubble)   # (in and out in the interface's one motion)
	var stay := bubble.create_tween()
	stay.tween_interval(BUBBLE_SECONDS)
	stay.tween_callback(func() -> void: UiFx.close(bubble, bubble.queue_free))


## A tab of a panel (the Market's shelves): wooden when not shown, cream when it is.
## `picture`: "" for words only, a UiIcon kind ("seeds", "barn", "gem"...) or "item:<id>" for an item's picture,
## drawn before the words (the Market's tabs, owner's pick A of 29 Nov: a tab reads at a glance).
static func tab_button(words: String, on: bool, picture := "") -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = UiTheme.size("tab_height")
	b.add_theme_font_size_override("font_size", UiTheme.text_px("font_tab"))
	var face := UiTheme.color("tab_face_on" if on else "tab_face")
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = face.lightened(0.12) if state == "hover" and not on else face   # (pills on paper, no frame)
		sb.set_corner_radius_all(int(UiTheme.size("tab_height") / 2.0))
		sb.content_margin_left = UiTheme.size("tab_pad") + (_tab_picture_room() if picture != "" else 0.0)
		sb.content_margin_right = UiTheme.size("tab_pad")
		b.add_theme_stylebox_override(state, sb)
	if picture != "":
		var px := UiTheme.size("tab_icon")
		var pic: Control
		if picture.begins_with("item:"):   # not-ui
			var tex := TextureRect.new()
			tex.texture = ItemIcons.of(picture.trim_prefix("item:"))   # not-ui
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic = tex
		else:
			pic = UiIcon.make(picture, px)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(px, px)
		pic.anchor_top = 0.5   # (held at the button's left, its middle, whatever the button's size)
		pic.anchor_bottom = 0.5
		pic.offset_left = UiTheme.size("tab_pad") * 0.7
		pic.offset_right = pic.offset_left + px
		pic.offset_top = -px / 2.0
		pic.offset_bottom = px / 2.0
		b.add_child(pic)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, UiTheme.color("tab_text_on" if on else "tab_text"))
	UiFx.press_bounce(b)
	return b


## A scroll box made again when its panel is rebuilt (a tap, a purchase, a refresh) opens where the last one of the
## same `key` was scrolled to, not back at its start: the Market's Animals rail jumped to its top at every tap of a
## lower kind (tester, 15 Dec). Every rebuilt scroll box goes through this (a test lists them); `key` names what it
## shows, so a different list starts at its start.
static func keep_place(scroll: ScrollContainer, key: String) -> void:
	var want: Vector2i = _places.get(key, Vector2i.ZERO)
	var restoring := [want != Vector2i.ZERO]
	# (put again at each change of its range as it lays out, for its first frames: a new bar's range is a made-up
	# 0..100 until its content is in, so a place under 100 seems reached early and the real range then resets it)
	var put := func() -> void:
		if restoring[0] and is_instance_valid(scroll):
			scroll.scroll_horizontal = want.x
			scroll.scroll_vertical = want.y
	var gone := [false]   # (a box being taken down resets as it goes: that is not where it was scrolled to)
	scroll.tree_exiting.connect(func() -> void: gone[0] = true)
	var save := func(_v: float) -> void:
		if not restoring[0] and not gone[0] and is_instance_valid(scroll) and scroll.is_inside_tree():
			_places[key] = Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical)
	for bar: ScrollBar in [scroll.get_h_scroll_bar(), scroll.get_v_scroll_bar()]:
		bar.changed.connect(put)
		bar.value_changed.connect(save)
	if not restoring[0]:
		return
	var frames := [0]
	var tick := func() -> void:   # (laid out within a few frames: what can't be reached by then never will be)
		frames[0] += 1
		put.call()
		if frames[0] >= KEEP_PLACE_FRAMES:
			restoring[0] = false
	scroll.ready.connect(func() -> void:
		scroll.get_tree().process_frame.connect(tick)
		scroll.tree_exiting.connect(func() -> void:
			if scroll.get_tree().process_frame.is_connected(tick):
				scroll.get_tree().process_frame.disconnect(tick), CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)


## The next scroll box kept as `key` opens scrolled to `at` (keep_place).
static func open_at(key: String, at: Vector2i) -> void:
	_places[key] = at


## Where a kept scroll box of `key` was last scrolled to (keep_place; tests).
static func kept_place(key: String) -> Vector2i:
	return _places.get(key, Vector2i.ZERO)


## A chip inside a tab (the Market's Seeds / Trees / Flowers): smaller than a tab, green when on.
static func chip_button(words: String, on: bool) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = UiTheme.size("chip_height")
	b.add_theme_font_size_override("font_size", UiTheme.text_px("font_tab"))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiTheme.color("done" if on else "track")
		sb.set_corner_radius_all(int(UiTheme.size("chip_height") / 2.0))
		sb.content_margin_left = UiTheme.size("tab_pad")
		sb.content_margin_right = UiTheme.size("tab_pad")
		b.add_theme_stylebox_override(state, sb)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, UiTheme.color("accent_text" if on else "tab_text"))
	UiFx.press_bounce(b)
	return b


## A switch with its words beside it: green and to the right when on.
static func switch(words: String, on: bool) -> Button:
	var b := chip_button(words, false)
	var high := UiTheme.size("chip_height") * SWITCH_HIGH
	var wide := high * 1.8
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var room := StyleBoxEmpty.new()
		room.content_margin_left = wide + UiTheme.size("hud_gap") * 2.0
		room.content_margin_right = UiTheme.size("hud_gap")
		b.add_theme_stylebox_override(state, room)
	b.draw.connect(func() -> void:
		var at := Rect2(UiTheme.size("hud_gap"), (b.size.y - high) / 2.0, wide, high)
		var back := StyleBoxFlat.new()
		back.bg_color = UiTheme.color("accent" if on else "card_locked")
		back.set_corner_radius_all(int(high))
		b.draw_style_box(back, at)
		var x := at.end.x - high / 2.0 if on else at.position.x + high / 2.0
		b.draw_circle(Vector2(x, at.get_center().y), high * 0.38, UiTheme.color("card_face"), true, -1.0, true))
	return b


## The room a tab's picture takes before its words.
static func _tab_picture_room() -> float:
	return UiTheme.size("tab_icon") + UiTheme.size("tab_pad") * 0.3


## What a home, a store or a recipe holds, FarmVille's way: each thing as its picture with its count on it and its
## name under it (`entries`: [[item id, count text, short]], `short` paints the count in the price-short red: not
## enough yet). One row that wraps, for every "what's inside" in the game.
static func count_row(entries: Array, named := true) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 0.5))
	flow.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap") * 0.5))
	for e: Array in entries:
		var id := str(e[0])
		var tile := count_tile(ItemIcons.of(id), str(e[1]), Game.name_of(id) if named else "", e.size() > 2 and bool(e[2]))
		tile.tooltip_text = Game.name_of(id)
		flow.add_child(tile)
	return flow


## One thing and how many: its picture (a texture, or a drawn Control such as a ThingIcon) on a soft tile of the
## theme's colour `face`, the count in a corner, its name underneath (one line).
static func count_tile(picture: Variant, count: String, name: String, short := false, face := "count_tile") -> Control:
	var side := UiTheme.size("count_tile")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.custom_minimum_size.x = side
	col.tooltip_text = name
	var tile := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color(face)
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")))
	tile.add_theme_stylebox_override("panel", sb)
	tile.custom_minimum_size = Vector2.ONE * side
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(tile)
	if picture is Control:
		tile.add_child(picture)
	else:
		var pic := TextureRect.new()
		pic.texture = picture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(pic)
	var label := Label.new()
	label.text = count
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.add_theme_font_size_override("font_size", UiTheme.text_px("font_badge"))
	if short:
		# Not enough of it ("0/4"): a red pill with white words under the corner, read at a glance.
		var pill := StyleBoxFlat.new()
		pill.bg_color = UiTheme.color("badge")
		pill.set_corner_radius_all(int(UiTheme.size("button_radius")))
		pill.content_margin_left = 4
		pill.content_margin_right = 4
		label.add_theme_stylebox_override("normal", pill)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.size_flags_horizontal = Control.SIZE_SHRINK_END
		label.size_flags_vertical = Control.SIZE_SHRINK_END
	else:
		# (Off the rounded corner by a card's padding, so the count is never cut at the tile's edge. The label
		# fills the tile so its bottom alignment puts the count in the corner, not across the picture's middle.)
		label.size_flags_horizontal = Control.SIZE_FILL
		label.size_flags_vertical = Control.SIZE_FILL
		var room := StyleBoxEmpty.new()
		room.set_content_margin_all(UiTheme.size("card_pad"))
		room.content_margin_top = 0
		room.content_margin_bottom = UiTheme.size("card_pad") * 0.5
		label.add_theme_stylebox_override("normal", room)
		label.add_theme_color_override("font_color", UiTheme.color("ink"))
		label.add_theme_color_override("font_outline_color", UiTheme.color(face))
		label.add_theme_constant_override("outline_size", int(UiTheme.size("count_outline")))
	tile.add_child(label)
	if name == "":   # (no name under it: its picture and count say it; the name is its tooltip)
		return col
	# The name may run into the gap beside its tile (NAME_SPILL of it), smaller until its longest word fits whole,
	# then its too-long word cut with "…", as a card's name is (CardFace): clipped at the tile's own edges it read
	# ".emo" for Lemons on a phone (7 Dec). The column is as wide as the name; the tile stays square in it.
	var font := theme_font()
	var room := side * NAME_SPILL
	var px := CardFace.fitted_px(font, name, room, UiTheme.text_px("font_count_name"))
	var caption := Label.new()
	caption.text = CardFace.fitted_name(font, name, room, px)
	caption.set_meta(&"count_name", true)
	caption.custom_minimum_size.x = clampf(font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x,
		side, room)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a name of words wider than that: a second line)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", px)
	caption.add_theme_color_override("font_color", UiTheme.color("tool_label"))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(caption)
	return col


## The interface's font, for measuring words before a control is on the screen (the project theme's, else
## Godot's own).
static func theme_font() -> Font:
	var theme := ThemeDB.get_project_theme()
	return theme.default_font if theme != null and theme.default_font != null else ThemeDB.fallback_font


## The picture on a button made by `tool_button` or `icon_button` (null when it has none).
static func icon_of(button: Control) -> UiIcon:
	for child in button.get_children():
		if child is UiIcon:
			return child
		var inner := icon_of(child) if child is Control else null
		if inner != null:
			return inner
	return null


## A small round count in the top right corner of `button` (things waiting). Returns its label; its parent
## (the round) is what to hide when the count is zero.
## Marks `b` as a button that plays an ad (owner's pick A, 4 Dec: a clapperboard before its words), sized to its words.
static func ad_mark(b: Button) -> Button:
	var px := float(b.get_theme_font_size("font_size")) * AD_ICON
	b.icon = UiSvg.of("ad", px)
	b.expand_icon = false
	return b


static func count_badge(button: Control) -> Label:
	var dot := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color("badge")
	sb.border_color = UiTheme.color("cream")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(UiTheme.size("badge_size")))
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	dot.add_theme_stylebox_override("panel", sb)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dot.offset_top = -UiTheme.size("badge_size") * 0.3
	dot.offset_right = UiTheme.size("badge_size") * 0.3
	dot.custom_minimum_size = Vector2.ONE * UiTheme.size("badge_size")
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", UiTheme.text_px("font_badge"))
	label.add_theme_color_override("font_color", UiTheme.color("cream"))
	dot.add_child(label)
	button.add_child(dot)
	return label


## An item's card in a shop grid: its picture, its name, a line about it and its price badge; the whole card is
## the button. A locked one is greyed with a lock and the level it opens at instead of a price. `extra` (its
## mastery stars, say) goes under the picture.
## A card's face (`face`, a theme colour), its edge and its corners: what every card in a grid is drawn with.
static func card_box(face := "card_face") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color(face)
	sb.border_color = UiTheme.color("card_edge")
	sb.set_border_width_all(int(UiTheme.size("button_border")))
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")))
	return sb


## Keeps `card`, a panel floating free on the interface (not inside a container), exactly as big as what it holds,
## whenever that changes, then calls `place` (if given) so a card kept to an edge of the screen puts itself back.
## Godot only ever grows such a Control to its minimum size, never shrinks it: a card whose wrapped text was
## first measured before it had a width (one word a line, very tall), or that once held more, would otherwise
## stay that big for good, mostly empty, and pushed off the screen. Every free-floating card fits through this.
static func keep_fitted(card: Control, place := Callable()) -> void:
	var fit := func() -> void:
		if not is_instance_valid(card):
			return
		card.set_meta(&"fitting", false)
		card.size = Vector2.ZERO   # (a Control is never smaller than its minimum: this is the minimum)
		if place.is_valid():
			place.call()
	card.minimum_size_changed.connect(func() -> void:
		if not card.get_meta(&"fitting", false):   # (however many changes in a frame: fitted once, after them)
			card.set_meta(&"fitting", true)
			fit.call_deferred())


## Puts `c` in the middle of its parent and has it grow from there, both ways. A Control is centred by its size at
## the moment it is anchored, and one not yet in a tree has none (its `custom_minimum_size` comes later): left to
## grow the default way, its corner sits at the middle and it spills down and right. Centre things with this.
static func centered(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	return c


## Lets go of the looks kept in statics (Game, on quit), so none is still held when the engine shuts down.
static func release_statics() -> void:
	_paper_theme = null
	FrameLine.release_statics()

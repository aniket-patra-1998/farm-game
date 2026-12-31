class_name PassTrack
extends RefCounted
## The Farm Pass's track (PassPage's middle; owner's pick, 9 Dec): one rail of numbered tiers, gold as far as the
## farm has come; a tier's premium reward on a navy card over it, its free one on a white card under it.
## A card says where it stands by itself: gold-edged with Claim on it while it waits, washed out under a green
## tick once claimed, plain ahead; a milestone's wears a gold line and a star. Premium not bought is said once,
## by the lane's name (one lock, not thirty); the days the season has left stand by the rail. Dragged sideways
## as a phone does; it opens where there is something to do. A card, a dot and the rail's band are as big as
## their type needs (a phone's is big): `card`, `dot`, `band`.

const CARD := Vector2(100.0, 96.0)   # a reward's card, at least (px at the game's scale)
const CARD_AIR := 3.0           # ..and its room round its words
const SQUEEZE := -4             # a card's lines sit this close (their type's own room is plenty)
const BETWEEN := 8.0            # between two tiers' cards
const RAIL_THICK := 6.0
const RAIL_AIR := 2.0           # over and under the biggest dot
const NODE := 12.0              # a tier's dot on the rail, its radius at least (the farm's own tier: NOW times)
const NODE_FIT := 0.72          # ..and against its number's type
const NODE_EDGE := 2.0
const NOW := 1.2
const NUMBER_DROP := 0.36       # a dot's number sits this far under its middle, in its font's heights
const ICON := 38.0              # a reward's picture
const STAR := 20.0              # a milestone's star, in its card's corner
const LOCK := 20.0              # the lock by Premium's name
const TICK := 10.0              # a claimed reward's tick, its radius
const TICK_LINE := 3.0
const READY_EDGE := 3           # the gold line round a reward to claim..
const GLOW := 6                 # ..and its soft glow, px out
const GLOW_SHADE := 0.55
const ROOM := 5.0               # room over and under the cards for that glow
const CLAIMED_FADE := 0.45      # a claimed reward's picture
const CLAIMED_WASH := 0.35      # a claimed premium card, this far to paper
const FADE := 56.0              # the track fades out this far from its right edge while there is more
const VIEW_WIDE := 0.55          # about how much of the screen's width the track is seen in
const PLACE := "pass_track"     # not-ui: where it is scrolled to (UiKit.keep_place)
const BREATHE := 1.05           # a reward to claim swells to this..
const BREATHE_TIME := 0.7       # ..and back, every this many seconds each way


## The track with its rewards.
static func road(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var size := card()
	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", int(PassPage.GAP))
	var lanes := VBoxContainer.new()
	lanes.alignment = BoxContainer.ALIGNMENT_CENTER
	lanes.add_theme_constant_override("separation", 0)
	lanes.add_child(_lane_name(true))
	var days := HBoxContainer.new()   # (by the rail: the days the season has left)
	days.custom_minimum_size.y = band()
	days.add_theme_constant_override("separation", PassPage.LINE_GAP)
	var clock := UiIcon.make("clock", UiTheme.font(UiTheme.CAPTION))
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	days.add_child(clock)
	days.add_child(PassPage.words(UiTheme.tidy(TranslationServer.translate("PASS_DAYS") % FarmPass.days_left()),
		UiTheme.CAPTION, UiTheme.color("soft"), UiTheme.bold()))
	lanes.add_child(days)
	lanes.add_child(_lane_name(false))
	outer.add_child(lanes)
	var holder := PanelContainer.new()   # (the track, and over it the fade at its right edge)
	holder.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(holder)
	var scroll := ScrollContainer.new()   # (opens where there is something to do; a claim leaves it where it is)
	UiKit.keep_place(scroll, PLACE)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # (dragged, as a phone does)
	scroll.custom_minimum_size.y = size.y * 2.0 + band() + ROOM * 2.0
	holder.add_child(scroll)
	holder.add_child(_fade(scroll))
	var room := MarginContainer.new()
	for side: String in ["margin_top", "margin_bottom", "margin_left", "margin_right"]:
		room.add_theme_constant_override(side, int(ROOM))
	scroll.add_child(room)
	var road := LateCards.new()
	road.add_theme_constant_override("h_separation", int(BETWEEN))
	room.add_child(road)
	road.draw.connect(func() -> void: _draw_rail(road))
	for t in range(1, fp.tiers() + 1):
		road.add(Vector2(size.x, size.y * 2.0 + band()), _tier.bind(t, hud))
	var screen := hud.get_viewport().get_visible_rect().size.x if hud.is_inside_tree() else size.x
	road.begin(UiKit.kept_place(PLACE).x, screen * VIEW_WIDE)
	return outer


## A tier's two rewards, over and under the rail.
static func _tier(t: int, hud: FarmHud) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.add_child(_reward(t, true, hud))
	var between := Control.new()
	between.custom_minimum_size.y = band()
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(between)
	column.add_child(_reward(t, false, hud))
	return column


## The track opens where there is something to do (the first reward waiting, else the farm's own tier), a tier before
## it in view.
static func start_where_due() -> void:
	var fp := Game.farm_pass
	var at := clampi(fp.reached(), 1, maxi(fp.tiers(), 1))
	for t in range(1, fp.tiers() + 1):
		if fp.can_claim(t, false) or fp.can_claim(t, true):
			at = t
			break
	UiKit.open_at(PLACE, Vector2i(int(maxf(0.0, (at - 2) * (card().x + BETWEEN))), 0))


## A reward's card: room for its picture, its count and Claim under it, in this screen's type.
static func card() -> Vector2:
	var small := UiTheme.font(UiTheme.CAPTION)
	var claim := UiTheme.heavy().get_string_size(TranslationServer.translate("PASS_CLAIM"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var room := (READY_EDGE + CARD_AIR) * 2.0
	return Vector2(maxf(CARD.x, claim + PassPage.PILL_PAD * 2.0 + room), maxf(CARD.y, ICON + SQUEEZE * 2.0 + room
		+ UiTheme.bold().get_height(UiTheme.font(UiTheme.BODY)) + UiTheme.heavy().get_height(small)))


## A tier's dot on the rail, its radius: round its number.
static func dot() -> float:
	return maxf(NODE, UiTheme.font(UiTheme.CAPTION) * NODE_FIT)


## The rail's band between the two lanes: the biggest dot and a little air.
static func band() -> float:
	return (dot() * NOW + NODE_EDGE + RAIL_AIR) * 2.0


## Rewards waiting on the track (the bonus chests are their own row).
static func waiting() -> int:
	var fp := Game.farm_pass
	var n := 0
	for t in range(1, fp.reached() + 1):
		for premium: bool in [false, true]:
			if fp.can_claim(t, premium):
				n += 1
	return n


## Claims every reward waiting on the track; returns them added up (numbers and parts; of two boxes or prizes
## the card names the first: each was given as it was claimed).
static func claim_all() -> Dictionary:
	var fp := Game.farm_pass
	var sum := {}
	for t in range(1, fp.reached() + 1):
		for premium: bool in [false, true]:
			var got := fp.claim(t, premium)
			for k: String in got:
				if got[k] is Dictionary:
					var parts: Dictionary = sum.get(k, {})
					for m: String in got[k]:
						parts[m] = int(parts.get(m, 0)) + int(got[k][m])
					sum[k] = parts
				elif got[k] is int or got[k] is float:
					sum[k] = int(sum.get(k, 0)) + int(got[k])
				elif not sum.has(k):
					sum[k] = got[k]
	return sum


## Every this many tiers, a milestone (a rare helper on the premium lane).
static func every() -> int:
	return int((Game.farm_pass.data.get("milestones", {}) as Dictionary).get("every", 5))


## A lane's name; Premium not bought wears the track's one lock.
static func _lane_name(premium: bool) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = card().y + ROOM
	row.add_theme_constant_override("separation", PassPage.LINE_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if premium and not Game.farm_pass.premium:
		var lock := UiIcon.make("lock", LOCK)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lock)
	row.add_child(PassPage.words(TranslationServer.translate("PASS_LANE_PREMIUM" if premium else "PASS_LANE_FREE"),
		UiTheme.BODY, UiTheme.color("frame") if premium else UiTheme.color("ink"), UiTheme.heavy()))
	return row


## The paper the track fades into at its right edge, while there is more to drag into view.
static func _fade(scroll: ScrollContainer) -> Control:
	var fade := Control.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.draw.connect(func() -> void:
		var s := fade.size
		var paper := UiTheme.color("paper")
		var clear := Color(paper, 0.0)
		fade.draw_polygon(PackedVector2Array([Vector2(s.x - FADE, 0.0), Vector2(s.x + 1.0, 0.0),
			Vector2(s.x + 1.0, s.y), Vector2(s.x - FADE, s.y)]), PackedColorArray([clear, paper, paper, clear])))
	var bar := scroll.get_h_scroll_bar()
	var see := func(_at := 0.0) -> void: fade.visible = bar.value + bar.page < bar.max_value - 1.0
	bar.value_changed.connect(see)
	bar.changed.connect(see)
	return fade


## The rail under the cards: pale all along, gold as far as the farm's points reach, a numbered dot a tier.
static func _draw_rail(road: Control) -> void:
	var fp := Game.farm_pass
	var y := card().y + band() / 2.0
	var pitch := card().x + BETWEEN
	var first := card().x / 2.0
	var last := first + pitch * (fp.tiers() - 1)
	var reached := fp.reached()
	var gold := last
	if reached < fp.tiers():
		gold = fp.share() * first if reached == 0 else first + pitch * (reached - 1 + fp.share())
	road.draw_line(Vector2(0.0, y), Vector2(last, y), UiTheme.color("track"), RAIL_THICK)
	road.draw_line(Vector2(0.0, y), Vector2(gold, y), UiTheme.color("frame_line"), RAIL_THICK)
	for t in range(1, fp.tiers() + 1):
		_node(road, Vector2(first + pitch * (t - 1), y), t, reached)


## A tier's dot and number: gold once passed, navy in a gold ring where the farm stands, hollow ahead (a
## milestone's ring gold already).
static func _node(c: CanvasItem, at: Vector2, t: int, reached: int) -> void:
	var r := dot()
	var face := UiTheme.color("paper")
	var edge := UiTheme.color("frame_line") if t % every() == 0 else UiTheme.color("track")
	var ink := UiTheme.color("soft")
	if t == reached:
		r *= NOW
		face = UiTheme.color("frame")
		edge = UiTheme.color("frame_line")
		ink = UiTheme.color("cream")
	elif t < reached:
		face = UiTheme.color("frame_line")
		edge = UiTheme.color("primary_edge")
		ink = UiTheme.color("ink")
	c.draw_circle(at, r + NODE_EDGE, edge)
	c.draw_circle(at, r, face)
	var px := UiTheme.font(UiTheme.CAPTION)
	PassPage.centred(c, UiTheme.bold(), str(t), px, at + Vector2(0.0, px * NUMBER_DROP), ink)


## A tier's reward on its lane's card. Claimed on a tap while it waits.
static func _reward(t: int, premium: bool, hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var grand := t == fp.tiers()
	var claimed := (fp.claimed_premium if premium else fp.claimed_free).has(t)
	var ready := fp.can_claim(t, premium)
	var milestone := premium and (grand or t % every() == 0)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var size := card()
	b.custom_minimum_size = size
	var box := _card_box(premium, claimed, ready, milestone)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, box)
	if claimed:   # (a green tick, top right)
		b.draw.connect(func() -> void:
			var at := Vector2(size.x - TICK * 1.5, TICK * 1.5)
			b.draw_circle(at, TICK, UiTheme.color("done"))
			b.draw_polyline(PackedVector2Array([at + Vector2(-0.45, 0.0) * TICK, at + Vector2(-0.1, 0.38) * TICK,
				at + Vector2(0.5, -0.36) * TICK]), UiTheme.color("paper"), TICK_LINE, true))
	var face := VBoxContainer.new()
	face.alignment = BoxContainer.ALIGNMENT_CENTER
	face.add_theme_constant_override("separation", SQUEEZE)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.modulate.a = CLAIMED_FADE if claimed else 1.0
	b.add_child(face)
	if milestone and not claimed:
		var star := UiIcon.make("star", STAR)
		star.position = Vector2.ONE * CARD_AIR
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(star)
	_fill(face, fp.reward_of(t, premium), ICON, UiTheme.color("cream") if premium else UiTheme.color("ink"))
	if ready:
		face.add_child(PassPage.pill(TranslationServer.translate("PASS_CLAIM"), UiTheme.color("frame_line"),
			UiTheme.color("ink")))
	b.disabled = not ready
	if ready and not UiFx.calm():   # (a reward waiting breathes, as today's gift does on the login board)
		b.pivot_offset = size / 2.0
		b.ready.connect(func() -> void:
			var pulse := b.create_tween().set_loops()
			pulse.tween_property(b, "scale", Vector2.ONE * BREATHE, BREATHE_TIME).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(b, "scale", Vector2.ONE, BREATHE_TIME).set_trans(Tween.TRANS_SINE), CONNECT_ONE_SHOT)
	b.pressed.connect(func() -> void:
		var got := Game.farm_pass.claim(t, premium)
		if not got.is_empty():
			Game.tell({"big": grand, "picture": str(got.get("item", "ui:ribbon")),
				"title": TranslationServer.translate("PASS_TIER") % t, "gains": got})
			hud.refresh_panels())
	return b


## A reward's card: navy for premium, white for free (washed out once claimed); gold-edged at a milestone, and
## gold-edged with a soft glow while it waits to be claimed.
static func _card_box(premium: bool, claimed: bool, ready: bool, milestone: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var face := UiTheme.color("frame") if premium else UiTheme.color("card_face")
	if claimed:
		face = face.lerp(UiTheme.color("paper"), CLAIMED_WASH) if premium else UiTheme.color("tile_locked")
	sb.bg_color = face
	sb.border_color = UiTheme.color("frame_line") if ready or (milestone and not claimed) \
		else (face if premium else UiTheme.color("card_edge"))
	sb.set_border_width_all(READY_EDGE if ready else PassPage.EDGE)
	sb.set_corner_radius_all(PassPage.RADIUS)
	if ready:
		sb.shadow_color = Color(UiTheme.color("frame_line"), GLOW_SHADE)
		sb.shadow_size = GLOW
	return sb


## Puts a reward's picture in `face`, and its count under it in `ink`.
static func _fill(face: VBoxContainer, r: Dictionary, side: float, ink: Color) -> void:
	var pic: Control = null
	var amount := ""
	for k: String in HudGoals.PASS_ICONS:
		if r.has(k):
			pic = UiIcon.make(str(HudGoals.PASS_ICONS[k]), side)
			amount = "" if k == "box" else UiTheme.number(int(r[k]))
			break
	if pic == null and (r.has("parts") or r.has("item")):
		var id := str((r["parts"] as Dictionary).keys()[0]) if r.has("parts") else str(r["item"])
		var tex := TextureRect.new()
		tex.texture = ItemIcons.of(id)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.custom_minimum_size = Vector2.ONE * side
		pic = tex
		if r.has("parts"):
			var n := 0
			for m: String in r["parts"]:
				n += int(r["parts"][m])
			amount = UiTheme.number(n)
	if pic != null:
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.add_child(pic)
	if amount != "":
		var count := PassPage.words(amount, UiTheme.BODY, ink, UiTheme.bold())
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face.add_child(count)

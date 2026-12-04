class_name PassTrack
extends RefCounted
## The Farm Pass track (owner, 4 Dec: the vine is the track, no boxes round the rewards, thin lines, nothing
## moving but the sky; the flowers on the vine are left for later). Tiers along a vine that scrolls sideways:
## - the stalk runs through the middle, dark green as far as the farm has come (into the next tier by its share of
##   points), pale beyond, a few leaves on it; each tier's number sits on it on a small round knot (green once
##   reached, pale ahead, gold every milestone);
## - the premium reward stands above the vine, the free one below: the thing and its count on the scene, no tile; a
##   soft gold glow while it waits to be claimed (and a slow breath), a tick once claimed (faded), a small lock on
##   premium until it is bought.
## Every rule is FarmPass's; this only shows it and claims through it.

const COLUMN := 112.0           # a tier's width (px at the game's scale)
const REWARD := 96.0            # a reward's room, above and below the vine
const VINE := 64.0              # the vine's own band
const STALK := 9.0              # its thickness
const WAVE := 6.0               # the stalk's gentle wave, px up and down
const KNOT := 17.0              # a tier's knot on the stalk, its radius (a milestone's: MILESTONE times)
const MILESTONE := 1.2
const ICON := 58.0              # a reward's picture
const GLOW := 46.0              # the glow round a reward to claim
const LANE := 96.0              # the lanes' names' column
const BREATHE := 1.06           # a reward to claim swells to this..
const BREATHE_TIME := 0.7       # ..and back, every this many seconds each way
const CLAIMED_FADE := 0.45
const WAITING_FADE := 0.85
const LEAVES := 3               # leaves on the stalk between two tiers


## The vine with its rewards (the Pass page's middle: PassPage).
static func road(hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	var lanes := VBoxContainer.new()
	lanes.add_theme_constant_override("separation", 0)
	lanes.add_child(_lane_name(TranslationServer.translate("PASS_LANE_PREMIUM"), REWARD, true))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(LANE, VINE)
	lanes.add_child(gap)
	lanes.add_child(_lane_name(TranslationServer.translate("PASS_LANE_FREE"), REWARD, false))
	outer.add_child(lanes)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # (dragged, as a phone does)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = REWARD * 2.0 + VINE
	outer.add_child(scroll)
	var road := HBoxContainer.new()
	road.add_theme_constant_override("separation", 0)
	scroll.add_child(road)
	road.draw.connect(func() -> void: _draw_vine(road))
	var focus: Control = null
	for t in range(1, fp.tiers() + 1):
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		column.custom_minimum_size.x = COLUMN
		column.add_child(_reward(t, true, hud))
		var room := Control.new()
		room.custom_minimum_size.y = VINE
		room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(room)
		column.add_child(_reward(t, false, hud))
		road.add_child(column)
		if focus == null and (fp.can_claim(t, false) or fp.can_claim(t, true)):
			focus = column
	if focus == null and road.get_child_count() > 0:
		focus = road.get_child(clampi(fp.reached() - 1, 0, road.get_child_count() - 1))
	var keep := focus
	scroll.ready.connect(func() -> void:   # (opened where there is something to do, a tier before it in view)
		await scroll.get_tree().process_frame
		if is_instance_valid(keep):
			scroll.scroll_horizontal = int(maxf(0.0, keep.position.x - COLUMN)), CONNECT_ONE_SHOT)
	return outer


## A lane's name, plain words on the scene (gold for premium).
static func _lane_name(words: String, tall: float, premium: bool) -> Control:
	var room := CenterContainer.new()
	room.custom_minimum_size = Vector2(LANE, tall)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := BookPanel.text(words, UiTheme.BODY, UiTheme.color("pass_gold") if premium else UiTheme.color("paper"))
	name.add_theme_font_override("font", UiTheme.heavy())
	name.add_theme_color_override("font_outline_color", UiTheme.color("pass_wood"))
	name.add_theme_constant_override("outline_size", 6)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	room.add_child(name)
	return room


## The stalk, its leaves and the tiers' knots, drawn under the rewards across the whole track.
static func _draw_vine(road: Control) -> void:
	var fp := Game.farm_pass
	var tiers := fp.tiers()
	var top := REWARD
	var stalk_y := func(x: float) -> float: return top + VINE * 0.5 + sin(x / 90.0) * WAVE
	var grown_to := COLUMN * (fp.reached() - 0.5)   # (the middle of the last tier reached..)
	if fp.reached() < tiers:   # (..and on into the next by its share of points)
		grown_to += COLUMN * float(fp.points % fp.tier_points()) / fp.tier_points()
	var stem := UiTheme.color("pass_stem")
	var pale := UiTheme.color("pass_bud").lerp(Color.WHITE, 0.45)
	var pts := PackedVector2Array()
	var x := 0.0
	while x <= road.size.x:
		pts.append(Vector2(x, stalk_y.call(x)))
		x += 6.0
	road.draw_polyline(pts, pale, STALK, true)
	var grown := PackedVector2Array()
	for p in pts:
		if p.x <= grown_to:
			grown.append(p)
	if grown.size() > 1:
		road.draw_polyline(grown, stem, STALK + 1.0, true)
	for t in range(1, tiers + 1):   # leaves between the tiers
		for k in LEAVES:
			var lx := COLUMN * (t - 1) + COLUMN * (k + 0.5) / LEAVES - COLUMN * 0.5
			if lx < 0.0:
				continue
			var up := 1.0 if (t + k) % 2 == 0 else -1.0
			var at := Vector2(lx, stalk_y.call(lx))
			var leaf_col := UiTheme.color("pass_leaf_colour") if lx <= grown_to else pale.darkened(0.08)
			_leaf(road, at, Vector2(0.7, -0.7 * up).normalized(), leaf_col)
	for t in range(1, tiers + 1):
		var cx := COLUMN * (t - 0.5)
		_knot(road, Vector2(cx, stalk_y.call(cx)), t, t <= fp.reached(), t % maxi(1, _every()) == 0 or t == tiers,
			t == fp.reached())


static func _every() -> int:
	return int((Game.farm_pass.data.get("milestones", {}) as Dictionary).get("every", 5))


static func _leaf(c: CanvasItem, at: Vector2, dir: Vector2, col: Color) -> void:
	var tip := at + dir * 16.0
	var side := dir.orthogonal() * 6.0
	var mid := at.lerp(tip, 0.5)
	c.draw_colored_polygon(PackedVector2Array([at, mid + side, tip, mid - side]), col)


## A tier's knot on the stalk with its number: green once reached, pale ahead, gold at a milestone; the farm's
## latest tier wears a soft light.
static func _knot(c: CanvasItem, at: Vector2, t: int, reached: bool, milestone: bool, latest: bool) -> void:
	var r := KNOT * (MILESTONE if milestone else 1.0)
	if latest:
		c.draw_circle(at, r * 1.9, Color(UiTheme.color("pass_gold_light"), 0.4))
	var face := UiTheme.color("pass_heart") if milestone else (UiTheme.color("pass_leaf_colour") if reached
		else UiTheme.color("pass_bud").lerp(Color.WHITE, 0.55))
	if milestone and not reached:
		face = face.lerp(Color.WHITE, 0.45)
	c.draw_circle(at, r + 2.0, face.darkened(0.3))
	c.draw_circle(at, r, face)
	var font := UiTheme.bold()
	var px := UiTheme.font(UiTheme.HEADING)
	var number := str(t)
	var w := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var ink := UiTheme.color("paper") if reached and not milestone else UiTheme.color("pass_wood")
	c.draw_string(font, at + Vector2(-w / 2.0, px * 0.36), number, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


## A tier's reward on its lane, on the scene with no tile: its picture and count; a gold glow while it waits to be
## claimed, a tick once claimed, a lock on premium until bought. Claimed on a tap.
static func _reward(t: int, premium: bool, hud: FarmHud) -> Control:
	var fp := Game.farm_pass
	var grand := t == fp.tiers()
	var claimed := (fp.claimed_premium if premium else fp.claimed_free).has(t)
	var ready := fp.can_claim(t, premium)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(COLUMN, REWARD)
	var none := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, none)
	var r := fp.reward_of(t, premium)
	var side := ICON * (1.25 if grand else 1.0)
	b.draw.connect(func() -> void:
		var c := b.size / 2.0 - Vector2(0.0, 8.0)
		if ready:   # (a soft gold glow, rings fading out)
			for k in 5:
				b.draw_circle(c, GLOW * (1.0 - k * 0.14), Color(UiTheme.color("pass_gold_light"), 0.12 + k * 0.05))
		elif premium:   # (premium's own: a faint gold halo)
			b.draw_circle(c, GLOW * 0.8, Color(UiTheme.color("pass_gold_light"), 0.22))
		if claimed:   # (a green tick, top right)
			var at := c + Vector2(side * 0.42, -side * 0.38)
			b.draw_circle(at, 11.0, UiTheme.color("done"))
			b.draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 4), at + Vector2(6, -4)]),
				Color.WHITE, 3.0, true))
	var face := _face(r, side)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(face)
	if premium and not fp.premium and not claimed:
		var lock := UiIcon.make("lock", ICON * 0.36)
		lock.position = Vector2(COLUMN / 2.0 + side * 0.22, REWARD / 2.0 - side * 0.62)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	b.modulate.a = CLAIMED_FADE if claimed else (1.0 if t <= fp.reached() or ready else WAITING_FADE)
	b.disabled = not ready
	if ready and not UiFx.calm():   # (a reward waiting breathes, as today's gift does on the login board)
		b.pivot_offset = b.custom_minimum_size / 2.0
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


## A reward's picture and its count under it, the count outlined so it reads on the sky and the grass.
static func _face(r: Dictionary, side: float) -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		col.add_child(pic)
	if amount != "":
		var words := BookPanel.text(amount, UiTheme.HEADING, UiTheme.color("paper"))
		words.add_theme_font_override("font", UiTheme.bold())
		words.add_theme_color_override("font_outline_color", UiTheme.color("pass_wood"))
		words.add_theme_constant_override("outline_size", 7)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(words)
	return col

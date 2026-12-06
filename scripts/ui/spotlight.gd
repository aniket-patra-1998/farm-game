class_name Spotlight
extends RefCounted
## Every "go there" lands on the thing itself (owner, 2 Dec: "a global fix for all cases"): a quest's Go, a
## shortcut, a needed ingredient or building. Whatever opened (the Market, a building's sheet, a panel), the card
## or row for `id` is scrolled into view and lit for a moment: a gold ring that fades and a pulse. A card is found
## in a CardList (its ids) or as any Control tagged `tag(control, id)`. Nothing to find: nothing happens.

const META := &"spot"   # not-ui: the id a control stands for
const RING := "Spotlight"   # not-ui: the ring's node name
const HOLD := 2.2       # seconds the ring stays before it fades
const FADE := 0.6
const WIDTH := 4


## Marks `c` as the card or row for `id` (so a Go can find it).
static func tag(c: Control, id: String) -> void:
	c.set_meta(META, id)


## Finds `id` under `root` (open lists first), scrolls it into view and lights it. `covers`: (wanted, id) -> bool
## for a wanted kind or pick ("starter_seeds", "animal"): the first card it covers. Whether one was found.
static func show(root: Node, id: String, covers := Callable()) -> bool:
	if root == null or id == "" or not root.is_inside_tree():
		return false
	for n in root.find_children("*", "CardList", true, false):   # not-ui (a list builds only the cards on screen)
		var list := n as CardList
		if not list.is_visible_in_tree():
			continue
		var want := id
		if not list.ids.has(id) and covers.is_valid():
			for k in list.ids:
				if covers.call(id, str(k)):
					want = str(k)
					break
		if list.bring_into_view(want):
			_light_later(list, want)
			return true
	var c := find(root, id, covers)
	if c == null:
		return false
	_into_view(c)
	_light_after(c)
	return true


## The tagged control for `id` under `root` (or the first a wanted kind covers), or null.
static func find(root: Node, id: String, covers := Callable()) -> Control:
	var first: Control = null
	for n in root.find_children("*", "Control", true, false):   # not-ui (a class name)
		var c := n as Control
		if not c.has_meta(META) or not c.is_visible_in_tree():
			continue
		var cid := str(c.get_meta(META))
		if cid == id:
			return c
		if first == null and covers.is_valid() and covers.call(id, cid):
			first = c
	return first


static func _light_later(list: CardList, id: String) -> void:
	await list.get_tree().process_frame
	await list.get_tree().process_frame   # (the list fills the cards it scrolled to)
	if is_instance_valid(list) and list.card_of(id) != null:
		light(list.card_of(id))


static func _light_after(c: Control) -> void:
	await c.get_tree().process_frame   # (laid out and scrolled first)
	if is_instance_valid(c):   # (its panel may have closed meanwhile)
		light(c)


## Scrolls every scroll box round `c` so it shows.
static func _into_view(c: Control) -> void:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible.call_deferred(c)
		p = p.get_parent()


## The gold ring round `c`, fading after HOLD, and a pulse.
static func light(c: Control) -> void:
	if not is_instance_valid(c):
		return
	var old := c.get_node_or_null(RING)
	if old != null:
		old.queue_free()
	var ring := Panel.new()
	ring.name = RING
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = UiTheme.color("glow_gold")
	sb.set_border_width_all(WIDTH)
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")))
	sb.expand_margin_left = WIDTH
	sb.expand_margin_right = WIDTH
	sb.expand_margin_top = WIDTH
	sb.expand_margin_bottom = WIDTH
	ring.add_theme_stylebox_override("panel", sb)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(ring)
	UiFx.pulse(c)
	var t := ring.create_tween()
	t.tween_interval(HOLD)
	t.tween_property(ring, "modulate:a", 0.0, FADE)
	t.tween_callback(ring.queue_free)

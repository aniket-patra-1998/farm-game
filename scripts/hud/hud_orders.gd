class_name HudOrders
extends RefCounted
## The order board (OrderSystem; owner's pick B, 5 Dec: crates that fill). At the top, the delivery rank: its
## rosette, its number and a bar to the next. Then one card for each order, edged in its rarity's colour
## (Feedback.rarity, as finds are): a crate that fills as the goods come, with its bar; who asks (portrait, name, the
## rarity); each good's picture with have/need; what it pays (coins, XP, a seal's points, or the young animal or
## part's picture); one button (Start; Filling while it fills, a tap stops it; Send when full; Fill for gems), and
## under it "Throw away". Goods already held go in with "Put in what I have". A slot waiting for its order says
## when it comes, sooner with an ad. Built into the book panel; it is built again as the board changes.

const FACE := 0.9         # a portrait, of a count tile
const GOOD := 1.0         # a good's picture, of a count tile
const PAY := 0.45         # a reward's small picture, of a count tile
const NEXT_IN := "NextIn"   # not-ui (a node's name: the clock updates it)
const COLUMNS := 3        # the board's tiles: at most this many to a row
const THROW := 0.7        # the throw-away x, of the panel's close button
const WAIT_FACE := 0.35     # a waiting slot's face: the track's quiet beige, this much toward the paper
const CLOCK := 0.55         # its clock, of a count tile
const ALL_FROM := 2           # the whole board's one button (Send all, Start all) is for this many or more
const EDGE_DARKER := 0.25   # a card's edge and its rarity pill's rim: this much darker than the rarity's colour

var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner


func build(content: VBoxContainer) -> void:
	Game.orders.refresh()
	content.add_child(_rank())
	var grid := GridContainer.new()   # (the orders as tiles side by side, like the Market: owner's pick C, 6 Dec)
	UiKit.fit_columns(grid, COLUMNS)
	grid.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	grid.add_theme_constant_override("v_separation", int(UiTheme.size("row_gap")))
	for k in Game.orders.slots.size():
		var s: Dictionary = Game.orders.slots[k]
		grid.add_child(_waiting() if s.has(OrderSystem.NEXT) else _order(k, s))
	content.add_child(grid)
	BookPanel.set_live(content, func() -> void: _tick(content))


## The delivery rank: its rosette, "Rank 4" and a bar of the points to the next.
func _rank() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	row.add_child(UiIcon.make("rosette", UiTheme.size("count_tile") * FACE))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(BookPanel.text(tr("ORDERS_RANK") % Game.orders.rank(), UiTheme.HEADING))
	var p: Array = Game.orders.rank_progress()
	if int(p[1]) > 0:
		col.add_child(UiKit.thin_bar(float(p[0]), float(p[1])))
		col.add_child(BookPanel.text(tr("ORDERS_POINTS") % [int(p[0]), int(p[1])], UiTheme.CAPTION))
	row.add_child(col)
	var all := _all_button()
	if all != null:
		row.add_child(all)
	return row


## The one button for the whole board, beside the rank (owner's pick A, 22 Dec): "Send all" while crates are full, else
## "Start all" while orders wait to be started. For ALL_FROM or more only: a single one has its own button (null).
func _all_button() -> Button:
	var full := Game.orders.ready_count()
	var waiting := Game.orders.to_start().size()
	var b: Button
	if full >= ALL_FROM:
		b = hud.panel_button(tr("ORDERS_SEND_ALL") % full)
		b.pressed.connect(func() -> void:
			if Game.orders.send_all() > 0:
				Feedback.moment("order_sent")
			hud.refresh_panels())
	elif waiting >= ALL_FROM:
		b = hud.panel_button(tr("ORDERS_START_ALL") % waiting)
		b.pressed.connect(func() -> void:
			Game.orders.start_all()
			hud.refresh_panels())
	else:
		return null
	b.name = "All"   # not-ui (a node's name)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return UiKit.primary(b)


## One order's tile: who asks (its edge in the order's rarity colour), the goods with their counts, what it pays,
## and its button across the foot; a small x throws it away.
func _order(k: int, o: Dictionary) -> Control:
	var card := _tile(Feedback.rarity(str(o["rarity"]))["color"])
	card.name = "Order%d" % k   # not-ui (a node's name)
	var col := card.get_child(0) as VBoxContainer
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	top.add_child(PortraitIcon.of(Game.social.look_of(str(o["who"])), UiTheme.size("count_tile") * FACE * 0.6))
	var who := BookPanel.text(str(o["who"]), UiTheme.HEADING)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(who)
	var bin := UiKit.close_button(THROW, true)   # (throwing it away: a small quiet x, not the panel's red close)
	bin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bin.tooltip_text = tr("ORDER_THROW")
	bin.name = "Throw%d" % k   # not-ui
	bin.pressed.connect(func() -> void:
		Game.orders.throw_away(k)
		hud.refresh_panels())
	top.add_child(bin)
	col.add_child(top)
	var goods := HFlowContainer.new()
	goods.alignment = FlowContainer.ALIGNMENT_CENTER
	goods.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	for id: String in o["goods"]:
		var tile := UiKit.count_tile(ItemIcons.of(id), "%d/%d" % [mini(int(o["crate"].get(id, 0)), int(o["goods"][id])),
			int(o["goods"][id])], Game.name_of(id), true)
		tile.custom_minimum_size *= GOOD
		goods.add_child(tile)
	col.add_child(goods)
	var room := Control.new()   # (tiles in a row end level: the room goes above the reward)
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(room)
	var pay := _pay(o["pay"])
	pay.alignment = FlowContainer.ALIGNMENT_CENTER
	col.add_child(pay)
	col.add_child(_button(k, o))
	var held := 0
	for id: String in o["goods"]:
		held += int(Game.crafting.goods.get(id, Game.crafting.bushels.get(id, 0)))
	if held > 0 and not Game.orders.is_full(o):
		var put := UiKit.quiet_button(tr("ORDER_PUT_HELD"), BookPanel.font_px(UiTheme.CAPTION))
		put.pressed.connect(func() -> void:
			Game.orders.start(k)
			Game.orders.put_held(k)
			hud.refresh_panels())
		col.add_child(put)
	return card


## A tile of the board: paper, edged in `edge` (a waiting slot: none), its parts in a column.
func _tile(edge: Variant = null) -> PanelContainer:
	var card := PanelContainer.new()
	var box := UiKit.card_box()
	if edge is Color:
		box.border_color = (edge as Color).darkened(EDGE_DARKER)
		box.set_border_width_all(int(UiTheme.size("button_border")) * 2)
	card.add_theme_stylebox_override("panel", box)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(col)
	return card


## What an order pays, in one row: coins, XP, its points (the seal), and any young animal, prize or part.
func _pay(pay: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 0.6))
	var px := UiTheme.size("count_tile") * PAY
	var add := func(picture: Variant, words: String) -> void:
		var pic: Control = picture if picture is Control else null
		if pic == null:
			var shown := TextureRect.new()
			shown.texture = picture
			shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			shown.custom_minimum_size = Vector2(px, px)
			pic = shown
		row.add_child(pic)
		row.add_child(BookPanel.text(UiTheme.tidy(words), UiTheme.BODY))
	if int(pay.get("coins", 0)) > 0:
		add.call(UiIcon.make("coin", px), UiTheme.number(int(pay["coins"])))
	add.call(UiIcon.make("star", px), tr("PLUS_XP") % int(pay.get("xp", 0)))
	add.call(UiIcon.make("seal", px), "+%d" % int(pay.get("points", 0)))
	if int(pay.get("pass", 0)) > 0 and Game.farm_pass.open():
		add.call(UiIcon.make("ticket", px), tr("PASS_PLUS") % int(pay["pass"]))
	if str(pay.get("give", "")) != "":
		var give := str(pay["give"])
		add.call(ItemIcons.of(give), Game.breeding.name_of(give) if BreedId.is_bred(give) else Game.name_of(give))
	if str(pay.get("part", "")) != "":
		add.call(ItemIcons.of(str(pay["part"])), Game.name_of(str(pay["part"])))
	if int(pay.get("potions", 0)) > 0:
		add.call(UiIcon.make("star", px), tr("BREED_POTION_N") % int(pay["potions"]))
	return row


## Start, Filling (a tap stops it), Send, or Fill for gems once it is started and short.
func _button(k: int, o: Dictionary) -> Control:
	var col := VBoxContainer.new()
	var b: Button
	if Game.orders.is_full(o):
		b = UiKit.primary(hud.panel_button(tr("ORDER_SEND")))
		b.pressed.connect(func() -> void:
			var pay := Game.orders.send(k)
			if not pay.is_empty():
				Feedback.moment("order_sent")
			hud.refresh_panels())
	elif bool(o.get("on", false)):
		b = hud.panel_button(tr("ORDER_FILLING"))
		b.pressed.connect(func() -> void:
			Game.orders.start(k, false)
			hud.refresh_panels())
		var gems := Game.orders.gems_to_fill(k)
		var fill := UiKit.priced(hud.panel_button(""), tr("ORDER_FILL"), gems)
		fill.disabled = Game.gems < gems
		GemAsk.on_press(fill, func() -> void:
			Game.orders.fill_for_gems(k)
			hud.refresh_panels())
		col.add_child(b)
		col.add_child(fill)
		return col
	else:
		b = UiKit.primary(hud.panel_button(tr("ORDER_START")))
		b.pressed.connect(func() -> void:
			Game.orders.start(k)
			hud.refresh_panels())
	b.name = "Act%d" % k   # not-ui
	col.add_child(b)
	return col


## A slot waiting for its order, as a quiet card (the owner's pick A, 7 Dec): a clock, "Next order in 6m", and the ad
## to bring it now as a small round button, not a box across the card.
func _waiting() -> Control:
	var card := _tile()
	var box := (card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	box.bg_color = UiTheme.color("track").lerp(UiTheme.color("paper"), WAIT_FACE)
	card.add_theme_stylebox_override("panel", box)
	var col := card.get_child(0) as VBoxContainer
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var clock := UiIcon.make("clock", UiTheme.size("count_tile") * CLOCK)
	clock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(clock)
	var head := BookPanel.text(tr("ORDER_NEXT_HEAD"), UiTheme.CAPTION, UiTheme.color("soft"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var words := BookPanel.text(tr("ORDER_NEXT_WHEN") % FarmGrid.format_duration(maxi(0, Game.orders.next_in())),
		UiTheme.HEADING)
	words.name = NEXT_IN   # (the clock updates it)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(words)
	if Game.offers.order_shown():
		var now := UiKit.ad_round(tr("ORDER_NOW"))
		now.name = "OrderNow"   # not-ui (a node's name)
		now.pressed.connect(func() -> void:
			Game.offers.watch_order()
			hud.refresh_panels())
		col.add_child(now)
	return card


## The clock while the board is open: the wait counts down; an order that came is shown.
func _tick(content: VBoxContainer) -> void:
	var words := content.find_child(NEXT_IN, true, false) as Label
	if words == null:
		return
	var left := Game.orders.next_in()
	if left == 0:
		hud.refresh_panels()
		return
	words.text = UiTheme.tidy(tr("ORDER_NEXT_WHEN") % FarmGrid.format_duration(maxi(0, left)))

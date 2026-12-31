class_name HudOrders
extends RefCounted
## The order board (OrderSystem; owner's pick B, 5 Dec: crates that fill; one of the pages' family, 31 Dec: PageKit).
## In the header the delivery rank: its rosette, its number and a bar to the next. Then one card for each order: a
## band
## in its rarity's colour with who asks; each good in a ring that fills as it comes, a tick when it is all there;
## what it
## pays on a strip; one button (Start; Filling while it fills, a tap stops it, with Fill for gems beside it; Send when
## full). A small x throws it away. Goods already held go in with "Put in what I have". A slot waiting for its
## order says
## when it comes, sooner with an ad. Built into the book panel; it is built again as the board changes.

const FACE := 0.72         # a portrait, of a count tile
const ROSETTE := 1.4      # its rosette, of a tab's picture
const RANK_BAR := 2.6     # the rank's bar in the header, of a count tile
const PAY := 0.45         # a reward's small picture, of a count tile
const NEXT_IN := "NextIn"   # not-ui (a node's name: the clock updates it)
const COLUMNS := 3        # the board's tiles: at most this many to a row
const THROW := 0.7        # the throw-away x, of the panel's close button
const WAIT_FACE := 0.35     # a waiting slot's face: the track's quiet beige, this much toward the paper
const CLOCK := 0.55         # its clock, of a count tile
const ALL_FROM := 2           # the whole board's one button (Send all, Start all) is for this many or more

var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner


func build(content: VBoxContainer) -> void:
	Game.orders.refresh()
	var head: Array = [_rank()]
	var all := _all_button()
	if all != null:
		head.append(all)
	hud.book.set_head(head)
	var grid := GridContainer.new()   # (the orders as tiles side by side, like the Market: owner's pick C, 6 Dec)
	UiKit.fit_columns(grid, COLUMNS)
	grid.add_theme_constant_override("h_separation", int(UiTheme.size("row_gap")))
	grid.add_theme_constant_override("v_separation", int(UiTheme.size("row_gap")))
	for k in Game.orders.slots.size():
		var s: Dictionary = Game.orders.slots[k]
		grid.add_child(_waiting() if s.has(OrderSystem.NEXT) else _order(k, s))
	content.add_child(grid)
	BookPanel.set_live(content, func() -> void: _tick(content))


## The delivery rank on its pill: its rosette, "Rank 4" and a bar of the points to the next.
func _rank() -> Control:
	var parts: Array = [UiIcon.make("rosette", UiTheme.size("tab_icon") * ROSETTE),
		PageKit.line(tr("ORDERS_RANK") % Game.orders.rank(), UiTheme.HEADING)]
	var p: Array = Game.orders.rank_progress()
	if int(p[1]) > 0:
		var bar := UiKit.thin_bar(float(p[0]), float(p[1]))
		bar.custom_minimum_size.x = UiTheme.size("count_tile") * RANK_BAR
		parts.append(bar)
		parts.append(PageKit.line(tr("PAGE_OF") % [int(p[0]), int(p[1])], UiTheme.BODY, BookPanel.SOFT))
	return PageKit.pill(parts)


## The one button for the whole board, beside the rank (owner's pick A, 22 Dec): "Send all" while crates are full,
## else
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


## One order's card: who asks on a band of its rarity's colour, the goods in their rings, what it pays, and its button
## across the foot; a small x throws it away.
func _order(k: int, o: Dictionary) -> Control:
	var card := PageKit.card(0.0)
	card.name = "Order%d" % k   # not-ui (a node's name)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	var rarity := str(o["rarity"])
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(PageKit.line(str(o["who"]), UiTheme.HEADING))
	who.add_child(PageKit.line(tr("RARITY_" + rarity.to_upper()).capitalize(), UiTheme.CAPTION, BookPanel.SOFT))
	var bin := UiKit.close_button(THROW, true)   # (throwing it away: a small quiet x, not the panel's red close)
	bin.tooltip_text = tr("ORDER_THROW")
	bin.name = "Throw%d" % k   # not-ui
	bin.pressed.connect(func() -> void:
		Game.orders.throw_away(k)
		hud.refresh_panels())
	col.add_child(PageKit.band(UiTheme.color("band_" + rarity),
		[PortraitIcon.of(Game.social.look_of(str(o["who"])), UiTheme.size("count_tile") * FACE), who, bin]))
	var goods := HFlowContainer.new()
	goods.alignment = FlowContainer.ALIGNMENT_CENTER
	goods.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	for id: String in o["goods"]:
		goods.add_child(PageKit.good(id, int(o["crate"].get(id, 0)), int(o["goods"][id])))
	var middle := MarginContainer.new()   # (cards in a row end level: the goods stand in the middle of the room)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_top", "margin_bottom"]:   # not-ui
		middle.add_theme_constant_override(side, int(UiTheme.size("hud_gap")))
	goods.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_child(goods)
	col.add_child(middle)
	var held := 0
	for id: String in o["goods"]:
		held += int(Game.crafting.goods.get(id, Game.crafting.bushels.get(id, 0)))
	if held > 0 and not Game.orders.is_full(o):
		var put := UiKit.quiet_button(tr("ORDER_PUT_HELD"), BookPanel.font_px(UiTheme.CAPTION))
		put.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		put.pressed.connect(func() -> void:
			Game.orders.start(k)
			Game.orders.put_held(k)
			hud.refresh_panels())
		col.add_child(put)
	var pay := _pay(o["pay"])
	pay.alignment = FlowContainer.ALIGNMENT_CENTER
	col.add_child(PageKit.strip(pay))
	var foot := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:   # not-ui
		foot.add_theme_constant_override(side, int(UiTheme.size("hud_gap")))
	foot.add_child(_button(k, o))
	col.add_child(foot)
	return card


## What an order pays, in one row: coins, XP, its points (the seal), and any young animal, prize or part.
func _pay(pay: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 0.6))
	var px := UiTheme.size("count_tile") * PAY
	var add := func(picture: Variant, words: String) -> void:
		row.add_child(PageKit.bit(picture if picture is Control else PageKit.picture(picture, px), words))
	if int(pay.get("coins", 0)) > 0:
		add.call(UiIcon.make("coin", px), UiTheme.number(int(pay["coins"])))
	add.call(UiIcon.make("star", px), UiTheme.number(int(pay.get("xp", 0))))
	add.call(UiIcon.make("seal", px), "+%d" % int(pay.get("points", 0)))
	if int(pay.get("pass", 0)) > 0 and Game.farm_pass.open():
		add.call(UiIcon.make("ticket", px), "+%d" % int(pay["pass"]))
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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var b: Button
	if Game.orders.is_full(o):
		b = UiKit.primary(hud.panel_button(tr("ORDER_SEND")), true)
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
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		row.add_child(fill)
		return row
	else:
		b = UiKit.primary(hud.panel_button(tr("ORDER_START")))
		b.pressed.connect(func() -> void:
			Game.orders.start(k)
			hud.refresh_panels())
	b.name = "Act%d" % k   # not-ui
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return row


## A slot waiting for its order, as a quiet card (the owner's pick A, 7 Dec): a clock, "Next order in 6m", and the ad
## to bring it now as a small round button, not a box across the card.
func _waiting() -> Control:
	var card := PageKit.card()
	(card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UiTheme.color("track").lerp(UiTheme.color("paper"),
		WAIT_FACE)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(col)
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

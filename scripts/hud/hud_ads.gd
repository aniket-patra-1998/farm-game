class_name HudAds
extends RefCounted
## Where the rewarded ads are offered on the farm itself (owner's picks 1 and 2, 28 Nov: the Barn's Boosts tab
## hid them): a Free gift button at the top of the side menu, with how far up the ladder it is (3/4, or a star
## when the next is rare), and a Revive button over the toolbar while crops are withered. Both show only while
## an ad is ready to play (AdOffers: the day's cap, a loaded ad); asked again every CHECK seconds, and SOON after the
## farm changes: once for a whole field harvested, not once a tile (each look walks the farm: 5 ms on a PC, 22 Dec).
## Watch-for-coins sits in the Market (HudMarket.show_about). The rules are AdOffers'.

const CHECK := 2.0   # seconds between looks (an ad loads in the background)
const SOON := 0.5    # ..and after a change on the farm

var hud: FarmHud
var gift: Button     # the Free gift button (side menu)
var rescue: Button   # Revive the withered crops (over the toolbar)
var _gift_badge: Label
var _look: Timer


func _init(owner: FarmHud) -> void:
	hud = owner


func build(root: Control, menu: Container) -> void:
	gift = UiKit.tool_button("ad", tr("AD_GIFT_BUTTON"), UiTheme.size("side_width"), UiTheme.size("side_height"),
		0.0, null, false)
	gift.name = "FreeGift"   # not-ui (a node's name)
	gift.pressed.connect(func() -> void:
		Feedback.moment("tap")
		Game.offers.watch_gift())
	menu.add_child(gift)
	menu.move_child(gift, 0)   # (first: where the eye lands under the meters)
	_gift_badge = UiKit.count_badge(gift)
	rescue = UiKit.ad_mark(hud.panel_button(""))
	rescue.name = "ReviveCrops"   # not-ui (a node's name)
	rescue.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rescue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rescue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rescue.offset_bottom = -(UiTheme.size("bottom_height") + UiTheme.size("hud_margin") + UiTheme.size("hud_gap"))
	rescue.pressed.connect(func() -> void:
		Feedback.moment("tap")
		Game.offers.watch_rescue())
	root.add_child(rescue)
	_look = Timer.new()
	_look.name = "Look"   # not-ui (a node's name)
	_look.wait_time = CHECK
	_look.autostart = true
	_look.timeout.connect(func() -> void:
		_look.start(CHECK)
		refresh())
	gift.add_child(_look)
	Game.plot_changed.connect(_on_plot)   # (methods, not lambdas: gone with the HUD, never called on a freed one)
	Game.inventory_changed.connect(_look_soon)
	refresh.call_deferred()


func _on_plot(_i: int) -> void:
	_look_soon()


## The next look comes SOON (never put off by the changes after it).
func _look_soon() -> void:
	if is_instance_valid(_look) and _look.is_inside_tree() and _look.time_left > SOON:
		_look.start(SOON)


## Shows each offer while it can be watched, with its words now.
func refresh() -> void:
	if gift == null or not is_instance_valid(gift):
		return
	var later := HudGuide.guiding()   # (the guided start teaches the farm first: its offers come after it)
	gift.visible = Game.offers.gift_shown() and not later
	_gift_badge.text = "★" if Game.offers.next_is_rare() else "%d/%d" % [   # not-ui (a sign and a count)
		Game.offers.step + 1, Balance.i("ads.ladder")]
	_gift_badge.get_parent().visible = gift.visible
	gift.tooltip_text = Game.offers.gift_words()
	var show_rescue := Game.offers.rescue_shown() and not later
	if show_rescue:
		rescue.text = Game.offers.rescue_words()
	rescue.visible = show_rescue


## What hides with the rest of the interface when the farm rests.
func hideable() -> Array[Control]:
	return [gift, rescue] if gift != null else []

class_name SellCheck
extends AskBox
## "Are you sure?" before something worth keeping is sold (docs/QOL.md, 3; BuildingSystem.sell_asks): the thing's
## picture, "Sell the Coop for 300 coins?", Keep it (the one way out) and Sell. Anything else still sells on the quick
## second tap (FarmGrid).

const CARD_W := 520.0     # the card's width (px): wide and low, the question on a line or two
const PICTURE := 64.0     # the thing's picture (px), beside the question


func _init(owner: FarmHud) -> void:
	super(owner)
	name = "SellCheck"   # not-ui (a node's name)


## Asks about selling the thing `uid`; nothing when it isn't worth asking about (it sells the quick way).
func open(uid: int) -> void:
	var o := Game.object_by_uid(uid)
	if not Game.buildings.sell_asks(o):
		return
	var line := HBoxContainer.new()   # (the picture beside the question: a low card, not a tall one)
	line.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	line.add_child(PageKit.picture(ItemIcons.of(str(o["id"])), PICTURE))
	line.add_child(_words(tr("SELL_ASK_WORDS") % [Game.name_of(str(o["id"])), UiTheme.number(Game.sell_value(o))],
		CARD_W, PICTURE + UiTheme.size("hud_gap")))
	var keep := UiKit.primary(hud.panel_button(tr("SELL_ASK_KEEP")))   # (gold: the safe choice)
	keep.name = "Keep"   # not-ui (a node's name)
	var sell := hud.panel_button(tr("SELL_ASK_SELL"))
	sell.name = "Sell"   # not-ui (a node's name)
	_ask(tr("SELL_ASK_TITLE"), [line, _answers(keep, sell, func() -> void:
		if hud.grid != null:
			hud.grid.sell_now(uid)
		else:
			Game.sell_object(uid))], CARD_W)

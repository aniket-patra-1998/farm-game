class_name MergeCheck
extends AskBox
## "Build it here?" before a merged home is paid for and its egg put down (MergeSystem.start): its picture and price,
## and, on a farm with no room, what is in its way and goes to the Barn for it (SiteClearing; owner, 1 Jan 2027).
## "Not here" leaves it in hand, to be tried somewhere else.

const CARD_W := 620.0     # the card's width (px)
const PICTURE := 96.0     # the merged home's picture


func _init(owner: FarmHud) -> void:
	super(owner)
	name = "MergeCheck"   # not-ui (a node's name)


## Asks about merged home `id` at (row, col), where it was let go.
func open(id: String, row: int, col: int) -> void:
	var away := Game.merges.site.in_the_way(id, row, col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	top.add_child(PageKit.picture(ItemIcons.of(id), PICTURE))
	top.add_child(_words(tr("MERGE_ASK_PRICE") % UiTheme.number(Game.merges.coins_for(id)), CARD_W,
		PICTURE + UiTheme.size("hud_gap")))
	var parts: Array = [top]
	if not away.is_empty():
		parts.append(_words(tr("MERGE_ASK_AWAY"), CARD_W))
		parts.append(UiKit.count_row(counted(away), false))
		for home in Game.merges.ready_homes(id):
			if away.any(func(o: Dictionary) -> bool: return is_same(home, o)):
				parts.append(_words(tr("MERGE_ASK_HOME") % Game.size_name(home), CARD_W, 0.0, BookPanel.SOFT))
	var keep := hud.panel_button(tr("MERGE_NOT_HERE"))
	keep.name = "Keep"   # not-ui (a node's name)
	var build := UiKit.primary(hud.panel_button(tr("MERGE_BUILD_HERE")), true)
	build.name = "Build"   # not-ui (a node's name)
	parts.append(_answers(keep, build, func() -> void:
		if Game.merges.start(id, row, col):
			hud.grid.cancel_placing()
			hud.grid.say_cost(id, row, col, int(Game.merges.egg(id)["construction"]["paid"]["coins"]))))
	_ask(tr("MERGE_ASK_TITLE"), parts, CARD_W)


## `things` by kind, as the count tiles take them: [[id, "×3"]...] ("" for one), buildings first.
static func counted(things: Array[Dictionary]) -> Array:
	var n := {}
	for big: bool in [true, false]:
		for o in things:
			if Game.is_building_item(str(o["id"])) == big:
				n[str(o["id"])] = int(n.get(str(o["id"]), 0)) + 1
	return n.keys().map(func(id: String) -> Array:
		return [id, TranslationServer.translate("TIMES_N") % n[id] if int(n[id]) > 1 else ""])   # (no "×1": owner, 4 Dec)

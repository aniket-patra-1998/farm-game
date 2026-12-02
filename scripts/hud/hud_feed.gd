class_name HudFeed
extends RefCounted
## Feeding animals (FeedSystem): the feed card on an animal home or a loose animal, and the feed the Barn holds.
## Builds its content into the book panel; shared helpers (buttons, messages) are on `hud`.

const EFFECT_NAMES := {"produce": "EFFECT_PRODUCE", "speed": "EFFECT_SPEED", "rare": "EFFECT_RARE"}
const PROBLEM_TEXT := {
	"NOT_AN_ANIMAL_HOME": "NOT_AN_ANIMAL_HOME", "IT_WON_T_EAT_THAT": "IT_WON_T_EAT_THAT",
	"NOT_ENOUGH_FEED": "NOT_ENOUGH_FEED", "ALREADY_WELL_FED": "ALREADY_WELL_FED", "COLLECT_IT_FIRST": "COLLECT_IT_FIRST",
}

var last_effect := "produce"   # the effect the one-tap Feed gives (the last one picked by hand)
var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner



## How it is fed now, and what feeding it (with what, for which effect) would do.
func add_feed_card(content: VBoxContainer, o: Dictionary) -> void:
	if not Game.feeds.is_feedable(o):
		return
	var uid := int(o["uid"])
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(BookPanel.text(tr("FEEDING_OUR_OWN_TOUCH"), UiTheme.BODY))
	card.add_child(BookPanel.text(_status(o), UiTheme.HEADING))
	# One tap (owner, 2 Dec: fewer taps): the best feed it likes, for the effect last picked; every hungry one at
	# once with a farmhand; the full choice folded under "Choose".
	var best := Game.feeds.best_feed_for(o)
	var quick := HFlowContainer.new()
	quick.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	if not best.is_empty() and Game.feeds.is_hungry(o):
		var p := Game.feeds.power(last_effect, Game.feeds.grade(o, str(best["feed"])), bool(best["rich"]))
		var feed_now := UiKit.primary(hud.panel_button(tr("FEED_NOW") % [Game.feeds.feed_name(str(best["feed"]),
			bool(best["rich"])), tr(EFFECT_NAMES[last_effect]), roundi(p * 100.0)]))
		feed_now.name = "FeedNow"   # not-ui (a node's name)
		feed_now.disabled = Game.feeds.problem(o, str(best["feed"]), last_effect, bool(best["rich"])) != ""
		feed_now.pressed.connect(func() -> void:
			Game.player.enqueue({"kind": "feed", "uid": uid, "feed": str(best["feed"]), "effect": last_effect,
				"rich": bool(best["rich"])})
			hud.close_panels())
		quick.add_child(feed_now)
	var hungry := Game.objects.filter(func(x: Dictionary) -> bool: return Game.feeds.is_hungry(x)).size()
	if hungry > 1 and Game.farmhands > 0:
		var all := hud.panel_button(tr("FEED_ALL_HUNGRY") % [hungry, Game.farmhands])
		all.pressed.connect(func() -> void:
			Game.use_helper("animal")
			hud.close_panels())
		quick.add_child(all)
	if quick.get_child_count() > 0:
		card.add_child(quick)
	var more := VBoxContainer.new()
	more.visible = quick.get_child_count() == 0
	var choose := UiKit.quiet_button(tr("FEED_CHOOSE"), BookPanel.font_px(UiTheme.BODY))
	choose.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	choose.pressed.connect(func() -> void:
		more.visible = not more.visible)
	choose.visible = not more.visible
	card.add_child(choose)
	card.add_child(more)
	var outer := card
	card = more
	var any := false
	for f in Game.feeds.feed_ids():
		if Game.feeds.grade(o, f) <= 0.0:
			continue
		for rich in [false, true]:
			if Game.feeds.count(f, rich) <= 0:
				continue
			any = true
			var liking := tr("FAVOURITE") if Game.feeds.grade(o, f) >= 1.0 else tr("ACCEPTED")
			card.add_child(BookPanel.text(tr("FEED_LINE") % [Game.feeds.feed_name(f, rich),
				Game.feeds.count(f, rich), liking, Game.feeds.units_needed(o)], UiTheme.HEADING))
			var row := HFlowContainer.new()
			row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
			row.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap")))
			for effect: String in Game.feeds.effects():
				row.add_child(_effect_button(o, uid, f, effect, rich))
			card.add_child(row)
	if not any:
		card.add_child(BookPanel.text(tr("NO_FEED_THIS_ONE_LIKES_FARM_CROPS"), UiTheme.HEADING))
		more.visible = true
	content.add_child(BookPanel.card_frame(outer))


func _status(o: Dictionary) -> String:
	var fx := Game.feeds.effect_of(o)
	if fx.is_empty():
		return tr("HUNGRY_COLLECTS_LESS") % roundi(Balance.f("feeds.hunger_penalty") * 100.0)
	return tr("FED_FOR_THIS_ROUND") % [tr(EFFECT_NAMES[str(fx["effect"])]), roundi(float(fx["power"]) * 100.0)]


func _effect_button(o: Dictionary, uid: int, feed: String, effect: String, rich: bool) -> Button:
	var p := Game.feeds.power(effect, Game.feeds.grade(o, feed), rich)
	var b := hud.panel_button("%s +%d%%" % [tr(EFFECT_NAMES[effect]), roundi(p * 100.0)])
	var why := Game.feeds.problem(o, feed, effect, rich)
	if why != "":
		b.disabled = true
		b.tooltip_text = tr(PROBLEM_TEXT.get(why, why))
	b.pressed.connect(func() -> void:
		last_effect = effect   # (the one-tap Feed uses it next time)
		Game.player.enqueue({"kind": "feed", "uid": uid, "feed": feed, "effect": effect, "rich": rich})
		hud.close_panels())
	return b


## What the Barn holds of each feed, and what each is for.
func add_barn_stock(content: VBoxContainer) -> void:
	if not Game.feeds.enabled():
		return
	var card := BookPanel.card()
	card.add_child(BookPanel.text(tr("FEED_IN_THE_BARN") % Game.feeds.cap(), UiTheme.BODY))
	for f in Game.feeds.feed_ids():
		var line := "%s %d" % [Game.feeds.feed_name(f), Game.feeds.count(f)]
		if Game.feeds.count(f, true) > 0:
			line += "  (+%d %s)" % [Game.feeds.count(f, true), tr("RICH")]
		card.add_child(BookPanel.text(line, UiTheme.HEADING))
	content.add_child(BookPanel.card_frame(card))


## The layout line of a building panel (our own touch): how many of its own kind touch it and what that pays.
## "" when its kind has no synergy or the feature is off.
func layout_line(o: Dictionary) -> String:
	if not Game.adjacency.is_on() or Game.adjacency.group_of(str(o["id"])).is_empty():
		return ""
	var n := Game.adjacency.count(o)
	if n == 0:
		return ""   # (nothing to say until one of its kind stands beside it)
	return tr("SYNERGY_LINE") % [n, roundi(Game.adjacency.bonus_for(str(o["id"]), n) * 100.0)]


## The boost lines of a building panel (our own touch): what this home gives back to the farm once stocked.
func boost_line(o: Dictionary) -> String:
	if not Game.boosts.is_on():
		return ""
	var given := Game.boosts.given_by(o)
	if given.is_empty():
		return ""
	var parts: Array[String] = []
	for b: String in given:
		parts.append(tr("BOOST_" + b.to_upper()) % roundi(float(given[b]) * 100.0))
	return tr("BOOST_LINE") % ", ".join(parts)

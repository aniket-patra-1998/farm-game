class_name HudFeed
extends RefCounted
## Feeding animals (FeedSystem): the feed card on an animal home or a loose animal, and the feed the Barn holds.
## Builds its content into the book panel; shared helpers (buttons, messages) are on `hud`.

const PROBLEM_TEXT := {
	"NOT_AN_ANIMAL_HOME": "NOT_AN_ANIMAL_HOME", "IT_WON_T_EAT_THAT": "IT_WON_T_EAT_THAT",
	"NOT_ENOUGH_FEED": "NOT_ENOUGH_FEED", "ALREADY_WELL_FED": "ALREADY_WELL_FED", "COLLECT_IT_FIRST": "COLLECT_IT_FIRST",
}

var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner



## How it is fed now, and what feeding it (with which feed) would do.
func add_feed_card(content: VBoxContainer, o: Dictionary) -> void:
	if not Game.feeds.is_feedable(o):
		return
	var uid := int(o["uid"])
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var status := BookPanel.text(_status(o), UiTheme.HEADING)
	card.add_child(status)
	# One tap (owner, 2 Dec: fewer taps): the best feed it likes; every hungry one at once with a farmhand; the
	# other feeds folded under "Choose" (owner, 5 Dec: no effect to pick, a feeding is for more coins).
	var best := Game.feeds.best_feed_for(o)
	var quick := HFlowContainer.new()
	quick.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	if not best.is_empty() and Game.feeds.is_hungry(o):
		var feed_now := UiKit.primary(_feed_button(o, uid, str(best["feed"]), bool(best["rich"])))
		feed_now.name = "FeedNow"   # not-ui (a node's name)
		quick.add_child(feed_now)
	var hungry := Game.objects.filter(func(x: Dictionary) -> bool: return Game.feeds.is_hungry(x)).size()
	if hungry > 1 and Game.farmhands > 0:
		var all := hud.panel_button(tr("FEED_ALL_HUNGRY") % hungry)
		all.pressed.connect(func() -> void:
			Game.use_helper("animal")
			hud.close_panels())
		quick.add_child(all)
	if quick.get_child_count() > 0:
		card.add_child(quick)
		var now_btn := quick.get_node_or_null("FeedNow") as Button   # not-ui (a node's name)
		if now_btn != null and now_btn.disabled:   # why not, in words: a phone shows no tooltip
			card.add_child(BookPanel.text(now_btn.tooltip_text, UiTheme.BODY, BookPanel.SOFT))
	# Fed already, and no treat it has would do more: one line says when the next one can go in, and no list of
	# greyed buttons opens by itself (owner's tester, 13 Dec: "what do these say?").
	var hungry_now := Game.feeds.is_hungry(o)
	var better := Game.feeds.feed_ids().any(func(f: String) -> bool:
		return Game.feeds.can_feed(o, f, false) or Game.feeds.can_feed(o, f, true))
	if not hungry_now and not better:   # (one line: "Fed: +10% coins. Next treat after you collect.")
		status.text = UiTheme.tidy(_status(o) + " " + tr("FEED_NEXT_AFTER_COLLECT"))
		content.add_child(BookPanel.card_frame(card))
		return
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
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
			var line := tr("FEED_LINE") % [Game.feeds.feed_name(f, rich), Game.feeds.count(f, rich),
				Game.feeds.units_needed(o)]
			if Game.feeds.grade(o, f) >= 1.0:
				line += tr("FAVOURITE")
			card.add_child(BookPanel.text(line, UiTheme.HEADING))
			var b := _feed_button(o, uid, f, rich)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			card.add_child(b)
			if b.disabled:   # why not, in words on the card: a phone shows no tooltip
				card.add_child(BookPanel.text(b.tooltip_text, UiTheme.BODY, BookPanel.SOFT))
	if not any:
		card.add_child(BookPanel.text(tr("NO_FEED_THIS_ONE_LIKES_FARM_CROPS"), UiTheme.HEADING))
		more.visible = true
	content.add_child(BookPanel.card_frame(outer))


func _status(o: Dictionary) -> String:
	var fx := Game.feeds.effect_of(o)
	if fx.is_empty():
		return tr("HUNGRY_COLLECTS_LESS") % roundi(Balance.f("feeds.hunger_penalty") * 100.0)
	return tr("FED_FOR_THIS_ROUND") % gains(fx)


## What a feeding gives, in words: "coins +20%", and a Rich feed's "rarer finds +50%" after it.
func gains(fx: Dictionary) -> String:
	var out := tr("FEED_GIVES_COINS") % roundi(float(fx["power"]) * 100.0)
	if float(fx.get("rare", 0.0)) > 0.0:
		out += ", " + tr("FEED_GIVES_RARE") % roundi(float(fx["rare"]) * 100.0)
	return out


## Feed `feed` (Rich or not) to `o`: says the feed and what it gives; the farmer goes and does it.
func _feed_button(o: Dictionary, uid: int, feed: String, rich: bool) -> Button:
	var b := hud.panel_button(tr("FEED_NOW") % [Game.feeds.feed_name(feed, rich),
		gains(Game.feeds.power(Game.feeds.grade(o, feed), rich))])
	var why := Game.feeds.problem(o, feed, rich)
	if why != "":
		b.disabled = true
		b.tooltip_text = tr("FEED_NEED") % Game.feeds.units_needed(o) if why == "NOT_ENOUGH_FEED" \
			else tr(PROBLEM_TEXT.get(why, why))
	b.pressed.connect(func() -> void:
		Game.player.enqueue({"kind": "feed", "uid": uid, "feed": feed, "rich": rich})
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


## A home's bonus, in one line (our own touches; owner, 6 Dec: one bonus, not two lines): the coins it gets for
## standing beside its own kind (AdjacencySystem), and what it adds to the whole farm once stocked (HomeBoostSystem).
## "" when it has neither.
func bonus_line(o: Dictionary) -> String:
	var parts: Array[String] = []
	if Game.adjacency.is_on() and not Game.adjacency.group_of(str(o["id"])).is_empty():
		var n := Game.adjacency.count(o)
		if n > 0:   # (nothing to say until one of its kind stands beside it)
			parts.append(tr("BONUS_KIND") % [roundi(Game.adjacency.bonus_for(str(o["id"]), n) * 100.0), n])
	if Game.boosts.is_on():
		var given := Game.boosts.given_by(o)
		var farm: Array[String] = []
		for b: String in given:
			farm.append(tr("BOOST_" + b.to_upper()) % roundi(float(given[b]) * 100.0))
		if not farm.is_empty():
			parts.append(tr("BONUS_FARM") % ", ".join(farm))
	return tr("BONUS_LINE") % ", ".join(parts) if not parts.is_empty() else ""

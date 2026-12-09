class_name HudBreeding
extends RefCounted
## The Breed tab and the Flock Book tab of a home with a breeding line (BreedingSystem). Owner, 6 Dec: the first
## breeding sheet's layout A, its animals a little smaller so it sits compact. The animals are their real models
## wearing their coats (ItemIcons.photo_of), framed close.
## A stall to fill: a green strip (which stall of how many, and when the next opens), the pair (father ♥ mother,
## each a card: picture, coat, kind), the likely young beside them (pictures and chances; gold round one new to the
## book), the Love Potions as bottles to tap (what they do, said in one line), a potion from an ad, the flock to swap
## in from (a tap puts a father or a mother in the pair), and Breed. A stall at work: the pair, the time left,
## Sooner (an ad) and Now (gems). A stall whose young has come: its reveal (the young in a burst of light, its coat,
## whether it is new in the book) and Into the pen. The book: every coat of the line, found or not, by pattern and
## colour, and the next potions it gives. Builds into the building sheet's pages; `hud.refresh_panels` fills them
## again.

const PAIR_SIDE := 84.0         # a parent's picture (the first sheet's, about a third smaller: owner, 6 Dec)
const LIKELY_SIDE := 62.0       # a likely young's picture
const FLOCK_SIDE := 52.0        # a picture in the flock to swap in from
const BOOK_SIDE := 34.0         # a coat's picture in the book
const BOOK_LABEL := 84.0        # the book's column of pattern names
const BORN_SIDE := 120.0        # the young in its reveal
const CLOSE := 0.12             # of a picture cut from each side: the animal, not the ground round it
const SWATCH := 14.0            # a coat's colour dot
const LIKELY_MOST := 2          # likely young shown (the likeliest first)
const LOCKED_ALPHA := 0.55      # a pair tab not open yet
const HEART_SPREAD := 14.0      # hearts rising side by side, this far apart
const HEART_RISE := 46.0        # how far a heart rises
const HEART_TIME := 0.9         # and how long it takes
const HEART_STAGGER := 0.12     # one after another
const BEAT := 1.14              # a working pair's heart at its fullest
const BEAT_TIME := 0.28         # each half of a beat
const BEAT_REST := 0.9          # the rest between beats
const BORN_FROM := 0.4          # a newborn pops in from this size
const BORN_TIME := 0.55         # over this long
const BADGE := 0.34             # a coat badge on a picture, of its side
const PLAIN_COAT := "white"     # not-ui (the coat a plain parent wears: its colour's name, COAT_WHITE)
const FATHER_KEY := "father:"     # not-ui (GemAsk's key for a father offered for gems, before his id)

var hud: FarmHud
var _picks := {}                # "uid/stall" -> {"mother", "father", "potions"}
var _selected := {}             # home uid -> the pair shown
var _just := {}                 # what just happened, for its little moment: uid -> "started", "uid/stall" -> potion
var _coats := {}                # colour name -> Color (data/coats.json), read once


func _init(owner: FarmHud) -> void:
	hud = owner


# ---------------------------------------------------------------- the Breed tab


## The Breed tab's page of home `o` (redone, owner 7 Dec: "very confusing, looks bad, does not work"): a row of its
## pairs as tabs (Pair 1, Pair 2, and the next one locked with the size that opens it), one line saying what a pair
## is, then the chosen pair: to fill (father and mother, fathers and mothers apart, potions, Breed with why it is
## grey), at work (the pair, its heart beating, the time left, Sooner and Now) or with its young come (the reveal).
func build(page: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	var name := Game.breeding.line_of_home(str(o["id"]))
	if name == "":
		return
	var k := _chosen(o, uid)
	page.add_child(_pairs(o, uid, k))
	page.add_child(_stall(o, uid, k, name))
	BookPanel.set_live(page, func() -> void: _tick(page, o))


## The pair shown: the one picked, else one whose young has come, else the first free one, else the first.
func _chosen(o: Dictionary, uid: int) -> int:
	var n := Game.breeding.stalls(o)
	if _selected.has(uid) and int(_selected[uid]) < n:
		return int(_selected[uid])
	for k in n:
		if not Game.breeding.stall(o, k).is_empty() and Game.breeding.ready(o, k):
			return k
	for k in n:
		if Game.breeding.stall(o, k).is_empty():
			return k
	return 0


## The pairs as tabs: each with what it is doing (free, at work with its time, its young come), the locked ones with
## the home's size that opens them; and one line saying what a pair is.
func _pairs(o: Dictionary, uid: int, chosen: int) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var row := HBoxContainer.new()
	row.name = "Pairs"   # not-ui (a node's name)
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var n := Game.breeding.stalls(o)
	var every := maxi(int(Game.breeding.data["stall_every"]), 1)
	for k in int(Game.breeding.data["stalls_most"]):
		var words := tr("BREED_PAIR") % (k + 1)
		if k >= n:
			words = tr("BREED_PAIR_LOCKED") % [k + 1, 1 + k * every]
		elif not Game.breeding.stall(o, k).is_empty():
			words = tr("BREED_PAIR_BORN") % (k + 1) if Game.breeding.ready(o, k) \
				else tr("BREED_PAIR_BUSY") % [k + 1, FarmGrid.format_duration(Game.breeding.left(o, k))]
		var tab := UiKit.chip_button(UiTheme.tidy(words), k == chosen)
		tab.name = "Pair%d" % (k + 1)   # not-ui (a node's name)
		tab.disabled = k >= n
		if k >= n:
			tab.modulate.a = LOCKED_ALPHA
		tab.pressed.connect(func() -> void:
			_selected[uid] = k
			hud.refresh_panels())
		row.add_child(tab)
	col.add_child(row)
	var info := BookPanel.text(tr("BREED_PAIRS_INFO") % Game.name_of(str(o["id"])), UiTheme.CAPTION,
		UiTheme.color("soft"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	return col


func _pick(o: Dictionary, uid: int, k: int) -> Dictionary:
	var key := "%d/%d" % [uid, k]
	if not _picks.has(key):
		_picks[key] = {"mother": "", "father": "", "potions": 0}
	var p: Dictionary = _picks[key]
	for side: String in ["mother", "father"]:   # (one gone, sold or busy elsewhere is let go; an empty side gets the
		var fathers := side == "father"           # first one ready, so the pair is there when the tab opens)
		if str(p[side]) != "" and Game.breeding.free_count(o, str(p[side])) <= 0:
			p[side] = ""
		if str(p[side]) == "":
			var ready := Game.breeding.ready_parents(o, fathers)
			p[side] = ready[0] if not ready.is_empty() else ""
	p["potions"] = mini(int(p["potions"]), Game.breeding.potions)
	return p


func _stall(o: Dictionary, uid: int, k: int, name: String) -> Control:
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var s := Game.breeding.stall(o, k)
	if s.is_empty():
		_choose(card, o, uid, k, name)
	elif Game.breeding.ready(o, k):
		_born(card, o, uid, k, str(s["young"]))
	else:
		_waiting(card, o, uid, k, s)
	return card


## A free pair: father ♥ mother and their likely young; the fathers and the mothers of the home apart, each a row to
## tap (none: what to do about it, a father to get right there); the potions; Breed, and under it why it is grey.
func _choose(card: VBoxContainer, o: Dictionary, uid: int, k: int, name: String) -> void:
	var p := _pick(o, uid, k)
	var l := Game.breeding.line(name)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	top.add_child(_parent(str(p["father"]), "BREED_FATHER"))
	var heart := _heart()
	top.add_child(heart)
	top.add_child(_parent(str(p["mother"]), "BREED_MOTHER"))
	var both := str(p["mother"]) != "" and str(p["father"]) != ""
	if both:
		top.add_child(_likely(name, p))
	card.add_child(top)
	card.add_child(_flock(o, p, true, str(l["father"]), name))
	card.add_child(_flock(o, p, false, str(l["mother"]), name))
	if both:
		card.add_child(_potions(name, p, "%d/%d" % [uid, k]))
	var n := int(p["potions"]) if both else 0
	var why := tr("BREED_PICK_FATHER_FIRST") if str(p["father"]) == "" else tr("BREED_PICK_MOTHER_FIRST") \
		if str(p["mother"]) == "" else Game.breeding.why_not(o, k, str(p["mother"]), str(p["father"]), n)
	var go := UiKit.primary(hud.panel_button(tr("BREED_GO") % FarmGrid.format_duration(_wait(n))))
	go.name = "Breed"   # not-ui (a node's name)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = why != ""
	go.pressed.connect(func() -> void:
		if Game.breeding.start(uid, k, str(p["mother"]), str(p["father"]), n):
			_picks.erase("%d/%d" % [uid, k])
			_just[uid] = "started"
			Feedback.moment("breed_start")
		hud.refresh_panels())
	card.add_child(go)
	if why != "":
		var reason := BookPanel.text(why, UiTheme.CAPTION, UiTheme.color("berry"))
		reason.name = "Why"   # not-ui (a node's name)
		reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(reason)


func _wait(n: int) -> int:
	return int(int(Game.breeding.data["wait"]) / pow(2.0, n))


## A parent's place in the pair: its picture, its coat and its kind; empty, a "?" and whose place it is.
func _parent(id: String, role: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.name = "Pair" + role.trim_prefix("BREED_").capitalize()   # not-ui (a node's name)
	if id == "":
		var ask := BookPanel.text("?", UiTheme.DISPLAY, UiTheme.color("soft"))
		ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ask.custom_minimum_size = Vector2.ONE * PAIR_SIDE
		col.add_child(ask)
		col.add_child(_caption(tr(role), "soft"))
	else:
		col.add_child(_photo(id, PAIR_SIDE))
		col.add_child(_caption(coat_words(id), "ink"))
		col.add_child(_caption(Game.name_of(BreedId.kind_of(id)).to_lower(), "soft"))
	return _box(col, "card_face")


## The likely young of the pair: the likeliest first, each a picture, its coat and its chance; gold round one new to
## the book and patterned.
func _likely(name: String, p: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(BookPanel.text(tr("BREED_LIKELY_HEAD") % Game.name_of(str(Game.breeding.line(name)["young"])),
		UiTheme.CAPTION))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var young := str(Game.breeding.line(name)["young"])
	var all := Game.breeding.outcomes(name, str(p["mother"]), str(p["father"]), int(p["potions"]))
	for i in mini(all.size(), LIKELY_MOST):
		var look: Dictionary = all[i]["look"]
		var id := BreedId.make(young, look)
		Game.breeding.know(id)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 0)
		c.add_child(_photo(id, LIKELY_SIDE))
		c.add_child(_caption(coat_words(id), "ink"))
		var pct := _caption(tr("BREED_CHANCE") % roundi(float(all[i]["chance"])), "accent" if i == 0 else "wood_light")
		pct.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.HEADING))
		c.add_child(pct)
		var rare := str(look.get("pattern", BreedId.PLAIN)) != BreedId.PLAIN and not Game.breeding.in_book(name, look)
		row.add_child(_box(c, "card_face", rare))   # (gold: a patterned coat new to the book, the one to hope for)
	col.add_child(row)
	return col


## The Love Potions: a bottle for each that may go in (tap one to use that many, again to use none; it fills with a
## little pop and hearts rise from it), what they do in one line, and one more from an ad (or a few for gems).
func _potions(name: String, p: Dictionary, key: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	row.add_child(BookPanel.text(tr("BREED_POTIONS_HEAD"), UiTheme.BODY))
	var most := int(Game.breeding.data["potion"]["most"])
	var poured := int(_just.get(key, -1))
	_just.erase(key)
	for i in most:
		var b := _Bottle.new()
		b.name = "Potion%d" % (i + 1)   # not-ui (a node's name)
		b.full = i < int(p["potions"])
		b.can = i < Game.breeding.potions
		b.custom_minimum_size = Vector2.ONE * UiTheme.size("panel_button_height") * 0.8
		b.tooltip_text = tr("BREED_POTIONS") % Game.breeding.potions
		b.tapped.connect(func() -> void:
			if b.can:
				var was := int(p["potions"])
				p["potions"] = 0 if was == i + 1 else i + 1
				if int(p["potions"]) > was:
					_just[key] = i
					Feedback.moment("breed_potion")
				hud.refresh_panels())
		if i == poured:
			b.ready.connect(func() -> void:
				UiFx.pulse(b)
				_hearts(b, 2), CONNECT_ONE_SHOT)
		row.add_child(b)
	var father := Game.breeding.look(name, str(p["father"]))
	var pattern := str(father.get("pattern", BreedId.PLAIN))
	var n := int(p["potions"])
	var effect := ""
	if pattern != BreedId.PLAIN:
		effect = tr("BREED_POTION_EFFECT") % [n, Game.breeding.pass_chance(pattern, 0), Game.breeding.pass_chance(pattern,
			maxi(n, 1)), FarmGrid.format_duration(_wait(0)), FarmGrid.format_duration(_wait(maxi(n, 1)))]
	else:
		effect = tr("BREED_POTION_FASTER") % [FarmGrid.format_duration(_wait(0)), FarmGrid.format_duration(_wait(maxi(n, 1)))]
	var words := BookPanel.text(effect, UiTheme.CAPTION, UiTheme.color("soft"))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(words)
	if Game.offers.potion_shown():   # (one more from an ad: a small round button, as every quiet ad)
		var ad := UiKit.ad_round(tr("BREED_POTION_AD"))
		ad.name = "PotionAd"   # not-ui (a node's name)
		ad.pressed.connect(func() -> void:
			Game.offers.watch_potion()
			hud.refresh_panels())
		row.add_child(ad)
	else:
		var pack: Array = Game.breeding.data["potion_gems"]
		var buy := UiKit.priced(hud.panel_button(""), tr("BREED_POTION_BUY") % int(pack[0]), int(pack[1]))
		buy.disabled = Game.gems < int(pack[1])
		GemAsk.on_press(buy, func() -> void:
			Game.breeding.buy_potions()
			hud.refresh_panels())
		row.add_child(buy)
	col.add_child(row)
	col.add_child(BookPanel.text(tr("BREED_POTIONS") % Game.breeding.potions, UiTheme.CAPTION, UiTheme.color("soft")))
	return col


## The home's ready fathers (or mothers) as one row to tap, a tap putting one in the pair (gold round the one in it,
## how many alike are ready on its picture). None ready: says so, and for fathers the ones to get, right there.
func _flock(o: Dictionary, p: Dictionary, fathers: bool, kind: String, name: String) -> Control:
	var side := "father" if fathers else "mother"
	var col := VBoxContainer.new()
	col.name = "Fathers" if fathers else "Mothers"   # not-ui (a node's name)
	col.add_theme_constant_override("separation", 2)
	col.add_child(BookPanel.text(tr("BREED_FATHERS_HEAD" if fathers else "BREED_MOTHERS_HEAD") % Game.name_of(kind),
		UiTheme.HEADING))
	var ready := Game.breeding.ready_parents(o, fathers)
	if ready.is_empty():
		var none := BookPanel.text(tr("BREED_NO_FATHER" if fathers else "BREED_NO_MOTHER")
			% [Game.name_of(kind).to_lower(), Game.name_of(str(o["id"]))], UiTheme.BODY, UiTheme.color("soft"))
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(none)
		if fathers:
			_fathers_for_sale(col, name, true)
		return col
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = FLOCK_SIDE + UiTheme.size("hud_gap")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	for id: String in ready:
		var b := Button.new()
		b.name = "Flock_" + id.validate_node_name()   # not-ui (a node's name)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = Game.breeding.name_of(id)
		b.custom_minimum_size = Vector2.ONE * FLOCK_SIDE
		var tile := _photo(id, FLOCK_SIDE, str(p[side]) == id)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(tile)
		var free := Game.breeding.free_count(o, id)
		if free > 1:
			var count := UiKit.count_badge(b)
			count.text = str(free)
		UiFx.press_bounce(b)
		b.pressed.connect(func() -> void:
			p[side] = id
			hud.refresh_panels())
		row.add_child(b)
	scroll.add_child(row)
	col.add_child(scroll)
	if fathers:
		_fathers_for_sale(col, name, false)
	return col


## The fathers sold for coins (and seasonal ones for gems): open at once when the home has none, else folded under
## one line.
func _fathers_for_sale(card: VBoxContainer, name: String, open_now: bool) -> void:
	var offers := Game.breeding.father_offers(name)
	if offers.is_empty():
		return
	var more := VBoxContainer.new()
	more.visible = open_now
	if not open_now:
		var open := UiKit.quiet_button(tr("BREED_FATHERS") + "  ›", BookPanel.font_px(UiTheme.CAPTION))
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.pressed.connect(func() -> void: more.visible = not more.visible)
		card.add_child(open)
	var prices := {}
	var ids: Array[String] = []
	for offer: Dictionary in offers:
		Game.breeding.know(str(offer["id"]))
		ids.append(str(offer["id"]))
		prices[str(offer["id"])] = offer
	var fathers: Array[CardList] = []   # (the list, for its cards to show an ask: GemAsk)
	fathers.append(CardList.make(ids, func(id: String) -> Dictionary:
		var offer: Dictionary = prices[id]
		var gems := offer.has("gems")
		var asking := GemAsk.is_armed(FATHER_KEY + id)
		return {"name": Game.breeding.name_of(id),
			"badge": ["gem" if gems else "coin", UiTheme.tidy(tr("GEM_CONFIRM")) if asking
				else UiTheme.number(int(offer.get("gems", offer.get("coins", 0)))), asking],
			"buyable": Game.gems >= int(offer["gems"]) if gems else Game.coins >= int(offer.get("coins", 0))},
		func(id: String) -> void:   # (a father for gems: his card asks first, its badge saying Confirm)
			var again := func() -> void:
				if is_instance_valid(fathers[0]):
					fathers[0].refresh()
			if GemAsk.tap(FATHER_KEY + id, int(prices[id].get("gems", 0)), again, again):
				Game.breeding.buy_father(name, id)
				hud.refresh_panels(),
		hud.get_viewport().get_visible_rect().size.x))
	more.add_child(fathers[0])
	card.add_child(more)


## A pair at work: father ♥ mother, the heart beating softly, the time left on a bar, Sooner (a small ad button)
## and Now (its gems). Just put to work: hearts rise between them.
func _waiting(card: VBoxContainer, o: Dictionary, uid: int, k: int, s: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var father := _photo(str(s["father"]), LIKELY_SIDE)
	row.add_child(father)
	var heart := _heart()
	row.add_child(heart)
	var mother := _photo(str(s["mother"]), LIKELY_SIDE)
	row.add_child(mother)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := Game.breeding.left(o, k)
	var words := BookPanel.text(tr("BREED_WAITING") % FarmGrid.format_duration(left), UiTheme.HEADING)
	words.name = "Left%d" % k   # not-ui (a node's name: the clock updates it)
	right.add_child(words)
	var bar := UiKit.thin_bar(float(int(s["wait"]) - left), float(s["wait"]))
	bar.name = "Bar%d" % k   # not-ui
	right.add_child(bar)
	row.add_child(right)
	if Game.offers.breed_shown(uid, k):
		var sooner := UiKit.ad_round(tr("BREED_HURRY"))
		sooner.pressed.connect(func() -> void:
			Game.offers.watch_breed(uid, k)
			hud.refresh_panels())
		row.add_child(sooner)
	card.add_child(row)
	var now := UiKit.priced(hud.panel_button(""), tr("BREED_NOW"), Game.breeding.gems_now(o, k))
	now.size_flags_horizontal = Control.SIZE_SHRINK_END
	now.disabled = Game.gems < Game.breeding.gems_now(o, k)
	GemAsk.on_press(now, func() -> void:
		Game.breeding.finish_now(uid, k)
		hud.refresh_panels())
	card.add_child(now)
	var started := str(_just.get(uid, "")) == "started"
	_just.erase(uid)
	heart.ready.connect(func() -> void:
		if started:
			UiFx.pulse(father)
			UiFx.pulse(mother)
			_hearts(heart, 4)
		_beat(heart), CONNECT_ONE_SHOT)


## A pair whose young has come: its reveal. The young pops in over a slowly turning burst of light, its coat,
## whether it is new in the book; Into the pen takes it in.
func _born(card: VBoxContainer, o: Dictionary, uid: int, k: int, young: String) -> void:
	Game.breeding.know(young)
	var name := Game.breeding.line_of(young)
	var fresh := not Game.breeding.in_book(name, BreedId.look_of(young))
	var title := BookPanel.text(tr("BREED_BORN_TITLE") % Game.name_of(BreedId.kind_of(young)).to_lower(),
		UiTheme.HEADING)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var pill := _band(title, "accent_soft", 0.6)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(pill)
	var halo := _Halo.new()
	halo.custom_minimum_size = Vector2(BORN_SIDE * 2.6, BORN_SIDE * 1.3)
	halo.clip_contents = true
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	var baby := _photo(young, BORN_SIDE, false, "")
	middle.add_child(baby)
	halo.add_child(middle)
	halo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(halo)
	var coat := _caption(coat_words(young), "ink")
	coat.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.HEADING))
	card.add_child(coat)
	card.add_child(_caption(tr("BREED_NEW") if fresh else tr("BREED_KNOWN"), "accent" if fresh else "soft"))
	var welcome := UiKit.primary(hud.panel_button(tr("BREED_INTO") % Game.name_of(str(o["id"]))))
	welcome.name = "Welcome"   # not-ui (a node's name)
	welcome.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	welcome.pressed.connect(func() -> void:
		if Game.breeding.collect(uid, k) != "":
			Feedback.moment("breed_born_new" if fresh else "breed_born")
		hud.refresh_panels())
	card.add_child(welcome)
	baby.ready.connect(func() -> void:
		if UiFx.calm():
			return
		baby.pivot_offset = baby.custom_minimum_size / 2.0
		baby.scale = Vector2.ONE * BORN_FROM
		UiFx.settle(baby.create_tween(), baby, "scale", Vector2.ONE, BORN_TIME)
		halo.spin(), CONNECT_ONE_SHOT)


## The clock while the page is open: each pair at work counts down; one whose young has come is built again.
func _tick(page: VBoxContainer, o: Dictionary) -> void:
	for k in Game.breeding.stalls(o):
		var words := page.find_child("Left%d" % k, true, false) as Label
		if words == null:
			continue
		var left := Game.breeding.left(o, k)
		if left <= 0:
			hud.refresh_panels()
			return
		words.text = UiTheme.tidy(tr("BREED_WAITING") % FarmGrid.format_duration(left))
		var bar := page.find_child("Bar%d" % k, true, false) as ProgressBar
		if bar != null:
			bar.value = float(int(Game.breeding.stall(o, k)["wait"]) - left)


## A few small hearts rising from `from` and fading (a potion poured, a pair put to work).
func _hearts(from: Control, n: int) -> void:
	if UiFx.calm() or not from.is_inside_tree():
		return
	for i in n:
		var h := BookPanel.text("♥", UiTheme.HEADING, UiTheme.color("berry"))
		h.top_level = true
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		from.add_child(h)
		var at := from.global_position + from.size * Vector2(0.5, 0.3) + Vector2((i - (n - 1) / 2.0) * HEART_SPREAD, 0)
		h.global_position = at
		h.modulate.a = 0.0
		var t := h.create_tween()
		t.tween_interval(i * HEART_STAGGER)
		t.tween_property(h, "modulate:a", 1.0, 0.12)
		t.parallel().tween_property(h, "global_position", at + Vector2(0, -HEART_RISE), HEART_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(h, "modulate:a", 0.0, 0.25)
		t.tween_callback(h.queue_free)


## The heart between a pair at work, beating softly while it waits.
func _beat(heart: Control) -> void:
	if UiFx.calm():
		return
	heart.pivot_offset = heart.size / 2.0
	var t := heart.create_tween().set_loops()
	t.tween_property(heart, "scale", Vector2.ONE * BEAT, BEAT_TIME).set_trans(Tween.TRANS_SINE)
	t.tween_property(heart, "scale", Vector2.ONE, BEAT_TIME).set_trans(Tween.TRANS_SINE)
	t.tween_interval(BEAT_REST)


# ---------------------------------------------------------------- the book


## The book tab of home `o`'s line: how many coats are found and the next potions it gives; every coat by pattern
## (rows) and colour (columns), its picture once found, a "?" until then, and the breeder level a pattern's
## fathers are sold from.
func build_book(page: VBoxContainer, o: Dictionary) -> void:
	var name := Game.breeding.line_of_home(str(o["id"]))
	if name == "":
		return
	var l := Game.breeding.line(name)
	var colours: Array = l["colours"]
	var patterns: Array = [BreedId.PLAIN] + (l["patterns"] as Dictionary).keys()
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var head := HBoxContainer.new()
	var found := BookPanel.text(tr("BREED_BOOK_FOUND") % [Game.breeding.found(name), colours.size() * patterns.size(),
		Game.breeding.level(name)], UiTheme.BODY, UiTheme.color("accent"))
	found.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(found)
	for row: Array in Game.breeding.data["book"]:
		if Game.breeding.found(name) < int(row[0]):
			head.add_child(BookPanel.text(tr("BREED_BOOK_NEXT") % [int(row[0]), int(row[1])], UiTheme.CAPTION,
				UiTheme.color("soft")))
			break
	card.add_child(_band(head, "accent_soft", 0.35))
	var seen := {}   # "pattern/coat" -> a found look of it (its mark: the first found)
	for key: String in (Game.breeding.book.get(name, {}) as Dictionary):
		var part := key.split("/")
		var cell := "%s/%s" % [part[0], part[1]]
		if not seen.has(cell):
			seen[cell] = {"pattern": part[0], "coat": part[1], "mark": part[2] if part.size() > 2 else "",
				"second": part[3] if part.size() > 3 else ""}
	var grid := GridContainer.new()
	grid.name = "Book"   # not-ui (a node's name)
	grid.columns = colours.size() + 1
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid.add_child(Control.new())
	for c: String in colours:
		var dot := _swatch(c)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dot.tooltip_text = tr(BreedingSystem.COAT_WORD + c.to_upper())
		grid.add_child(dot)
	var mother := str(l["mother"])
	for pattern: String in patterns:
		var label := VBoxContainer.new()
		label.custom_minimum_size.x = BOOK_LABEL
		label.alignment = BoxContainer.ALIGNMENT_CENTER
		var title := BookPanel.text(tr(BreedingSystem.PATTERN_WORD + pattern.to_upper()), UiTheme.CAPTION)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.clip_text = true
		label.add_child(title)
		var from := int((l["patterns"] as Dictionary).get(pattern, 0))
		if pattern != BreedId.PLAIN and from > Game.breeding.level(name):
			var lv := BookPanel.text(tr("BREED_FROM_LEVEL") % from, UiTheme.CAPTION, UiTheme.color("soft"))
			lv.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.add_child(lv)
		grid.add_child(label)
		for c: String in colours:
			var cell := "%s/%s" % [pattern, c]
			if seen.has(cell):
				var id := BreedId.make(mother, seen[cell])
				Game.breeding.know(id)
				var pic := _photo(id, BOOK_SIDE)
				pic.tooltip_text = Game.breeding.name_of(id)
				grid.add_child(pic)
			else:
				var unknown := BookPanel.text("?", UiTheme.CAPTION, UiTheme.color("soft"))
				unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				unknown.autowrap_mode = TextServer.AUTOWRAP_OFF
				var cellbox := PanelContainer.new()
				var cb := StyleBoxFlat.new()
				cb.bg_color = UiTheme.color("count_tile")
				cb.set_corner_radius_all(int(BOOK_SIDE * 0.16))
				cellbox.add_theme_stylebox_override("panel", cb)
				cellbox.custom_minimum_size = Vector2.ONE * BOOK_SIDE
				cellbox.add_child(unknown)
				grid.add_child(cellbox)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = (BOOK_SIDE + 3.0) * (patterns.size() + 1) + 4.0
	scroll.add_child(grid)
	card.add_child(scroll)
	page.add_child(card)


# ---------------------------------------------------------------- pieces


## A coat in a few words: its colour, and its pattern in its mark's colour ("Mint, purple dots").
func coat_words(id: String) -> String:
	var p := BreedId.parse(id)
	if p.is_empty():
		return tr(BreedingSystem.COAT_WORD + PLAIN_COAT.to_upper())
	var coat := tr(BreedingSystem.COAT_WORD + str(p["coat"]).to_upper())
	if str(p["pattern"]) == BreedId.PLAIN:
		return coat
	var pattern := tr(BreedingSystem.PATTERN_WORD + str(p["pattern"]).to_upper()).to_lower()
	if str(p.get("mark", "")) == "":
		return tr("BREED_COAT_PATTERNED") % [coat, pattern]
	return tr("BREED_COAT_MARKED") % [coat, tr(BreedingSystem.COAT_WORD + str(p["mark"]).to_upper()).to_lower(), pattern]


## An animal's picture as the Market draws its kind (the owner, 7 Dec: the simpler sticker, not the bright photo of
## its model), on a soft tile (`face` "": none), with its coat as a badge in the corner: a round of the coat's colour,
## ringed in its mark's colour when patterned. `edge` rings the tile in gold.
func _photo(id: String, side: float, edge := false, face := "count_tile") -> PanelContainer:
	var tile := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.color(face) if face != "" else Color(0, 0, 0, 0)
	sb.set_corner_radius_all(int(side * 0.16))
	if edge:
		sb.border_color = UiTheme.color("glow_gold")
		sb.set_border_width_all(int(UiTheme.size("button_border")) + 1)
	tile.add_theme_stylebox_override("panel", sb)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2.ONE * side
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of(BreedId.kind_of(id))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pic)
	var look := BreedId.parse(id)
	var coat := str(look.get("coat", PLAIN_COAT)) if not look.is_empty() else PLAIN_COAT
	var mark := str(look.get("mark", "")) if not look.is_empty() and str(look.get("pattern", "")) != BreedId.PLAIN else ""
	var dot := _swatch(coat)
	var r := side * BADGE
	dot.custom_minimum_size = Vector2.ONE * r
	dot.size = Vector2.ONE * r
	dot.position = Vector2(side - r, side - r) - Vector2.ONE * side * 0.02
	if mark != "":
		var ring := (dot.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		ring.border_color = Color(str(_coats.get(mark, "#ffffff")))
		ring.set_border_width_all(maxi(2, int(r * 0.22)))
		dot.add_theme_stylebox_override("panel", ring)
	dot.tooltip_text = coat_words(id)
	stage.add_child(dot)
	tile.add_child(stage)
	return tile


func _swatch(coat: String) -> Control:
	if _coats.is_empty():
		_coats = DataFile.read(CoatLook.DATA).get("colours", {})
	var dot := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(str(_coats.get(coat, "#ffffff")))
	sb.border_color = UiTheme.color("card_edge").darkened(0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(SWATCH))
	dot.add_theme_stylebox_override("panel", sb)
	dot.custom_minimum_size = Vector2.ONE * SWATCH
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return dot


func _caption(words: String, colour: String) -> Label:
	var t := BookPanel.text(words, UiTheme.CAPTION, UiTheme.color(colour))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = PAIR_SIDE
	return t


func _heart() -> Label:
	var h := BookPanel.text("♥", UiTheme.DISPLAY, UiTheme.color("berry"))
	h.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return h


## A soft band of theme colour `face` (at `alpha`) round `child`.
func _band(child: Control, face: String, alpha: float) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiTheme.color(face), alpha)
	sb.set_corner_radius_all(int(UiTheme.size("button_radius")))
	sb.content_margin_left = UiTheme.size("hud_gap")
	sb.content_margin_right = UiTheme.size("hud_gap")
	sb.content_margin_top = UiTheme.size("hud_gap") * 0.4
	sb.content_margin_bottom = UiTheme.size("hud_gap") * 0.4
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(child)
	return p


## `child` on a card of theme colour `face`, ringed in gold when `edge`.
func _box(child: Control, face: String, edge := false) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.card_box(face)
	sb.set_content_margin_all(UiTheme.size("hud_gap") * 0.5)
	if edge:
		sb.border_color = UiTheme.color("glow_gold")
		sb.set_border_width_all(int(UiTheme.size("button_border")) + 1)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(child)
	return p


## A Love Potion's bottle, to tap: full (theme "berry") when it is to be used, empty when not, faint when there are
## not enough potions for it.
class _Bottle extends Control:
	signal tapped
	var full := false
	var can := true

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			tapped.emit()
			accept_event()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var r := h * 0.3
		var body := Vector2(w * 0.5, h * 0.66)
		var line := UiTheme.color("card_edge").darkened(0.35)
		var glass := Color(UiTheme.color("card_face"), 1.0 if can else 0.5)
		var neck := Rect2(w * 0.5 - r * 0.38, h * 0.2, r * 0.76, h * 0.26)
		draw_rect(neck, glass)
		draw_rect(neck, line, false, 2.0)
		draw_circle(body, r, glass)
		if full:
			draw_circle(body + Vector2(0, r * 0.1), r * 0.82, UiTheme.color("berry"))
			draw_circle(body + Vector2(-r * 0.35, -r * 0.3), r * 0.16, Color(1, 1, 1, 0.55))   # (a shine)
		draw_arc(body, r, 0, TAU, 32, line, 2.0, true)
		draw_rect(Rect2(w * 0.5 - r * 0.5, h * 0.1, r, h * 0.12), UiTheme.color("wood_light"))   # (its cork)


## A soft burst of light behind a newborn: cream rays and a gold glow at its heart (theme colours).
class _Halo extends Control:
	const SPIN := 0.25   # radians a second its rays turn while it shows
	var turn := 0.0
	var spinning := false

	## Its rays turn slowly while it shows (not when motion is calmed).
	func spin() -> void:
		spinning = not UiFx.calm()

	func _process(delta: float) -> void:
		if spinning:
			turn = fmod(turn + delta * SPIN, TAU)
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var reach := size.length() * 0.6
		for k in 16:
			var a := TAU * k / 16.0 + turn
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a - 0.09), sin(a - 0.09)) * reach,
				c + Vector2(cos(a + 0.09), sin(a + 0.09)) * reach]), UiTheme.color("cream"))
		draw_circle(c, size.y * 0.36, Color(UiTheme.color("glow_gold"), 0.35))

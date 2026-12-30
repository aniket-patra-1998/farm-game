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

const PAIR_SIDE := 116.0        # a parent's picture (in the page's units: a phone's type is about 26 of them)
const LIKELY_SIDE := 76.0       # a likely young's picture
const PARENT_WIDE := 2.0        # a parent's card in the pair: its least width, in pictures
const CHOICE_WIDE := 1.7        # a parent to choose from: its card's width, in pictures
const CHOICE_LINES := 3.0       # ..and the lines of words under its picture (a coat's two, how many are ready)
const BOOK_SIDE := 54.0         # a coat's picture in the book
const BOOK_GAP := 4             # between the book's pictures
const BOOK_PALE := 0.22         # a coat not found yet: the animal's shape, this faint
const BOOK_HEAD_ALPHA := 0.35   # the book's head band
const NEW_ALPHA := 0.55         # the "New!" tag's gold
const TICK := 1.0               # seconds between the page's looks at the clock
const BORN_SIDE := 190.0        # the young in its reveal
const BORN_WIDE := 2.2          # its burst of light, in pictures: across..
const BORN_TALL := 1.5          # ..and up
const ODDS_OUT_OF: Array[int] = [2, 3, 4, 5, 10, 20, 25, 33, 50, 100]   # "n in d": the plainest d that fits
const ODDS_NEAR := 2.0          # ..within this many points of the chance
const ODDS_SURE := 99.5         # a chance from here is "always"
const LINE_WORD := "BREED_LINE_"   # not-ui (a line's name: its key's start)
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
const PICTURES_TICK := 1.0     # s between readings of how far the fathers' pictures have come
const FATHER_KEY := "father:"     # not-ui (GemAsk's key for a father offered for gems, before his id)

var hud: FarmHud
var _picks := {}                # "uid/stall" -> {"mother", "father", "potions"}
var _selected := {}             # home uid -> the pair shown
var _just := {}                 # what just happened, for its little moment: uid -> "started", "uid/stall" -> potion
var _book := {}                 # home uid -> whether its page shows the book
var _drawer := {}               # "uid/stall" -> "father" or "mother": the parent being chosen
var _greeted := {}              # "uid/stall/end" -> a young whose coming has opened the page once
var _shown := {}                # home uid -> what its page last showed (a change fades over)
var _pale_box: StyleBoxFlat     # the book's tile for a coat not found (one for all)


func _init(owner: FarmHud) -> void:
	hud = owner


# ---------------------------------------------------------------- the Breed tab


## Opens the breeding page of home `uid` (its own page: owner, 9 Dec; on a phone the sheet's tab was a strip a third
## of the screen high): the pairs as chips in its head, the chosen pair under them, the line's book a chip away.
func open(uid: int, book := false) -> void:
	var o := Game.object_by_uid(uid)
	var name := Game.breeding.line_of_home(str(o.get("id", "")))
	if name == "":
		return
	_book[uid] = book
	_drawer.clear()
	_shown.erase(uid)
	hud.close_panels()   # (the home's sheet makes way: the page is the whole screen's)
	hud.book.open_panel(tr("BREED_TITLE") % tr(LINE_WORD + name.to_upper()), func(content: VBoxContainer) -> void:
		var now := Game.object_by_uid(uid)
		if not now.is_empty():
			build(content, now))


## A tap on home `o` whose young has come: opens its page at that pair, once for each young (a second tap is the
## home's own sheet, so the home is never locked behind a newborn there is no room for). Returns whether it opened.
func greet(o: Dictionary) -> bool:
	var uid := int(o["uid"])
	for k in Game.breeding.stalls(o):
		var mark := "%d/%d/%d" % [uid, k, int(Game.breeding.stall(o, k).get("end", 0))]
		if Game.breeding.ready(o, k) and not _greeted.has(mark):
			_greeted[mark] = true
			_selected[uid] = k
			open(uid)
			return true
	return false


## The page of home `o`: its pairs as chips (Pair 1, Pair 2, the next one locked with the size that opens it) and
## its book's chip, then the chosen pair: to fill (father and mother, their likely young, potions and Breed with why
## it is grey, all in view), at work (the pair, its heart beating, the time left, Sooner and Now), with its young
## come (the reveal); or the book.
func build(page: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	var name := Game.breeding.line_of_home(str(o["id"]))
	if name == "":
		return
	var pt := PerfReadout.start()
	var k := _chosen(o, uid)
	var s := Game.breeding.stall(o, k)
	var view := "%d/%s/%s/%s" % [k, _book.get(uid, false), _drawer.get("%d/%d" % [uid, k], ""),   # not-ui
		"" if s.is_empty() else "born" if Game.breeding.ready(o, k) else "work"]   # not-ui
	if _shown.has(uid) and str(_shown[uid]) != view:
		UiFx.crossfade(page)   # (another pair, the book, a parent to choose, a birth: the page fades over, not snaps)
	_shown[uid] = view
	page.add_child(_pairs(o, uid, k, name))
	if bool(_book.get(uid, false)):
		build_book(page, o)
		PerfReadout.stop("breeding_page", pt)
		return
	page.add_child(_stall(o, uid, k, name))
	var clock := Timer.new()   # (its own clock: a live page is not built again on a refresh, and this one must be)
	clock.wait_time = TICK
	clock.autostart = true
	clock.timeout.connect(func() -> void: _tick(page, o))
	page.add_child(clock)
	PerfReadout.stop("breeding_page", pt)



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


## What pair `k` of home `o` is doing, in a chip's words: free, at work with its time, its young come, or the home's
## size that opens it.
func _pair_words(o: Dictionary, k: int) -> String:
	if k >= Game.breeding.stalls(o):
		return tr("BREED_PAIR_LOCKED") % [k + 1, 1 + k * maxi(int(Game.breeding.data["stall_every"]), 1)]
	if Game.breeding.stall(o, k).is_empty():
		return tr("BREED_PAIR") % (k + 1)
	if Game.breeding.ready(o, k):
		return tr("BREED_PAIR_BORN") % (k + 1)
	return tr("BREED_PAIR_BUSY") % [k + 1, FarmGrid.format_duration(Game.breeding.left(o, k))]


## The page's head: the pairs as chips, each with what it is doing, and the line's book at the end of the row.
func _pairs(o: Dictionary, uid: int, chosen: int, name: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Pairs"   # not-ui (a node's name)
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var n := Game.breeding.stalls(o)
	var book := bool(_book.get(uid, false))
	for k in int(Game.breeding.data["stalls_most"]):
		var tab := UiKit.chip_button(UiTheme.tidy(_pair_words(o, k)), k == chosen and not book)
		tab.name = "Pair%d" % (k + 1)   # not-ui (a node's name)
		tab.disabled = k >= n
		if k >= n:
			tab.modulate.a = LOCKED_ALPHA
		tab.pressed.connect(func() -> void:
			_selected[uid] = k
			_book[uid] = false
			_drawer.clear()
			hud.refresh_panels())
		row.add_child(tab)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var chip := UiKit.chip_button(UiTheme.tidy(tr(str(Game.breeding.line(name)["words"]["book"]))), book)
	chip.name = "BookChip"   # not-ui (a node's name)
	chip.pressed.connect(func() -> void:
		_book[uid] = true
		hud.refresh_panels())
	row.add_child(chip)
	return row



func _pick(o: Dictionary, uid: int, k: int) -> Dictionary:
	var key := "%d/%d" % [uid, k]
	if not _picks.has(key):
		_picks[key] = {"mother": "", "father": "", "potions": 0}
	var p: Dictionary = _picks[key]
	for side: String in ["mother", "father"]:   # (one gone, sold or busy elsewhere is let go)
		if str(p[side]) != "" and Game.breeding.free_count(o, str(p[side])) <= 0:
			p[side] = ""
	if str(p["mother"]) == "" or str(p["father"]) == "":   # (the pair likeliest to give something new is there
		var pair := Game.breeding.suggest(o, str(p["mother"]), str(p["father"]))   # when the tab opens: owner, 30 Dec)
		p["mother"] = pair[0]
		p["father"] = pair[1]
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


## A free pair, all on one screen: father ♥ mother (each a card with Change) and their likely young in words; under
## them one row: the potions and what they do, and Breed with its time (why it is grey said beside it). Choosing a
## parent takes the stage's place until one is picked.
func _choose(card: VBoxContainer, o: Dictionary, uid: int, k: int, name: String) -> void:
	var p := _pick(o, uid, k)
	var key := "%d/%d" % [uid, k]
	if _drawer.has(key):
		_chooser(card, o, p, key, name)
		return
	var stage := HBoxContainer.new()
	stage.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	stage.add_child(_parent(str(p["father"]), "father", key))
	stage.add_child(_heart())
	stage.add_child(_parent(str(p["mother"]), "mother", key))
	var both := str(p["mother"]) != "" and str(p["father"]) != ""
	if both:
		stage.add_child(_likely(name, p))
	else:   # (the young's place, until both are in: what to do to see them)
		var hint := BookPanel.text(tr("BREED_LIKELY_NONE") % Game.name_of(str(Game.breeding.line(name)["young"])).to_lower(),
			UiTheme.BODY, UiTheme.color("soft"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage.add_child(hint)
	card.add_child(stage)
	var n := int(p["potions"]) if both else 0
	var why := tr("BREED_PICK_FATHER_FIRST") if str(p["father"]) == "" else tr("BREED_PICK_MOTHER_FIRST") \
		if str(p["mother"]) == "" else Game.breeding.why_not(o, k, str(p["mother"]), str(p["father"]), n)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	foot.add_child(_potions(name, p, key, both, why))
	var go := UiKit.primary(hud.panel_button(tr("BREED_GO") % FarmGrid.format_duration(_wait(n))))
	go.name = "Breed"   # not-ui (a node's name)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.disabled = why != ""
	go.pressed.connect(func() -> void:
		if Game.breeding.start(uid, k, str(p["mother"]), str(p["father"]), n):
			_picks.erase(key)
			_just[uid] = "started"
			Feedback.moment("breed_start")
		hud.refresh_panels())
	foot.add_child(go)
	card.add_child(foot)



func _wait(n: int) -> int:
	return int(int(Game.breeding.data["wait"]) / pow(2.0, n))


## A parent's card in the pair: whose place it is and what it gives the young, its picture and coat (empty: a
## "?"), and Change, which opens the home's fathers (or mothers) to choose from.
func _parent(id: String, side: String, key: String) -> Control:
	var fathers := side == "father"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var role := _caption(tr("BREED_FATHER" if fathers else "BREED_MOTHER"), "ink")
	role.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.BODY))
	col.add_child(role)
	var gives := _caption(tr("BREED_FATHER_GIVES" if fathers else "BREED_MOTHER_GIVES"), "soft")
	gives.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(gives)
	if id == "":
		var ask := BookPanel.text("?", UiTheme.DISPLAY, UiTheme.color("soft"))
		ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ask.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ask.custom_minimum_size = Vector2.ONE * PAIR_SIDE
		col.add_child(ask)
	else:
		var pic := _photo(id, PAIR_SIDE)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)
		col.add_child(_caption(coat_words(id), "ink"))
	var change := UiKit.chip_button(UiTheme.tidy(tr("BREED_CHANGE" if id != "" else "BREED_CHOOSE")), false)
	change.name = "Change"   # not-ui (a node's name)
	change.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	change.pressed.connect(func() -> void:
		_drawer[key] = side
		hud.refresh_panels())
	col.add_child(change)
	var box := _box(col, "card_face")
	box.custom_minimum_size.x = PAIR_SIDE * PARENT_WIDE
	box.name = "PairFather" if fathers else "PairMother"   # not-ui (a node's name)
	return box


## The likely young of the pair, in words: the likeliest first, each a picture, its coat, how often it comes ("3 in
## 4") and "New!" on one not in the book yet; gold round a patterned one new to the book, the one to hope for.
func _likely(name: String, p: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.name = "Likely"   # not-ui (a node's name)
	col.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var young := str(Game.breeding.line(name)["young"])
	var head := HBoxContainer.new()
	var title := BookPanel.text(tr("BREED_LIKELY_HEAD") % Game.name_of(young), UiTheme.HEADING)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if Game.breeding.luck(name) > 0:
		var lucky := _line(tr("BREED_LUCK"), UiTheme.CAPTION, BookPanel.GOOD)
		lucky.name = "Luck"   # not-ui (a node's name)
		lucky.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(lucky)
	col.add_child(head)
	var all := Game.breeding.outcomes(name, str(p["mother"]), str(p["father"]), int(p["potions"]))
	for i in _shown_of(name, all):
		var look: Dictionary = all[i]["look"]
		var secret: bool = all[i].get("mix", false) and not Game.breeding.colour_found(name, str(look["coat"]))
		var id := BreedId.make(young, look)
		Game.breeding.know(id)
		var fresh := not Game.breeding.in_book(name, look)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		var pic := _pale(young) if secret else _photo(id, LIKELY_SIDE)
		pic.custom_minimum_size = Vector2.ONE * LIKELY_SIDE
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
		var says := VBoxContainer.new()
		says.add_theme_constant_override("separation", 0)
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		says.alignment = BoxContainer.ALIGNMENT_CENTER
		var coat := BookPanel.text(tr("BREED_MIX_SECRET") if secret else coat_words(id), UiTheme.BODY)
		coat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.add_child(coat)
		says.add_child(_line(tr("BREED_ODDS_LINE") % [tr("BREED_MOST" if i == 0 else "BREED_SOME"),
			_odds(float(all[i]["chance"]))], UiTheme.CAPTION, BookPanel.GOOD if i == 0 else UiTheme.color("soft")))
		row.add_child(says)
		if fresh:
			var tag := _band(_line(tr("BREED_NEW_TAG"), UiTheme.CAPTION), "glow_gold", NEW_ALPHA)
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(tag)
		var rare := fresh and str(look.get("pattern", BreedId.PLAIN)) != BreedId.PLAIN
		col.add_child(_box(row, "card_face", rare))
	return col


## Which of the likely young `all` are shown: the likeliest, and always a mix of the parents' colours not found yet,
## the thing to hope for though it seldom comes.
func _shown_of(name: String, all: Array) -> Array[int]:
	var out: Array[int] = []
	for i in all.size():
		var secret: bool = all[i].get("mix", false) and not Game.breeding.colour_found(name, str(all[i]["look"]["coat"]))
		if out.size() < LIKELY_MOST or (secret and out.size() == LIKELY_MOST):
			out.append(i)
			if secret:
				break
	return out


## A chance in a player's words: "3 in 4" (the plainest fraction within ODDS_NEAR points of it), "always" at 100.
func _odds(chance: float) -> String:
	if chance >= ODDS_SURE:
		return tr("BREED_ODDS_SURE")
	var best := [1, 2]
	var miss := INF
	for d: int in ODDS_OUT_OF:
		var n := clampi(roundi(chance * d / 100.0), 1, d - 1)
		var off := absf(100.0 * n / d - chance)
		if off < miss:
			best = [n, d]
			miss = off
		if off <= ODDS_NEAR:
			break
	return tr("BREED_ODDS") % best


## The Love Potions, beside Breed: a bottle for each that may go in (tap one to use that many, again to use none; it
## fills with a little pop and hearts rise from it), what they do in one line and how many are held, and one more
## from an ad (or a few for gems). Why Breed is grey takes the line's place.
func _potions(name: String, p: Dictionary, key: String, both: bool, why: String) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var poured := int(_just.get(key, -1))
	_just.erase(key)
	for i in int(Game.breeding.data["potion"]["most"]) if both else 0:
		var b := _Bottle.new()
		b.name = "Potion%d" % (i + 1)   # not-ui (a node's name)
		b.full = i < int(p["potions"])
		b.can = i < Game.breeding.potions
		b.custom_minimum_size = Vector2.ONE * UiTheme.size("panel_button_height")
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
	var says := VBoxContainer.new()
	says.add_theme_constant_override("separation", 0)
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	if why != "":
		var reason := BookPanel.text(why, UiTheme.BODY, UiTheme.color("berry"))
		reason.name = "Why"   # not-ui (a node's name)
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.add_child(reason)
	elif both:
		var pattern := str(Game.breeding.look(name, str(p["father"])).get("pattern", BreedId.PLAIN))
		var n := int(p["potions"])
		var effect := tr("BREED_POTION_FASTER") % [FarmGrid.format_duration(_wait(0)),
			FarmGrid.format_duration(_wait(maxi(n, 1)))]
		if pattern != BreedId.PLAIN:
			effect = tr("BREED_POTION_EFFECT") % [n, Game.breeding.pass_chance(pattern, 0),
				Game.breeding.pass_chance(pattern, maxi(n, 1)), FarmGrid.format_duration(_wait(0)),
				FarmGrid.format_duration(_wait(maxi(n, 1)))]
		var words := BookPanel.text(effect, UiTheme.CAPTION, UiTheme.color("soft"))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.add_child(words)
	if both:
		says.add_child(_line(tr("BREED_POTIONS") % Game.breeding.potions, UiTheme.CAPTION, UiTheme.color("soft")))
	row.add_child(says)
	if not both:
		return row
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
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.disabled = Game.gems < int(pack[1])
		GemAsk.on_press(buy, func() -> void:
			Game.breeding.buy_potions()
			hud.refresh_panels())
		row.add_child(buy)
	return row


## Choosing a parent, in the stage's place: the home's ready fathers (or mothers) as big cards to tap (picture, coat,
## how many alike are ready; gold round the one in the pair), Back, and for fathers the ones to get, right there.
func _chooser(card: VBoxContainer, o: Dictionary, p: Dictionary, key: String, name: String) -> void:
	var side := str(_drawer[key])
	var fathers := side == "father"
	var head := HBoxContainer.new()
	var title := BookPanel.text(tr("BREED_CHOOSE_FATHER" if fathers else "BREED_CHOOSE_MOTHER"), UiTheme.HEADING)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back := UiKit.chip_button(UiTheme.tidy(tr("BREED_BACK")), false)
	back.name = "ChooseBack"   # not-ui (a node's name)
	back.pressed.connect(func() -> void:
		_drawer.erase(key)
		hud.refresh_panels())
	head.add_child(back)
	card.add_child(head)
	var ready := Game.breeding.ready_parents(o, fathers)
	var all: Array[String] = ready + Game.breeding.resting_parents(o, fathers)
	if all.is_empty():
		var kind := str(Game.breeding.line(name)[side])
		var none := BookPanel.text(tr("BREED_NO_FATHER" if fathers else "BREED_NO_MOTHER")
			% [Game.name_of(kind).to_lower(), Game.name_of(str(o["id"]))], UiTheme.BODY, UiTheme.color("soft"))
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(none)
	else:
		var line := UiKit.theme_font().get_height(BookPanel.font_px(UiTheme.CAPTION))
		var tall := PAIR_SIDE + line * CHOICE_LINES + UiTheme.size("hud_gap")
		var scroll := ScrollContainer.new()
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		UiKit.keep_place(scroll, "breed_choose:%s:%s" % [key, side])
		scroll.custom_minimum_size.y = tall + UiTheme.size("hud_gap")
		var row := HBoxContainer.new()
		row.name = "Fathers" if fathers else "Mothers"   # not-ui (a node's name)
		row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
		for id: String in all:
			var away := Game.breeding.back_in(o, id)   # (in a pair or resting after one: shown, greyed, with when)
			var b := Button.new()
			b.name = "Flock_" + id.validate_node_name()   # not-ui (a node's name)
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(PAIR_SIDE * CHOICE_WIDE, tall)
			var inner := VBoxContainer.new()
			inner.add_theme_constant_override("separation", 0)
			inner.alignment = BoxContainer.ALIGNMENT_CENTER
			var pic := _photo(id, PAIR_SIDE)
			pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			inner.add_child(pic)
			inner.add_child(_caption(coat_words(id), "ink"))
			var says := tr("BREED_READY_N") % Game.breeding.free_count(o, id) if away <= 0 \
				else tr("BREED_BACK_IN") % FarmGrid.format_duration(away)
			var other := str(p["mother" if fathers else "father"])
			if away <= 0 and other != "" and Game.breeding.new_chance(name, other if fathers else id,
					id if fathers else other) > 0.0:
				says = tr("BREED_ODDS_LINE") % [tr("BREED_NEW_TAG"), says]   # (with the one across, something new)
			inner.add_child(_caption(says, "soft"))
			b.disabled = away > 0
			if away > 0:
				b.modulate.a = LOCKED_ALPHA
			var box := _box(inner, "card_face", str(p[side]) == id)
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(box)
			_see_through(box)
			UiFx.press_bounce(b)
			b.pressed.connect(func() -> void:
				p[side] = id
				_drawer.erase(key)
				hud.refresh_panels())
			row.add_child(b)
		scroll.add_child(row)
		card.add_child(scroll)
	if fathers:
		_fathers_for_sale(card, name, true)


## Lets taps through `node` and all in it (a card drawn on a button).
func _see_through(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_see_through(c)




## While cards of `ids` (bred animals) stand in their kind's plain picture because its model's pack isn't on the
## phone yet (ItemIcons: the coat is photographed when it comes), a quiet line says so with the Market's thin bar,
## "Getting their pictures… 60%", once a second; it asks for the pack if nothing has, and goes when it has come.
## Null when every picture can be made now (docs/QOL.md).
static func pictures_coming(ids: Array[String]) -> Control:
	var packs := AssetPacks.shared
	if packs == null:
		return null
	var files: Array[String] = []
	for id in ids:
		var kind := BreedId.kind_of(id)
		var file := AssetRegistry.file_of(AssetRegistry.entry(kind), {})
		if AssetRegistry.away(kind) and not files.has(file):
			packs.want(file)   # (in the background, as every pack comes: no tap)
			files.append(file)
	return pictures_line(files, packs) if not files.is_empty() else null


## The line itself, for `files` on their way from `packs`; null when none is.
static func pictures_line(files: Array[String], packs: AssetPacks) -> Control:
	var line := VBoxContainer.new()
	line.name = "PicturesComing"   # not-ui (a node's name)
	var said := BookPanel.text("", int(UiTheme.design("font_card")), BookPanel.SOFT)
	var bar := UiKit.thin_bar(0.0, 1.0)
	line.add_child(said)
	line.add_child(bar)
	var show := func() -> bool:   # (false once every picture's pack has come)
		var share := 1.0
		var any := false
		for file in files:
			var s := packs.share_of(file)
			if s >= 0.0:
				any = true
				share = minf(share, s)
		if not any:
			return false
		said.text = UiTheme.tidy(TranslationServer.translate("PICTURES_COMING") % UiTheme.number(int(share * 100.0)))
		bar.value = share
		return true
	if not show.call():
		line.free()
		return null
	var timer := Timer.new()
	timer.wait_time = PICTURES_TICK
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if not show.call():
			line.queue_free())
	line.add_child(timer)
	return line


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
		var said := coat_lines(id)
		return {"name": said[0], "line": said[1],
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
		hud.get_viewport().get_visible_rect().size.x, ItemIcons.sticker_of))
	more.add_child(fathers[0])
	var coming := pictures_coming(ids)
	if coming != null:
		more.add_child(coming)
	card.add_child(more)


## A pair at work: father ♥ mother, the heart beating softly, the time left on a bar, Sooner (a small ad button)
## and Now (its gems). Just put to work: hearts rise between them.
func _waiting(card: VBoxContainer, o: Dictionary, uid: int, k: int, s: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(UiTheme.size("hud_gap") * 0.5))
	var father := _photo(str(s["father"]), PAIR_SIDE)
	row.add_child(father)
	var heart := _heart()
	row.add_child(heart)
	var mother := _photo(str(s["mother"]), PAIR_SIDE)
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
	card.add_child(row)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	if Game.offers.breed_shown(uid, k):
		var sooner := UiKit.ad_round(tr("BREED_HURRY"))
		sooner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sooner.pressed.connect(func() -> void:
			Game.offers.watch_breed(uid, k)
			hud.refresh_panels())
		foot.add_child(sooner)
	var now := UiKit.priced(hud.panel_button(""), tr("BREED_NOW"), Game.breeding.gems_now(o, k))
	now.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	now.disabled = Game.gems < Game.breeding.gems_now(o, k)
	GemAsk.on_press(now, func() -> void:
		Game.breeding.finish_now(uid, k)
		hud.refresh_panels())
	foot.add_child(now)
	card.add_child(foot)
	var started := str(_just.get(uid, "")) == "started"
	_just.erase(uid)
	heart.ready.connect(func() -> void:
		if started:
			UiFx.pulse(father)
			UiFx.pulse(mother)
			_hearts(heart, 4)
		_beat(heart), CONNECT_ONE_SHOT)


## A pair whose young has come: its reveal, the page's big moment. Left, the young popping in over a slowly turning
## burst of light; right, that it is born, its coat, whether it is new in the book, the breeder XP it brings on a bar
## to the next breeder level, and Into the pen, which takes it in.
func _born(card: VBoxContainer, o: Dictionary, uid: int, k: int, young: String) -> void:
	Game.breeding.know(young)
	var name := Game.breeding.line_of(young)
	var fresh := not Game.breeding.in_book(name, BreedId.look_of(young))
	var stage := HBoxContainer.new()
	stage.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	var halo := _Halo.new()
	halo.custom_minimum_size = Vector2(BORN_SIDE * BORN_WIDE, BORN_SIDE * BORN_TALL)
	halo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halo.clip_contents = true
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	var baby := _photo(young, BORN_SIDE, false, "")
	middle.add_child(baby)
	halo.add_child(middle)
	stage.add_child(halo)
	var says := VBoxContainer.new()
	says.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.add_child(_line(tr("BREED_BORN_TITLE") % Game.name_of(BreedId.kind_of(young)).to_lower(), UiTheme.TITLE))
	var coat := BookPanel.text(coat_words(young), UiTheme.HEADING)
	coat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.add_child(coat)
	var tag := _band(_line(tr("BREED_NEW") if fresh else tr("BREED_KNOWN"), UiTheme.CAPTION,
		BookPanel.INK if fresh else UiTheme.color("soft")), "glow_gold" if fresh else "track", NEW_ALPHA)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	says.add_child(tag)
	var gain := int(Game.breeding.tier(str(BreedId.look_of(young)["pattern"])).get("xp", 0))
	var into := Game.breeding.level_progress(name, gain)
	var xp := HBoxContainer.new()
	xp.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	xp.add_child(_line(tr("BREED_XP") % gain, UiTheme.BODY, BookPanel.GOOD))
	if into[1] > 0:
		var bar := UiKit.thin_bar(float(into[0]), float(into[1]))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		xp.add_child(bar)
		xp.add_child(_line(tr("BREED_BOOK_LEVEL") % (Game.breeding.level(name) + 1), UiTheme.CAPTION,
			UiTheme.color("soft")))
	says.add_child(xp)
	var welcome := UiKit.primary(hud.panel_button(tr("BREED_INTO") % Game.name_of(str(o["id"]))))
	welcome.name = "Welcome"   # not-ui (a node's name)
	welcome.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	welcome.pressed.connect(func() -> void:
		if Game.breeding.collect(uid, k) != "":
			Feedback.moment("breed_born_new" if fresh else "breed_born")
		hud.refresh_panels())
	says.add_child(welcome)
	stage.add_child(says)
	card.add_child(stage)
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


## The book of home `o`'s line (owner, 9 Dec: not 264 question marks): how many coats are found, on a bar to the
## next potions it gives, and the breeder level; a row for plain and each pattern the player can breed or has found
## (by colour: its picture once found, a pale shape until then, and "3 of 12"); the patterns still to open as one
## line of chips with the breeder level that sells each one's fathers.
func build_book(page: VBoxContainer, o: Dictionary) -> void:
	var name := Game.breeding.line_of_home(str(o["id"]))
	if name == "":
		return
	var l := Game.breeding.line(name)
	var colours: Array = l["colours"]
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	var seen := {}   # "pattern/coat" -> a found look of it (its mark: the first found)
	var rows := {}   # pattern -> how many of its colours are found
	for key: String in (Game.breeding.book.get(name, {}) as Dictionary):
		var part := key.split("/")
		var cell := "%s/%s" % [part[0], part[1]]
		if not seen.has(cell):
			seen[cell] = {"pattern": part[0], "coat": part[1], "mark": part[2] if part.size() > 2 else "",
				"second": part[3] if part.size() > 3 else ""}
			rows[part[0]] = int(rows.get(part[0], 0)) + 1
	var shown: Array = [BreedId.PLAIN]
	var locked: Array = []
	for pattern: String in l["patterns"]:
		var from := int(l["patterns"][pattern])
		if rows.has(pattern) or (from > 0 and from <= Game.breeding.level(name)):
			shown.append(pattern)
		else:
			locked.append(pattern)
	card.add_child(_book_head(name))
	var grid := GridContainer.new()
	grid.name = "Book"   # not-ui (a node's name)
	grid.columns = colours.size() + 1
	grid.add_theme_constant_override("h_separation", BOOK_GAP)
	grid.add_theme_constant_override("v_separation", BOOK_GAP)
	grid.add_child(Control.new())
	for c: String in colours:
		var dot := _swatch(c)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dot.tooltip_text = tr(BreedingSystem.COAT_WORD + c.to_upper())
		grid.add_child(dot)
	var mother := str(l["mother"])
	for pattern: String in shown:
		var label := VBoxContainer.new()
		label.add_theme_constant_override("separation", 0)
		label.alignment = BoxContainer.ALIGNMENT_CENTER
		var title := BookPanel.text(tr(BreedingSystem.PATTERN_WORD + pattern.to_upper()), UiTheme.BODY)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.add_child(title)
		var count := BookPanel.text(tr("BREED_BOOK_OF") % [int(rows.get(pattern, 0)), colours.size()], UiTheme.CAPTION,
			UiTheme.color("soft"))
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.add_child(count)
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
				grid.add_child(_pale(mother))
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UiKit.keep_place(scroll, "breed_book:" + name)
	scroll.add_child(grid)
	var fit := func() -> void: scroll.custom_minimum_size.y = grid.get_combined_minimum_size().y + BOOK_GAP
	scroll.ready.connect(fit, CONNECT_ONE_SHOT)
	grid.minimum_size_changed.connect(fit)
	card.add_child(scroll)
	card.add_child(_mixes(name))
	if not locked.is_empty():
		card.add_child(_line(tr("BREED_BOOK_MORE"), UiTheme.CAPTION, UiTheme.color("soft")))
		var flow := HFlowContainer.new()
		flow.name = "BookLocked"   # not-ui (a node's name)
		flow.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap") * 0.5))
		flow.add_theme_constant_override("v_separation", int(UiTheme.size("hud_gap") * 0.5))
		for pattern: String in locked:
			var from := int(l["patterns"][pattern])
			var said := tr(BreedingSystem.PATTERN_WORD + pattern.to_upper())
			if from > 0:
				said = tr("BREED_BOOK_LOCKED") % [said, from]
			var chip := BookPanel.text(said, UiTheme.CAPTION, UiTheme.color("soft"))
			chip.autowrap_mode = TextServer.AUTOWRAP_OFF
			flow.add_child(_band(chip, "track", LOCKED_ALPHA))
		card.add_child(flow)
	page.add_child(card)


## The colours that mix (BreedingSystem.mixes): how many are known, and each known one as its three colours.
func _mixes(name: String) -> Control:
	var col := VBoxContainer.new()
	col.name = "Mixes"   # not-ui (a node's name)
	var all := Game.breeding.mixes(name)
	var known := all.filter(func(m: Array) -> bool: return Game.breeding.colour_found(name, m[2]))
	col.add_child(_line(tr("BREED_MIXES") % [known.size(), all.size()], UiTheme.CAPTION, UiTheme.color("soft")))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", int(UiTheme.size("section_gap")))
	for m: Array in known:
		var row := HBoxContainer.new()
		for part: String in [m[0], "+", m[1], "=", m[2]]:
			if part.length() == 1:
				row.add_child(_line(part, UiTheme.BODY, UiTheme.color("soft")))
				continue
			var dot := _swatch(part)
			dot.tooltip_text = tr(BreedingSystem.COAT_WORD + part.to_upper())
			row.add_child(dot)
		flow.add_child(row)
	col.add_child(flow)
	return col


## The book's head: the breeder level, how many coats are found, and a bar to the next potions the book gives.
func _book_head(name: String) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(UiTheme.size("section_gap")))
	var found := Game.breeding.found(name)
	var says := VBoxContainer.new()
	says.add_theme_constant_override("separation", 0)
	says.add_child(_line(tr("BREED_BOOK_LEVEL") % Game.breeding.level(name), UiTheme.HEADING))
	says.add_child(_line(tr("BREED_BOOK_COUNT") % found, UiTheme.CAPTION, UiTheme.color("soft")))
	head.add_child(says)
	for row: Array in Game.breeding.data["book"]:
		if found < int(row[0]):
			var bar := UiKit.thin_bar(float(found), float(row[0]))
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(bar)
			var potions := int(row[1])
			var more := int(row[0]) - found
			head.add_child(_line(tr("BREED_BOOK_NEXT_ONE") % more if potions == 1 else tr("BREED_BOOK_NEXT") % [more,
				potions], UiTheme.CAPTION,
				UiTheme.color("soft")))
			break
	return _band(head, "accent_soft", BOOK_HEAD_ALPHA)



# ---------------------------------------------------------------- pieces


## A coat in a few words: its colour, and its pattern in its mark's colour ("Mint, purple dots").
func coat_words(id: String) -> String:
	var p := _look(id)
	if p.is_empty():
		return tr(BreedingSystem.COAT_WORD + PLAIN_COAT.to_upper())
	var coat := tr(BreedingSystem.COAT_WORD + str(p["coat"]).to_upper())
	if str(p["pattern"]) == BreedId.PLAIN:
		return coat
	var pattern := tr(BreedingSystem.PATTERN_WORD + str(p["pattern"]).to_upper()).to_lower()
	if str(p.get("mark", "")) == "":
		return tr("BREED_COAT_PATTERNED") % [coat, pattern]
	return tr("BREED_COAT_MARKED") % [coat, tr(BreedingSystem.COAT_WORD + str(p["mark"]).to_upper()).to_lower(), pattern]


## A card's two lines for `id`'s coat: its colours ("White, chestnut") and its pattern ("Pinto patches", "" when
## plain). As one name, "White, chestnut pinto patches" needed a third line on a small phone, and it was cut.
func coat_lines(id: String) -> Array[String]:
	var p := _look(id)
	if p.is_empty() or str(p["pattern"]) == BreedId.PLAIN:
		return [coat_words(id), ""] as Array[String]
	var colours := tr(BreedingSystem.COAT_WORD + str(p["coat"]).to_upper())
	if str(p.get("mark", "")) != "":
		var mark := tr(BreedingSystem.COAT_WORD + str(p["mark"]).to_upper()).to_lower()
		colours = tr("BREED_COAT_PATTERNED") % [colours, mark]
	return [colours, tr(BreedingSystem.PATTERN_WORD + str(p["pattern"]).to_upper())] as Array[String]


## An animal's picture as the Market draws its kind (the owner, 7 Dec: the simpler sticker, not the bright photo of
## its model), on a soft tile (`face` "": none), wearing its coat (its pale body in the coat's colour, patches of its
## mark's when patterned), with the coat as a badge in the corner too: a round of the coat's colour, ringed in its
## mark's colour when patterned. `edge` rings the tile in gold.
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
	pic.texture = ItemIcons.sticker_of(id)   # (in its coat: CoatSticker, the one painting for every card)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(pic)
	var worn := CoatSticker.worn(id)
	var coat: String = worn[0] if worn[0] != "" else PLAIN_COAT
	var mark: String = worn[1]
	var dot := _swatch(coat)
	var r := side * BADGE
	var round := (dot.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	round.set_corner_radius_all(int(r / 2.0))   # (a round, as said: at this size SWATCH's corners made a square)
	dot.add_theme_stylebox_override("panel", round)
	dot.custom_minimum_size = Vector2.ONE * r
	dot.size = Vector2.ONE * r
	dot.position = Vector2(side - r, side - r) - Vector2.ONE * side * 0.02
	if mark != "":
		var ring := (dot.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		ring.border_color = CoatLook.colour(mark)
		ring.set_border_width_all(maxi(2, int(r * 0.22)))
		dot.add_theme_stylebox_override("panel", ring)
	dot.tooltip_text = coat_words(id)
	stage.add_child(dot)
	tile.add_child(stage)
	return tile


static func _look(id: String) -> Dictionary:
	return CoatSticker.look(id)


## A coat not found yet in the book: the animal's shape, faint, on the tile (light: there are hundreds).
func _pale(kind: String) -> Control:
	if _pale_box == null:
		_pale_box = StyleBoxFlat.new()
		_pale_box.bg_color = UiTheme.color("count_tile")
		_pale_box.set_corner_radius_all(int(BOOK_SIDE * 0.16))
	var tile := Panel.new()
	tile.add_theme_stylebox_override("panel", _pale_box)
	tile.custom_minimum_size = Vector2.ONE * BOOK_SIDE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = ItemIcons.of(kind)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate.a = BOOK_PALE
	tile.add_child(pic)
	return tile


func _swatch(coat: String) -> Control:
	var dot := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = CoatLook.colour(coat)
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


## One line of words that never wraps.
func _line(words: String, font_size := UiTheme.BODY, colour := BookPanel.INK) -> Label:
	var t := BookPanel.text(words, font_size, colour)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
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

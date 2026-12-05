class_name HudBreeding
extends RefCounted
## The Breed tab of a home with a breeding line (BreedingSystem; owner's pick A, 5 Dec: "the stall": more beautiful,
## simpler, easy to understand). Stalls at work first, then one empty stall (the others a line): one job a screen.
## Two big slots say what each parent gives ("her colour", "his pattern, by chance"); the home's ready parents come in
## a drawer when a slot is tapped (a CardList); the likely young is said in words once both are picked (exact odds on
## a tap); the potion is one choice; one button.
## A stall at work shows the pair and the time left (sooner with an ad, now with gems); a stall whose young has
## come shows it, named, and whether it is new in the book. Under the stalls: Love Potions, the book and breeder
## level, and the fathers for sale. Builds into the building sheet's page; `hud.refresh_panels` fills it again.

const DOTS := 5                 # the meter of how likely a young is: this many dots
const PAIR_PICTURE := 1.4       # a parent's picture in a slot, of a count tile
const SIDE_WORDS := {"mother": "BREED_MOTHER", "father": "BREED_FATHER"}
const SLOT_WORDS := 1.3         # a slot's words may be this much wider than its picture

var hud: FarmHud
var _picks := {}                # "uid/stall" -> {"mother", "father", "potions", "drawer" ("mother", "father" or ""),
								# "exact" (the odds as numbers)}


func _init(owner: FarmHud) -> void:
	hud = owner


## The Breed tab's page of home `o`.
func build(page: VBoxContainer, o: Dictionary) -> void:
	var uid := int(o["uid"])
	var name := Game.breeding.line_of_home(str(o["id"]))
	if name == "":
		return
	var l := Game.breeding.line(name)
	if Game.breeding.ready_parents(o, false).is_empty() and Game.breeding.ready_parents(o, true).is_empty() \
			and _all_empty(o):
		page.add_child(BookPanel.text(tr("BREED_NONE_HERE"), UiTheme.BODY))
	var empty: Array[int] = []
	for k in Game.breeding.stalls(o):   # (stalls at work first; one empty stall's chooser: one job a screen)
		if Game.breeding.stall(o, k).is_empty():
			empty.append(k)
		else:
			page.add_child(_stall(o, uid, k, l))
	if not empty.is_empty():
		page.add_child(_stall(o, uid, empty[0], l))
	if empty.size() > 1:
		var more := empty.size() - 1
		page.add_child(BookPanel.text(tr("BREED_MORE_FREE") % more if more > 1 else tr("BREED_ONE_MORE_FREE"), UiTheme.BODY))
	page.add_child(_footer(name, l))
	BookPanel.set_live(page, func() -> void: _tick(page, o))


func _all_empty(o: Dictionary) -> bool:
	for k in Game.breeding.stalls(o):
		if not Game.breeding.stall(o, k).is_empty():
			return false
	return true


func _pick(uid: int, k: int) -> Dictionary:
	var key := "%d/%d" % [uid, k]
	if not _picks.has(key):
		_picks[key] = {"mother": "", "father": "", "potions": 0, "drawer": "", "exact": false}
	return _picks[key]


# ---------------------------------------------------------------- one stall


## An empty slot's mark: a big "+".
func _plus() -> Control:
	var plus := BookPanel.text("+", UiTheme.DISPLAY)
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.set_anchors_preset(Control.PRESET_FULL_RECT)
	return plus


func _stall(o: Dictionary, uid: int, k: int, l: Dictionary) -> Control:
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(BookPanel.heading(tr("BREED_STALL_N") % [tr(str(l["words"]["stall"])), k + 1]))
	var s := Game.breeding.stall(o, k)
	if s.is_empty():
		_choose(card, o, uid, k)
	elif Game.breeding.ready(o, k):
		_born(card, uid, k, str(s["young"]))
	else:
		_waiting(card, o, uid, k, s)
	return card


## An empty stall: the two slots, the drawer of a slot tapped, and once both are picked the likely young, the
## potion and Breed.
func _choose(card: VBoxContainer, o: Dictionary, uid: int, k: int) -> void:
	var p := _pick(uid, k)
	for side in ["mother", "father"]:   # (a pick no longer free, sold or busy elsewhere, is let go)
		if str(p[side]) != "" and Game.breeding.free_count(o, str(p[side])) <= 0:
			p[side] = ""
	var pair := HBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")) * 2)
	pair.add_child(_slot(uid, k, "mother", "BREED_MOTHER_HINT"))
	pair.add_child(BookPanel.text("+", UiTheme.HEADING))
	pair.add_child(_slot(uid, k, "father", "BREED_FATHER_HINT"))
	card.add_child(pair)
	if str(p["drawer"]) != "":
		card.add_child(_drawer(o, uid, k, str(p["drawer"]) == "father"))
	var both := str(p["mother"]) != "" and str(p["father"]) != ""
	if both:
		_likely(card, o, uid, k)
		var most := mini(Game.breeding.potions, int(Game.breeding.data["potion"]["most"]))
		if most > 0:
			var options: Array = [["0", tr("BREED_POTION_NONE")]]
			for n in range(1, most + 1):
				options.append([str(n), tr("BREED_POTION_N") % n])
			card.add_child(BookPanel.choice(options, str(p["potions"]), func(v: String) -> void:
				p["potions"] = int(v)
				hud.refresh_panels()))
	var n := int(p["potions"]) if both else 0
	var wait := int(int(Game.breeding.data["wait"]) / pow(2.0, n))
	var go := UiKit.primary(hud.panel_button(tr("BREED_GO") % FarmGrid.format_duration(wait)))
	go.name = "Breed"   # not-ui (a node's name)
	go.disabled = not both or Game.breeding.why_not(o, k, str(p["mother"]), str(p["father"]), n) != ""
	go.pressed.connect(func() -> void:
		if Game.breeding.start(uid, k, str(p["mother"]), str(p["father"]), n):
			_picks.erase("%d/%d" % [uid, k])
			Feedback.moment("breed_start")
		hud.refresh_panels())
	card.add_child(UiKit.centered(go))


## A parent's slot: a square button with its picture once picked (else a big "+"), its name or what it gives under
## it, and whose slot it is; a tap opens its drawer.
func _slot(uid: int, k: int, side: String, hint: String) -> Control:
	var p := _pick(uid, k)
	var id := str(p[side])
	var square := UiTheme.size("count_tile") * PAIR_PICTURE
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.name = "Pick" + side.capitalize()   # not-ui (a node's name)
	b.custom_minimum_size = Vector2.ONE * square
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if id != "":
		b.icon = ItemIcons.of(id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		b.text = "+"
		b.add_theme_font_size_override("font_size", BookPanel.font_px(UiTheme.DISPLAY))
	UiFx.press_bounce(b)
	b.pressed.connect(func() -> void:
		p["drawer"] = "" if str(p["drawer"]) == side else side
		hud.refresh_panels())
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN   # (both slots level, however their words wrap)
	col.add_child(BookPanel.text(tr(SIDE_WORDS[side]), UiTheme.CAPTION))
	col.add_child(b)
	var words := BookPanel.text(Game.breeding.name_of(id) if id != "" else tr(hint), UiTheme.CAPTION)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = square * SLOT_WORDS
	col.add_child(words)
	return col


## The home's ready mothers (or fathers) as cards; a tap picks one.
func _drawer(o: Dictionary, uid: int, k: int, fathers: bool) -> Control:
	var name := Game.breeding.line_of_home(str(o["id"]))
	var ids := Game.breeding.ready_parents(o, fathers)
	var p := _pick(uid, k)
	var list := CardList.make(ids, func(id: String) -> Dictionary:
		var l := Game.breeding.look(name, id)
		var free := Game.breeding.free_count(o, id)
		var face := {"name": Game.breeding.name_of(id),
			"line": tr("BREED_READY_N") % free if free > 0 else tr("BREED_RESTING")}
		if fathers and not Game.breeding.in_book(name, l):
			face["badge"] = ["star", tr("BREED_NEW"), true]   # (a father new to the book; none at all otherwise)
		return face,
		func(id: String) -> void:
			p["father" if fathers else "mother"] = id
			p["drawer"] = ""
			hud.refresh_panels(),
		hud.get_viewport().get_visible_rect().size.x)
	list.name = "Drawer"   # not-ui (a node's name)
	return list


## The likely young of the pair picked, in words (the likeliest, then the others), each with a meter of dots; a
## tap shows the exact odds.
func _likely(card: VBoxContainer, o: Dictionary, uid: int, k: int) -> void:
	var p := _pick(uid, k)
	var name := Game.breeding.line_of_home(str(o["id"]))
	var young := str(Game.breeding.line(name)["young"])
	var all := Game.breeding.outcomes(name, str(p["mother"]), str(p["father"]), int(p["potions"]))
	for i in all.size():
		var look: Dictionary = all[i]["look"]
		var words := Game.breeding.name_of(BreedId.make(young, look))
		if not Game.breeding.in_book(name, look):
			words += "  · " + tr("BREED_NEW")
		var chance := float(all[i]["chance"])
		var dots := clampi(roundi(chance / (100.0 / DOTS)), 1, DOTS)
		var meter := "●".repeat(dots) + "○".repeat(DOTS - dots)
		if bool(p["exact"]):
			meter = tr("BREED_CHANCE") % roundi(chance)
		var line := UiKit.quiet_button(tr("BREED_LIKELY" if i == 0 else "BREED_SOMETIMES") % words + "   " + meter,
			BookPanel.font_px(UiTheme.BODY))
		line.pressed.connect(func() -> void:
			p["exact"] = not bool(p["exact"])
			hud.refresh_panels())
		card.add_child(line)


## A stall at work: the pair, the time left, Sooner (an ad) and Now (gems).
func _waiting(card: VBoxContainer, o: Dictionary, uid: int, k: int, s: Dictionary) -> void:
	card.add_child(UiKit.count_row([[str(s["mother"]), ""], [str(s["father"]), ""]]))
	var left := Game.breeding.left(o, k)
	var words := BookPanel.text(tr("BREED_WAITING") % FarmGrid.format_duration(left), UiTheme.HEADING)
	words.name = "Left%d" % k   # not-ui (a node's name: the clock updates it)
	card.add_child(words)
	var bar := UiKit.thin_bar(float(int(s["wait"]) - left), float(s["wait"]))
	bar.name = "Bar%d" % k   # not-ui
	card.add_child(bar)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	if Game.offers.breed_shown(uid, k):
		var sooner := UiKit.ad_mark(hud.panel_button(tr("BREED_HURRY")))
		sooner.pressed.connect(func() -> void:
			Game.offers.watch_breed(uid, k)
			hud.refresh_panels())
		row.add_child(sooner)
	var now := hud.panel_button(tr("BREED_NOW") + "  ◆" + UiTheme.number(Game.breeding.gems_now(o, k)))
	now.pressed.connect(func() -> void:
		Game.breeding.finish_now(uid, k)
		hud.refresh_panels())
	row.add_child(now)
	card.add_child(row)


## A stall whose young has come: the young, named; whether it is new in the book; Welcome takes it in.
func _born(card: VBoxContainer, uid: int, k: int, young: String) -> void:
	Game.breeding.know(young)
	var name := Game.breeding.line_of(young)
	var fresh := not Game.breeding.in_book(name, BreedId.look_of(young))
	var tile := UiKit.count_tile(ItemIcons.of(young), "", Game.breeding.name_of(young))
	tile.custom_minimum_size *= PAIR_PICTURE
	card.add_child(UiKit.centered(tile))
	card.add_child(BookPanel.text(tr("BREED_BORN") % Game.breeding.name_of(young), UiTheme.HEADING))
	card.add_child(BookPanel.text(tr("BREED_NEW") if fresh else tr("BREED_KNOWN"), UiTheme.BODY))
	var welcome := UiKit.primary(hud.panel_button(tr("BREED_WELCOME")))
	welcome.name = "Welcome"   # not-ui (a node's name)
	welcome.pressed.connect(func() -> void:
		if Game.breeding.collect(uid, k) != "":
			Feedback.moment("breed_born_new" if fresh else "breed_born")
		hud.refresh_panels())
	card.add_child(UiKit.centered(welcome))


# ---------------------------------------------------------------- under the stalls


## Love Potions (one from an ad a day, a few for gems), the book and breeder level, and the fathers for sale.
func _footer(name: String, l: Dictionary) -> Control:
	var card := BookPanel.card()
	card.add_theme_constant_override("separation", int(UiTheme.size("hud_gap")))
	card.add_child(BookPanel.text(tr("BREED_BOOK_LINE") % [tr(str(l["words"]["book"])), Game.breeding.found(name),
		Game.breeding.level(name)], UiTheme.BODY))
	var potions := HFlowContainer.new()
	potions.add_theme_constant_override("h_separation", int(UiTheme.size("hud_gap")))
	potions.add_child(BookPanel.text(tr("BREED_POTIONS") % Game.breeding.potions, UiTheme.HEADING))
	if Game.offers.potion_shown():
		var ad := UiKit.ad_mark(hud.panel_button(tr("BREED_POTION_AD")))
		ad.pressed.connect(func() -> void:
			Game.offers.watch_potion()
			hud.refresh_panels())
		potions.add_child(ad)
	var pack: Array = Game.breeding.data["potion_gems"]
	var buy := hud.panel_button(tr("BREED_POTION_BUY") % [int(pack[0]), int(pack[1])] + " ◆")
	buy.disabled = Game.gems < int(pack[1])
	buy.pressed.connect(func() -> void:
		Game.breeding.buy_potions()
		hud.refresh_panels())
	potions.add_child(buy)
	card.add_child(potions)
	var offers := Game.breeding.father_offers(name)
	if not offers.is_empty():
		var more := VBoxContainer.new()
		more.visible = false
		var open := UiKit.quiet_button(tr("BREED_FATHERS"), BookPanel.font_px(UiTheme.BODY))
		open.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		open.pressed.connect(func() -> void: more.visible = not more.visible)
		card.add_child(open)
		var prices := {}
		var ids: Array[String] = []
		for offer: Dictionary in offers:
			Game.breeding.know(str(offer["id"]))
			ids.append(str(offer["id"]))
			prices[str(offer["id"])] = offer
		more.add_child(CardList.make(ids, func(id: String) -> Dictionary:
			var offer: Dictionary = prices[id]
			var gems := offer.has("gems")
			return {"name": Game.breeding.name_of(id),
				"badge": ["gem" if gems else "coin", UiTheme.number(int(offer.get("gems", offer.get("coins", 0)))), false],
				"buyable": Game.gems >= int(offer["gems"]) if gems else Game.coins >= int(offer.get("coins", 0))},
			func(id: String) -> void:
				Game.breeding.buy_father(name, id)
				hud.refresh_panels(),
			hud.get_viewport().get_visible_rect().size.x))
		card.add_child(more)
	return card


## The clock while the page is open: each stall at work counts down; one whose young has come is built again.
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

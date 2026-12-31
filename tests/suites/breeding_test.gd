extends TestSuite
## Breeding (Game.breeding, data/breeding.json; docs/BREEDING.md): bred ids and the catalog, a pairing from stall
## to young, the stingy odds, saving, and the coats the shader draws.


func _pen(g: GameState, home := "sheep_pen", size := 1) -> Dictionary:
	g.coins = 10000000
	g.gems = 10000
	g.xp = g.xp_for_level(60)
	var why := g.buildings.can_buy(home)
	_check(why.ok(), "a %s can be bought (%s)" % [home, why.text])
	var spot := g.free_spot_for(home)
	_check(g.buy_and_place(home, spot.x, spot.y), "a %s placed" % home)
	var o: Dictionary = g.objects[g.objects.size() - 1]
	o.erase("construction")   # (built: the frame's materials are another test's)
	o["level"] = size
	return o


func test_749_a_bred_animal_is_its_kind_with_a_coat() -> void:
	var g := _farm()
	var id := BreedId.make("sheep", {"pattern": "dots", "coat": "mint", "mark": "plum"})
	_eq(id, "sheep@dots@mint@plum", "a bred id says its kind and coat")
	_eq(BreedId.make("sheep", {"pattern": "plain", "coat": "pink"}), "sheep@plain@pink", "a plain coat has no mark")
	var young := BreedId.make("lamb", {"pattern": "dots", "coat": "mint", "mark": "plum"}, "ram")
	_eq(BreedId.kind_of(young), "lamb", "a young one is drawn as its young kind")
	_eq(BreedId.home_kind_of(young), "ram", "and lives where what it grows into lives")
	_eq(BreedId.grown(young), "ram@dots@mint@plum", "and grows into the same coat")
	_eq(BreedId.look_of(BreedId.make("horse", {"pattern": "plain", "coat": "bay", "second": "black"}))["second"],
		"black", "a horse's mane is its second trait")
	_check(g.breeding.know(young), "a bred young is made known")
	_check(g.items.has(young) and g.items.has("ram@dots@mint@plum"), "with what it grows into")
	var d := g.catalog.get_def(young) as AnimalDef
	_check(d != null and d.is_young() and d.grows_into() == "ram@dots@mint@plum", "it grows up after its first collection")
	_eq(str(g.items[young]["product"]), str(g.items["lamb"]["product"]), "it gives what its kind gives")
	_check(not d.in_market(), "never in the Market: it comes only from breeding")
	_check((g.catalog.get_def("sheep_pen") as BuildingDef).accepts(young, "animal"), "it moves into the pen")
	_check(Release.has(young), "it comes with breeding, on its kind")
	g.breeding.know(id)
	var stars := BreedId.make("sheep", {"pattern": "stars", "coat": "navy", "mark": "gold"})
	g.breeding.know(stars)
	_check((g.catalog.get_def(stars) as PlaceableDef).sell_value() > (g.catalog.get_def(id) as PlaceableDef).sell_value(),
		"a rarer pattern sells for more")
	_check(g.breeding.name_of(id).contains(tr("PATTERN_DOTS")), "its name says its pattern (%s)" % g.breeding.name_of(id))
	_done(g)


func test_750_a_pairing_gives_a_young_every_time() -> void:
	var g := _farm()
	var o := _pen(g)
	var uid := int(o["uid"])
	_eq(g.breeding.stalls(o), 1, "a stall at the first size")
	o["level"] = 3
	_eq(g.breeding.stalls(o), 2, "one more at size 3")
	o["inside"] = {"sheep": 2, "ram": 1}
	var mothers := g.breeding.ready_parents(o, false)
	var fathers := g.breeding.ready_parents(o, true)
	_eq(mothers, ["sheep"] as Array[String], "the ewes can be mothers")
	_eq(fathers, ["ram"] as Array[String], "the ram a father")
	_check(g.breeding.why_not(o, 0, "ram", "sheep", 0) != "", "a ram is not a mother")
	_check(g.breeding.why_not(o, 0, "sheep", "ram", 1) != "", "no potions to use")
	_check(g.breeding.start(uid, 0, "sheep", "ram", 0), "a pairing starts")
	_eq(g.breeding.left(o, 0), int(g.breeding.data["wait"]), "it waits a day")
	_eq(g.breeding.free_count(o, "sheep"), 1, "the mother is busy, the other ewe free")
	_eq(g.breeding.free_count(o, "ram"), 0, "the ram is busy")
	_check(not g.breeding.start(uid, 1, "sheep", "ram", 0), "the busy ram can't go into the other stall")
	_eq(g.breeding.collect(uid, 0), "", "nothing to take before it comes")
	g.breeding.potions = 2
	_skip(g, int(g.breeding.data["wait"]))
	var young := g.breeding.collect(uid, 0)
	_check(young != "" and BreedId.is_bred(young), "the young comes (%s)" % young)
	_eq(str(BreedId.look_of(young)["coat"]) in g.breeding.line("sheep")["colours"], true, "in a colour of the line")
	_eq(int(o["inside"].get(young, 0)), 1, "and lives in the pen")
	_eq(g.breeding.found("sheep"), 1, "it is in the Flock Book")
	_check(int(g.breeding.xp.get("sheep", 0)) > 0, "and earns breeder XP")
	_eq(g.breeding.stall(o, 0), {}, "the stall is free again")
	_check(g.breeding.free_count(o, "ram") == 0, "the ram rests a day")
	_skip(g, int(g.breeding.data["rest"]["father"]))
	_eq(g.breeding.free_count(o, "ram"), 1, "then can breed again")
	_eq(g.breeding.free_count(o, "sheep"), 1, "the mother still rests (three days)")
	# Potions: each halves the wait and is spent.
	_check(g.breeding.start(uid, 0, "sheep", "ram", 2), "a pairing with two potions")
	_eq(g.breeding.potions, 0, "both spent")
	_eq(g.breeding.left(o, 0), int(g.breeding.data["wait"]) / 4, "a quarter of the wait")
	_check(g.breeding.gems_now(o, 0) > 0, "the rest can be skipped for gems")
	var gems := g.gems
	_check(g.breeding.finish_now(uid, 0), "skipped")
	_check(g.gems < gems and g.breeding.ready(o, 0), "for gems, and the young has come")
	# A full pen: the young goes to the Barn.
	o["inside"]["sheep"] = g.capacity(o)
	var second := g.breeding.collect(uid, 0)
	_eq(_arrived(g, second), 1, "with no room it goes to the Barn")
	_done(g)


func test_751_the_father_s_pattern_passes_only_by_chance() -> void:
	var g := _farm()
	g.weather_override = "cloudy"
	var dots := BreedId.make("ram", {"pattern": "dots", "coat": "white", "mark": "plum"})
	var mint := BreedId.make("sheep", {"pattern": "plain", "coat": "mint"})
	g.breeding.know(dots)
	g.breeding.know(mint)
	var all := g.breeding.outcomes("sheep", mint, dots, 0)
	var total := 0.0
	for o: Dictionary in all:
		total += float(o["chance"])
		_eq(str(o["look"]["coat"]), "mint", "the coat is the mother's, always")
	_eq(int(round(total)), 100, "the outcomes add up")
	_eq(str(all[0]["look"]["pattern"]), "plain", "a plain young is the likeliest (stingy)")
	_eq(g.breeding.pass_chance("dots", 0), 20, "a common pattern passes one time in five")
	_eq(g.breeding.pass_chance("stars", 0), 5, "a rare one in twenty")
	_eq(g.breeding.pass_chance("dots", 2), 30, "each potion adds five points")
	g.weather_override = "rain"
	_eq(g.breeding.pass_chance("raincloud", 0), 6, "a weather pattern twice as often in its weather")
	g.weather_override = "cloudy"
	_eq(g.breeding.pass_chance("raincloud", 0), 3, "and rarely otherwise")
	# Many pairings: about a fifth get the dots.
	g.rng.seed = 7
	var passed := 0
	var tries := 2000
	for k in tries:
		if str(BreedId.look_of(g.breeding._young("sheep", mint, dots, 0))["pattern"]) == "dots":
			passed += 1
	_check(absf(float(passed) / tries - 0.2) < 0.03, "about a fifth passed (%d of %d)" % [passed, tries])
	_done(g)


func test_752_bred_animals_books_and_potions_are_saved() -> void:
	var g := _farm()
	var o := _pen(g)
	var ewe := BreedId.make("sheep", {"pattern": "heart", "coat": "white", "mark": "red"})
	var lamb := BreedId.make("lamb", {"pattern": "dots", "coat": "mint", "mark": "plum"}, "sheep")
	g.breeding.know(ewe)
	o["inside"] = {ewe: 1, "ram": 1}
	g.breeding.start(int(o["uid"]), 0, ewe, "ram", 0)
	g.rewards.give("breeding", lamb)
	g.breeding.potions = 4
	g.breeding.xp["sheep"] = 55
	g.breeding._add_to_book("sheep", BreedId.look_of(lamb))
	var data := g.persistence.snapshot()
	var fresh := _farm()
	fresh.breeding.know_all(data)
	_eq(SaveCheck.clean(data, fresh.items, GameState.MAX_SIZE, {"state": "grass"}), 0, "the save check keeps bred animals")
	for system in fresh.systems:
		system.load_from(data)
	for obj: Dictionary in data["objects"]:
		fresh.add_object(obj)
	var pen: Dictionary = fresh.object_by_uid(int(o["uid"]))
	_eq(int(pen["inside"].get(ewe, 0)), 1, "a bred ewe stays in her pen")
	_check(fresh.breeding.stall(pen, 0).has("young"), "the stall's pairing goes on")
	_eq(_arrived(fresh, lamb), 1, "a bred lamb stays in the Barn")
	_eq(fresh.breeding.potions, 4, "potions are kept")
	_eq(fresh.breeding.level("sheep"), 3, "breeder levels are kept")
	_check(fresh.breeding.in_book("sheep", BreedId.look_of(lamb)), "the book is kept")
	_done(g)
	_done(fresh)


func test_753_every_line_wears_coats_the_shader_draws() -> void:
	var g := _farm()
	var shader := FileAccess.get_file_as_string("res://shaders/coat_pattern.gdshaderinc")
	var layouts := RegEx.create_from_string("const int COAT_[A-Z]+ = (\\d+);").search_all(shader).size()
	var shapes := RegEx.create_from_string("const int SHAPE_[A-Z]+ = (\\d+);").search_all(shader).size()
	for name: String in CoatLook.patterns():
		var p := CoatLook.pattern(name)
		_check(int(p.get("layout", 0)) < layouts, "%s's layout is one the shader draws" % name)
		_check(int(p.get("shape", 0)) < shapes, "%s's shape is one the shader draws" % name)
		_check(g.breeding.data["tiers"].has(str(p.get("tier", ""))), "%s's tier has its odds" % name)
		_check(tr(BreedingSystem.PATTERN_WORD + name.to_upper()) != BreedingSystem.PATTERN_WORD + name.to_upper(),
			"%s has a name" % name)
	for name: String in g.breeding.lines():
		var l := g.breeding.line(name)
		for kind in [l["mother"], l["father"], l["young"]]:
			_check(CoatLook.wears(str(kind)), "%s's %s file can wear a coat (data/animal_coats.json)" % [name, kind])
			_check(g.items.has(str(kind)), "%s's %s is an animal" % [name, kind])
		for c: String in l["colours"]:
			_check(CoatLook.colours().has(c), "%s's colour %s is in the library" % [name, c])
		for p: String in l["patterns"]:
			_check(not CoatLook.pattern(p).is_empty(), "%s's pattern %s is in the library" % [name, p])
			_check(l["fathers"].has(p), "%s sells a father in %s" % [name, p])
		_check(g.catalog.get_def(str(l["home"])) is BuildingDef, "%s's home %s is a building" % [name, l["home"]])
	_check(not g.breeding.father_offers("sheep").is_empty(), "a new breeder can buy a father")
	_done(g)


func _rebuild(hud: FarmHud, page: VBoxContainer, pen: Dictionary) -> void:
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	hud.breeding.build(page, pen)


func test_754_the_stall_tab_breeds_in_three_taps() -> void:
	# Owner, 6 Dec: the first sheet's layout A. The pen's ready father and mother are in the pair when the tab
	# opens, the likely young beside them; Breed; later the reveal, and Into the pen.
	var g := Game
	var was := [g.coins, g.gems, g.xp, g.breeding.potions, g.breeding.xp.duplicate(), g.breeding.book.duplicate(true)]
	var pen := _pen(g)
	pen["inside"] = {"sheep": 1, "ram": 1}
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var page := VBoxContainer.new()
	hud.add_child(page)
	_rebuild(hud, page, pen)
	_check(page.find_child("PairFather", true, false) != null and page.find_child("PairMother", true, false) != null,
		"the pair is there")
	var likely := page.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return l.text == UiTheme.tidy(tr("BREED_LIKELY_HEAD") % g.name_of("lamb")))
	_check(not likely.is_empty(), "with the likely young beside it")
	var breed := page.find_child("Breed", true, false) as Button
	_check(breed != null and not breed.disabled, "Breed is ready at once")
	breed.pressed.emit()
	_check(not g.breeding.stall(pen, 0).is_empty(), "Breed starts the stall")
	_check(g.breeding.back_in(pen, "ram") > 0 and g.breeding.resting_parents(pen, true).has("ram"),
		"the ram is in the pair: shown as away, with when he is back")
	_check(not g.breeding.born(pen), "no young yet: no ready sign")
	_skip(g, int(g.breeding.data["wait"]))
	_rebuild(hud, page, pen)
	_check(g.breeding.born(pen), "the young has come: the home wears the farm's ready sign")
	_check(hud.breeding.greet(pen) and not hud.breeding.greet(pen), "a tap on the home opens its page once for a young")
	hud.close_panels()
	var welcome := page.find_child("Welcome", true, false) as Button
	_check(welcome != null, "the young has come: its reveal, and Into the pen")
	var young := str(g.breeding.stall(pen, 0)["young"])
	welcome.pressed.emit()
	_eq(int(pen["inside"].get(young, 0)), 1, "Into the pen takes it in")
	g.debug_time_offset -= int(g.breeding.data["wait"])
	g.remove_object(pen)
	g.coins = was[0]   # (the game every suite shares, as it was)
	g.gems = was[1]
	g.xp = was[2]
	g.breeding.potions = was[3]
	g.breeding.xp = was[4]
	g.breeding.book = was[5]
	hud.queue_free()



## Owner, 5 Dec: tapping a pen's mother slot crashed the game (a card's empty badge). 6 Dec: the flock strip puts a
## tapped father or mother in the pair, a bottle tapped uses that many Love Potions, and the Flock Book shows every
## coat, found or not; nothing drawn errs.
func test_768_the_breed_tab_swaps_from_the_flock_and_the_book_shows_every_coat() -> void:
	var g := Game
	var was := [g.objects.duplicate(true), g.xp, g.coins, g.breeding.potions, g.breeding.book.duplicate(true)]
	g.xp = g.xp_for_level(30)
	g.coins = 1000000
	var spot := g.free_spot_for("sheep_pen")
	_check(g.buy_and_place("sheep_pen", spot.x, spot.y), "a sheep pen placed")
	var pen: Dictionary = g.objects[g.objects.size() - 1]
	pen.erase("construction")
	var pink := "sheep@dots@pink"
	g.breeding.know(pink)
	pen["inside"] = {"sheep": 2, pink: 1, "ram": 1}
	g.breeding.potions = 2
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	var page := VBoxContainer.new()
	hud.add_child(page)
	_rebuild(hud, page, pen)
	(page.find_child("PairMother", true, false).find_child("Change", true, false) as Button).pressed.emit()
	_rebuild(hud, page, pen)   # (Change on the mother's card: the home's mothers to choose from)
	var tile := page.find_child("Flock_" + pink.validate_node_name(), true, false) as Button
	_check(tile != null, "the mothers to choose from have the pink ewe")
	if tile != null:
		tile.pressed.emit()
		_rebuild(hud, page, pen)
		var mum := page.find_child("PairMother", true, false)
		var words := mum.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		_check(words.has(UiTheme.tidy(hud.breeding.coat_words(pink))), "a tap puts her in the pair (%s)" % [words])
	var bottle := page.find_child("Potion2", true, false)
	_check(bottle != null, "a bottle for each potion that may go in")
	if bottle != null:
		bottle.tapped.emit()
		_eq(int(hud.breeding._picks["%d/0" % int(pen["uid"])]["potions"]), 2, "tapping the second uses two")
	var book := VBoxContainer.new()
	hud.add_child(book)
	g.breeding.book["sheep"] = {"dots/pink/brown": true}
	hud.breeding.build_book(book, pen)
	var grid := book.find_child("Book", true, false) as GridContainer
	var l := g.breeding.line("sheep")
	var open_rows := 2 + (l["patterns"] as Dictionary).values().filter(func(from: int) -> bool:
		return from > 0 and from <= g.breeding.level("sheep")).size()   # (the colours' row, plain, each pattern open)
	_check(grid != null and grid.get_child_count() == ((l["colours"] as Array).size() + 1) * open_rows,
		"the book: a row for plain and each pattern open to the player, a column for each colour")
	_check(book.find_child("BookLocked", true, false) != null, "and the patterns still to open, as chips")
	for c in [page, book]:
		c.queue_free()
	await get_tree().process_frame
	hud.queue_free()
	g.set_objects(was[0])
	g.xp = was[1]
	g.coins = was[2]
	g.breeding.potions = was[3]
	g.breeding.book = was[4]

## Owner, 6 Dec ("the actual animals' pictures"): a bred animal's picture is photographed from its model wearing its
## coat, never its plain kind's (a building's size used "@" too, so every coat got the plain picture).
func test_769_a_bred_animal_s_picture_wears_its_coat() -> void:
	var id := "sheep@dots@pink"
	Game.breeding.know(id)
	_eq(ItemIcons._ahead(id), "", "a bred sheep is photographed on the phone: no picture made ahead has its coat")
	_eq(ItemIcons._ahead("sheep"), ItemIcons.photo_file("sheep"), "a plain one's photo comes with the game")
	_check(ItemIcons._ahead(ItemIcons.PEN + "sheep").ends_with("sheep.svg"), "its drawing is there for a gate's sign")
	var sized := "%s%s%d" % ["cow_shed", ItemIcons.SIZED, 3]
	_check(not BreedId.is_bred(sized), "a building at a size is not taken for a bred animal")
	_eq(ItemIcons.base_of(sized), "cow_shed", "it is of its building")
	_eq(ItemIcons.base_of(ItemIcons.PEN + "cow"), "cow", "a drawing is of its item")
	_check(ItemIcons._key(id) != ItemIcons._key("sheep@dots@mint"), "each coat its own picture")
	var maker: GDScript = load(ItemIcons.MAKER)
	var coated: Node3D = maker.call(&"model", id)
	var plain: Node3D = maker.call(&"model", "sheep")
	_check(coated != null and plain != null, "both have a model")
	if coated != null and plain != null:
		var worn := Animal3D._first_mesh(coated).get_surface_override_material(0)
		_check(worn != null and worn != Animal3D._first_mesh(plain).get_surface_override_material(0),
			"the bred one wears its coat")
		coated.free()
		plain.free()


func test_790_a_bred_animal_s_card_shows_its_animal_before_its_photo() -> void:
	var g := Game
	var was := g.xp
	g.xp = g.xp_for_level(60)
	var seen := 0
	for name: String in g.breeding.lines():
		for offer: Dictionary in g.breeding.father_offers(name):
			var id := str(offer["id"])
			var kind := ItemIcons.PEN + BreedId.kind_of(id)
			var kept: Variant = ItemIcons._textures.get(kind)
			var plain := Image.create(ItemIcons.side(), ItemIcons.side(), false, Image.FORMAT_RGBA8)
			plain.fill(Color.RED)   # (its kind's picture, made: on a phone, the one the game ships)
			ItemIcons._textures[kind] = ImageTexture.create_from_image(plain)
			ItemIcons._images[kind] = plain
			ItemIcons._waiting.erase(kind)
			ItemIcons._textures.erase(id)   # (as on a phone that has not photographed it yet)
			ItemIcons._waiting.erase(id)
			ItemIcons._stickers.erase(id)
			var shown := ItemIcons._meanwhile(id)   # (his kind's picture in his coat: red is no body colour, kept)
			_check(shown.get_pixel(ItemIcons.side() / 2, ItemIcons.side() / 2).is_equal_approx(Color.RED),
				"%s: the father %s shows his animal while his coat's photo waits" % [name, id])
			ItemIcons._textures.erase(id)
			ItemIcons._waiting.erase(id)
			ItemIcons._stickers.erase(id)
			ItemIcons._images.erase(kind)
			if kept == null:
				ItemIcons._textures.erase(kind)
			else:
				ItemIcons._textures[kind] = kept
			seen += 1
	_check(seen > 0, "fathers are for sale")
	g.xp = was


func test_801_a_breeding_card_wears_its_animals_own_coat() -> void:
	# (a tester, 11 Dec: every parent card showed the same animal; and a plain horse, chestnut, was called "White")
	var page := HudBreeding.new(null)
	ItemIcons.release_statics()
	var known := CoatLook.colours()
	for name: String in Game.breeding.lines():
		var l := Game.breeding.line(name)
		var given: Dictionary = l.get("sticker", {})
		for kind: String in [str(l["mother"]), str(l["father"]), str(l["young"])]:
			_check(given.has(kind), "%s: the %s's sticker says what colour it draws its body" % [name, kind])
			# (the colour the shader keys on is one its drawing really uses: a redrawn sticker must update it)
			var svg := FileAccess.get_file_as_string(ItemIcons.DRAWN % kind).to_lower()
			_check(svg.contains(str(given.get(kind, "?")).to_lower()),
				"%s: the %s sticker's body colour %s is in its drawing" % [name, kind, given.get(kind, "")])
		for coat: String in (l.get("colours", []) as Array):
			_check(known.has(coat), "%s: its colour %s is in the coat library" % [name, coat])
		for kind: String in (l.get("plain", {}) as Dictionary).keys():
			var coat := str(l["plain"][kind]["coat"])
			_eq(page.coat_words(kind), tr(BreedingSystem.COAT_WORD + coat.to_upper()),
				"%s: a plain %s is called by its own coat, %s" % [name, kind, coat])
			_near(_worn(kind), CoatLook.colour(coat), "%s: and its picture wears it" % kind)
	var grey := BreedId.make("horse", {"pattern": BreedId.PLAIN, "coat": "grey", "mark": "", "second": ""})
	_near(_worn(grey), CoatLook.colour("grey"), "a bred grey mare's picture is grey, not her kind's chestnut")
	_eq(page.coat_words(grey), tr(BreedingSystem.COAT_WORD + "GREY"), "and she is called grey")


## The coat colour `id`'s stand-in is painted in (ItemIcons.sticker_of, shown until its portrait is made): its kind's
## body pixels as painted, on average.
func _worn(id: String) -> Color:
	var kind := BreedId.kind_of(id)
	ItemIcons.drawn_of(kind)
	for k in 50:
		if ItemIcons.is_made(ItemIcons.PEN + kind):
			break
		ItemIcons.draw_some()
	ItemIcons.sticker_of(id)
	var plain := ItemIcons.image_of(ItemIcons.PEN + kind)
	var worn := ItemIcons.image_of(ItemIcons.STICKER + id)
	var body: Color = CoatSticker.body_of(kind)
	var sum := Vector3.ZERO
	var n := 0
	for y in range(0, plain.get_height(), 2):
		for x in range(0, plain.get_width(), 2):
			var c := plain.get_pixel(x, y)
			if c.a > 0.9 and CoatSticker.body_share(c, body) > 0.99:   # (the body, as the painting sees it)
				var w := worn.get_pixel(x, y)
				var lit := maxf(c.r, maxf(c.g, c.b)) / maxf(body.r, maxf(body.g, body.b))
				sum += Vector3(w.r, w.g, w.b) / maxf(minf(lit, CoatSticker.BRIGHTEST), 0.01)
				n += 1
	_check(n > 20, "%s's picture has its body colour to paint (%d pixels)" % [kind, n])
	var mean := sum / maxf(n, 1.0)
	return Color(mean.x, mean.y, mean.z)


func _near(a: Color, b: Color, what: String) -> void:
	_check(Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b)) < 0.06, "%s (%s, %s)" % [what, a, b])



## Every place a bred animal shows wears its coat, not only the breeding page's own cards (the owner, 14 Dec: the
## fathers for sale all showed the same plain horse; "any fix should fix all"): one picture, its own portrait, for the
## breeding cards and the fathers for sale, and CoatSticker's while that waits to be made. Every breeding kind.
func test_822_every_place_a_bred_animal_shows_wears_its_coat() -> void:
	ItemIcons.release_statics()
	var page := HudBreeding.new(null)
	for name: String in Game.breeding.lines():
		var l := Game.breeding.line(name)
		var coats: Array = l.get("colours", [])
		for kind: String in [str(l["mother"]), str(l["father"]), str(l["young"])]:
			var coat := str(coats[coats.size() - 1])
			var id := BreedId.make(kind, {"pattern": BreedId.PLAIN, "coat": coat, "mark": "", "second": ""})
			_near(_worn(id), CoatLook.colour(coat), "%s %s: its picture wears %s" % [name, kind, coat])
			var tile := page._photo(id, 96.0)
			var pics := tile.find_children("*", "TextureRect", true, false)
			_check(not pics.is_empty() and (pics[0] as TextureRect).texture == ItemIcons.of(id),
				"%s: the breeding card shows its own portrait" % kind)
			tile.free()
			var meanwhile := ItemIcons._meanwhile(id)
			_check(meanwhile.get_data() == ItemIcons.image_of(ItemIcons.STICKER + id).get_data(),
				"%s: which, until made, wears its coat too" % kind)


## Owner, 30 Dec: young one after another with nothing new in them make the next likelier to have it, but "careful not
## to be too generous", as players breed for years: it starts late, stops at a little, never helps the rare patterns,
## and fades as the book fills.
func test_997_luck_grows_with_nothing_new_and_fades_as_the_book_fills() -> void:
	var g := _farm()
	g.weather_override = "cloudy"
	var b := g.breeding
	var dots := BreedId.make("ram", {"pattern": "dots", "coat": "white", "mark": "plum"})
	var stars := BreedId.make("ram", {"pattern": "stars", "coat": "white", "mark": "gold"})
	b.know(dots)
	b.know(stars)
	b._add_to_book("sheep", {"pattern": "plain", "coat": "white"})
	var marked := func(father: String) -> int:
		return roundi(100.0 - float(b.outcomes("sheep", "sheep", father, 0)[0]["chance"]))
	b.misses["sheep"] = 2
	_eq([b.luck("sheep"), marked.call(dots)], [0, 20], "two with nothing new: the plain odds")
	b.misses["sheep"] = 5
	_eq([b.luck("sheep"), marked.call(dots)], [5, 25], "after five, a little better")
	_eq(marked.call(stars), 5, "but never for a rare pattern")
	b.misses["sheep"] = 500
	_check(b.luck("sheep") <= int(b.data["luck"]["most"]), "and only so far (%d)" % b.luck("sheep"))
	b._add_to_book("sheep", {"pattern": "dots", "coat": "white", "mark": "plum"})
	_eq(marked.call(dots), 20, "nothing is added to a coat already found")
	for k in 30:
		b.book["sheep"]["filled/%d" % k] = true
	_eq(b.luck("sheep"), 0, "a full book is left with the plain odds")
	# It counts young with nothing new, and starts again with a new one.
	b.book.clear()
	b.misses["sheep"] = 4
	var o := _pen(g)
	o["inside"] = {"sheep": 2, "ram": 1}
	b.start(int(o["uid"]), 0, "sheep", "ram", 0)
	_skip(g, int(b.data["wait"]))
	b.collect(int(o["uid"]), 0)
	_eq(int(b.misses["sheep"]), 0, "a new coat: it starts again")
	var kept := {}
	b.misses["sheep"] = 6
	b.save_to(kept)
	b.reset()
	b.load_from(kept)
	_eq(int(b.misses.get("sheep", 0)), 6, "it is saved")
	_done(g)


## Owner, 30 Dec: the page put white and white together, which can only give white.
func test_998_the_page_suggests_the_pair_that_can_give_something_new() -> void:
	var g := _farm()
	g.weather_override = "cloudy"
	var b := g.breeding
	var dots := BreedId.make("ram", {"pattern": "dots", "coat": "white", "mark": "plum"})
	var mint := BreedId.make("sheep", {"pattern": "plain", "coat": "mint"})
	for id in [dots, mint]:
		b.know(id)
	var o := _pen(g)
	o["inside"] = {"sheep": 2, mint: 1, "ram": 1, dots: 1}
	for coat: String in ["white", "mint"]:
		b._add_to_book("sheep", {"pattern": "plain", "coat": coat})
	b._add_to_book("sheep", {"pattern": "dots", "coat": "white", "mark": "plum"})
	_eq(b.suggest(o), [mint, dots] as Array[String], "the dotted ram with the ewe whose dots are not found yet")
	_eq(b.suggest(o, "sheep"), ["sheep", "ram"] as Array[String], "one already chosen stays, and any will do for it")
	b._add_to_book("sheep", {"pattern": "dots", "coat": "mint", "mark": "plum"})
	_eq(b.suggest(o), ["sheep", "ram"] as Array[String], "nothing new to be had: the first ready")
	o["inside"] = {"sheep": 1}
	_eq(b.suggest(o), ["sheep", ""] as Array[String], "no ram: his place is left empty")
	_done(g)


## Owner, 30 Dec: colours that mix, now and then.
func test_1007_two_colours_mix_now_and_then() -> void:
	var g := _farm()
	g.weather_override = "cloudy"
	var b := g.breeding
	var coral := BreedId.make("ram", {"pattern": "plain", "coat": "coral"})
	b.know(coral)
	_eq([b.mix_of("sheep", "white", "coral"), b.mix_of("sheep", "coral", "white")], ["pink", "pink"], "either way round")
	_eq(b.mix_of("sheep", "white", "mint"), "", "two that do not mix")
	_eq(b.mix_of("sheep", "white", "chestnut"), "", "nor a colour that is not the line's")
	var odds := {}
	var whole := 0.0
	for one: Dictionary in b.outcomes("sheep", "sheep", coral, 0):
		odds[one["look"]["coat"]] = one["chance"]
		whole += float(one["chance"])
	_eq([float(odds["pink"]), whole], [float(b.data["mix"]), 100.0], "white and coral: now and then a pink lamb")
	_eq(b.outcomes("sheep", "sheep", "ram", 0).size(), 1, "two whites only give white")
	_check(not b.colour_found("sheep", "pink"), "what it makes is a secret at first")
	b._add_to_book("sheep", {"pattern": "dots", "coat": "pink", "mark": "plum"})
	_check(b.colour_found("sheep", "pink"), "and known once bred, in any pattern")
	for name: String in b.lines():
		_check(b.mixes(name).size() >= 3, "%s has colours that mix (%d)" % [name, b.mixes(name).size()])
	for m: Array in CoatLook.mixes():
		_check(m.size() == 3 and m.all(func(c: String) -> bool: return c in CoatLook.colours()), "%s are colours" % [m])
	_done(g)

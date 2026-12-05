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
	# Owner's pick A (5 Dec): tap the mother's slot and pick her, the father's and pick him, Breed; later, Welcome.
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
	var breed := page.find_child("Breed", true, false) as Button
	_check(breed != null and breed.disabled, "Breed waits until both are picked")
	(page.find_child("PickMother", true, false) as Button).pressed.emit()
	_rebuild(hud, page, pen)
	var drawer := page.find_child("Drawer", true, false) as CardList
	_check(drawer != null, "a tap on her slot opens the drawer")
	_eq(drawer.ids, ["sheep"] as Array[String], "of the home's mothers")
	drawer.tap("sheep")
	_rebuild(hud, page, pen)
	(page.find_child("PickFather", true, false) as Button).pressed.emit()
	_rebuild(hud, page, pen)
	(page.find_child("Drawer", true, false) as CardList).tap("ram")
	_rebuild(hud, page, pen)
	breed = page.find_child("Breed", true, false) as Button
	_check(not breed.disabled, "both picked: Breed is ready")
	_check(not page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text.contains(tr("BREED_LIKELY").get_slice("%", 0))).is_empty(), "the likely young is said in words")
	breed.pressed.emit()
	_check(not g.breeding.stall(pen, 0).is_empty(), "Breed starts the stall")
	_skip(g, int(g.breeding.data["wait"]))
	_rebuild(hud, page, pen)
	var welcome := page.find_child("Welcome", true, false) as Button
	_check(welcome != null, "the young has come: Welcome")
	var young := str(g.breeding.stall(pen, 0)["young"])
	welcome.pressed.emit()
	_eq(int(pen["inside"].get(young, 0)), 1, "Welcome takes it into the pen")
	g.debug_time_offset -= int(g.breeding.data["wait"])
	g.remove_object(pen)
	g.coins = was[0]   # (the game every suite shares, as it was)
	g.gems = was[1]
	g.xp = was[2]
	g.breeding.potions = was[3]
	g.breeding.xp = was[4]
	g.breeding.book = was[5]
	hud.queue_free()


## Owner, 5 Dec: tapping a pen's mother slot ("her colour") on the Breed tab crashed the game. Each slot opens its
## drawer of ready parents, and a pick from it fills the slot.
func test_768_the_breed_tab_s_slots_open_their_drawers() -> void:
	var g := Game
	var was := [g.objects.duplicate(true), g.xp, g.coins]
	g.xp = g.xp_for_level(30)
	g.coins = 1000000
	var spot := g.free_spot_for("sheep_pen")
	_check(g.buy_and_place("sheep_pen", spot.x, spot.y), "a sheep pen placed")
	var pen: Dictionary = g.objects[g.objects.size() - 1]
	pen.erase("construction")
	pen["inside"] = {"sheep": 2, "ram": 1}
	var hud := FarmHud.new()
	add_child(hud)
	await get_tree().process_frame
	for side: String in ["Mother", "Father"]:
		var page := VBoxContainer.new()
		hud.add_child(page)
		hud.breeding.build(page, pen)
		var slot := page.find_child("Pick" + side, true, false) as Button
		_check(slot != null, "the %s slot is there" % side.to_lower())
		if slot == null:
			continue
		slot.pressed.emit()
		var again := VBoxContainer.new()
		hud.add_child(again)
		hud.breeding.build(again, pen)
		await get_tree().process_frame
		var drawer := again.find_child("Drawer", true, false)
		_check(drawer != null, "a tap on the %s slot opens its drawer" % side.to_lower())
		var faces := again.find_children("*", "CardFace", true, false)
		_check(not faces.is_empty(), "with the ready %ss in it" % side.to_lower())
		for f: Node in faces:
			var face: Dictionary = (f as CardFace).face
			_check(not face.has("badge") or not (face["badge"] as Array).is_empty(),
				"no card has an empty badge (drawing one crashed: %s)" % face.get("name", ""))
		page.queue_free()
		again.queue_free()
	hud.queue_free()
	g.set_objects(was[0])
	g.xp = was[1]
	g.coins = was[2]
## Owner, 6 Dec ("the actual animals' pictures"): a bred animal's picture is photographed from its model wearing its
## coat, never its plain kind's drawing (a building's size used "@" too, so every coat got the plain picture), and
## any animal can be photographed so (`photo_of`).
func test_769_a_bred_animal_s_picture_wears_its_coat() -> void:
	var id := "sheep@dots@pink"
	Game.breeding.know(id)
	_eq(ItemIcons._drawn(id), "", "a bred sheep is photographed, not drawn")
	_eq(ItemIcons._drawn(ItemIcons.PHOTO + "sheep"), "", "nor is a plain one asked for as a photo")
	_check(ItemIcons._drawn("sheep").ends_with("sheep.svg"), "a plain sheep keeps its drawing elsewhere")
	var sized := "%s%s%d" % ["cow_shed", ItemIcons.SIZED, 3]
	_check(not BreedId.is_bred(sized), "a building at a size is not taken for a bred animal")
	_eq(ItemIcons.base_of(sized), "cow_shed", "it is of its building")
	_eq(ItemIcons.base_of(ItemIcons.PHOTO + "cow"), "cow", "a photo is of its item")
	_check(ItemIcons._key(id) != ItemIcons._key("sheep@dots@mint"), "each coat its own picture")
	var maker: GDScript = load(ItemIcons.MAKER)
	var coated: Node3D = maker.call(&"model", id)
	var plain: Node3D = maker.call(&"model", ItemIcons.PHOTO + "sheep")
	_check(coated != null and plain != null, "both have a model")
	if coated != null and plain != null:
		var worn := Animal3D._first_mesh(coated).get_surface_override_material(0)
		_check(worn != null and worn != Animal3D._first_mesh(plain).get_surface_override_material(0),
			"the bred one wears its coat")
		coated.free()
		plain.free()

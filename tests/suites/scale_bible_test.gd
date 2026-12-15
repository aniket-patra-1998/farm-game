extends TestSuite
## The scale bible: how big things stand against each other (data/scale_guide.json `bible`, ScaleGuide;
## claude/farm-composition-design-2026-12-15.md).



## The scale bible (data/scale_guide.json `bible`, the owner's pick of 15 Dec): every vehicle stands as tall as a
## door (the tallest; the others their own sizes under it), on two tiles, and reaches no further than them (a
## tractor 1.6 tiles long on one tile cut into the Barn);
## the lamp post stands its height. Measured on the models the farm builds.
func test_825_things_stand_their_size_on_the_scale_bible() -> void:
	var tol := float((DataFile.read(ScaleGuide.DATA)["bible"] as Dictionary)["tolerance"])
	var want := ScaleGuide.bible("vehicle")
	var tallest := 0.0
	for id: String in Game.item_order:
		if str(Game.item_data(id).get("kind", "")) != "vehicle":
			continue
		var h := ScaleGuide.height_of(id)
		tallest = maxf(tallest, h)
		_check(h <= want * (1.0 + tol), "%s stands %.2f tiles, no taller than a door (%.2f)" % [id, h, want])
		var fp := Game.footprint(id)
		_check(fp.x == 2 and fp.y >= 1, "%s stands on two tiles (%s)" % [id, fp])
		var model := ScaleGuide.model_of(id)
		var reach := SpaceFit.reach(model)
		var inside := Rect2(Vector2.ZERO, Vector2(fp)).grow(0.02).encloses(reach)
		_check(inside, "%s reaches no further than its tiles (%s)" % [id, reach])
		model.free()
	_check(absf(tallest - want) <= want * tol, "the tallest vehicle stands a door's height (%.2f, %.2f)" % [tallest, want])
	var lamp := ScaleGuide.bible("lamp_post")
	_check(absf(ScaleGuide.height_of("lamp_post") - lamp) <= lamp * tol * 2.0,
		"the lamp post stands %.2f, the bible's %.2f" % [ScaleGuide.height_of("lamp_post"), lamp])

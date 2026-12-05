class_name RecipeDef
extends ItemDef
## A good a crafting building makes from bushels and produce (Pumpkin Bread, Apple Cider, Goat Milk Soap...).
## What it is worth follows what goes into it and its star: its price, the fuel it gives, the XP for making it
## and the time it takes all rise with the star that unlocks it (balance: recipes, crafting).


func building() -> String:
	return str(data.get("building", ""))


func star() -> int:
	return int(data.get("star", 1))


## How the good is pictured (GoodsModel): a loaf when it doesn't say.
func shape() -> String:
	return str(data.get("shape", "loaf"))


## A feed recipe (Feed Mill, our own touch) makes rich feed for the Barn instead of a good: {"type", "units"}.
func feed() -> Dictionary:
	return data.get("feed", {})


func makes_feed() -> bool:
	return not feed().is_empty()


## Crop id -> bushels needed.
func inputs() -> Dictionary:
	return data.get("inputs", {})


func bushel_count() -> int:
	var n := 0
	for c in inputs():
		n += int(inputs()[c])
	return n


## What one of ingredient `id` is worth in coins: a crop's bushel what the crop sells for, produce its own value.
static func worth_of(catalog, id: String) -> int:
	var d = catalog.get_def(id)
	if d is IngredientDef:
		return (d as IngredientDef).value()
	return int(d.data.get("sell_price", 0)) if d is CropDef else 0


## The player level it opens at (owner, 5 Dec: crafting on a ladder, Hay Day's and Township's product levels; our
## own touch): the level its ingredients can first be had (a crop's unlock level, a produce's earliest giver's),
## never below its building's own. A recipe also waits for its building's star (`star`).
func level(catalog) -> int:
	if data.has("_level"):
		return int(data["_level"])
	var lv := 1
	var b = catalog.get_def(building())
	if b != null:
		lv = maxi(lv, b.unlock_level)
	for c: String in inputs():
		lv = maxi(lv, _level_of(catalog, c))
	data["_level"] = lv   # (worked out once: the catalog does not change while the game runs)
	return lv


## The level ingredient `id` can first be had: a crop's own; a produce's earliest giver's (1 for one nothing gives).
static func _level_of(catalog, id: String) -> int:
	var d = catalog.get_def(id)
	if not d is IngredientDef:
		return maxi(1, d.unlock_level) if d != null and d.unlock_level < Catalog.NEVER_IN_MARKET else 1
	var best := Catalog.NEVER_IN_MARKET
	for item_id: String in catalog.order:
		var it = catalog.get_def(item_id)
		if it != null and it.unlock_level < best and (d as IngredientDef).given_by(it.data):
			best = it.unlock_level
	return best if best < Catalog.NEVER_IN_MARKET else 1


## What everything that goes into it is worth.
func worth(catalog) -> int:
	var v := 0
	for c: String in inputs():
		v += worth_of(catalog, c) * int(inputs()[c])
	return v


## What the good sells for: its ingredients' worth marked up, more for a higher star, and more per recipe mastery
## star (recipes.markup_per_mastery_star).
func sell_price(catalog, mastery_stars: int) -> int:
	var markup := Balance.f("recipes.sell_markup") + Balance.f("recipes.markup_per_star") * (star() - 1)
	return int(round(worth(catalog) * markup * (1.0 + Balance.f("recipes.markup_per_mastery_star") * mastery_stars)))


## Fuel the good gives when used: more for a higher star, and for each recipe mastery star.
func fuel(mastery_stars: int) -> int:
	return Balance.i("recipes.fuel_base") + Balance.i("recipes.fuel_per_recipe_star") * (star() - 1) \
		+ Balance.i("recipes.fuel_per_star") * mastery_stars


## How long it takes to make: its star's time, unless it names its own.
func craft_seconds() -> int:
	if data.has("craft_seconds"):
		return int(data["craft_seconds"])
	var hours := Balance.a("crafting.craft_hours_by_star")
	return int(float(hours[clampi(star(), 1, hours.size()) - 1]) * 3600.0)


## XP for making one.
func xp() -> int:
	return Balance.i("crafting.craft_xp_base") + Balance.i("crafting.craft_xp_per_star") * star()


func validate(catalog) -> Array[String]:
	var out := super.validate(catalog)
	if not (catalog.get_def(building()) is CraftingDef):
		out.append(_err("made in unknown crafting building %s" % building()))
	elif star() > (catalog.get_def(building()) as CraftingDef).max_level():
		out.append(
			_err(
				"needs star %d but %s only has %d" % [
					star(),
					building(),
					(catalog.get_def(building()) as CraftingDef).max_level()
				]
			)
		)
	for c in inputs():
		var d = catalog.get_def(str(c))
		if not (d is CropDef or d is IngredientDef):
			out.append(_err("uses unknown crop or ingredient %s" % c))
		if int(inputs()[c]) <= 0:
			out.append(_err("needs at least one %s" % c))
	if inputs().is_empty():
		out.append(_err("has no ingredients"))
	return out

class_name DecorationDef
extends PlaceableDef
## Scenery. (FarmVille gave at least 5 XP for any bought decoration; with sales back at 5% and level rewards that
## grow, cheap paths bought and sold made coins and gems without end, so here a decoration's XP is the rule for
## everything: ItemDef.buy_xp, 1 per economy.coins_per_buy_xp coins.)

const STARTER_SCENERY := ["farmhouse", "mailbox", "farm_stand"]  ## drawn by id, not shape
const PATH_SHAPE := "path"   ## dirt, brick and stone paths (data/linking.json's group of the same name)
const LICENSED := "res://art/licensed/%s.scn"   ## a pack look's file, by its id (docs/ASSETS.md: never in git)
const OPENS := {"mailbox": "inbox"}   ## a tap on these opens a panel of the interface (FarmHud.show_panel)

static var _have_file := {}   # pack look id -> whether its licensed file is in this build (asked once)


## Buy XP only below economy.decor_xp_until_level (audit 27 Nov: idle coins bought levels).
func buy_xp() -> int:
	return super.buy_xp() if Game.level() < Balance.i("economy.decor_xp_until_level") else 0


## The panel a tap on it opens ("" for none): the mailbox opens the inbox.
func opens() -> String:
	return OPENS.get(id, "")


## Whether it is a showpiece to save for (a castle, a clock tower): the Market sells those at the head of its
## Limited shelf.
func is_landmark() -> bool:
	return bool(data.get("landmark", false))


## The decoration whose model and picture it is drawn with (its own id when it has a look of its own): a colour
## or a finish of another is `like` it.
func like() -> String:
	return str(data.get("like", id))


## The decoration it is drawn as: its own id, but a pack look whose licensed file is not in this build is drawn as
## the original it is a variant of, kept and batched with it (a build without the files draws no more than before).
func drawn_as() -> String:
	if not data.has("pack"):
		return id
	if not _have_file.has(id):
		_have_file[id] = ResourceLoader.exists(LICENSED % id)
	return id if _have_file[id] else str(data.get("fallback", id))



## The animal a statue is of ("" when it is not a statue): that animal's own model stands on the plinth.
func statue_of() -> String:
	return str(data.get("animal", ""))


## Whether its pieces join their neighbours (see Linking): they turn themselves, so the player doesn't.
## Whether the farmer walks over it: a path is ground to walk on, not a thing to walk round.
func walked_on() -> bool:
	return str(data.get("shape", "")) == PATH_SHAPE


func joins() -> bool:
	return not Linking.group_of_shape(str(data.get("shape", ""))).is_empty()


func can_rotate() -> bool:
	return super.can_rotate() and not joins()


func can_sell() -> bool:
	return id != "farmhouse" and id != "mailbox"


func validate(catalog) -> Array[String]:
	var out := super.validate(catalog)
	if str(data.get("shape", "")) == "" and not STARTER_SCENERY.has(id):
		out.append(_err("needs a shape to draw until it has final art"))
	if data.has("pack") and not (catalog.get_def(str(data.get("fallback", ""))) is DecorationDef):
		out.append(_err("a pack look's `fallback` names a decoration (%s)" % data.get("fallback", "")))
	if like() != id and not (catalog.get_def(like()) is DecorationDef):
		out.append(_err("`like` names a decoration (%s)" % like()))
	if statue_of() != "" and not (catalog.get_def(statue_of()) is AnimalDef):
		out.append(_err("a statue's `animal` names an animal (%s)" % statue_of()))
	return out

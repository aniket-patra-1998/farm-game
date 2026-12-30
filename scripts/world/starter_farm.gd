class_name StarterFarm
extends RefCounted
## How a new farm is laid out round its fixed pieces (the farmhouse, the broken Barn, the mailbox, the stand,
## its plots, three hens and a cow: GameState._new_game), so the first screen is a farm someone lived on and not
## six plots on a lawn (owner, 2 Dec: "thoughtfully designed... a clear focal point... not randomly populated";
## 30 Dec: run down, and brought back by the player). The pieces are data/starter_farm.json; what each of
## Maple's steps brings back is StarterMends. One lane ties it together, from the farmhouse's front along to the
## Barn; the field lies below it, the animals' yard in the left corner, the pond at the front. (No shade tree:
## with an oak on the farm the player who only follows the guide's arrow never picked the apple tree the Welcome
## chain asks for, test 669.)

const DATA := "res://data/starter_farm.json"
const MARK := "starter"   # on each piece laid here: goals that count decorations count what the player placed
const COW := Vector2i(11, 3)   # inside the yard
const HENS: Array[Vector2i] = [Vector2i(10, 1), Vector2i(10, 2), Vector2i(9, 2)]

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = DataFile.read(DATA)
	return _data


## [item, row, column] of each piece that stands from the first moment.
static func scenery() -> Array:
	return data()["start"]


## What each finished step brings back, in order: {"add": pieces, "weeds": tiles [row, column], "clear"}.
static func mends() -> Array:
	return data()["mends"]


## The tiles in long grass once `mended` steps are done.
static func weeds(mended: int) -> Array:
	var out := []
	for k in range(mended, mends().size()):
		out.append_array(mends()[k].get("weeds", []))
	return out

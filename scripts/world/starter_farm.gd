class_name StarterFarm
extends RefCounted
## How a new farm is laid out round its fixed pieces (the farmhouse, the broken Barn, the mailbox, the stand, six
## plots, two hens and a cow: GameState.reset_game), so the first screen is a farm someone lives on and not six
## plots on a lawn (owner, 2 Dec: "thoughtfully designed... a clear focal point... not randomly populated").
## One lane ties it together, from the farmhouse's front straight along to the Barn (paths are walked over);
## the field lies below it with its scarecrow, the animals stand behind a rail in the left corner, flowers
## grow by the farmhouse. It is kept light on purpose: the
## farm is 12 by 12 and every piece is a tile that cannot be plowed until the player moves, stores or sells it
## (5% as anything else), so the front and the right stay open lawn (the play bot, which never clears scenery,
## filled a fuller layout to the last tile in seven minutes and had no room left for the tree a goal asked for).

const MARK := "starter"   # on each piece laid here: goals that count decorations count what the player placed
const COW := Vector2i(10, 1)   # inside the pen
const LANE := "dirt_path"
const RAIL := "wooden_fence"
## [item, row, column] of each piece.
const SCENERY := [
	# The lane: from the farmhouse's front straight along to the Barn.
	[LANE, 3, 1], [LANE, 3, 2], [LANE, 3, 3], [LANE, 3, 4], [LANE, 3, 5], [LANE, 3, 6], [LANE, 3, 7],
	# The animals' corner: a rail along its top and one down its side, the farm's edge the other sides.
	[RAIL, 8, 0], [RAIL, 8, 1], [RAIL, 8, 2], [RAIL, 8, 3], [RAIL, 9, 4],
	# The farmhouse's flowers and the field's scarecrow. (No shade tree: with an oak on the farm the player who
	# only follows the guide's arrow never picked the apple tree the Welcome chain asks for, test 669.)
	["flower_bed", 1, 3], ["flower_bed", 2, 3], ["scarecrow", 6, 3],
]

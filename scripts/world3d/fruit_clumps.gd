class_name FruitClumps
extends RefCounted
## A tree's fruit as cards among its leaves (owner, 26 Dec: fruit is drawn as the leaves are, matte and cut out,
## small, and always in sight): what a card is, for shaders/fruit3d.gdshader. Where they go is TreeModel's.

enum Kind {ONE, TWO, OVAL, THREE_SMALL, COCONUTS, DATES, BANANAS, BIG, PODS}

const PICTURE := "res://art/textures/fruit_clump.png"   # tools/make_fruit_clump.py: a kind a cell
const TURN_MOST := 0.98     # a card's turn to grow is kept within its kind's whole number (fruit3d.gdshader)
const TURN_STEP := 0.618    # each card's turn is this much on from the one before (wrapping at 1): spread out
const SHADES := 255.0       # a leaf colour is packed this fine


## A card at `p`, `across` wide, the `n`th of its tree's, of `kind`: its fruit `fruit`, its leaves `leaf`, lit `lit`,
## which turn to the hue `turns` in autumn (Autumn.hue_of).
static func card(b: LeafClumps.Batch, p: Vector3, across: float, kind: Kind, n: int, fruit: Color, leaf: Color,
		lit: float, turns := 0) -> void:
	var first := b.v.size()
	LeafClumps.card(b, p, Vector3.UP, across, kind + fposmod(n * TURN_STEP, 1.0) * TURN_MOST, fruit, lit)
	# (its leaves' colour rides over its corners, which are 0 or 1: whole numbers a float holds exactly, so a mesh with
	# fruit is never saved compressed)
	leaf = leaf.clamp()
	var packed := Vector2(roundf(leaf.r * SHADES) + 256.0 * roundf(leaf.g * SHADES),
		roundf(leaf.b * SHADES) + 256.0 * turns) * 2.0
	for k in 4:
		b.uv[first + k] += packed


## The cards of `b` as one part of the tree `root`.
static func stand(root: Node3D, b: LeafClumps.Batch) -> void:
	if b.v.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = LeafClumps.mesh_of(b)
	mi.extra_cull_margin = b.widest   # (its cards reach past their middles)
	mi.material_override = ModelKit.fruits()
	root.add_child(mi)

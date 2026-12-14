class_name BuildingStock
extends RefCounted
## What a building keeps that isn't an animal or a plant, shown where it's kept: vehicles parked in the
## Garage's apron, Perfect Bunches in pots by the Garden Shed's door, goods stacked by the Barn. One builder
## per kind of stock, chosen by the model's `fill.stock` (data/building_models.json); a new holder is a line
## of data and, for a new kind of thing, one builder here. Every builder returns a signature (what's shown)
## so the owner rebuilds only when it changes.

const KINDS := ["vehicles", "bunches", "goods", "gophers", "dogs"]
const MAX_VEHICLES := 2           # the most shown in the doorway (the garage can hold more)
const VEHICLE_SCALE := 0.85
const DOOR_FILL := 0.92           # how much of the doorway's width the parked vehicles may fill
const VEHICLE_SETBACK := 0.12     # how far behind the doorway a vehicle's middle stands: its nose sticks out
const DOOR_SHARE := 0.55          # the Garage door's width, in tiles of footprint (data/building_models.json)
const MAX_POTS := 8
const MAX_GOODS := 10
const MAX_MOUNDS := 6             # burrows in the biggest garden: few and big, so each gopher is seen (owner, 3 Dec)
const MOUND_RADIUS := 0.27        # the room a burrow with its gopher takes, in tiles
const MOUND_HEAP := 0.19           # a burrow's heap of soil: its radius, in tiles
const GARDEN_GOPHER := 0.62       # a gopher's length in its burrow, in tiles (before the yard's own fit)
const GOPHER_TURN := 0.5          # how far neighbours in the garden look apart, in radians
const STAND_IN_TALL := 0.22       # how tall the few-balls stand-in gopher is
const DOG_RADIUS := 0.24          # the room a resting dog takes
const GOPHER_COATS := {"plain_gopher": "#a58660", "brown_gopher": "#7b5233", "spotted_gopher": "#b8946a",
	"striped_gopher": "#8a6540", "golden_gopher": "#e8b830"}
const MAX_DOGS := 6
const DOG_COATS := {"indie_dog": "#b98a55", "brown_dog": "#6e4a2c", "spotted_dog": "#e8dcc4", "black_lab": "#24211f",
	"golden_retriever": "#e0a83a"}
const FLOWER_COLOURS := [Color("#d6304a"), Color("#f5c518"), Color("#f7b5c8"), Color("#9b7be0"), Color("#ff8c42")]


## A short text that changes when what's shown would change.
static func signature(kind: String, o: Dictionary) -> String:
	match kind:
		"vehicles":
			var rust := ""   # (their rust shows in their paint)
			for id: String in o.get("inside", {}):
				rust += str(Game.wear.vehicle_level(id))
			return JSON.stringify(o.get("inside", {})) + rust
		"bunches":
			return str(Game.shed.bunches.size())
		"goods":
			return "%d|%d" % [Game.storage.stored.size(), Game.storage.barn_capacity()]
		"gophers", "dogs":
			return JSON.stringify(Game.finds.owned)
	return ""


## The stock as a baked model in the building's own space, standing at `at` (shares of the footprint).
static func build(kind: String, o: Dictionary, fp: Vector2i, at: Array) -> Node3D:
	var root := Node3D.new()
	var p := Vector3(float(at[0]) * fp.x, 0, float(at[1]) * fp.y)
	match kind:
		"vehicles":
			_vehicles(root, o, p, fp)
		"bunches":
			_pots(root, p)
		"goods":
			_goods(root, p)
		"gophers":
			_gophers(root, o, fp)
		"dogs":
			_dogs(root, o, fp)
	return ModelKit.bake(root)


## Parked inside, nose to the doorway: the shutter is up and the front half of up to two vehicles shows in the
## opening (the back halves are inside the walls). `p` is the middle of the door's threshold.
static func _vehicles(root: Node3D, o: Dictionary, p: Vector3, fp: Vector2i) -> void:
	var inside: Dictionary = o.get("inside", {})
	var shown: Array[String] = []
	for id: String in Game.item_order:
		if shown.size() < MAX_VEHICLES and int(inside.get(id, 0)) > 0:
			shown.append(id)
	# Each keeps its own size (a Combine stands clearly larger than a Tractor); both shrink together only as far as
	# it takes to fit side by side in the doorway.
	var widths := 0.0
	for id in shown:
		widths += float(Builders.vehicle().width_of(Game.item_data(id)))
	var door := DOOR_SHARE * fp.x
	var fit := minf(VEHICLE_SCALE, door * DOOR_FILL / maxf(widths, 0.01))
	var left := -widths * fit / 2.0
	for n in shown.size():
		var it := Game.item_data(shown[n])
		var car: Node3D = Builders.vehicle().build(it, false, false, Game.wear.vehicle_level(str(shown[n])))
		var pivot := Node3D.new()
		pivot.rotation.y = -PI / 2.0                       # the model faces +x; the doorway faces +z
		pivot.scale = Vector3.ONE * fit
		car.position = -VehicleModel.middle_of(it)          # turn about the vehicle's middle
		pivot.add_child(car)
		var w: float = Builders.vehicle().width_of(it) * fit
		pivot.position = Vector3(p.x + left + w / 2.0, 0, p.z - VEHICLE_SETBACK)
		left += w
		root.add_child(pivot)


## Terracotta pots of the bunches held, in a cluster by the door; the colours are the flowers kept.
static func _pots(root: Node3D, p: Vector3) -> void:
	var held: Array = Game.shed.bunches
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in mini(held.size(), MAX_POTS):
		var c := p + Vector3((k % 4) * 0.13 - 0.2, 0, int(k / 4.0) * 0.12 - 0.05)
		ModelKit.cylinder(root, c, 0.045, 0.07, ModelKit.paint(Color("#b5653a")), 0.06, 10)
		var col: Color = FLOWER_COLOURS[hash(str(held[k])) % FLOWER_COLOURS.size()]
		for f in 3:
			var a := TAU * f / 3.0 + k
			ModelKit.ball(root, c + Vector3(cos(a) * 0.025, 0.1 + rng.randf() * 0.03, sin(a) * 0.025), 0.026,
				ModelKit.paint(col, 0.2))


## Crates and sacks stacked by the wall: more the fuller the storage.
static func _goods(root: Node3D, p: Vector3) -> void:
	var share := float(Game.storage.stored.size()) / maxf(Game.storage.barn_capacity(), 1.0)
	var n := mini(MAX_GOODS, int(ceil(share * MAX_GOODS)))
	for k in n:
		var c := p + Vector3((k % 3) * 0.17, int(k / 6.0) * 0.1, (int(k / 3.0) % 2) * 0.14)
		if k % 3 == 1:
			ModelKit.ball(root, c + Vector3(0.07, 0.05, 0), 0.075, ModelKit.paint(Color("#cdb88a")), Vector3(1, 0.75, 0.8))
		else:
			ModelKit.box(root, c, c + Vector3(0.14, 0.1, 0.12), ModelKit.surface(BuildingSpec.WOOD, "boards", 0.2))


## Where `n` things of this radius stand in the building's yard (SpaceFit: inside its edge, clear of the building
## and of each other, smaller when crowded): {"size", "spots"}.
static func _in_yard(o: Dictionary, fp: Vector2i, n: int, radius: float) -> Dictionary:
	var radii: Array[float] = []
	radii.resize(n)
	radii.fill(radius)
	var taken := BuildingSpec.taken(BuildingSpec.spec(str(o.get("id", "")), Game.level_of(o)), fp)
	return SpaceFit.pack(SpaceFit.yard_room(fp), taken, radii, int(o.get("uid", 0)))


## Burrows over the yard, more as the home grows (one tier more, one mound more), a gopher sat in
## each as many as are owned: each different kind among them (the commonest first), in its own coat.
static func _gophers(root: Node3D, o: Dictionary, fp: Vector2i) -> void:
	var mounds := mini(MAX_MOUNDS, 2 + Game.finds.tier("gopher"))
	var owned := {}
	for k: Dictionary in Game.finds.families.get("gopher", {}).get("kinds", []):
		owned[str(k["id"])] = Game.finds.count(str(k["id"]))
	var who := BuildingFill.pick_kinds(owned, mini(Game.finds.total("gopher"), mounds), 99)
	var fit := _in_yard(o, fp, mounds, MOUND_RADIUS)
	var size := float(fit["size"])
	var spots: Array = fit["spots"]
	for m in spots.size():
		var here: Vector2 = spots[m]
		var at := Vector3(here.x, 0, here.y)
		ModelKit.ball(root, at, MOUND_HEAP * size, ModelKit.paint(Color("#6e4c33")), Vector3(1.0, 0.34, 1.0))
		ModelKit.ball(root, at + Vector3(0, 0.02, 0), MOUND_HEAP * 0.5 * size, ModelKit.paint(Color("#2e1f14")),
			Vector3(1.0, 0.25, 1.0))
		if m >= who.size():
			continue
		# The gopher itself sat in its hole, each turned a little its own way (still, by the owner's word); the
		# few-balls stand-in bobs there only where its file is missing.
		var real := GopherPops.figure(who[m], GARDEN_GOPHER * size)
		if real != null:
			real.position = at
			real.rotation.y = GopherPops.FACING + (m % 3 - 1) * GOPHER_TURN
			root.add_child(real)
		else:
			var gopher := _gopher(who[m])
			gopher.scale = Vector3.ONE * size
			DecorMotion.orbit(root, at + Vector3(0, 0.02, 0), gopher,
				{"speed": 0.0, "bob": 0.03, "bob_rate": 0.9 + 0.17 * (m % 4), "phase": m * 1.3})


## Dogs resting in the yard, as many as are owned (the commonest kinds first, up to six), each in its own coat.
static func _dogs(root: Node3D, o: Dictionary, fp: Vector2i) -> void:
	var owned := {}
	for k: Dictionary in Game.finds.families.get("dog", {}).get("kinds", []):
		owned[str(k["id"])] = Game.finds.count(str(k["id"]))
	var who := BuildingFill.pick_kinds(owned, mini(Game.finds.total("dog"), MAX_DOGS), 99)
	var fit := _in_yard(o, fp, who.size(), DOG_RADIUS)
	var spots: Array = fit["spots"]
	for m in spots.size():
		var here: Vector2 = spots[m]
		var dog := _dog(who[m])
		dog.scale = Vector3.ONE * float(fit["size"])
		DecorMotion.orbit(root, Vector3(here.x, 0, here.y), dog, {"speed": 0.0, "bob": 0.012,
			"bob_rate": 0.7 + 0.13 * (m % 4), "phase": m * 1.7})


## One dog lying down: body, head, snout, floppy ears, a tail; a lab and a golden are larger, a spotted one has patches.
static func _dog(kind_id: String) -> Node3D:
	var part := Node3D.new()
	var coat := Color(DOG_COATS.get(kind_id, "#b98a55"))
	var mat := ModelKit.paint(coat, 0.2)
	var big := 1.15 if kind_id in ["black_lab", "golden_retriever"] else 1.0
	ModelKit.ball(part, Vector3(0, 0.07 * big, 0), 0.07 * big, mat, Vector3(1.5, 0.85, 0.9))
	ModelKit.ball(part, Vector3(0.09 * big, 0.115 * big, 0), 0.05 * big, mat)
	ModelKit.ball(part, Vector3(0.14 * big, 0.105 * big, 0), 0.026 * big, ModelKit.paint(coat.lightened(0.15), 0.2))
	ModelKit.ball(part, Vector3(0.162 * big, 0.11 * big, 0), 0.009, ModelKit.paint(Color("#16100a")))
	for side in [-1.0, 1.0]:
		var ear := ModelKit.paint(coat.darkened(0.25), 0.2)
		ModelKit.ball(part, Vector3(0.085 * big, 0.125 * big, side * 0.04 * big), 0.022, ear, Vector3(0.7, 1.2, 0.5))
	ModelKit.ball(part, Vector3(-0.11 * big, 0.085 * big, 0), 0.02, mat, Vector3(1.8, 0.6, 0.6))
	if kind_id == "spotted_dog":
		ModelKit.ball(part, Vector3(0.0, 0.1, 0.03), 0.028, ModelKit.paint(Color("#3b2f28")), Vector3(1.2, 0.5, 1))
		ModelKit.ball(part, Vector3(0.09, 0.13, -0.03), 0.02, ModelKit.paint(Color("#3b2f28")))
	return part


## One gopher, head and shoulders up out of its burrow: coat by kind, ears, nose, eyes, buck teeth.
static func _gopher(kind_id: String) -> Node3D:
	var part := Node3D.new()
	var coat := Color(GOPHER_COATS.get(kind_id, "#a58660"))
	var mat := ModelKit.paint(coat, 0.15)
	ModelKit.ball(part, Vector3(0, 0.07, 0), 0.07, mat, Vector3(1.0, 1.15, 0.95))
	ModelKit.ball(part, Vector3(0, 0.14, 0.03), 0.052, mat)
	for side in [-1.0, 1.0]:
		ModelKit.ball(part, Vector3(side * 0.04, 0.185, 0.0), 0.018, mat)
		ModelKit.ball(part, Vector3(side * 0.022, 0.15, 0.075), 0.01, ModelKit.paint(Color("#16100a")))
	ModelKit.ball(part, Vector3(0, 0.133, 0.08), 0.012, ModelKit.paint(Color("#3a2418")))
	ModelKit.box(part, Vector3(-0.008, 0.108, 0.075), Vector3(0.008, 0.125, 0.085), ModelKit.paint(Color("#f6f0e0")))
	match kind_id:
		"spotted_gopher":
			ModelKit.ball(part, Vector3(0.03, 0.1, 0.04), 0.02, ModelKit.paint(Color("#f1e4c8")))
			ModelKit.ball(part, Vector3(-0.035, 0.06, 0.04), 0.018, ModelKit.paint(Color("#f1e4c8")))
		"striped_gopher":
			for k in 3:
				ModelKit.box(part, Vector3(-0.06 + k * 0.045, 0.02, 0.03), Vector3(-0.05 + k * 0.045, 0.125, 0.075),
					ModelKit.paint(Color("#4d3320")))
		"golden_gopher":
			ModelKit.ball(part, Vector3(0, 0.205, 0.03), 0.02, ModelKit.paint(Color("#ffe27a"), 0.6), Vector3(1, 0.5, 1))
	return part

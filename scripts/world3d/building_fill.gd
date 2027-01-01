class_name BuildingFill
extends Node3D
## How full a building is and how close to ready, shown on the building itself, as FarmVille did it (not
## with a number): some of the animals living there are out in its yard, more as it fills; what they make
## piles up by the door as collection nears (eggs in a basket, milk churns, wool bales, honey jars...); an
## orchard shows the very trees it holds, fruiting when they're ready. When you collect, the doors swing
## open, the produce pops off and the animals start.
##
## Lives under a building's model (the footprint's back corner is its origin), so it turns with it. What
## to show comes from the building's description (data/building_models.json "fill").

## Trees of an orchard stand in `plants` that did not before (Objects3D shows their crowns as the level draws them).
signal planted(plants: Node3D, uid: int)

const COMPANY_TURN := -0.6   # how a vehicle of a store's company is turned where it stands, in radians
const SWIM_WITHIN := 0.9     # an animal this far out from a pond's middle (1: its shore) or less is on the water
const SPOT := &"home_spot"   # meta: where an animal in a yard stands at home (its offsets are from there)
const ROOST_SHORE := 1.2     # where a pond's birds sleep at night: this far out from its middle (1: its shore)..
const ROOST_IN_YARD := 0.2   # ..and at least this far in from the edge of their home's plot
const WAKE_EVERY := 0.35     # seconds between the looks at who leaves a ring on the water (each in its turn)..
const WAKE_TURNS := 6        # ..one swimmer in this many at each look (a ring every two seconds: at one a second
							# each swimmer sat in a ring that never left)
const FLAP_SPLASH := 1.2     # the rings where a swimmer's wings strike the water, of a tap's splash
const WAKE := Vector3(0.16, 0.5, 2.2)   # a swimmer's ring: tiles across at first and at last, and the seconds it lasts
const HEARD_FULL := 0.2     # its wood is heard in full this near the screen's middle (shares of the screen)..
const HEARD_LEAST := 0.6   # ..and not at all this far from it
const KEEP_EVERY := 0.12     # seconds between two looks at a home's doors and who is in
const KEEP_SPREAD := 0.618   # ..begun this far apart from one home to the next, of KEEP_EVERY: not all in one frame
const OFFSCREEN_STRIDE := 6      # a yard out of sight thinks one frame in this many
const LOD_MID_PPU := 64.0     # screen pixels per world unit below which only half the yard's animals are drawn
const LOD_FAR_PPU := 40.0     # ...and below which only a few are (a cow is then a speck)
const LOD_MID_SHOWN := 0.6    # (the share of them drawn in between)
const LOD_FAR_SHOWN := 3
const PETALS := "grove_petals"   # not-ui: the parts of a model that lie under its trees..
const FALLEN := "grove_leaves"   # not-ui
const LITTER_DEEP := 0.018    # ..and sink this far to be wholly under the grass (tiles)
const LOD_MARGIN := 1.12      # hysteresis: zooming back in must pass the line by this much
const SHOWN_FIRST := 5        # the most animals out in the yard of a building's first size...
const SHOWN_BIGGEST := 10     # ...and of its biggest, in between by size (fewer if they do not fit the yard)
const BODY_REACH := 0.65      # an animal's ground space: radius against its body length (heads and tails overhang)
const MAX_KINDS := 5          # the most different kinds a home shows (FarmVille showed up to five)
const CROWD_FULL_DETAIL := 6.0   # members in one orchard or garden built at full detail; more share that budget
const FILE_REACH := 0.3      # an animal made as a file: radius against its whole length (nose to tail)
const WANDER := 0.1           # tiles a resident strays from its place
const LODGE_INSET := 0.1      # a duck asleep in a lodge sits this far in from its walls, its rows this far apart..
const LODGE_ROW := 0.1   # (both rows on the duck house's porch, in front of the house)
const LODGE_RAMP_SLACK := 0.04   # ..and one this far off its ramp's edge is still on it
const DOOR_OPEN := 1.75       # radians a door swings open
const DOOR_HOLD := 1.2        # seconds it stays open
const KNOCK := 0.7   # how much wider its doors swing when it is tapped (radians)
const DOOR_DAY := 1.4         # radians a home's doors stand open by day (shut at night: owner, 15 Dec)
const DOOR_EASE := 0.9        # seconds they take to open in the morning or shut at dusk
const PEEKING := false        # whether full homes show heads at their windows
const SLEEP_HIGH := 0.42      # where a home's "z z z" rises from at night: its door, this high (tiles)..
const SLEEP_OUT := 0.3        # ..and this far out in front of it: a "z z z" faces the camera, so as the z's rise
                              # they lean back toward the wall, which hid them when they started at the door
const PRODUCE_STEPS := 6      # piles grow in this many steps as collection nears
const PRODUCE_SCALE := 1.5    # and are drawn this much bigger than life: they must read from across the farm
const PRODUCE_GOODS := {"honey": "pots", "milk": "cans"}   # what a pile is called and the good it is (GoodsKit)
const PRODUCE_SPOTS: Array[Vector3] = [Vector3(-0.08, 0, 0), Vector3(0.08, 0, 0), Vector3(0.0, 0, 0.13)]
const PRODUCE_ROOM := Vector2(0.15, 0.17)
const DOOR_STEP := 0.1        # tiles before a home's door where an animal going in from the rain is last seen
const PEEKERS := 4            # the most animals looking out of a home's windows at once
const PEEK_OUT := 0.1         # tiles a head sticks out past the wall
const PEEK_POP := 0.45        # seconds a head takes to pop up
const PEEK_NOD := 2.6         # seconds a head takes to nod once and back
const ANIMAL_SMALLEST := 0.85 # animals in a yard are drawn hardly smaller to fit more (SpaceFit.pack): fewer instead
const PEEK_FILL := 1.1        # the most of a window a file-made animal's head may fill (bigger: none looks out)..
const PEEK_LEAST := 0.6       # ..and the least of its own size it is drawn at to fit (smaller: none looks out)
const PEEK_SNOUT := 0.1       # ..its nose this share of the window past PEEK_OUT
const COAT_FORMAT := Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
const HEAD_SHARE := 0.3       # an animal's head: the front share of its length..
const HEAD_ABOVE := 0.45      # ..above this share of its height
const BIRD_HEAD_SHARE := 0.45  # a bird's head: the front share of its length..
const BIRD_HEAD_ABOVE := 0.62  # ..above this share of its height
const FULL_FLAG := Color("#d8402f")   # the pennant a full home flies
const PLANT_KINDS := ["tree", "bloom"]   # what grows in a garden-like building (shown by _show_plants)
const TREE_FILL := 0.9            # an orchard tree's size against the space between rows: a row's crowns run together
# in one band, and the row behind shows over it
const ORCHARD_SMALLEST := 0.6    # an orchard tree is drawn between these sizes (against a lone tree at 1.0)
const ORCHARD_BIGGEST := 0.85     # (no bigger, or the crown reaches out of the field's border)
const ORCHARD_GAP_MOST := 0.7    # an orchard's rows, and the trees along one, stand no further apart than this (tiles)
const ROW_LEAST := 2            # an orchard row ends early for the next kind only with this many in each
const ORCHARD_ROW_LONG := 1.25   # an orchard has this many times more trees along a row than rows
const ORCHARD_VARIANTS := 2      # looks of each kind in an orchard (turned and sized: no clones)
const PLANT_BUDGET_MS := 12      # an orchard builds new kinds of tree for at most this long a frame
const TREE_CROWN := 0.3           # the crown radius an orchard tree is sized for; wider crowned kinds are drawn smaller
const FEED_CHECK_MSEC := 5000    # between looks at whether a home is hungry
const EMPTY_DRESS := 0.12        # an empty yard's things (a trough, hay, a feed pan) are this big, in tiles
const EMPTY_TUFTS := 6            # and this many tufts of grass grow in it
const BLOOM_SIZE := 0.95          # a bloom in a Bloom Garden, against one on its own tile (1.6): a bed of them

static var planting := 0          # orchards still standing their trees, over frames
static var _head_meshes := {}  # animal id -> its head cut from its file (_head_mesh), or null

## The trees that stand here: by what (its company, its orchard, its wood) -> rows of {"at" (its foot, in the plot),
## "top", "it" (its item)} (TreeLife: whose leaves fall).
var crowns := {}
var uid := -1
var residents: Array[Animal3D] = []
var in_sight := false           # the camera sees its yard
var near := true:               # among the homes nearest the middle of the screen, and may begin a show (YardTurns)
	set(now):
		if now != near:
			near = now
			for a in residents:
				a.calm = not now
var may_show := true            # it may begin a new show (a home of wild ones)
var _kept := 0.0                # seconds to the next look at its doors (KEEP_EVERY)
var _life: YardLife              # who strolls where
var _roof: RoofPerch             # who sits on the roof
var _idle_hidden := 0.0   # seconds since the residents hidden by the zoom last thought

var _id := ""
var _calls: HomeCalls          # its animals heard now and then (HomeCalls)
var _events: HomeEvents        # its rare moments (a mother leading her young: HomeEvents), or null
var _spots: Array = []         # where its animals stand at home (the yard's open ground), as last stood
var _fp := Vector2i.ONE
var _spec := {}
var _who := ""                # who's inside, as last shown
var _who_peeking := ""
var _indoors := 0             # residents gone in (from the rain, or for the night), as last counted
var _night_doors := -1        # whether its doors were last set shut (1), open (0), or not yet (-1)
var _stage := ""              # how near ready, as last shown
var _produce: Node3D
var _peekers: Node3D           # heads looking out of the windows while the home is full
var _trough: Node3D            # the feed trough of a home that eats: full when fed, bare when hungry
var _feed := -2                # what the trough shows: -2 not asked yet, -1 eats nothing, 0 hungry, 1 fed
var _trough_feed := -2         # the feed state the trough was last built for
var _feed_msec := 0            # when that was last asked
var _empty_dress: Node3D       # what an empty yard holds instead of animals (a trough, hay, a feed pan, tufts)
var _windows: Array = []
var _flag: Node3D             # flown while the building is full
var _litter: Array = []       # the blossom and the leaves under its own trees (_turn_litter)..
var _littered := -1.0         # ..and the autumn they show
var _lod := -1                # 0 all, 1 half, 2 a few: how much of the yard is drawn at this zoom (-1: not set yet)
var _idle := 0.0               # time not yet given to the residents' minds
var _stock: Node3D               # a Garage's parked vehicles, a shed's pots, a barn's goods
var _stock_sig := ""
var _trees: Array[MultiMeshInstance3D] = []   # an orchard's trees, a batch for each look of a kind
var _planting := false
var _to_plant: Array[Callable] = []   # what still has to be stood of an orchard, a kind at a time, or of a wood
var _plant_stand := {}
var _plants_are_trees := false   # the plants are trees (planted once; their fruit grows by the clock)
var _plants_cycle: Array = []    # [when the cycle began, how long it lasts]: what the trees' fruit was last told
var _plant_detail := 1.0
var _plant_into: Node3D
var _wood: Node3D               # the trees round a Zoo
var _zoo: ZooLife               # ..and how its animals take turns (null for any other home)
var _plant_rng: RandomNumberGenerator
var _plants: Node3D               # the trees or blooms growing in an Orchard or Bloom Garden
var _doors: Array[Node3D] = []
var _own_ready := false        # the model has its own ready part (`when_fill_*`): no pile of produce beside it
var _company_look := -1        # the look the yard's company was last shown for (a store that keeps company)
var _props: Node3D             # ..and what of it stands still: its trees, its vehicle
var _water := {}               # the pond its animals swim on, here: {"at": its middle, "reach": its half sizes}
var _paths: PondPaths          # that pond's places: its open water, its bridge (null without a pond)
var _manor: PoultryLife        # a Poultry Farm's birds (null anywhere else)
var _lodgers: DuckLodge       # ..and the ducks in its rooms (null without one)
var _lodge := {}               # its duck lodge (BuildingSpec.lodge_of), {} for a home without one
var _rings: WaterRings         # where its swimmers' rings go (Objects3D's)
var _wake_in := 0.0
var _wake_turn := 0


## The fill layer for building `o`, under its model `model` (which holds its doors).
static func create(o: Dictionary, model: Node3D) -> BuildingFill:
	var f := BuildingFill.new()
	f.uid = int(o.get("uid", 0))   # (a model shown outside a farm, a shop card's, has none)
	f._kept = fposmod(f.uid * KEEP_SPREAD, 1.0) * KEEP_EVERY
	f._id = str(o["id"])
	f._fp = Game.footprint(f._id)
	f._spec = BuildingSpec.spec(f._id, Game.look_level(o))
	f._lodge = BuildingSpec.lodge_of(f._spec, f._fp)
	f._own_ready = model.find_child(AssetRegistry.STATE + "fill_1", true, false) != null   # not-ui (a part's name)
	for c in model.get_children():
		if c.has_meta(BuildingSpec.WINDOWS):
			f._windows = c.get_meta(BuildingSpec.WINDOWS)
		if c.has_meta(BuildingSpec.DOOR):
			f._doors.append(c)
			c.set_meta("rest_y", (c as Node3D).position.y)
	f._roof = RoofPerch.of(f, f._id, Game.look_level(o))
	f._zoo = ZooLife.of(f, model)
	f._litter = [model.find_child(PETALS, true, false), model.find_child(FALLEN, true, false)]
	f._lodgers = DuckLodge.in_yard(f)
	f._manor = PoultryLife.in_yard(f)
	f._calls = HomeCalls.of(f.uid)
	f.refresh(o)
	f._plant_wood()
	return f


## Where the yard's animals keep off (BuildingSpec.taken): the building's block grown by the stone footing its
## walls stand on (BuildingSpec.FOOT_OUT), which the block leaves out, so no animal's feet stand in it. (A
## building on stilts has none: there is room round its legs.)
static func kept_clear(s: Dictionary, fp: Vector2i) -> Array[Rect2]:
	var out := BuildingSpec.taken(s, fp)
	var body: Dictionary = s["body"]
	var stilts := (s.get("features", []) as Array).any(func(f: Dictionary) -> bool: return f.get("type") == "stilts")
	if not out.is_empty() and float(body.get("w", 0.7)) > 0.0 and not stilts:
		out[0] = out[0].grow(BuildingSpec.FOOT_OUT)
	var bridge := PondPaths.bridge_room(BuildingSpec.pond_of(s), fp)   # (no duck stands at home on the bridge)
	if bridge.has_area():
		out.append(bridge)
	return out


## Whether a building shows anything of what's inside it.
static func shows(o: Dictionary) -> bool:
	# (a home, or a store that shows its stock and keeps company in its yard: the Barn is its own kind)
	if Game.under_construction(o) or not Game.is_building_item(str(o["id"])):
		return false
	var def := Game.catalog.get_def(str(o["id"]))
	# Homes for named animals, or gardens for a kind (trees in an Orchard, blooms in a Bloom Garden).
	if not def is BuildingDef:
		return false
	return (not (def as BuildingDef).holds().is_empty()
		or str((def as BuildingDef).data.get("holds_kind", "")) in PLANT_KINDS
		or BuildingSpec.fill_of(str(o["id"]), Game.look_level(o)).has("stock"))


## Brings what's shown up to date: who's in, how near ready. Rebuilds only what changed.
func refresh(o: Dictionary) -> void:
	var inside: Dictionary = o.get("inside", {})
	var share := ready_share(o)
	var step := int(floor(share * PRODUCE_STEPS))
	var who := "%d|%d" % [inside.hash(), Game.capacity(o)]   # (who's in, as a number: asked every second)
	# Hunger shown in the yard (our own touch): a feed trough, full while the animals are fed and empty when they
	# are hungry. Asked every few seconds (it turns on feed bought and on time passing), not at every look.
	var now := Time.get_ticks_msec()
	if _feed < -1 or now - _feed_msec >= FEED_CHECK_MSEC:
		# (each home on its own beat, by its uid: sixty homes asked in the same frame was a hitch every five seconds)
		_feed_msec = now if _feed >= -1 else now - posmod(uid * 977, FEED_CHECK_MSEC)
		_feed = -1 if not Game.feeds.is_feedable(o) else (0 if Game.feeds.is_hungry(o) else 1)
	var stage := "%d|%s|%d" % [step, Game.is_ready(o), _feed]
	var fill: Dictionary = _spec.get("fill", {})
	if fill.has("stock"):
		_show_stock(str(fill["stock"]), fill.get("at", [0.5, 0.95]), o)
		_show_company(fill.get("company", []), o)
		return
	if who == _who and stage == _stage and who == _who_peeking:
		return   # nothing it shows has changed since the last look (nearly every look: this is asked each second)
	if _zoo != null:   # (its own rooms and wood: no yard of animals, trough or pile)
		if who != _who:
			_zoo.live_here(inside)
			_show_flag(Game.capacity(o) > 0 and Game.inside_total(o) >= Game.capacity(o))
		_who = who
		_stage = stage
		_who_peeking = who
		return
	if fill.has("plants"):
		# Trees and blooms are planted once: a tree's fruit grows on it and a bloom's heads open by the clock
		# (Objects3D.ripen), started over when the orchard or garden is harvested.
		if who != _who:
			_show_plants(o, int(fill["plants"]))
		_ripen_plants(o)
	elif who != _who:
		_show_residents(o, _lodgers.share(inside, Game.capacity(o)) if _lodgers != null else inside)
		_dress_empty_yard(Game.inside_total(o) == 0)
	if stage != _stage and not _own_ready:
		_show_produce(str(fill.get("produce", "")), step, fill.get("at", [0.78, 0.9]), o)
	if not fill.has("plants") and (_feed != _trough_feed or who != _who):
		_show_trough()   # (only when fed or hungry turned, or who lives here did)
	if stage != _stage or who != _who:
		var due: bool = Game.is_ready(o)
		for a in residents:
			if a.behaviour != null:
				a.behaviour.ready = due   # (ready to collect: they call now and then)
	_who = who
	_stage = stage
	var full := Game.capacity(o) > 0 and Game.inside_total(o) >= Game.capacity(o) and not fill.has("plants")
	_show_flag(full)
	if who != _who_peeking:
		_who_peeking = who
		_show_peekers(inside)   # (whoever lives here looks out of its windows, full or not)


## How near the building is to ready, 0..1 (0 when empty: nothing is being made).
static func ready_share(o: Dictionary) -> float:
	if Game.inside_total(o) == 0:
		return 0.0
	return clampf(1.0 - float(Game.seconds_until_ready(o)) / maxf(Game.cycle_of(o), 1.0), 0.0, 1.0)


## The most animals a building shows out in its yard at its size.
static func shown_cap(level: int, max_level: int) -> int:
	var along := float(level - 1) / maxf(max_level - 1, 1.0)
	return int(round(lerpf(SHOWN_FIRST, SHOWN_BIGGEST, clampf(along, 0.0, 1.0))))


## `n` of what's inside, the rarest first (a higher unlock level, then a dearer price, is a rarer animal). Kinds
## as rare as each other take turns, so a yard shows a mix and not all of one.
static func rarest(inside: Dictionary, n: int) -> Array[String]:
	var kinds: Array = inside.keys().filter(func(id: String) -> bool: return int(inside[id]) > 0)
	kinds.sort_custom(func(a: String, b: String) -> bool:
		var ia := Game.item_data(a)
		var ib := Game.item_data(b)
		var la := int(ia.get("unlock_level", 1))
		var lb := int(ib.get("unlock_level", 1))
		if la != lb:
			return la > lb
		var ca := int(ia.get("cost", 0))
		var cb := int(ib.get("cost", 0))
		return ca > cb or ca == cb and a < b)
	var out: Array[String] = []
	var i := 0
	while i < kinds.size() and out.size() < n:
		var tier := int(Game.item_data(kinds[i]).get("unlock_level", 1))
		var same: Array = []
		while i < kinds.size() and int(Game.item_data(kinds[i]).get("unlock_level", 1)) == tier:
			same.append(kinds[i])
			i += 1
		var round_no := 0
		while out.size() < n:
			var gave := false
			for id: String in same:
				if int(inside[id]) > round_no and out.size() < n:
					out.append(id)
					gave = true
			if not gave:
				break
			round_no += 1
	return out


## How far an animal of this kind reaches from where it stands, in tiles, at full size, as far as the fence
## and walls are concerned.
static func radius_of(it: Dictionary) -> float:
	var length := Animal3D.file_ground(str(it.get("id", ""))).x
	if length > 0.0:
		return length * FILE_REACH + WANDER
	var rig := AnimalRig.of(it)
	var body: Array = rig.values.get("body", [20, 10])
	return float(body[0]) * BODY_REACH * rig.scale * Animal3D.PX + WANDER


## `n` things to show out of what's inside, so that each different kind (the MAX_KINDS commonest) is there at
## least once and the rest are in proportion to how many of each there are. Mixed, not in blocks of a kind.
static func pick_kinds(inside: Dictionary, n: int, max_kinds := MAX_KINDS) -> Array[String]:
	var kinds: Array = inside.keys().filter(func(id: String) -> bool: return int(inside[id]) > 0)
	kinds.sort_custom(func(a: String, b: String) -> bool: return int(inside[a]) > int(inside[b]))
	kinds = kinds.slice(0, max_kinds)
	var out: Array[String] = []
	if kinds.is_empty() or n <= 0:
		return out
	var total := 0
	for id: String in kinds:
		total += int(inside[id])
	var want := {}
	var given := 0
	for id: String in kinds:
		want[id] = maxi(1, int(round(float(inside[id]) / maxf(total, 1.0) * n)))
		given += int(want[id])
	while given > n:  # rounding gave too many: take from whichever has most
		var most: String = kinds[0]
		for id: String in kinds:
			if int(want[id]) > int(want[most]):
				most = id
		if int(want[most]) <= 1:
			break
		want[most] = int(want[most]) - 1
		given -= 1
	while given < n:  # too few: give to whichever is furthest below its share
		var needy: String = kinds[0]
		for id: String in kinds:
			if float(inside[id]) / maxf(float(want[id]), 1.0) > float(inside[needy]) / maxf(float(want[needy]), 1.0):
				needy = id
		want[needy] = int(want[needy]) + 1
		given += 1
	# Dealt out one of each in turn, so kinds are mixed through the list.
	while out.size() < n:
		var dealt := false
		for id: String in kinds:
			if int(want[id]) > 0 and out.size() < n:
				out.append(id)
				want[id] = int(want[id]) - 1
				dealt = true
		if not dealt:
			break
	return out


## The same list with each kind together (in the order each first appears), so a grid reads as rows of one tree.
## `sorted`: the kind there is most of comes first, and kinds of the same number go by name (an orchard: tidy rows).
static func grouped(ids: Array[String], sorted := false) -> Array[String]:
	var order: Array[String] = []
	for id in ids:
		if not order.has(id):
			order.append(id)
	if sorted:
		order.sort_custom(func(a: String, b: String) -> bool:
			return ids.count(a) > ids.count(b) if ids.count(a) != ids.count(b) else a < b)
	var out: Array[String] = []
	for id in order:
		for other in ids:
			if other == id:
				out.append(id)
	return out


func _show_residents(o: Dictionary, inside: Dictionary = o.get("inside", {})) -> void:
	if _manor != null:   # (a Poultry Farm's birds have places and rounds of their own)
		_manor.stand(inside)
		events()
		return
	var cap := mini(shown_cap(Game.level_of(o), Game.max_level(_id)), int(Quality.value("yard_most")))
	var picks := rarest(inside, cap)
	picks.sort_custom(func(a: String, b: String) -> bool:   # (grown ones first: the door and the best places)
		return int(AnimalRig.of(item_of(a)).young) < int(AnimalRig.of(item_of(b)).young))
	var over := picks.size()   # how many of the first can look out of a home's doorway or over a stall's lower leaf
	if not feature("stall_doors").is_empty():
		var tall := picks.filter(func(id: String) -> bool: return height_of(id) >= _leaf() + YardLife.LOOKS_OVER)
		over = tall.size()
		picks = tall + picks.filter(func(id: String) -> bool: return not tall.has(id))
	if not BuildingSpec.pond_of(_spec).is_empty():   # (a pond's birds: spread over its water and bank, their own ways)
		var radii: Array[float] = []
		for id in picks:
			radii.append(radius_of(item_of(id)))
		var fit := SpaceFit.pack(SpaceFit.yard_room(_fp), blocked(), radii, uid, ANIMAL_SMALLEST)
		_stand_residents(picks, fit["spots"], float(fit["size"]))
		_life = YardLife.new(self, uid)
		_life.call_by_hour(true)
		return
	var sizes: Array[Vector2] = []
	for id in picks:
		sizes.append(size_of(id))
	var plan := YardLife.crowd(_spec, _fp, sizes, uid, over)
	var posts: Array[Dictionary] = plan["posts"]
	_life = YardLife.new(self, uid)
	_life.set_places(plan["places"])
	var stood: Array[Dictionary] = plan["stood"]
	_stand_residents(picks.slice(posts.size()), stood.map(func(spot: Dictionary) -> Vector2: return spot["at"]), 1.0)
	for k in residents.size():
		YardLife.give(residents[k], stood[k])
		residents[k].behaviour.walk_ok = _life.step_ok.bind(residents[k])
		residents[k].heading = stood[k]["face"]
		residents[k].behaviour.settle()
	for k in mini(posts.size(), picks.size()):
		_post(picks[k], posts[k], k)
	_life.call_by_hour(true)
	_find_mothers()


## How long an animal is on the farm, nose to tail, and how wide, in tiles.
static func size_of(id: String) -> Vector2:
	var body := Animal3D.file_ground(id)
	return body * ScaleGuide.animal_scale(id) if body.x > 0.0 else Vector2(2.0, 1.0) * radius_of(item_of(id))


## ..and how tall.
static func height_of(id: String) -> float:
	return Animal3D.file_height(id) * ScaleGuide.animal_scale(id)


## How high the lower leaf of its stalls stands above their floor.
func _leaf() -> float:
	return float(feature("stall_doors").get("h", BuildingSpec.STALL_TALL)) * BuildingSpec.STALL_LEAF


## What its animals keep off: the building, its troughs and what stands in the yard.
func blocked() -> Array[Rect2]:
	return kept_clear(_spec, _fp)


## One standing in the home's own doorway, or looking out over a stall's lower leaf.
func _post(id: String, post: Dictionary, k: int) -> void:
	var mind := AnimalBehaviour.new(AnimalRig.of(item_of(id)), uid * 57 + k * 31, Vector2.ZERO)
	var at: Vector3 = post["at"]
	var a := Animal3D.create(item_of(id), mind, at, 1.0)
	if post["stall"]:
		at.z -= Animal3D.chest_of(id, _leaf() / a.drawn_size()) * a.drawn_size() + YardLife.STALL_BACK
	elif not post.has("table"):
		at.z += a.length() * YardLife.OUT_OF_DOOR
	if not post.has("table"):   # (a goat up on its table stays there, and sleeps on it)
		mind.shelter_at = IsoProjection.grid_of(Vector3(0, 0, -a.length() * YardLife.BACK_IN))
		mind.indoors = AnimalBehaviour.night
	a.home = at
	mind.face = YardLife.TOWARD
	if post.has("table"):
		mind.face = Animal3D.REST_LEFT if k % 2 == 0 else Animal3D.REST_RIGHT
		mind.lounges = true   # (owner, 23 Dec: "they can sit there also")
	a.heading = mind.face
	mind.posted = true
	add_child(a)
	a.set_meta(SPOT, Vector2(at.x, at.z))
	a.update(0.0)
	if post.has("table") and k % 2 == 1:   # (one of the two is lying down already)
		mind.lounge()
	a.housed = true
	residents.push_front(a)   # (the last to go when only some are drawn, from far off)


## `a` has the place `spot` of the yard (YardLife.places) from now on, and walks there.
func rehome(a: Animal3D, spot: Dictionary) -> void:
	var to: Vector2 = spot["at"]
	var from := Vector3(a.home.x, 0, a.home.z)
	a.home = Vector3(to.x, 0, to.y)
	a.set_meta(SPOT, to)
	var mind := a.behaviour
	mind.offset += IsoProjection.grid_of(from - a.home)
	YardLife.give(a, spot)
	mind.shelter_at = _shelter_from(to)
	mind.tour = [Vector2.ZERO] as Array[Vector2]
	mind.go_on()


## The Dog House's dogs (owner's pick A, 17 Dec: the real dogs, standing about): as many of the dogs found
## (Game.finds) as it shows, each kind once before any twice, living in its yard as a home's animals do: they
## wander, look about, sniff the ground, and go in at night.
func _show_dogs() -> void:
	var owned := {}
	for k: Dictionary in Game.finds.families.get("dog", {}).get("kinds", []):
		owned[str(k["id"])] = Game.finds.count(str(k["id"]))
	var who := pick_kinds(owned, mini(Game.finds.total("dog"), BuildingStock.MAX_DOGS), 99)
	var radii: Array[float] = []
	for id in who:
		radii.append(radius_of(item_of(id)))
	var fit := SpaceFit.pack(SpaceFit.yard_room(_fp), kept_clear(_spec, _fp), radii, uid, ANIMAL_SMALLEST)
	_stand_residents(who, fit["spots"], float(fit["size"]))


## The item a yard's animal of `id` is drawn and minded from: its catalog entry, or for a dog found (Game.finds:
## not in the catalog) its own.
static func item_of(id: String) -> Dictionary:
	var it := Game.item_data(id)
	if not it.is_empty():
		return it
	for k: Dictionary in Game.finds.families.get("dog", {}).get("kinds", []):
		if str(k["id"]) == id:
			return {"id": id, "name": str(k.get("name", id)), "family": "dog", "kind": "animal"}
	return {}


## The company a thriving store keeps in its yard (the Barn, data/building_models.json `fill.company`: our own
## touch): each of the list stands there from the look it names (`from`: for the Barn its VIP level), so a
## grander Barn looks a richer farm. Each stands at its own spot (`at`): an animal lives there as a home's
## does. They are for show: they belong to the Barn, are not counted or collected, and a broken Barn has none.
func _show_company(company: Array, o: Dictionary) -> void:
	if company.is_empty():
		return   # (none: its yard's animals are its own, a Dog House's dogs)
	var look := 0 if company.is_empty() or o.get("broken", false) else Game.look_level(o)
	if look == _company_look:
		return
	_company_look = look
	if _props != null:
		_props.queue_free()
	_props = Node3D.new()
	add_child(_props)
	crowns["company"] = []
	var picks: Array = []
	var spots: Array = []
	for one: Dictionary in company:
		if int(one.get("from", 1)) > look:
			continue
		var it := Game.item_data(str(one["id"]))
		var spot := BuildingSpec.yard_spot(one, _fp.x, _fp.y)
		match str(it.get("kind", "")):
			"animal":
				picks.append(str(one["id"]))
				spots.append(spot)
			"tree":
				var tree := Objects3D.tree_look(str(one["id"]), 0, _props.get_child_count())
				_keep_look(tree)
				tree.position = Vector3(spot.x - 0.5, 0, spot.y - 0.5)   # (a tree's look stands in its own tile)
				_props.add_child(tree)
				var tall := ScaleGuide.height_of(str(one["id"]))
				_note_crowns("company", [Transform3D(Basis.IDENTITY, Vector3(spot.x, 0, spot.y))], tall,
					tall * TreeLife.CROWN_WIDE, it)
			"vehicle":
				var pivot := Node3D.new()
				pivot.position = Vector3(spot.x, 0, spot.y)
				pivot.rotation.y = COMPANY_TURN
				var car: Node3D = Builders.vehicle().build(it)
				car.position = -VehicleModel.middle_of(it)               # (turned about its own middle)
				pivot.add_child(car)
				_props.add_child(pivot)
	_stand_residents(picks, spots, 1.0)
	planted.emit(null, uid)


## Where an animal standing at `at` goes in out of the rain, from there, in the farm grid's px
## (AnimalBehaviour.shelter_at): the step before its home's door, in the middle of the body's front; Vector2.INF
## for a home with no walls (a pond, hives).
func _shelter_from(at: Vector2) -> Vector2:
	var body: Dictionary = _spec.get("body", {})
	var bd := float(body.get("d", 0.0)) * _fp.y
	if bd <= 0.0 or float(body.get("w", 0.0)) <= 0.0:
		return Vector2.INF
	var c: Array = body.get("at", [0.5, 0.42])
	var way := Vector2(float(c[0]) * _fp.x, float(c[1]) * _fp.y + bd / 2.0 + DOOR_STEP) - at
	return IsoProjection.grid_of(Vector3(way.x, 0, way.y))


## The way in for one whose place is at `at` (its AnimalBehaviour.shelter_at).
func way_in(at: Vector2) -> Vector2:
	return _shelter_from(at)


## YardLife's answers for what else moves its animals (RoofPerch, HomeEvents).
func free_place(who: Animal3D, spot: Dictionary) -> Dictionary:
	return _life.free_place(who, spot) if _life != null else spot


func way_clear(who: Animal3D, from: Vector2, to: Vector2) -> bool:
	return _life == null or _life.way_clear(who, from, to)


## Makes the look a model from a file shows now the only one it has: its other looks go, and the one shown is
## no longer a state part. (What stands in a building's yard is under the building's own model, whose states
## are switched through everything under it: a tree there would lose its look to the Barn's.)
static func _keep_look(model: Node) -> void:
	for c in model.get_children():
		if not String(c.name).begins_with(AssetRegistry.STATE):
			continue
		if c is Node3D and (c as Node3D).visible:
			c.name = "look"   # not-ui (a part's name)
		else:
			model.remove_child(c)
			c.free()


## Sends its animals away, for the new ones to come.
func clear_residents() -> void:
	if _events != null:
		_events.finish(false)   # (a moment's young go with the animals they followed)
	for a in residents:
		a.queue_free()
	residents.clear()
	_lod = -1  # (the new animals are shown or hidden for the zoom next frame)


## Stands `picks` (animal ids) in the yard, the first of them at each of `spots`, drawn at `size`.
func _stand_residents(picks: Array, spots: Array, size: float) -> void:
	# (Grown ones take the yard's spots first: a young one is never out without its mother, owner 5 Dec, however
	# few spots a yard has.)
	var grown := picks.filter(func(id: String) -> bool: return not AnimalRig.of(item_of(id)).young)
	picks = grown + picks.filter(func(id: String) -> bool: return AnimalRig.of(item_of(id)).young)
	clear_residents()
	_spots = spots.duplicate()
	for k in spots.size():
		var it := item_of(picks[k])
		if it.is_empty():
			continue
		var mind := AnimalBehaviour.new(AnimalRig.of(it), uid * 131 + k * 17,
			Vector2(WANDER * FarmGrid.TILE_W / 2.0, WANDER * FarmGrid.TILE_H / 2.0))
		var at := spots[k] as Vector2
		mind.shelter_at = _shelter_from(at)
		# (In a yard an animal is drawn smaller than at large, ScaleGuide.yard_scale: the building is its home.)
		var a := Animal3D.create(it, mind, Vector3(at.x, 0.0, at.y), size)
		add_child(a)
		a.set_meta(SPOT, at)
		a.update(0.0)
		a.housed = true
		a.calm = not near
		residents.append(a)
	_place_roosts()
	_keep_ways()
	for a in residents:   # (a farm opened at night: its animals are in already, asleep behind their door)
		a.behaviour.indoors = AnimalBehaviour.night and a.behaviour.shelter_at.is_finite() \
			and not a.behaviour.roost_at.is_finite()
	_find_mothers()
	events()


## Each young one in the yard has the nearest grown one of its family there as its mother (owner, 5 Dec): it keeps
## to her side (AnimalBehaviour.mother).
func _find_mothers() -> void:
	for young in residents:
		if young.behaviour == null or not young.rig.young:
			continue
		var best := INF
		for it in residents:
			if it.behaviour == null or it.rig.young or it.rig.family != young.rig.family:
				continue
			var step: Vector2 = (it.get_meta(SPOT) as Vector2) - (young.get_meta(SPOT) as Vector2)
			if step.length() < best:
				best = step.length()
				young.behaviour.mother = it.behaviour
				young.behaviour.mother_from = IsoProjection.grid_of(Vector3(step.x, 0.0, step.y))


## Fed (FarmGrid.object_fed): its animals eat at the trough, and the trough fills now, not at its next look.
func fed() -> void:
	for a in residents:
		if a.behaviour != null:
			a.behaviour.eat()
	_feed = -2   # (asked again at the next refresh)


## An empty home's yard isn't bare dirt: a water trough, a pile of hay, a feed pan and a few tufts of grass stand
## in it, placed by SpaceFit like the animals would be, until the first animal moves in.
func _dress_empty_yard(empty: bool) -> void:
	if _empty_dress != null:
		_empty_dress.queue_free()
		_empty_dress = null
	if not empty:
		return
	_empty_dress = Node3D.new()
	var r := EMPTY_DRESS
	var fit := SpaceFit.pack(SpaceFit.yard_room(_fp), kept_clear(_spec, _fp), [r * 1.6, r, r] as Array[float],
		uid)
	var spots: Array = fit["spots"]
	var wood := Color("#8a5a32")
	if spots.size() > 0:   # the trough, brimming
		var at := Vector3((spots[0] as Vector2).x, 0.0, (spots[0] as Vector2).y)
		ModelKit.tub(_empty_dress, at + Vector3(-r * 1.4, 0, -r * 0.5), at + Vector3(r * 1.4, r * 0.7, r * 0.5), 0.02,
			ModelKit.surface(wood, "boards", 0.2), ModelKit.water())
	if spots.size() > 1:   # a pile of hay
		var at := Vector3((spots[1] as Vector2).x, 0.0, (spots[1] as Vector2).y)
		ModelKit.ball(_empty_dress, at, r, ModelKit.paint(Color("#e2c35a")), Vector3(1.2, 0.6, 1.0))
		ModelKit.ball(_empty_dress, at + Vector3(r * 0.6, 0, r * 0.3), r * 0.6, ModelKit.paint(Color("#d4b24a")),
			Vector3(1.2, 0.5, 1.0))
	if spots.size() > 2:   # a feed pan with grain in it
		var at := Vector3((spots[2] as Vector2).x, 0.0, (spots[2] as Vector2).y)
		ModelKit.cylinder(_empty_dress, at, r * 0.8, r * 0.3, ModelKit.paint(Color("#8a9096"), 0.4), r * 0.9, 12)
		ModelKit.cylinder(_empty_dress, at + Vector3(0, r * 0.3, 0), r * 0.75, 0.005, ModelKit.paint(Color("#d9b24a")),
			-1.0, 12)
	var room := SpaceFit.yard_room(_fp)
	var rng := RandomNumberGenerator.new()
	rng.seed = uid * 31 + 7
	for k in EMPTY_TUFTS:
		var at := Vector3(rng.randf_range(room.position.x, room.end.x), 0.0, rng.randf_range(room.position.y, room.end.y))
		for blade in 3:
			var b := ModelKit.cylinder(_empty_dress, at + Vector3(rng.randf_range(-0.02, 0.02), 0, 0), 0.008,
				rng.randf_range(0.05, 0.09), ModelKit.paint(Color("#5f8a3a").darkened(rng.randf() * 0.2)), 0.001, 4)
			b.rotation = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
	_empty_dress = ModelKit.bake(_empty_dress)   # (a few draws for the lot; bake frees the parts)
	add_child(_empty_dress)


## A full home has animals looking out of its windows (FarmVille's did): a head in up to PEEKERS windows,
## of the commonest kinds inside, popping up and nodding now and then. Nothing when it is not full.
func _show_peekers(inside: Dictionary) -> void:
	if _peekers != null:
		_peekers.queue_free()
		_peekers = null
	if not PEEKING:
		return   # (owner, 16 Dec: heads at the windows go unless they look as good as FarmVille's: off)
	if inside.is_empty() or _windows.is_empty():
		return
	var picks := pick_kinds(inside, mini(PEEKERS, _windows.size()), PEEKERS)
	var holder := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = uid
	var order := range(_windows.size())
	for k in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t: int = order[k]
		order[k] = order[j]
		order[j] = t
	for k in picks.size():
		var it := Game.item_data(picks[k])
		if it.is_empty():
			continue
		var w: Dictionary = _windows[order[k]]
		var head: Node3D
		if AssetRegistry.has_model(picks[k]):
			head = _file_head(picks[k], float(w["size"]))
			if head == null:
				continue   # (its head is bigger than the window: nobody looks out of this one)
		else:
			head = _head(Color.html(str(it.get("color", "#ffffff"))), float(w["size"]))
		head.position = w["at"] as Vector3
		head.scale = Vector3.ZERO
		for part in head.find_children("*", "GeometryInstance3D", true, false) + [head]:  # not-ui
			if part is GeometryInstance3D:   # (a head at a window throws no shadow worth drawing it twice for)
				(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(head)
		var tween := head.create_tween()
		tween.tween_interval(rng.randf_range(0.0, 1.5))
		tween.tween_property(head, "scale", Vector3.ONE, PEEK_POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var nod := head.create_tween().set_loops()
		nod.tween_interval(rng.randf_range(0.5, 2.0))
		nod.tween_property(head, "rotation:x", 0.12, PEEK_NOD / 2.0).set_trans(Tween.TRANS_SINE)
		nod.tween_property(head, "rotation:x", -0.12, PEEK_NOD / 2.0).set_trans(Tween.TRANS_SINE)
	_peekers = holder
	add_child(_peekers)


## The animal's own head at a window, cut from its file, at the animal's own size (as it is in the yard), the nose
## just out past the wall (a little smaller to fit). Null when it has no file or its head is far too big for a
## window of `size`.
static func _file_head(id: String, size: float) -> Node3D:
	var head := _head_mesh(id)
	if head == null:
		return null
	var box := head.get_aabb()
	# Its own size, or a little smaller to fit the window; never so small it looks like a different animal.
	var s := minf(1.0, size * PEEK_FILL / maxf(maxf(box.size.y, box.size.z), 0.001))
	if s < PEEK_LEAST:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = head
	mi.scale = Vector3.ONE * s
	mi.position = Vector3(PEEK_OUT + size * PEEK_SNOUT - box.end.x * s, -box.get_center().y * s, -box.get_center().z * s)
	var root := Node3D.new()
	root.add_child(mi)
	return root


## An animal's head as a mesh of its own: the triangles of its file's front, upper part (HEAD_SHARE, HEAD_ABOVE),
## with their colours and materials; made once a kind and shared. Null when the animal has no file.
static func _head_mesh(id: String) -> ArrayMesh:
	if _head_meshes.has(id):
		return _head_meshes[id]
	var model := AssetRegistry.instance(id) if AssetRegistry.has_model(id) else null
	var mi := Animal3D._first_mesh(model) if model != null else null
	var out: ArrayMesh = null
	if mi != null and mi.mesh != null:
		var all := AnimalBones.box_of(mi)
		var bird := AnimalRig.of(Game.item_data(id)).type == "bird"   # (a bird's head sits high on a breast)
		var front := all.end.x - all.size.x * (BIRD_HEAD_SHARE if bird else HEAD_SHARE)
		var above := all.position.y + all.size.y * (BIRD_HEAD_ABOVE if bird else HEAD_ABOVE)
		out = ArrayMesh.new()
		for k in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(k)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := head_triangles(v, idx, front, above)
			if kept.is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = kept
			arrays[Mesh.ARRAY_BONES] = null     # (a head at a window is still: it follows no bones)
			arrays[Mesh.ARRAY_WEIGHTS] = null
			var coat: int = mi.mesh.surface_get_format(k) & COAT_FORMAT   # (its fine coat's places: kept as they are)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, coat)
			out.surface_set_material(out.get_surface_count() - 1, mi.get_active_material(k))
		if out.get_surface_count() == 0:
			out = null
	if model != null:
		model.free()
	_head_meshes[id] = out
	return out


## The triangles of `idx` (three vertex indices each) whose three corners are all in front of `front` and above
## `up`, in their order. Each corner is judged once (a corner is shared by several triangles) and the kept ones
## are written in place, not appended one by one: the same triangles, about twice as fast (14 heads cut while the
## showcase opens: 29 -> 13 ms of CPU here).
static func head_triangles(v: PackedVector3Array, idx: PackedInt32Array, front: float, up: float) -> PackedInt32Array:
	var near := PackedByteArray()
	near.resize(v.size())
	for k in v.size():
		var p := v[k]
		near[k] = 1 if p.x > front and p.y > up else 0
	var kept := PackedInt32Array()
	kept.resize(idx.size())
	var n := 0
	for t in range(0, idx.size(), 3):
		var a := idx[t]
		var b := idx[t + 1]
		var c := idx[t + 2]
		if near[a] == 1 and near[b] == 1 and near[c] == 1:
			kept[n] = a
			kept[n + 1] = b
			kept[n + 2] = c
			n += 3
	kept.resize(n)
	return kept


## A head filling a window of size `size`, in `col`: a square head, a snout, ears and two eyes, facing +x.
static func _head(col: Color, size: float) -> Node3D:
	var root := Node3D.new()
	var s := size * 0.46
	var coat := ModelKit.paint(col)
	ModelKit.box(root, Vector3(0, -s, -s), Vector3(PEEK_OUT + s * 0.5, s, s), coat)
	ModelKit.box(root, Vector3(PEEK_OUT, -s * 0.55, -s * 0.5), Vector3(PEEK_OUT + s * 0.9, s * 0.15, s * 0.5),
		ModelKit.paint(col.lightened(0.3)))
	for side: float in [-1.0, 1.0]:
		ModelKit.box(root, Vector3(0.0, s * 0.9, side * s * 0.95 - s * 0.2),
			Vector3(s * 0.4, s * 1.7, side * s * 0.95 + s * 0.2), ModelKit.paint(col.darkened(0.15)))
		ModelKit.box(root, Vector3(PEEK_OUT + s * 0.5, s * 0.3, side * s * 0.5 - s * 0.12),
			Vector3(PEEK_OUT + s * 0.6, s * 0.55, side * s * 0.5 + s * 0.12), ModelKit.paint(Color("#1c1c1c")))
	return ModelKit.bake(root)


## The trees or blooms living in an Orchard or Bloom Garden, packed in a grid from the middle out: more as it
## fills, each different kind inside shown (up to MAX_KINDS), fruiting or open when ready.
## Starts the orchard's trees' fruit growing for the cycle it is in (nothing when they were told it already).
func _ripen_plants(o: Dictionary) -> void:
	var cycle := [float(o.get("t", 0)), float(Game.cycle_of(o))]
	if cycle == _plants_cycle:
		return
	_plants_cycle = cycle
	for tree in _trees:
		Objects3D.ripen(tree, cycle[0], cycle[1])
	if not _plants_are_trees and _plants != null:
		Objects3D.ripen(_plants, cycle[0], cycle[1])   # (blooms in a garden never wither)


func _show_plants(o: Dictionary, slots: int) -> void:
	_plants_cycle = [float(o.get("t", 0)), float(Game.cycle_of(o))]
	if _plants != null:
		_plants.queue_free()
	_trees.clear()
	var holder := Node3D.new()
	var inside: Dictionary = o.get("inside", {})
	var first := ""
	for id: String in inside:
		if int(inside[id]) > 0:
			first = id
			break
	var trees := first == "" or Game.kind_of({"id": first}) == "tree"
	_plants_are_trees = trees
	# A grid in the field's own proportions, inside its tile's border. An orchard's trees stand in straight rows,
	# each kind together, all one size and close: a row's crowns run together in one band on bare trunks, and
	# the row behind shows over the one in front (FarmVille's orchards; 11 Dec, the owner's picture of one).
	var room := SpaceFit.tile_room(_fp)
	# (a shed stands along the back of the field: the plants start in front of it, `plants_from` of the way down)
	var from := float((_spec.get("fill", {}) as Dictionary).get("plants_from", 0.0)) * _fp.y
	if from > room.position.y:
		room = Rect2(room.position.x, from, room.size.x, room.end.y - from)
	# An orchard's grid is for the trees it holds now, standing together in the middle of the field (a few make a
	# clump of crowns, not a line along one fence); a garden's is for all its places, in beds.
	var count := maxi(mini(slots, Game.inside_total(o)), 1) if trees else slots
	# (an orchard's rows are long and few: ORCHARD_ROW_LONG times as many trees along a row as there are rows)
	var per_row := maxi(ceili(sqrt(count * (ORCHARD_ROW_LONG * _fp.y / maxf(_fp.x, 1.0) if trees
		else _fp.x / maxf(_fp.y, 1.0)))), 1)
	var rows := ceili(float(count) / per_row)
	var span := room.grow(-TREE_CROWN * 1.1).abs()
	var gap := minf(span.size.x / maxf(per_row - 1.0, 1.0), span.size.y / maxf(rows - 1.0, 1.0))
	var along := gap   # how far apart the trees of one row stand
	if trees:
		gap = minf(span.size.x / maxf(rows - 1.0, 1.0), ORCHARD_GAP_MOST)
		along = minf(span.size.y / maxf(per_row - 1.0, 1.0), gap)
	# (A crown is TREE_CROWN wide each way at size 1: the size that makes crowns just meet across the gap.)
	var size := clampf(gap * TREE_FILL / (2.0 * TREE_CROWN), ORCHARD_SMALLEST, ORCHARD_BIGGEST)
	var total := Game.inside_total(o)
	# Every tree and bloom inside is there to see (FarmVille's orchards and gardens).
	var shown := mini(slots, total)
	var ids := grouped(pick_kinds(inside, shown, 99), trees)  # a garden shows every different kind in it
	# A garden of blooms is one baked model kept on disk (ModelStore: shipped for the showcase, saved on the phone
	# the first time), so it opens without building its blooms again; the same model, so it looks the same.
	var key := ""
	if not trees and ids.all(func(i: String) -> bool: return Game.kind_of({"id": i}) == "bloom"):
		key = Instancer.key_of(["garden", uid, _fp, room, span, per_row, rows, BLOOM_SIZE, ",".join(ids),
			_crowd_detail(ids.size())])
		var kept := ModelStore.fetch(key)
		if kept != null:
			_stand_plants(kept)
			return
	if not trees:
		# Blooms grow in soil beds, one a row.
		for r in rows:
			var bz := span.position.y + span.size.y * r / maxf(rows - 1.0, 1.0) if rows > 1 else room.get_center().y
			ModelKit.box(holder, Vector3(room.position.x, 0, bz - 0.22), Vector3(room.end.x, 0.05, bz + 0.22),
				ModelKit.paint(Color("#6b4a2b")))
	# Row by row, each kind together in straight lines, as FarmVille's orchards had them.
	var places := row_places(ids, per_row, rows) if trees else grid_places(per_row, rows)
	var in_rows := {}   # row -> how many stand in it (a short row stands in the middle)
	for place in places.slice(0, ids.size()):
		in_rows[place.y] = int(in_rows.get(place.y, 0)) + 1
	# Dozens of the same model: each gets less detail, so a full orchard costs about what a few trees do.
	ModelKit.detail = _crowd_detail(ids.size())
	var stand := {}   # trees to stand: id -> {size, at: [where]}
	for k in ids.size():
		var z := span.position.y + span.size.y * places[k].y / maxf(rows - 1.0, 1.0) if rows > 1 \
			else room.get_center().y
		var x := span.position.x + span.size.x * places[k].x / maxf(per_row - 1.0, 1.0) if per_row > 1 \
			else room.get_center().x
		if trees:
			var in_row := int(in_rows[places[k].y])
			# (a row runs away from the eye up the field's side, the first kind's row at the front)
			z = room.get_center().y + (places[k].x - (in_row - 1) / 2.0) * along
			x = room.get_center().x + ((rows - 1) / 2.0 - places[k].y) * gap
		var it := Game.item_data(ids[k])
		if str(it.get("kind", "")) == "bloom":
			var flower := PaintedBloom.picture_card(ids[k], PaintedCrops.facing())   # (painted, as on the farm)
			flower.position = Vector3(x, 0.05, z)
			flower.scale = Vector3.ONE * BLOOM_SIZE * ScaleGuide.factor(ids[k])
			holder.add_child(flower)
		else:
			var fit := clampf(TREE_CROWN / float(TreeSpec.shape_of(it).get("crown_r", TREE_CROWN)), 0.7, 1.1)
			var grown := size * fit * minf(ScaleGuide.factor(ids[k]), 1.0)
			if not stand.has(ids[k]):
				stand[ids[k]] = {"size": grown, "at": []}
			(stand[ids[k]]["at"] as Array).append(Vector3(x, 0, z))
	_plant_trees(holder, stand)
	ModelKit.detail = 1.0
	var plants := ModelKit.bake(holder) if holder.get_child_count() > 0 and stand.is_empty() else holder
	if key != "" and plants != holder:
		ModelStore.keep(key, plants)
	_stand_plants(plants)


## Every place in a grid of `rows` rows of `per_row` (column, row), row by row (a garden's beds).
static func grid_places(per_row: int, rows: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in per_row * rows:
		out.append(Vector2i(k % per_row, int(k / float(per_row))))
	return out


## Where each of `ids` stands in a grid of `rows` rows of `per_row` (column, row): in order, and each new kind
## starting a row of its own while the rest still fit, the row it leaves has at least ROW_LEAST in it and the kind
## itself has at least ROW_LEAST (an orchard: a row of apples, a row of pears). A single tree is never left alone
## in a row, whether it is the last of the kind before it or a kind of one (in the middle or last): it reads as a
## gap, so it shares a row. In a full orchard the kinds share a row rather than leave trees out. (Our own rule:
## FarmVille's orchards simply filled row by row.)
static func row_places(ids: Array[String], per_row: int, rows: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var row := 0
	var col := 0
	for k in ids.size():
		if col >= ROW_LEAST and ids[k] != ids[k - 1] and ids.count(ids[k]) >= ROW_LEAST \
				and (rows - row - 1) * per_row >= ids.size() - k:
			row += 1
			col = 0
		elif col >= per_row:
			row += 1
			col = 0
		out.append(Vector2i(col, row))
		col += 1
	return out


## How much detail each of `count` trees or blooms in one orchard or garden is built with (ModelKit.detail).
static func _crowd_detail(count: int) -> float:
	return clampf(sqrt(CROWD_FULL_DETAIL / maxf(count, 1.0)), ModelKit.MIN_DETAIL, 1.0)


## Stands the orchard's or garden's plants, built or kept, and sets them growing for the cycle it is in.
func _stand_plants(plants: Node3D) -> void:
	_plants = plants
	add_child(_plants)
	if not _plants_are_trees:
		Objects3D.ripen(_plants, _plants_cycle[0], _plants_cycle[1])


## Stands the trees of an orchard: a few different trees of each kind (ORCHARD_VARIANTS, never more than there are
## trees of it) are built once and kept; every tree standing is a copy of one of them, turned and sized a little
## differently, drawn as one batch per variant (Instancer). They are the same trees at every zoom (owner, 24 Dec: far
## out they turned into plain balls). Building new kinds takes at most PLANT_BUDGET_MS a frame: a big orchard stands
## over a few frames instead of freezing the game.
func _plant_trees(holder: Node3D, stand: Dictionary) -> void:
	_plant_rng = RandomNumberGenerator.new()
	_plant_rng.seed = uid
	_plant_stand = stand
	_plant_detail = ModelKit.detail
	_plant_into = holder
	crowns["orchard"] = []
	_to_plant.assign(stand.keys().map(func(id: String) -> Callable: return _plant_kind.bind(id)))
	_set_planting(not _to_plant.is_empty())
	_plant_some()


## Plants the next kinds of the orchard for at most PLANT_BUDGET_MS (at least one kind); the rest wait for the next
## frame (`_process`).
func _plant_some() -> void:
	var began := Time.get_ticks_msec()
	while not _to_plant.is_empty():
		if Time.get_ticks_msec() - began > PLANT_BUDGET_MS:
			return
		if not is_instance_valid(_plant_into):
			_to_plant.clear()
			break
		(_to_plant.pop_front() as Callable).call()
	_set_planting(false)


## Every tree of one kind in the orchard: its variants built (or reused), each a batch of copies, near and far.
func _plant_kind(id: String) -> void:
	var holder := _plant_into
	var detail := _plant_detail
	var size: float = _plant_stand[id]["size"]
	var spots: Array = _plant_stand[id]["at"]
	var it := Game.item_data(id)
	var variants := mini(ORCHARD_VARIANTS, spots.size())
	for v in variants:
		var here: Array[Transform3D] = []
		for k in range(v, spots.size(), variants):
			here.append(Transform3D(Basis.IDENTITY, spots[k]))   # (every tree of a row alike: a straight, even band)
		var key := Instancer.key_of(["orchard_tree", id, size, detail, v])
		var stood := Instancer.place(holder, Instancer.parts_of(key, func() -> Node3D:
			var tree := Node3D.new()
			var was := ModelKit.detail
			ModelKit.detail = detail
			# (the same tree as one standing on the farm, only taller: its crown clears the row in front)
			TreeSpec.builder().build_at(tree, Vector3.ZERO, it, size, true, v * 977 + 1, true,
				TreeSpec.UNSET, 0, true)
			ModelKit.detail = was
			return ModelKit.bake(tree)), here)
		for tree in stood:
			Objects3D.ripen(tree, _plants_cycle[0], _plants_cycle[1])   # (their fruit grows by the orchard's cycle)
		_trees.append_array(stood)
		_note_crowns("orchard", here, _tall(stood), _half(stood), it)
	planted.emit(holder, uid)


## Stands the wood round a Zoo (ZooKit), a tree at a time as an orchard's kinds are.
func _plant_wood() -> void:
	var trees := Habitat.growing(_spec, _fp)
	if trees.is_empty():
		return
	_wood = Node3D.new()
	add_child(_wood)
	_plant_into = _wood
	for tree: Dictionary in trees:
		_to_plant.append(func() -> void:
			if tree.has("whole"):
				add_child(Instancer.copy_of(str(tree["key"]), tree["build"]))
				return
			if float(tree.get("half", 0.0)) > 0.0:   # (built into its model: only who sheds is told)
				_note_crowns("wood", tree["at"], tree["top"], tree["half"], tree["it"])
				for row in crowns["wood"]:   # (they stand close on a hill and an island: every one is seen to shed)
					row["ground"] = PoultryLife.leaf_lands
				return
			var stood := Instancer.place(_wood, Instancer.parts_of(str(tree["key"]), tree["build"]), tree["at"])
			_note_crowns("wood", tree["at"], _tall(stood), _half(stood), tree["it"])
			planted.emit(_wood, uid))
	_set_planting(true)
	_plant_some()


## The trees `it` standing at `here`, each `top` tall and reaching `half` to a side at its own size, kept with the
## rest of `by`'s (`crowns`).
func _note_crowns(by: String, here: Array, top: float, half: float, it: Dictionary) -> void:
	if not crowns.has(by):
		crowns[by] = []
	for at: Transform3D in here:
		var big := at.basis.get_scale()
		(crowns[by] as Array).append({"at": at.origin, "top": top * big.y, "half": half * big.x, "it": it})


## How far out the widest of these batches' models reaches.
static func _half(stood: Array[MultiMeshInstance3D]) -> float:
	var out := 0.0
	for part in stood:
		out = maxf(out, part.multimesh.mesh.get_aabb().size.x / 2.0)
	return out


## How tall the tallest of these batches' models is.
static func _tall(stood: Array[MultiMeshInstance3D]) -> float:
	var top := 0.0
	for part in stood:
		top = maxf(top, part.multimesh.mesh.get_aabb().end.y)
	return top


## What an orchard's trees, or a Zoo's wood, stand in (null for another home, a store, a garden of blooms).
func orchard() -> Node3D:
	if _wood != null:
		return _wood
	return _plants if _plants != null and _plants_are_trees else null


## Counts this orchard in or out of those still planting (once each way, also if it is freed part-way).
func _set_planting(on: bool) -> void:
	if on != _planting:
		_planting = on
		planting += 1 if on else -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_set_planting(false)


## Whatever a Garage, shed or barn keeps (BuildingStock), rebuilt only when it changes. A Dog House keeps its
## dogs as animals of its yard (_show_dogs).
func _show_stock(kind: String, at: Array, o: Dictionary) -> void:
	var sig := BuildingStock.signature(kind, o)
	if kind == "dogs":
		if sig != _stock_sig:
			_stock_sig = sig
			_show_dogs()
		return
	if sig == _stock_sig and _stock != null:
		return
	_stock_sig = sig
	if _stock != null:
		_stock.queue_free()
	_stock = BuildingStock.build(kind, o, _fp, at)
	add_child(_stock)
	if kind == "vehicles":
		_open_shutter(not (o.get("inside", {}) as Dictionary).is_empty())


## A Garage with vehicles in it keeps its shutter rolled up, so they show; an empty one is shut.
func _open_shutter(open: bool) -> void:
	for hinge in _doors:
		if not hinge.has_meta(BuildingSpec.SLIDE):
			continue
		if not hinge.has_meta("rest_y"):
			hinge.set_meta("rest_y", hinge.position.y)
		var up := float(hinge.get_meta(BuildingSpec.SLIDE)) if open else 0.0
		if not is_inside_tree() or not is_visible_in_tree():
			_roll(up, hinge)                              # not on screen yet: just be there
			continue
		var tw := create_tween()                          # owned by this node, so it ends with it
		tw.tween_method(_roll.bind(hinge), hinge.position.y - float(hinge.get_meta("rest_y")), up, 0.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## A shutter `up` this far: what has gone up is rolled in under its lintel, so its top stays where it is (slid up
## whole it stood out through a gabled garage's roof).
static func _roll(up: float, hinge: Node3D) -> void:
	if not is_instance_valid(hinge):
		return
	var tall := float(hinge.get_meta(BuildingSpec.SLIDE)) / BuildingSpec.SLIDE_SHARE
	hinge.position.y = float(hinge.get_meta("rest_y")) + up
	hinge.scale.y = maxf(1.0 - up / tall, 0.02)


# ---------------------------------------------------------------- produce


## The feed in the home's food trough: heaped up while the animals are fed, bare boards when they are hungry (a pond has
## none: owner, 30 Dec).
## Hungry animals look up from the grass and about (AnimalBehaviour.hungry), so hunger is seen in the yard, not only
## in a bubble.
func _show_trough() -> void:
	_trough_feed = _feed
	if _trough != null:
		_trough.queue_free()
		_trough = null
	for a in residents:
		if a.behaviour != null:
			a.behaviour.hungry = _feed == 0
	if _feed < 0 or Game.inside_total(Game.object_by_uid(uid)) == 0:
		return
	var trough := feature("food_trough")
	if not trough.is_empty() and _feed == 1:
		var spot := BuildingSpec.trough_at(trough, _fp.x, _fp.y)
		_trough = ModelKit.bake(FarmParts.feed_heap(Vector3(spot.x, 0, spot.y), BuildingSpec.trough_size(trough),
			str(trough.get("feed", "hay"))))
		_trough.visible = _lod <= 0   # (a detail of the near view, like the yard's far animals: _set_lod)
		add_child(_trough)


func _show_produce(kind: String, step: int, at: Array, o: Dictionary) -> void:
	if _produce != null:
		_produce.queue_free()
		_produce = null
	if kind == "" or step <= 0:
		return
	var root := Node3D.new()
	var p := Vector3(float(at[0]) * _fp.x, 0, float(at[1]) * _fp.y)
	var n := step
	match kind:
		"eggs", "truffles", "wool", "crates", "baskets", "honey", "milk":
			# (the goods themselves: one, then two, then a third before them)
			var good := str(PRODUCE_GOODS.get(kind, kind))
			for k in clampi(ceili(n / 2.0), 1, PRODUCE_SPOTS.size()):
				GoodsKit.put(root, p + PRODUCE_SPOTS[k], good, k, PRODUCE_ROOM)
		"hay":
			for k in mini(n, 4):
				var c := p + Vector3((k % 2) * 0.2 - 0.1, int(k / 2.0) * 0.12, 0)
				ModelKit.box(root, c + Vector3(-0.09, 0, -0.07), c + Vector3(0.09, 0.12, 0.07), ModelKit.paint(BuildingSpec.HAY))
		_:
			# Crates of whatever it makes, stacked, in the colour of who makes it.
			var inside: Dictionary = o.get("inside", {})
			var first := str(inside.keys().front()) if not inside.is_empty() else ""
			var col := Color.html(str(Game.item_data(first).get("color", "#c0392b")))
			for k in mini(n, 4):
				var c := p + Vector3((k % 2) * 0.17 - 0.08, int(k / 2.0) * 0.1, 0)
				ModelKit.box(root, c + Vector3(-0.075, 0, -0.06), c + Vector3(0.075, 0.1, 0.06),
					ModelKit.surface(Color("#b07a4c"), "boards", 0.2))
				ModelKit.ball(root, c + Vector3(0, 0.1, 0), 0.05, ModelKit.paint(col, 0.3), Vector3(1.3, 0.5, 1))
	_produce = ModelKit.bake(root)
	_produce.scale = Vector3.ONE * PRODUCE_SCALE
	_produce.position = p * (1.0 - PRODUCE_SCALE)
	add_child(_produce)


## A pennant on a pole at the yard's front corner while the building is full (FarmVille's "full" had to be
## read from the numbers; here it's on the building).
func _show_flag(full: bool) -> void:
	if (_flag != null) == full:
		return
	if _flag != null:
		_flag.queue_free()
		_flag = null
		return
	var root := Node3D.new()
	var at := Vector3(_fp.x - 0.14, 0, 0.3)   # (by the right corner: never in front of its animals)
	var own: Array = (_spec.get("fill", {}) as Dictionary).get("flag", [])
	if not own.is_empty():   # (a tree stands in that corner: the Duck Pond's)
		at = Vector3(float(own[0]) * _fp.x, 0, float(own[1]) * _fp.y)
	ModelKit.box(root, at - Vector3(0.012, 0, 0.012), at + Vector3(0.012, 0.62, 0.012), ModelKit.paint(Color("#4a4a4a")))
	# The pennant streams out from the pole and flutters in the wind (swung by the GPU, like a weathervane).
	var pennant := Node3D.new()
	ModelKit.box(pennant, Vector3(-0.006, -0.17, -0.3), Vector3(0.006, 0.0, 0.0), ModelKit.paint(FULL_FLAG))
	DecorMotion.orbit(root, at + Vector3(0, 0.62, 0), pennant, DecorMotion.FLUTTER)
	_flag = ModelKit.bake(root)
	add_child(_flag)


# ---------------------------------------------------------------- moving


func _process(delta: float) -> void:
	if not _to_plant.is_empty():
		var pt := PerfReadout.start()
		_plant_some()
		PerfReadout.stop("yard_planting", pt)
	_kept -= delta
	var keep := _kept <= 0.0   # (the house is looked after a few times a second: its doors, who is in)
	if keep:
		_kept = KEEP_EVERY
		if int(_shut()) != _night_doors:
			_night_doors = int(_shut())
			_rest_doors()
		_turn_litter()
	if _zoo != null:
		_run_zoo(delta, keep)
	if residents.is_empty():
		return
	# (one "z z z" a home, at its door, whoever sleeps in or by it: owner, 16 Dec)
	if keep:
		if _manor != null:   # (two houses: one each)
			var beds := _manor.beds()
			SleepMarks.at_door(self, beds[0])
			SleepMarks.at_door(_manor, beds[1])
		else:
			SleepMarks.at_door(self, _door_front() if _shut() and (AnimalBehaviour.night or _indoors > 0) else Vector3.INF)
	var cam := get_viewport().get_camera_3d()
	# Out of sight, the yard's minds think a few times a second, not every frame (nobody sees it).
	var seen := _look(cam)
	if _events != null:   # (its moments: only while it is seen near enough to tell; else one ends at once)
		_events.step(delta, seen and _lod < 2)
	if _lodgers != null:
		_lodgers.step(delta, seen and _lod < 2, cam)
	if _manor != null:
		_manor.step()
	_calls.step(delta, seen and _lod < 2)
	if seen and _life != null and _lod < 2:
		_life.step(delta)
		if _roof != null:
			_roof.step(delta, get_parent() as Node3D)
	_idle += delta
	if not seen:
		if (Engine.get_process_frames() + get_instance_id()) % (OFFSCREEN_STRIDE * Animal3D.pace) != 0:
			return
		for a in residents:
			a.behaviour.update(_idle)
		_idle = 0.0
		return
	# One hidden by the zoom (see _set_lod) thinks a few times a second, like a yard out of sight: nobody sees it.
	_idle_hidden += delta
	var think_hidden := (Engine.get_process_frames() + get_instance_id()) % (OFFSCREEN_STRIDE * Animal3D.pace) == 0
	for a in residents:
		if a.visible:
			a.animate(_idle, cam, true)
		elif think_hidden:
			a.behaviour.update(_idle_hidden)
	if think_hidden:
		_idle_hidden = 0.0
	_idle = 0.0
	# One that went in from the rain, or came out, is hidden or shown with the next look at the zoom.
	if keep:
		var indoors := 0
		for a in residents:
			indoors += int(a.behaviour.indoors)
		if indoors != _indoors:
			_indoors = indoors
			_lod = -1
	if not _water.is_empty():
		_swim(delta)


## What lies under the trees built into its model: blossom, and as autumn comes leaves in its place. They lie at all
## heights of the grass, so as the one sinks and the other rises they change a few at a time (owner, 30 Dec: "the
## effects on the farm seem instantaneous, not gradual").
func _turn_litter() -> void:
	var autumn := Autumn.shown()
	if is_equal_approx(autumn, _littered):
		return
	_littered = autumn
	for k in _litter.size():
		if _litter[k] != null:
			var share := autumn if k == 1 else 1.0 - autumn
			(_litter[k] as Node3D).visible = share > 0.0
			(_litter[k] as Node3D).position.y = -LITTER_DEEP * (1.0 - share)


## A Zoo's frame: its animals, and at night the "z z z" before its door.
func _run_zoo(delta: float, keep: bool) -> void:
	if keep:
		var o := Game.object_by_uid(uid)
		var door := Habitat.doorstep(_spec, _fp)
		SleepMarks.at_door(self, to_global(door + Vector3(0, SLEEP_HIGH, 0))
			if door.is_finite() and AnimalBehaviour.night and Game.inside_total(o) > 0 else Vector3.INF)
	var cam := get_viewport().get_camera_3d()
	var seen := _look(cam)
	_zoo.step(delta, seen and _lod < 2, cam)
	_calls.step(delta, seen and _lod < 2)
	if seen and _lod < 2 and cam != null:
		_heard_near(cam)


## Its wood is heard (Soundscape.near): in full with the Zoo in the middle of the screen, not at all at its edge.
func _heard_near(cam: Camera3D) -> void:
	if not Sound.soundscape.has_place(_id):
		return
	var screen := get_viewport().get_visible_rect().size
	var at := cam.unproject_position(to_global(Vector3(_fp.x, 0.0, _fp.y) / 2.0)) / screen - Vector2(0.5, 0.5)
	Sound.soundscape.near(_id, 1.0 - smoothstep(HEARD_FULL, HEARD_LEAST, at.length()))   # not-ui (data/soundscape.json)


## How the animals of a Zoo live (null for any other home).
func zoo() -> ZooLife:
	return _zoo


## Where its animals stand at home: the yard's open ground (Vector2 places, x and z).
func spots() -> Array:
	return _spots


## The pond its animals swim on ({"at", "reach"}; empty without one).
func pond() -> Dictionary:
	return _water


## Its rare moments (HomeEvents), made for its building once it has animals (null for a home without any).
func events() -> HomeEvents:
	if _events == null and not _id.is_empty():
		_events = PoultryMoments.of(self, _id) if _manor != null else HomeEvents.of(self, _id)
	return _events


## A Poultry Farm's birds (null anywhere else).
func birds() -> PoultryLife:
	return _manor


## The pond in this yard (Objects3D found it in the model): the middle of its surface and its half sizes, in the
## yard's own space. Its animals swim on it; their rings go to `rings`.
func set_water(at: Vector3, reach: Vector2, rings: WaterRings) -> void:
	_water = {"at": at, "reach": reach}
	_rings = rings
	_paths = PondPaths.of(at, reach, BuildingSpec.pond_of(_spec), _fp)
	_place_roosts()
	_keep_ways()


## The rings on its water, the farm's own (null without water).
func rings() -> WaterRings:
	return _rings


## A ring on its pond's water at `p` (x and z), as a swimmer's splash: a show animal coming or going (HomeEvents).
func splash(p: Vector2) -> void:
	if _rings == null or _water.is_empty():
		return
	var at: Vector3 = _water["at"]
	_rings.ring(to_global(Vector3(p.x, at.y, p.y)) + Vector3(0, 0.004, 0), WAKE.x, WAKE.y * 1.6, WAKE.z)


## The first feature of `type` of its building's record (empty without one).
func feature(type: String) -> Dictionary:
	for f: Dictionary in _spec.get("features", []):
		if f.get("type") == type:
			return f
	return {}


## Its building's record, as its level has it (BuildingSpec.spec).
func spec() -> Dictionary:
	return _spec


## Its footprint, in tiles.
func building() -> String:
	return _id


func footprint() -> Vector2i:
	return _fp


## Its pond's places (PondPaths), or null.
func paths() -> PondPaths:
	return _paths


## The ways its animals may wander (AnimalBehaviour.walk_ok): never over or through its pond's bridge (owner,
## 17 Dec: "ducks are overlapping with the bridge").
func _keep_ways() -> void:
	if _paths == null or not _paths.bridge or _manor != null:
		return
	for a in residents:
		keep_way(a)


## `a` keeps off its pond's bridge when it wanders.
func keep_way(a: Animal3D) -> void:
	if _paths == null or not _paths.bridge or a.behaviour == null:
		return
	var spot: Vector2 = a.get_meta(SPOT, Vector2(a.position.x, a.position.z))
	var paths := _paths
	a.behaviour.walk_ok = func(from: Vector2, to: Vector2) -> bool:
		var f := IsoProjection.ground_of(from)
		var t := IsoProjection.ground_of(to)
		return paths.clear(spot + Vector2(f.x, f.z), spot + Vector2(t.x, t.z))


## A pond's animals that are seen on it sleep on its bank at night (owner, 3 Dec: not asleep on the water; pick B):
## each climbs out on the bank nearest where it swims, just past the shore. Nothing for a yard without a pond.
func _place_roosts() -> void:
	if _water.is_empty() or residents.is_empty() or _manor != null:
		return
	var at: Vector3 = _water["at"]
	var reach: Vector2 = _water["reach"]
	var from := Vector2(at.x, at.z)
	# With a lodge, every other one sleeps in it, and goes in out of the rain (owner, 16 Dec: some in, some out).
	var goers := lodge_goers(residents.size()) if not _lodge.is_empty() else []
	var inside := lodge_roosts(_lodge, goers.size()) if not goers.is_empty() else []
	for k in residents.size():   # (each on the bank nearest where it swims: owner's pick B, 3 Dec)
		var a := residents[k]
		var spot: Vector2 = a.get_meta(SPOT, Vector2(a.position.x, a.position.z))
		if k in goers:
			var bed: Vector2 = inside[goers.find(k)] - spot
			var via: Vector2 = (_lodge["foot"] as Vector2) - spot
			a.behaviour.roost_at = IsoProjection.grid_of(Vector3(bed.x, 0, bed.y))
			a.behaviour.roost_via = IsoProjection.grid_of(Vector3(via.x, 0, via.y))
			a.behaviour.roost_in_rain = true
			continue
		var w := spot - from
		var o := Vector2(w.x / reach.x, w.y / reach.y).length()
		var place := from + (w if o > 0.01 else Vector2(0, reach.y)) * (ROOST_SHORE / maxf(o, 0.01))
		# (on its own grass: a big pond's bank roost is kept inside the yard's fence)
		place = place.clamp(Vector2.ONE * ROOST_IN_YARD, Vector2(_fp) - Vector2.ONE * ROOST_IN_YARD)
		var d := place - spot
		a.behaviour.roost_at = IsoProjection.grid_of(Vector3(d.x, 0, d.y))


## Which of `n` animals of a pond go into its lodge (owner, 16 Dec: some in, some out): every other one, the
## first included (so one alone goes in).
static func lodge_goers(n: int) -> Array:
	return range(0, n, 2)


## Where `n` animals going into `lodge` (BuildingSpec.lodge_of) sleep: on its porch in the half its way in opens
## to (so they come in by it, not through its railing), two rows of them.
static func lodge_roosts(lodge: Dictionary, n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var floor_rect: Rect2 = lodge["floor"]
	var door: Vector2 = lodge["door"]
	var x0 := floor_rect.position.x + LODGE_INSET
	var x1 := maxf(x0, 2.0 * door.x - x0)
	var per_row := maxi(1, ceili(n / 2.0))
	for k in n:
		var x := lerpf(x0, x1, (k % per_row + 0.5) / per_row)
		var z := floor_rect.end.y - LODGE_INSET - (k / per_row) * LODGE_ROW
		out.append(Vector2(x, z))
	return out


## How high something at `p` stands over the ground, in the yard of `lodge` (BuildingSpec.lodge_of): its floor's
## height on its floor, climbing evenly up its ramp, and nothing anywhere else.
static func perch_at(lodge: Dictionary, p: Vector2) -> float:
	if lodge.is_empty():
		return 0.0
	var high := float(lodge["high"])
	if (lodge["floor"] as Rect2).grow(0.02).has_point(p):
		return high
	var door: Vector2 = lodge["door"]
	var foot: Vector2 = lodge["foot"]
	var t := (p.y - door.y) / (foot.y - door.y)
	if absf(p.x - door.x) <= BuildingSpec.LODGE_RAMP / 2.0 + LODGE_RAMP_SLACK and t >= 0.0 and t <= 1.0:
		return lerpf(high, BuildingSpec.RAMP_FOOT, t)
	return 0.0


## The animals over the pond's water float on it (Animal3D.afloat), unless it is frozen: then they stand on the
## ice. Each swimmer leaves a ring on the water now and then, a wider one while it dabbles. One in or by a lodge
## stands at its floor's height, or its ramp's.
func _swim(delta: float) -> void:
	var at: Vector3 = _water["at"]
	var reach: Vector2 = _water["reach"]
	var open := not PondLife.frozen()
	for a in residents:
		var out := Vector2((a.position.x - at.x) / reach.x, (a.position.z - at.z) / reach.y)
		var p := Vector2(a.position.x, a.position.z)
		var was := a.afloat
		var deck := _paths != null and _paths.on_bridge(p)
		a.afloat = open and (out.length() <= SWIM_WITHIN and not deck if _manor == null
			else not a.behaviour.posted and PoultryLife.swims(p))
		if _manor != null:
			a.perch = 0.0 if a.behaviour.posted else PoultryLife.ground(p)
		elif deck:
			a.perch = _paths.deck_height(p)   # (up and over its bridge's arch: HomeEvents)
		elif not _lodge.is_empty():
			a.perch = perch_at(_lodge, p)
		else:
			a.perch = 0.0
		if was != a.afloat and open and a.visible:   # (into the water or out of it: a ring, owner 17 Dec)
			if _rings != null:
				_rings.ring(to_global(Vector3(p.x, at.y, p.y)) + Vector3(0, 0.004, 0), WAKE.x, WAKE.y * 1.6, WAKE.z)
		if a.take_stroke() and _rings != null:   # (its wings strike the water)
			_rings.splash(to_global(Vector3(p.x, at.y, p.y)) + Vector3(0, 0.004, 0), FLAP_SPLASH)
	_wake_in -= delta
	if _wake_in > 0.0 or _rings == null:
		return
	_wake_in = WAKE_EVERY
	_wake_turn += 1
	for k in residents.size():
		var a := residents[k]
		if (k + _wake_turn) % WAKE_TURNS != 0 or not a.visible or a.float_share < 0.5:
			continue
		var wide := WAKE.y * (1.5 if a.behaviour.state == AnimalBehaviour.State.GRAZE else 1.0)
		_rings.ring(to_global(Vector3(a.position.x, at.y, a.position.z)) + Vector3(0, 0.004, 0), WAKE.x, wide, WAKE.z)


## Zoomed out, a yard's animals are specks and a full home would cost hundreds of draws: draw half of them,
## then only a few (the rest are hidden, not removed, so zooming in brings them back where they were).
func _set_lod(cam: Camera3D) -> void:
	var ppu := get_viewport().get_visible_rect().size.y / maxf(cam.size, 0.001)
	var tier := _lod
	if tier == -1:
		tier = 2 if ppu < LOD_FAR_PPU else (1 if ppu < LOD_MID_PPU else 0)
	else:
		# Going coarser at the line; going finer only once well past it.
		if ppu < LOD_FAR_PPU:
			tier = 2
		elif ppu < LOD_MID_PPU:
			tier = 1 if tier != 2 or ppu > LOD_FAR_PPU * LOD_MARGIN else 2
		else:
			tier = 0 if tier == 0 or ppu > LOD_MID_PPU * LOD_MARGIN else 1
	if tier == _lod:
		return
	_lod = tier
	if _trough != null:
		_trough.visible = tier <= 0
	var shown := residents.size()
	if tier == 1:
		shown = int(ceil(residents.size() * LOD_MID_SHOWN))
	elif tier == 2:
		shown = mini(residents.size(), LOD_FAR_SHOWN)
	for k in residents.size():
		residents[k].small = tier > 0
		residents[k].visible = k < shown and not residents[k].behaviour.indoors   # (gone in from the rain)


## Whether `cam` sees the yard; if so, how many of its animals show at this zoom, and YardTurns has it among the others.
func _look(cam: Camera3D) -> bool:
	if cam == null:   # (no camera to look with: tests)
		return true
	in_sight = _yard_in_view(cam)
	if in_sight:
		_set_lod(cam)
	YardTurns.look(cam)
	return in_sight


## The middle of its yard, and how many animals move about in it now (YardTurns).
func middle() -> Vector3:
	return global_position + Vector3(_fp.x, 0.0, _fp.y) / 2.0


func moving() -> int:
	if _zoo != null:
		return _zoo.outside().size()
	return residents.reduce(func(n: int, a: Animal3D) -> int: return n + int(a.visible), 0)


## Whether any part of the yard (its middle or a corner) is in the camera's view.
func _yard_in_view(cam: Camera3D) -> bool:
	for u in [Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		if cam.is_position_in_frustum(global_position + Vector3(u.x * _fp.x, 0.4, u.y * _fp.y)):
			return true
	return false


## How far a home's doors stand open now, of DOOR_DAY's radians: open by day while it has animals, shut at night
## (owner, 15 Dec: open by day, closed at night, the animals in).
func _door_rest() -> float:
	return 0.0 if _shut() else DOOR_DAY


## Whether a home's doors are shut now: at night, when it is empty, and once every animal is in from the rain
## (owner, 16 Dec: open under the sun; closed in the rain and at night, a "z z z" at the door).
func _shut() -> bool:
	return AnimalBehaviour.night or residents.is_empty() or _indoors >= residents.size()


## The doors ease to where they rest now (`_door_rest`): open in the morning, shut at dusk. A shutter stays down.
func _rest_doors() -> void:
	for hinge in _doors:
		if hinge.has_meta(BuildingSpec.SLIDE):
			continue
		var tw := _door_tween(hinge)
		tw.tween_property(hinge, "rotation:y", float(hinge.get_meta(BuildingSpec.DOOR)) * _door_rest(), DOOR_EASE) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A new tween for `hinge`, the one it had stopped: two never pull a door against each other.
func _door_tween(hinge: Node3D) -> Tween:
	if hinge.has_meta(&"tween"):
		var old: Variant = hinge.get_meta(&"tween")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tw := hinge.create_tween()
	hinge.set_meta(&"tween", tw)
	return tw


## Where its door is, at SLEEP_HIGH (in the farm's space): the middle of its body's front, as BuildingModel puts it.
func _door_front() -> Vector3:
	if not _lodge.is_empty():   # (a pond's: its lodge's way in)
		var door: Vector2 = _lodge["door"]
		return to_global(Vector3(door.x, float(_lodge["high"]) + SLEEP_HIGH, door.y + SLEEP_OUT))
	var body: Dictionary = _spec.get("body", {})
	var at: Array = body.get("at", [0.5, 0.42])
	var front := float(at[1]) * _fp.y + float(body.get("d", 0.66)) * _fp.y / 2.0
	return to_global(Vector3(float(at[0]) * _fp.x, SLEEP_HIGH, front + SLEEP_OUT))


func _enter_tree() -> void:
	YardTurns.join(self)


func _exit_tree() -> void:
	YardTurns.leave(self)
	SleepMarks.at_door(self, Vector3.INF)
	if _manor != null:
		SleepMarks.at_door(_manor, Vector3.INF)


## Its building has just grown: everyone out in the yard does what it does best (a goat's leap, a horse's rear).
func cheer() -> void:
	if _zoo != null:
		_zoo.cheer()
	for a in residents:
		if not a.behaviour.indoors:
			if not a.behaviour.do_trick():
				a.behaviour.poke()   # (a bird, which has none on land: a start and a flap)


## Collected: the doors swing open (or the shutter rolls up) and close again, the produce springs off,
## and everyone out in the yard looks up.
func celebrate() -> void:
	_night_doors = int(_shut())   # (the swing ends where the doors rest now: nothing else to ease them to)
	for hinge in _doors:
		var swing := float(hinge.get_meta(BuildingSpec.DOOR))
		var tw := _door_tween(hinge)
		if hinge.has_meta(BuildingSpec.SLIDE):
			if not hinge.has_meta("rest_y"):
				hinge.set_meta("rest_y", hinge.position.y)
			var from := hinge.position.y - float(hinge.get_meta("rest_y"))
			tw.tween_method(_roll.bind(hinge), from, float(hinge.get_meta(BuildingSpec.SLIDE)), 0.3) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_interval(DOOR_HOLD)
			tw.tween_method(_roll.bind(hinge), float(hinge.get_meta(BuildingSpec.SLIDE)), from, 0.4) \
				.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(hinge, "rotation:y", swing * DOOR_OPEN, 0.32).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
			tw.tween_interval(DOOR_HOLD)
			tw.tween_property(hinge, "rotation:y", swing * _door_rest(), 0.45).set_trans(Tween.TRANS_BOUNCE) \
				.set_ease(Tween.EASE_OUT)
	if _produce != null:
		var pile := _produce
		_produce = null
		var tw := pile.create_tween().set_parallel(true)
		tw.tween_property(pile, "position:y", 0.5, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(pile, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(pile.queue_free)
	for a in residents:
		a.behaviour.poke()
	_stage = ""  # the pile is redrawn from the building as it is after collecting


## Tapped: someone has knocked. Its doors swing wide a moment and back to where they rest, and those in the yard
## look up.
func knock() -> void:
	if _shut() and AnimalBehaviour.night:   # (asleep: the doors stay shut)
		return
	for hinge in _doors:
		if hinge.has_meta(BuildingSpec.SLIDE):
			continue
		var swing := float(hinge.get_meta(BuildingSpec.DOOR))
		var tw := _door_tween(hinge)
		tw.tween_property(hinge, "rotation:y", swing * (_door_rest() + KNOCK), 0.22).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)
		UiFx.settle(tw, hinge, "rotation:y", swing * _door_rest())
	for a in residents:
		if not a.behaviour.indoors:
			a.behaviour.poke()


## Whether any door is open right now (tests).
func doors_open() -> bool:
	for hinge in _doors:
		if absf(hinge.rotation.y) > 0.3:
			return true
		if hinge.has_meta(BuildingSpec.SLIDE) and hinge.position.y > float(hinge.get_meta("rest_y", 0.0)) + 0.05:
			return true
	return false


## Lets go of the looks kept in statics (Game, on quit), so none is still held when the engine shuts down.
static func release_statics() -> void:
	_head_meshes.clear()

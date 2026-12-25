class_name SnowDrifts
extends Node3D
## Winter's powder heaped where snow collects (owner, 14 Dec, the snow sheet's B: "grainy like sand
## accumulating"): low lumpy mounds of grainy white along the foot of every building, decoration and fence and
## round each tree's foot, never on plowed land. They rise with the snow
## that lies and sink with its thaw (shaders/snow_drift3d.gdshader reads `snow_cover`), and are laid out again
## only when the farm changes while snow lies. One batch (Instancer.place); none on a quality level without
## `snow_drifts`. Their numbers: data/weather.json `snow.drifts`.

const SHADER := "res://shaders/snow_drift3d.gdshader"
const LOOK_EVERY := 0.5        # seconds between looks at the snow
const SHOWN_FROM := 0.005      # a snow cover below this: no drifts drawn
const RINGS := 3               # a mound's rings, foot to top..
const SEGMENTS := 8            # ..and its sides round
const LUMPS := 0.18            # how ragged a mound's foot is (of its width)
const NOT_HEAPED := ["animal", "vehicle", "crop", "bloom", "bee", ""]   # not-ui (kinds no snow heaps against)
const TREE := "tree"           # not-ui (a kind: its drifts ring its foot)

const LASTING_SHADE := Vector3(0.66, 0.77, 0.93)   # the lasting powder in shade: a little lighter

static var _lasting: ShaderMaterial
static var _parts: Array = []  # the mound's mesh, made once: [{mesh, shadow}] (Instancer.place)

var surface: SurfaceWeather    # how much snow lies (Farm3D)
var _batches: Array[MultiMeshInstance3D] = []
var _laid := false             # laid out for the farm as it is
var _tiles := {}               # tile index -> true: the tiles a drift stands on (plowing one lays them again)
var _laid_for := -1            # the fingerprint of the things heaped against when last laid out (`_fingerprint`)
var _wait := 0.0


## The same powder, lying whatever the weather (the ground of a home of the ice: IceKit).
static func lasting() -> ShaderMaterial:
	if _lasting == null:
		_lasting = ShaderMaterial.new()
		_lasting.shader = load(SHADER)
		_lasting.set_shader_parameter("always", 1.0)
		_lasting.set_shader_parameter("shade", LASTING_SHADE)
		_lasting.resource_name = ModelKit.LIVE_POWDER
	return _lasting


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK_EVERY
	var on := surface != null and surface.snow > SHOWN_FROM and bool(Quality.value("snow_drifts")) and ground_keeps()
	if on and not _laid:
		_laid = true
		if _fingerprint() != _laid_for or _plowed_under():   # (an hour's skip changes the farm, rarely its drifts)
			lay_out()
	visible = on


## Whether the ground keeps any of the snow (data/weather.json snow.budget `ground`): drifts are ground snow, so
## none are heaped where it keeps none (owner, 15 Dec: snow only on the trees and buildings).
static func ground_keeps() -> bool:
	return float((WeatherEvents.rule("snow", "budget") as Dictionary).get("ground", 0.0)) > 0.0


## The farm's things changed: laid out again at the next look while snow lies.
func queue_rebuild() -> void:
	_laid = false


## Plot `i` changed (-1: the field): looked at again only if a drift stands on it (it may have been plowed).
func plot_changed(i: int) -> void:
	if i < 0 or _tiles.has(i):
		_laid = false


## Whether a tile a drift stands on is no longer grass (plowed since the drifts were laid out).
func _plowed_under() -> bool:
	for i: int in _tiles:
		if Game.field.phase(i) != Game.Phase.GRASS:
			return true
	return false


## The things snow heaps against, as one number: what each is and where it stands, and the farm's size; the same
## farm, the same number (the drifts are laid out again only when it changes).
static func _fingerprint() -> int:
	var parts: Array = [Game.farm_size]
	for o: Dictionary in Game.objects:
		if not NOT_HEAPED.has(Game.kind_of(o)):
			parts.append([o.get("uid", 0), o["id"], o["row"], o["col"]])
	return hash(parts)


## The drifts for the farm as it is, drawn now.
func lay_out() -> void:
	_laid = true
	_laid_for = _fingerprint()
	for b in _batches:
		b.queue_free()
	_batches.clear()
	_tiles.clear()
	var at: Array[Transform3D] = []
	for s: Array in spots():
		var p: Vector2 = s[0]
		_tiles[Game.index_of(int(floor(p.y)), int(floor(p.x)))] = true
		var b := Basis(Vector3.UP, float(s[3])).scaled(Vector3(float(s[1]) * float(_rule("long")), float(s[2]),
			float(s[1])))
		at.append(Transform3D(b, Vector3(p.x, 0.0, p.y)))
	_batches = Instancer.place(self, _mound(), at)


## Where the drifts stand: [where (x along a row, y down the rows, in tiles), radius, height, turn], along the
## foot of every building, decoration and fence (just outside it) and round every tree's foot, never on plowed land.
## The same farm gives the same drifts (each thing's own luck, by its uid).
static func spots() -> Array:
	var out := []
	var luck := RandomNumberGenerator.new()
	var step := float(_rule("step"))
	var radius: Array = _rule("radius")
	var height: Array = _rule("height")
	var keep := float(_rule("keep"))
	for o: Dictionary in Game.objects:
		var kind := Game.kind_of(o)
		if NOT_HEAPED.has(kind):
			continue
		luck.seed = int(o.get("uid", 0))
		var r0 := float(o["row"])
		var c0 := float(o["col"])
		if kind == TREE:
			var ring := float(_rule("tree_ring"))
			var count := int(_rule("tree_drifts"))
			for k in count:
				var a := TAU * k / count + luck.randf() * 0.4
				_add(out, Vector2(c0 + 0.5 + cos(a) * ring, r0 + 0.5 + sin(a) * ring),
					float(_rule("tree_radius")), float(_rule("tree_height")), a)
			continue
		var fp := Game.footprint(str(o["id"]))
		var size := Vector2(fp.x, fp.y)
		for side in 4:
			var length := size.x if side % 2 == 0 else size.y
			var t := step * 0.5
			while t < length:
				var p: Vector2
				match side:
					0: p = Vector2(c0 + t, r0 - 0.04)
					1: p = Vector2(c0 + size.x + 0.04, r0 + t)
					2: p = Vector2(c0 + t, r0 + size.y + 0.04)
					_: p = Vector2(c0 - 0.04, r0 + t)
				if luck.randf() < keep:
					_add(out, p, lerpf(float(radius[0]), float(radius[1]), luck.randf()),
						lerpf(float(height[0]), float(height[1]), luck.randf()), 0.0 if side % 2 == 0 else PI / 2.0)
				t += step
	return out


## A drift at `p` is kept only where the farm is grass, never on plowed land. (One that lands under a thing is
## hidden by it; one in a yard or on a path lies there, as snow does: the snow sheet's B, 14 Dec.)
static func _add(out: Array, p: Vector2, radius: float, height: float, turn: float) -> void:
	var i := Game.index_of(int(floor(p.y)), int(floor(p.x)))
	if Game.on_farm(i) and Game.field.phase(i) == Game.Phase.GRASS:
		out.append([p, radius, height, turn])


static func _rule(key: String) -> Variant:
	return (WeatherEvents.rule("snow", "drifts") as Dictionary)[key]


## The one mound every drift is: a lumpy dome of radius 1 and height 1, its foot a little ragged.
static func _mound() -> Array:
	if not _parts.is_empty():
		return _parts
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for ri in RINGS + 1:
		var row := []
		var v := float(ri) / RINGS
		for si in SEGMENTS:
			var a := TAU * si / SEGMENTS
			var lump := 1.0 + LUMPS * sin(a * 3.0 + ri) * (1.0 - v)
			var rad := cos(v * PI / 2.0) * lump
			row.append(Vector3(cos(a) * rad, sin(v * PI / 2.0) * (0.85 + 0.15 * sin(a * 2.0)), sin(a) * rad))
		rows.append(row)
	for ri in RINGS:
		for si in SEGMENTS:
			var a: Vector3 = rows[ri][si]
			var b: Vector3 = rows[ri][(si + 1) % SEGMENTS]
			var c: Vector3 = rows[ri + 1][si]
			var d: Vector3 = rows[ri + 1][(si + 1) % SEGMENTS]
			for p: Vector3 in [a, c, b, b, c, d]:
				st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("full", float(WeatherEvents.rule("snow", "most")))
	mesh.surface_set_material(0, mat)
	_parts = [{"mesh": mesh, "shadow": false}]
	return _parts

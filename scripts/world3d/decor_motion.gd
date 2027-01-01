class_name DecorMotion
extends RefCounted
## Things on the farm that move by themselves (a fountain's water, a fire's flames and embers), built so the
## GPU moves them: each is one mesh whose vertex shader animates it from the time, so motion costs no script,
## no extra nodes per drop and one draw per effect (shaders/spray3d, flame3d, water3d, falls3d). Moving parts are kept
## out of the bake (ModelKit.KEEP) and cast no shadow.
##
## Effects are described by data (`spray` takes the shader's settings), so decorations and buildings share
## them: a jet, a cascade off a rim, embers rising, a flame.

## How a spray answers the weather (spray3d's `weather`; docs/WORLD.md): not at all unless it says so.
const SMOKE_THINS := 1.0            # rain thins it and beats it down, the wind carries it
const EMBERS_DIE := 2.0             # none in rain
const STEAM_IN_RAIN := 3.0          # there only while it rains
const DROP_RADIUS := 0.02           # a drop at full size (the shader scales it)
## Grain running off the end of a chute into the bin under it.
const GRAIN_FALL := {"streams": 4, "per_stream": 6, "life": 0.8, "rise": 0.0, "gravity": 0.77, "reach": 0.03,
	"size": 1.0, "colour": Color("#e8b93c")}
## Wine running from a keg's tap into the pail under it.
const POUR := {"streams": 3, "per_stream": 6, "life": 0.36, "rise": 0.0, "gravity": 2.8, "reach": 0.012,
	"size": 0.9, "colour": Color("#8e2f5a")}
## The effects a model's named part can ask for (a part named `smoke_2` smokes): docs/ASSETS.md §1.
## Feed sliding down a chute: the same grain thrown along the part's own way down (its -y, laid along the trough).
## (owner, 23 Dec: slow, half the pace of the blades' tips, 0.17 tiles a second)
const FEED_SLIDE := {"streams": 7, "per_stream": 7, "life": 4.5, "rise": -0.171, "gravity": 0.0, "reach": 0.055,
	"size": 1.15, "end_size": 1.0, "colour": Color("#e8b93c")}
const EFFECTS := {"slide": FEED_SLIDE, "smoke": SMOKE, "steam": STEAM, "jet": JET, "pour": POUR, "grain": GRAIN_FALL,
	"sparkle": SPARKLE, "feathers": FEATHERS}
const SPIN := "spin"     # a part that turns about its own upright (its name carries the speed)
const CLOCK := "clock"   # a clock face's two hands, turned to the farm's hour (ClockHands)
const SWAY := "sway"     # a part that floats: rises, falls and leans a little (Swayer)
const PUFF_SIDES := 8               # a smoke puff's roundness
const PUFF_RINGS := 4
const SPRAY_SHADER := "res://shaders/spray3d.gdshader"
const FLAME_SHADER := "res://shaders/flame3d.gdshader"
const WATER_SHADER := "res://shaders/water3d.gdshader"
const SWIMMER_SHADER := "res://shaders/swimmer3d.gdshader"
const IMAGE_LIFT := 0.003   # how far over the water a swimmer's image lies
const ICE_SHADER := "res://shaders/ice3d.gdshader"
const ICE_FOOT_SHADER := "res://shaders/ice_foot3d.gdshader"
const RIPPLES := "res://art/textures/water_ripples.png"   # the water's ripples (tools/make_water_ripples.py)
const ORBIT_SHADER := "res://shaders/orbit3d.gdshader"
const FALLS_SHADER := "res://shaders/falls3d.gdshader"
const FALL_SIDES := 24   # how round a falling sheet and its rings are

## A bird circling its house, fluttering. A duck paddling round a pond. A bucket bobbing in a well. A
## weathervane swinging with the wind.
# (a bird: a wide loop, wings beating with short glides; gone at night. Owner, 17 Dec: they looked fixed, "just
# rotating" on a tight circle, and flew at night)
const CIRCLING := {"speed": 0.9, "radius": 0.75, "bob": 0.05, "bob_rate": 0.8, "flap": 1.0, "flap_rate": 13.0,
	"shoulder": CIRCLER * WildBird.SHOULDER, "glide": 0.25, "day_only": 1.0}
const PADDLING := {"speed": 0.35, "radius": 0.22, "bob": 0.006, "bob_rate": 0.6, "dip": 1.1}   # (it dabbles)
const BOBBING := {"speed": 0.0, "bob": 0.025, "bob_rate": 0.25}
const VANE := {"speed": 0.45, "swing": 0.7}
## A pennant streaming from its pole: swings quickly and a little, harder in wind.
const FLUTTER := {"speed": 2.4, "swing": 0.28}
## A bell hung from its own top, tolling: it swings forward and back, never round.
const TOLLING := {"speed": 2.6, "toll": 0.42}
const ORBIT := "orbit"   # a named part that goes round or swings by its shader: orbit_<way>_<n>
# The ways a named part may go (`orbit` names a part for the one it is given; a file carries the name):
const ORBITS := {"circling": CIRCLING, "paddling": PADDLING, "bobbing": BOBBING, "vane": VANE, "flutter": FLUTTER,
	"tolling": TOLLING}

## How long the birds that go round by themselves are, beak to tail (WildBird.light)
const CIRCLER := 0.19
const PADDLER := 0.2

## A fountain's jet: arcs of water up from the spout and falling back round it (streams of drops one
## behind another along the same arc read as running water, not specks).
const JET := {"streams": 8, "per_stream": 9, "life": 0.9, "rise": 1.5, "gravity": 3.4, "reach": 0.17,
	"size": 1.35}
## Water spilling over a basin's rim into the one below, in short falling ribbons.
const CASCADE := {"streams": 18, "per_stream": 4, "life": 0.62, "rise": 0.05, "gravity": 2.6,
	"reach": 0.07, "size": 1.1}
## Embers floating up from a fire, glowing (one each: they drift alone).
const EMBERS := {"streams": 10, "per_stream": 1, "life": 1.8, "rise": 0.25, "gravity": -0.05,
	"reach": 0.08, "size": 0.45, "colour": Color("#ffb347"), "glow": 3.0, "weather": EMBERS_DIE}

## Smoke curling up from a chimney: soft grey puffs drifting up and spreading as they rise.
const SMOKE := {"streams": 7, "per_stream": 1, "life": 3.2, "rise": 0.22, "gravity": -0.02, "reach": 0.18,
	"size": 2.2, "end_size": 2.6, "colour": Color("#d9d6d0"), "sheen": 0.15, "round": true, "weather": SMOKE_THINS}

## The steam off an open fire the rain is putting out: pale puffs hissing up, there only while it rains.
const QUENCH := {"streams": 6, "per_stream": 1, "life": 2.0, "rise": 0.3, "gravity": -0.02, "reach": 0.12,
	"size": 1.2, "end_size": 2.4, "colour": Color("#e9ecee"), "sheen": 0.1, "round": true, "weather": STEAM_IN_RAIN}

## Steam rising off a warm pool (the Spa): thin, white, slow, spreading wide.
const STEAM := {"streams": 9, "per_stream": 1, "life": 2.6, "rise": 0.16, "gravity": -0.015, "reach": 0.22,
	"size": 1.8, "end_size": 3.0, "colour": Color("#f4f6f7"), "sheen": 0.1, "round": true, "start_radius": 0.12}

## Glints of light at the rim of something precious (the Barn's VIP badge while VIP is active): a few big
## four-pointed stars, each born on a ring, swelling from nothing and shrinking away where it is, lit by itself
## (`glint`: each is a flat star; the ring lies in the part's own flat, so the part is turned to face).
const SPARKLE := {"streams": 4, "per_stream": 1, "life": 2.4, "rise": 0.0, "gravity": 0.0, "reach": 0.03,
	"start_radius": 0.38, "size": 1.0, "end_size": 0.4, "grow_in": 0.4, "colour": Color("#fffbe6"), "sheen": 1.0,
	"glint": true}
## Feathers drifting down from a coop's loft: a few soft white wisps, let go one at a time, falling slowly and
## wide (a Super Chicken Coop's own life).
const FEATHERS := {"streams": 5, "per_stream": 1, "life": 4.6, "rise": 0.03, "gravity": 0.07, "reach": 0.26,
	"size": 1.1, "end_size": 0.9, "colour": Color("#fbf8f0"), "sheen": 0.2, "round": true}
const GLINT_ARM := 6.0              # a glint's arm, against a drop's radius..
const GLINT_WAIST := 0.2            # ..and its waist, against its arm
const SPILL_CLEAR := 0.005            # a bowl's drops start this far outside its rim..
const RINGS_REACH := 0.32            # ..the rings where its water lands go out this far at most..
const RINGS_LIFT := 0.004            # ..lying this far over the water, from a little inside where the sheet lands
const RINGS_INSET := 0.02
const SHAPES: Array[String] = ["streams", "per_stream", "round", "glint"]   # settings the mesh is built by

static var _materials := {}         # settings -> ShaderMaterial (shared by every effect alike)


## Streams of drops thrown from `at` (in the parent's space) as `settings` say (JET, CASCADE, EMBERS or the
## like: `streams` headings round the circle, `per_stream` drops along each; `start_radius` makes them leave
## from a ring). One mesh, one draw.
static func spray(parent: Node3D, at: Vector3, settings: Dictionary) -> MeshInstance3D:
	var streams := int(settings.get("streams", 8))
	var per := int(settings.get("per_stream", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at, streams, per])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for k in streams:
		# Each stream on its own heading round the circle and its own offset in time; its drops follow
		# one another along it, evenly spaced, so the stream is never empty or bunched.
		var angle := (k + rng.randf_range(-0.2, 0.2)) / streams
		var offset := rng.randf()
		var reach := rng.randf_range(0.7, 1.0)
		for j in per:
			var data := Vector2(fposmod(offset + float(j) / per, 1.0), angle)
			if settings.get("round", false):
				_puff(verts, normals, uv, uv2, data, Vector2(reach, rng.randf()))
			elif settings.get("glint", false):
				_glint(verts, normals, uv, uv2, data, Vector2(reach, rng.randf()))
			else:
				_drop(verts, normals, uv, uv2, data, Vector2(reach, rng.randf()))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material(SPRAY_SHADER, settings)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The drops fly well outside the mesh as built: tell culling where they can reach.
	var span := float(settings.get("start_radius", 0.0)) + float(settings.get("reach", 0.3)) + 0.05
	var rise := float(settings.get("rise", 1.0))
	var life := float(settings.get("life", 1.0))
	var g := float(settings.get("gravity", 3.0))
	var top := maxf(rise * rise / maxf(2.0 * g, 0.01) if g > 0.0 else rise * life - 0.5 * g * life * life, 0.05)
	var bottom := minf(rise * life - 0.5 * g * life * life, 0.0)
	mi.custom_aabb = AABB(Vector3(-span, bottom - 0.05, -span), Vector3(span * 2.0, top - bottom + 0.1, span * 2.0))
	mi.position = at
	mi.set_meta(ModelKit.KEEP, true)
	parent.add_child(mi)
	return mi


## A fountain's bowls spilling over into the water below, the one way for every fountain (owner, 27 Dec: "these two
## fountains dont have the same water physics"): drops off each rim, a sheet running over the lip and down, and rings
## going out where it lands. `bowls`: [profile, reach] each: the profile (radius, height pairs) starts with two
## points on the bowl's lip and ends on the water below; its rings end `reach` from the middle at most. All the
## sheets are one mesh, and all the rings another.
static func spill(parent: Node3D, c: Vector3, bowls: Array) -> void:
	var sheets: Array = []
	var rings: Array = []
	for bowl: Array in bowls:
		var profile: Array = bowl[0]
		var lip_in: Vector2 = profile[0]
		var lip_out: Vector2 = profile[1]
		var landed: Vector2 = profile[-1]
		var drops: Dictionary = CASCADE.duplicate()
		drops["start_radius"] = maxf(lip_in.x, lip_out.x) + SPILL_CLEAR   # (just outside the rim, not inside its stone)
		spray(parent, c + Vector3(0, lip_out.y, 0), drops)
		sheets.append(profile)
		rings.append([landed.y + RINGS_LIFT, landed.x - RINGS_INSET, minf(landed.x + RINGS_REACH, float(bowl[1]))])
	falls(parent, c, sheets)
	landing(parent, c, rings)


## Water running over a rim in a sheet down into the water below (a fountain's bowl into its basin): a band round
## `c` for each of `profiles` (radius, height pairs from the lip down to where it lands), moved by its shader.
static func falls(parent: Node3D, c: Vector3, profiles: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for profile: Array in profiles:
		var lengths := [0.0]
		for k in range(1, profile.size()):
			lengths.append(float(lengths[k - 1]) + (profile[k] as Vector2).distance_to(profile[k - 1]))
		var total := maxf(float(lengths[-1]), 0.001)
		for i in FALL_SIDES:
			for k in profile.size() - 1:
				var quad := []
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := TAU * float(i + corner.x) / FALL_SIDES
					var pr: Vector2 = profile[k + corner.y]
					quad.append([Vector3(cos(a) * pr.x, pr.y, sin(a) * pr.x),
						Vector2(float(i + corner.x) / FALL_SIDES, float(lengths[k + corner.y]) / total)])
				for j: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(((quad[j][0] as Vector3) * Vector3(1, 0, 1)).normalized())
					st.set_uv(quad[j][1])
					st.add_vertex(quad[j][0])
	return _water_part(parent, c, st.commit(), _material(FALLS_SHADER, {}))


## The rings a falling sheet sends out over the water it lands in: a flat ring round `c` for each of `rings`
## ([height, inner radius, outer radius]).
static func landing(parent: Node3D, c: Vector3, rings: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in rings:
		for i in FALL_SIDES:
			var quad := []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * float(i + corner.x) / FALL_SIDES
				var r: float = ring[1 + corner.y]
				quad.append([Vector3(cos(a) * r, ring[0], sin(a) * r),
					Vector2(float(i + corner.x) / FALL_SIDES, corner.y)])
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.set_uv(quad[j][1])
				st.add_vertex(quad[j][0])
	return _water_part(parent, c, st.commit(), _material(FALLS_SHADER, {"rings": true}))


## The falling water of a model that has several falls: its sheets, rings and white water in one mesh (falls3d:
## what each is, in its second UV), so one draw.
static func falling() -> ShaderMaterial:
	if not _materials.has("falling"):
		var m := ShaderMaterial.new()
		m.shader = load(FALLS_SHADER)
		m.resource_name = ModelKit.LIVE_FALLS
		_materials["falling"] = m
	return _materials["falling"]


static func _water_part(parent: Node3D, c: Vector3, mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	mesh.surface_set_material(0, mat)   # (on the mesh: compiled when it is made, ModelKit.bake)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = c
	mi.set_meta(ModelKit.KEEP, true)
	parent.add_child(mi)
	return mi


## The part of a model that asks for `kind` of effect (EFFECTS) at `at`: a node named as a file names it
## (`smoke_3`), with the effect running under it.
static func effect(parent: Node3D, kind: String, at: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = "%s_%d" % [kind, parent.get_child_count()]
	part.position = at
	part.set_meta(ModelKit.KEEP, true)
	parent.add_child(part)
	start(part)
	return part


## Puts `part` (built to turn about its own upright) at `at`, turned by `turn`, as a model's spinning part: a
## node named as a file names it (`spin_55_2`: 0.55 radians a second), merged to a draw, turned by a Spinner.
static func spin(parent: Node3D, at: Vector3, turn: Vector3, part: Node3D, speed: float) -> Node3D:
	ModelKit.shadows(part, true)   # (it casts one shadow, as one thing: one draw)
	var merged := ModelKit.bake(part)
	merged.name = "%s_%d_%d" % [SPIN, roundi(speed * 100.0), parent.get_child_count()]
	merged.position = at
	merged.rotation = turn
	merged.set_meta(ModelKit.KEEP, true)
	parent.add_child(merged)
	start(merged)
	return merged


## Starts what a named part asks for, by its name (docs/ASSETS.md §1): an effect under it, its turning (`spin`),
## or its going round or swinging one of the ways in ORBITS (`orbit`).
static func start(part: Node3D) -> void:
	var words := String(part.name).split("_")
	if words[0] == SPIN:
		var spinner := Spinner.new()
		spinner.speed = (words[1].to_float() if words.size() > 1 else 100.0) / 100.0
		part.add_child(spinner)
	elif words[0] == CLOCK:
		part.add_child(ClockHands.new())
	elif words[0] == SWAY:
		part.add_child(Swayer.new())
	elif EFFECTS.has(words[0]):
		spray(part, Vector3.ZERO, EFFECTS[words[0]])
	elif words[0] == ORBIT and words.size() > 1 and ORBITS.has(words[1]):
		_set_orbiting(part, ORBITS[words[1]])


## Whether `n` is a named part the game knows: one that `start` gives life to, or a mark: of a building's star
## (CrownStars.MARK: it only says where the farm's star floats) or of its signboard (GateSign.MARK).
static func is_part(n: Node) -> bool:
	var kind := String(n.name).split("_")[0]
	return n is Node3D and (kind == SPIN or kind == CLOCK or kind == SWAY or kind == ORBIT or EFFECTS.has(kind)
		or kind == CrownStars.MARK
		or kind == GateSign.MARK or kind == GoldVane.MARK)


## Starts every named part of a model that came from a file.
static func dress(model: Node) -> void:
	for c in model.get_children():
		if is_part(c):
			start(c)
		else:
			dress(c)


## A flame standing on `at`: a tongue `r` wide and `h` tall that flickers and licks upward.
static func flame(parent: Node3D, at: Vector3, r: float, h: float, col: Color, tip: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = r
	mesh.top_radius = r * 0.15
	mesh.height = h
	mesh.radial_segments = 8
	mesh.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material(FLAME_SHADER, {"colour": col, "tip": tip, "height": h})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The cylinder is centred on its middle; the shader measures height from the foot.
	mi.position = at + Vector3(0, h / 2.0, 0)
	mi.extra_cull_margin = h * 0.3
	mi.set_meta(ModelKit.KEEP, true)
	parent.add_child(mi)
	return mi


## Moves `part` (built facing -z at its origin) as `settings` say: round a circle, bobbing, or swinging
## (CIRCLING, PADDLING, BOBBING, VANE; "phase" sets it apart from another like it). Baked to a draw per
## material and moved by orbit3d; returns the part's node, placed at `at` in the parent.
static func orbit(parent: Node3D, at: Vector3, part: Node3D, settings: Dictionary) -> Node3D:
	var baked := ModelKit.bake(part)
	# (bake frees `part`)
	# One of the ways the game knows by name is named for it (`orbit_vane_7`), so a model's file can carry it:
	# a file holds the part as plain paint, and `start` sets it moving again.
	var way: Variant = ORBITS.find_key(settings)
	if way != null:
		baked.name = "%s_%s_%d" % [ORBIT, way, parent.get_child_count()]
	_set_orbiting(baked, settings)
	baked.position = at
	baked.set_meta(ModelKit.KEEP, true)
	parent.add_child(baked)
	return baked


## A songbird of `kind` circling over `at` (WildBird.light); nothing without its file.
static func flier(parent: Node3D, at: Vector3, kind: String) -> void:
	var one := WildBird.light(kind, CIRCLER, WildBird.SPREAD)
	if one != null:
		orbit(parent, at, one, CIRCLING)


## A duck paddling round `at`, a point of the water's top, `tint` over its white.
static func paddler(parent: Node3D, at: Vector3, tint := Color.WHITE, way := PADDLING) -> void:
	var one := WildBird.light("duck", PADDLER, WildBird.FOLDED, true, tint)   # not-ui (a kind's id)
	if one != null:
		orbit(parent, at, one, way)


## Draws every mesh of `part` moving by `settings` (shaders/orbit3d): its colours are in its vertices.
static func _set_orbiting(part: Node3D, settings: Dictionary) -> void:
	var mat := _material(ORBIT_SHADER, settings)
	var reach := float(settings.get("radius", 0.0)) + 0.25
	for c in part.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-reach, -0.1, -reach), Vector3(reach * 2.0, 0.5, reach * 2.0))


## The shared rippling water (one material for every pond, trough, well and basin).
static func water() -> ShaderMaterial:
	return _material(WATER_SHADER, {"ripples": load(RIPPLES)})


## A pond's water: the same ripples, clear over its shallows (PondModel; shaders/water3d `shore_fade`).
static func pond_water() -> ShaderMaterial:
	return _material(WATER_SHADER, {"ripples": load(RIPPLES), "shore_fade": 1.0})


## The ice of the Polar Lodge's lake (IceKit), and its foot in the water: they show the sky the water shows.
static func ice() -> ShaderMaterial:
	var m := _material(ICE_SHADER, {"ripples": load(RIPPLES)})
	m.resource_name = ModelKit.LIVE_ICE
	return m


static func ice_foot() -> ShaderMaterial:
	var m := _material(ICE_FOOT_SHADER, {"ripples": load(RIPPLES)})
	m.resource_name = ModelKit.LIVE_ICE_FOOT
	return m


## A swimmer's image in the water it is on: drawn over its own mesh while it is afloat (shaders/swimmer3d).
static func swimmer() -> ShaderMaterial:
	var m := _material(SWIMMER_SHADER, {"plane": WaterMirror.PLANE + IMAGE_LIFT})
	m.render_priority = 1   # (after the water it lies on, under the rings)
	return m


## One small drop (an octahedron: 8 triangles) at the origin, carrying its data in both UV channels.
static func _drop(verts: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, data: Vector2, data2: Vector2) -> void:
	var r := DROP_RADIUS
	var tips := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
	for k in 4:
		var a: Vector3 = tips[k]
		var b: Vector3 = tips[(k + 1) % 4]
		for pole: Vector3 in [Vector3(0, r * 1.3, 0), Vector3(0, -r * 1.3, 0)]:
			# Clockwise seen from outside (Godot's front faces: the cross product points inward).
			var tri := [pole, a, b] if pole.y > 0.0 else [pole, b, a]
			for v: Vector3 in tri:
				verts.append(v)
				normals.append(v.normalized())
				uv.append(data)
				uv2.append(data2)


## A round puff (a low sphere: PUFF_SIDES around, PUFF_RINGS up) at the origin, for smoke.
static func _puff(verts: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, data: Vector2, data2: Vector2) -> void:
	var r := DROP_RADIUS
	for i in PUFF_RINGS:
		var t0 := PI * i / PUFF_RINGS
		var t1 := PI * (i + 1) / PUFF_RINGS
		for j in PUFF_SIDES:
			var p0 := TAU * j / PUFF_SIDES
			var p1 := TAU * (j + 1) / PUFF_SIDES
			var a := _on_sphere(t0, p0)
			var b := _on_sphere(t0, p1)
			var c := _on_sphere(t1, p0)
			var d := _on_sphere(t1, p1)
			# Two triangles per patch, clockwise seen from outside.
			for v: Vector3 in [a, c, b, b, c, d]:
				verts.append(v * r)
				normals.append(v)
				uv.append(data)
				uv2.append(data2)


## A four-pointed star lying flat at the origin (in the effect's own flat), drawn from both sides.
static func _glint(verts: PackedVector3Array, normals: PackedVector3Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, data: Vector2, data2: Vector2) -> void:
	var arm := DROP_RADIUS * GLINT_ARM
	var rim: Array[Vector3] = []
	for k in 8:
		var reach := arm if k % 2 == 0 else arm * GLINT_WAIST
		rim.append(Vector3(cos(TAU * k / 8.0) * reach, 0.0, sin(TAU * k / 8.0) * reach))
	for facing: Vector3 in [Vector3.UP, Vector3.DOWN]:
		for k in 8:
			var tri: Array[Vector3] = [Vector3.ZERO, rim[k], rim[(k + 1) % 8]]
			# Clockwise seen from outside (Godot's front faces: the cross product points inward).
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(facing) > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v: Vector3 in tri:
				verts.append(v)
				normals.append(facing)
				uv.append(data)
				uv2.append(data2)


static func _on_sphere(theta: float, phi: float) -> Vector3:
	return Vector3(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi))


static func _material(shader_path: String, settings: Dictionary) -> ShaderMaterial:
	var key := shader_path + str(settings)
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(shader_path)
		for k in settings:
			if not k in SHAPES:
				m.set_shader_parameter(k, settings[k])
		_materials[key] = m
	return _materials[key]

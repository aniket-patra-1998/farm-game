class_name PaintedBloom
extends Node3D
## One flower on the farm as a painted picture (docs/WORLD.md "Crops are painted pictures"): a flat card facing the
## camera, as a crop's plot is (PaintedCrops), standing on the flower's tile. Three looks, by the farm's clock: in
## bud until it is ready, open while it stands ready, and the open picture gone dry once it has withered.
## Its pictures are recipes (tools/paint_plants.py, art/painted/blooms), made into textures when first shown.

const ART := "res://art/painted/blooms/%s.paintz"
const PICTURE := Vector2(256, 330)   # a picture's size, in its own pixels..
const FOOT := Vector2(128, 300)      # ..and where the flower stands in it (tools/paint_plants.py)
const HEAD_SHARE := 0.5              # the top of a picture a flower's head alone shows (add_head)
const CHECK := 1.0                   # seconds between looks at the clock
const BUD := "bud"
const OPEN := "open"
const DRY := "dry"
const NEVER := INF   # when a flower that does not wither has withered (its times are Game.now, not the farm clock's)

static var _materials := {}   # "picture|dried" -> ShaderMaterial, shared by every flower showing it
static var _quad: QuadMesh    # the one card every flower is drawn on
static var _families := []    # the flower families (families)

var kind := ""     # its family: rose, tulip..
var heads := 1     # 1, or 3 for a full bloom
var clocked := true   # false: it is only ever shown open (a picture, a flower in a garden): it watches no clock
var _opens := 0.0  # when it is ready (Game.now)
var _dries := NEVER   # ..and when it has withered
var _card: MeshInstance3D
var _look := ""


## The flower `id` (a bloom's catalog id) standing in the middle of footprint `fp`.
static func create(id: String, fp: Vector2i) -> PaintedBloom:
	var out := PaintedBloom.new()
	out.heads = 3 if id.ends_with("_full_bloom") else 1
	out.kind = id.trim_suffix("_full_bloom").trim_suffix("_bloom")
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = PICTURE * PaintedCrops.tiles_per_pixel()
	var quad := _quad
	out._card = MeshInstance3D.new()
	out._card.mesh = quad
	out._card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(out._card)
	# The card faces the camera with the flower's foot on the tile's middle, then comes towards the camera until its
	# lower edge is out of the ground: the picture is where it was on screen, and the grass no longer cuts its foot.
	var b := PaintedCrops.facing()
	var off := Vector2(PICTURE.x * 0.5 - FOOT.x, FOOT.y - PICTURE.y * 0.5) * PaintedCrops.tiles_per_pixel()
	var at := Vector3(fp.x * 0.5, 0.0, fp.y * 0.5) + b.x * off.x + b.y * off.y
	var sunk := maxf(b.y.y * quad.size.y * 0.5 - at.y, 0.0)
	out._card.transform = Transform3D(b, at + b.z * sunk / maxf(b.z.y, 0.01))
	out._show(BUD)
	return out


## Flower `id` open, as a card facing `towards`, standing on the origin (its Market picture: IconMaker; a flower in
## the Bloom Garden; a bouquet's).
static func picture_card(id: String, towards: Basis) -> PaintedBloom:
	var flower := create(id, Vector2i.ZERO)
	flower.clocked = false
	flower._show(OPEN)
	flower._card.transform = Transform3D(towards, Vector3(0.0, flower._quad.size.y * 0.5, 0.0))
	return flower


func _ready() -> void:
	if not clocked:
		return
	var timer := Timer.new()
	timer.wait_time = CHECK
	timer.autostart = true
	timer.timeout.connect(refresh)
	add_child(timer)


## Tells the flower its cycle: it opens at `opens` and has withered at `dries` (Game.now; NEVER: it does not).
func set_cycle(opens: float, dries: float) -> void:
	_opens = opens
	_dries = dries
	refresh()


## The look the clock gives it now.
func look_now() -> String:
	var now := float(Game.now())
	return DRY if now >= _dries else (OPEN if now >= _opens else BUD)


## Shows the look the clock gives it, if that is not what it shows.
func refresh() -> void:
	_show(look_now())


## The look it shows (for tests).
func shown() -> String:
	return _look


func _show(look: String) -> void:
	if look == _look:
		return
	_look = look
	_card.material_override = card_material("%s_%d_%s" % [kind, heads, BUD if look == BUD else OPEN], look == DRY)


## The material of a card showing `picture` (dry: withered), shared by every card showing it; `in_mesh`: for
## a model's cards gathered in one mesh (add), turned to the eye in the shader. Saved in a kept model by its name
## alone (ModelKit.LIVE_BLOOM + its key: ModelStore saves no picture, ModelKit.live makes it again).
static func card_material(picture: String, dried := false, in_mesh := false) -> ShaderMaterial:
	var key := "%s|%s|%s" % [picture, dried, in_mesh]
	if not _materials.has(key):
		var mat := ShaderMaterial.new()
		mat.resource_name = ModelKit.LIVE_BLOOM + key
		mat.shader = PaintedCrops.SHADER
		var image := PaintedCrops.paint_at(ART % picture)
		mat.set_shader_parameter("picture", ImageTexture.create_from_image(image) if image != null else null)
		mat.set_shader_parameter("card", _card_size())
		mat.set_shader_parameter("dried", 1.0 if dried else 0.0)
		mat.set_shader_parameter("snow_dust", 1.0)   # (flowers take winter's dusting; a field's crops do not)
		if in_mesh:
			mat.set_shader_parameter("feet_in_mesh", true)
			mat.set_shader_parameter("foot_at", _foot_offset())
		_materials[key] = mat
	return _materials[key]


## The material `name` stands for (a kept model's cards, saved by name: card_material), or null.
static func material_named(name: String) -> ShaderMaterial:
	if not name.begins_with(ModelKit.LIVE_BLOOM):
		return null
	var key := name.trim_prefix(ModelKit.LIVE_BLOOM).split("|")
	if key.size() < 3:
		return null
	return card_material(key[0], key[1] == "true", key[2] == "true")


static func _card_size() -> Vector2:
	return PICTURE * PaintedCrops.tiles_per_pixel()


## Where a card's middle is from its flower's foot, on the card (tiles, at size 1).
static func _foot_offset() -> Vector2:
	return Vector2(PICTURE.x * 0.5 - FOOT.x, FOOT.y - PICTURE.y * 0.5) * PaintedCrops.tiles_per_pixel()


## Painted flowers open, for a built model (a decoration's bed, pot or bunch): gathered with `begin` and `add`, then
## stood in the model by `end`, one part per picture whatever the number of flowers (one draw), turned to the eye in
## the shader so a turned model still shows them.
static func begin() -> Dictionary:
	return {}


## A flower of the family nearest `col` (family_like) with its foot at `at`, `size` of one on its own tile; `full`:
## a full bloom of three heads.
static func add(batch: Dictionary, at: Vector3, col: Color, size := 1.0, full := false) -> void:
	_add(batch, at, col, size, full, 0.0)


## A flower's head alone, sitting at `at`: for a flower resting among leaves or on a support rather than growing out
## of soil (an arbor's beams, an urn's leaves; a bed, a pot or a bunch shows whole flowers, `add`). It shows the
## top HEAD_SHARE of its picture, the bloom and its upper leaves, and none of the stem and soil a planted one stands
## on (owner, 15 Dec: an arbor's roses looked like whole plants in pots). The same batch as `add`.
static func add_head(batch: Dictionary, at: Vector3, col: Color, size := 1.0, full := false) -> void:
	_add(batch, at, col, size, full, HEAD_SHARE)


## A full bloom of `family` by name with only the top `share` of its picture (a pot's, which has soil of its own).
static func add_part(batch: Dictionary, at: Vector3, family: String, size: float, share: float) -> void:
	var picture := "%s_3_%s" % [family, OPEN]
	if not batch.has(picture):
		batch[picture] = []
	(batch[picture] as Array).append([at, size, share])


static func _add(batch: Dictionary, at: Vector3, col: Color, size: float, full: bool, head: float) -> void:
	var picture := "%s_%d_%s" % [family_like(col), 3 if full else 1, OPEN]
	if not batch.has(picture):
		batch[picture] = []
	(batch[picture] as Array).append([at, size, head])


## Stands the flowers gathered in `batch` in `root`: parts the bake leaves whole.
static func end(root: Node3D, batch: Dictionary) -> void:
	var reach := _card_size().length() + _foot_offset().length()
	for picture: String in batch:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var box := AABB((batch[picture][0] as Array)[0], Vector3.ZERO)
		for flower: Array in batch[picture]:
			box = box.expand(flower[0])
			for uv: Vector2 in Tufts.CARD:
				st.set_normal(Vector3.UP)
				st.set_uv(uv)
				st.set_uv2(Vector2(flower[1], flower[2]))   # (its size, and its head's share when it shows only that)
				st.add_vertex(flower[0])
		var mesh := st.commit()
		var most := 0.0
		for flower: Array in batch[picture]:
			most = maxf(most, float(flower[1]))
		mesh.custom_aabb = box.grow(reach * most)
		mesh.surface_set_material(0, card_material(picture, false, true))   # (compiled when made: ModelKit.bake)
		var mi := MeshInstance3D.new()
		mi.name = "blooms"
		mi.mesh = mesh
		mi.material_override = card_material(picture, false, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(ModelKit.KEEP, true)
		root.add_child(mi)


## The flower family whose colour is nearest `col` (its hue, and how pale it is): a red bed has roses, a purple one
## irises, a white one daisies.
static func family_like(col: Color) -> String:
	var best := ""
	var nearest := INF
	for fam: String in families():
		var own := Color(Game.item_data(fam + "_bloom").get("color", "#ffffff"))
		var turn := absf(fposmod(col.h - own.h + 0.5, 1.0) - 0.5) * minf(col.s, own.s) * 2.0
		var d := turn * turn + pow(col.s - own.s, 2.0) * 0.5
		if d < nearest:
			nearest = d
			best = fam
	return best


## The flower families there are (rose, tulip...), from the catalog: each family's single bloom.
static func families() -> Array:
	if _families.is_empty():
		for id: String in Game.items:
			var it := Game.item_data(id)
			if str(it.get("kind", "")) == "bloom" and id.ends_with("_bloom") and not id.ends_with("_full_bloom"):
				_families.append(id.trim_suffix("_bloom"))
		_families.sort()
	return _families


## Lets go of the shared card and materials (a clean quit; Game.release_statics).
static func release_statics() -> void:
	_materials.clear()
	_families.clear()
	_quad = null

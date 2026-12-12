class_name PaintedBloom
extends Node3D
## One flower on the farm as a painted picture (docs/WORLD.md "Crops are painted pictures"): a flat card facing the
## camera, as a crop's plot is (PaintedCrops), standing on the flower's tile. Three looks, by the farm's clock: in
## bud until it is ready, open while it stands ready, and the open picture gone dry once it has withered.
## Its pictures are recipes (tools/paint_plants.py, art/painted/blooms), made into textures when first shown.

const ART := "res://art/painted/blooms/%s.paintz"
const PICTURE := Vector2(256, 330)   # a picture's size, in its own pixels..
const FOOT := Vector2(128, 300)      # ..and where the flower stands in it (tools/paint_plants.py)
const CHECK := 1.0                   # seconds between looks at the clock
const BUD := "bud"
const OPEN := "open"
const DRY := "dry"
const FAMILIES := ["rose", "tulip", "daisy", "sunflower", "lily", "iris"]   # (data/catalog/blooms.json)
const NEVER := INF   # when a flower that does not wither has withered (its times are Game.now, not the farm clock's)

static var _materials := {}   # "picture|dried" -> ShaderMaterial, shared by every flower showing it
static var _quad: QuadMesh    # the one card every flower is drawn on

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


## The material of a card showing `picture` (dry: withered), shared by every card showing it. Saved in a kept model
## by its name alone (ModelKit.LIVE_BLOOM + picture: ModelStore saves no picture, ModelKit.live makes it again).
static func card_material(picture: String, dried := false) -> ShaderMaterial:
	var key := "%s|%s" % [picture, dried]
	if not _materials.has(key):
		var mat := ShaderMaterial.new()
		mat.resource_name = ModelKit.LIVE_BLOOM + key
		mat.shader = PaintedCrops.SHADER
		var image := PaintedCrops.paint_at(ART % picture)
		mat.set_shader_parameter("picture", ImageTexture.create_from_image(image) if image != null else null)
		mat.set_shader_parameter("card", _card_size())
		mat.set_shader_parameter("dried", 1.0 if dried else 0.0)
		_materials[key] = mat
	return _materials[key]


## The material `name` stands for (a kept model's card, saved by name: card_material), or null.
static func material_named(name: String) -> ShaderMaterial:
	if not name.begins_with(ModelKit.LIVE_BLOOM):
		return null
	var key := name.trim_prefix(ModelKit.LIVE_BLOOM)
	return card_material(key.get_slice("|", 0), key.get_slice("|", 1) == "true")


static func _card_size() -> Vector2:
	return PICTURE * PaintedCrops.tiles_per_pixel()


## A painted flower open, for a built model (a decoration's bed, pot or bunch): its card standing with the flower's
## foot at `at` in `root`, facing the farm's camera, `size` of a flower on its own tile; a part the bake leaves whole.
## `col`: the flower is the family nearest that colour (family_like); `full`: a full bloom of three heads.
static func in_model(root: Node3D, at: Vector3, col: Color, size := 1.0, full := false) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.name = "bloom"
	var quad := QuadMesh.new()
	quad.size = _card_size() * size
	card.mesh = quad
	card.material_override = card_material("%s_%d_%s" % [family_like(col), 3 if full else 1, OPEN])
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := PaintedCrops.facing()
	var off := Vector2(PICTURE.x * 0.5 - FOOT.x, FOOT.y - PICTURE.y * 0.5) * PaintedCrops.tiles_per_pixel() * size
	card.transform = Transform3D(b, at + b.x * off.x + b.y * off.y)
	card.set_meta(ModelKit.KEEP, true)
	root.add_child(card)
	return card


## The flower family whose colour is nearest `col` (its hue, and how pale it is): a red bed has roses, a purple one
## irises, a white one daisies.
static func family_like(col: Color) -> String:
	var best := "daisy"
	var nearest := INF
	for fam: String in FAMILIES:
		var own := Color(Game.item_data(fam + "_bloom").get("color", "#ffffff"))
		var turn := absf(fposmod(col.h - own.h + 0.5, 1.0) - 0.5) * minf(col.s, own.s) * 2.0
		var d := turn * turn + pow(col.s - own.s, 2.0) * 0.5
		if d < nearest:
			nearest = d
			best = fam
	return best


## Lets go of the shared card and materials (a clean quit; Game.release_statics).
static func release_statics() -> void:
	_materials.clear()
	_quad = null

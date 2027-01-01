# Asset architecture

How the game's art (models, animation, materials, pictures, sound) is made, shipped, loaded and drawn. One
design for every kind of asset, so a new or better asset is a new file, never new engine work. It follows what
high-quality mobile and console games do: art is made offline as files, the engine imports it under rules, and
the game only ever asks for an asset by name.

## Rules (the short version)

1. **Looks and smoothness first.** Size is not a constraint up to 250 MB installed; anything that can be made
   ahead of time is made ahead of time, at full quality.
2. **Code never builds art at runtime.** Art is a file. Code places, poses, tints and animates it.
3. **The game asks by name.** Catalog item → asset id → files, through one registry. Nothing else knows a path.
4. **Every asset has a fallback.** A missing or broken asset shows its stand-in, logs once, and CI fails.
5. **Every asset has a budget**, per quality level, checked in CI.

## 1. Authoring: where art comes from

Any tool may make an asset, as long as it writes the interchange format:

| Source | Used for | Writes |
| --- | --- | --- |
| Our builders (`tools/animal_art`, later `tools/building_art`...) | animals, buildings, decor made from rules | glTF 2.0 (`.glb`) |
| Blender, by hand or bought | anything special, heroes, marketing | glTF 2.0 |
| Today's code models (`ModelKit`) | the stand-in until a file exists | exported to glTF by a tool, once |

glTF 2.0 is the interchange: it carries meshes, materials, skeletons, skin weights, animation clips and morph
targets, and Godot imports it natively. Our builders' Python never runs on a phone or in the game.

**Conventions every file follows** (checked by CI, `tools/asset_lint`):
- 1 unit = 1 tile; origin at the footprint's centre on the ground; facing +X.
- Named parts the game needs: `door` / `door_left` (direct children of the root: they swing open on collect),
  `window_*` (where animals look out; the part's scale sizes the head), `yard`, `slot_*`.
- Named parts that move (`DecorMotion.start`): a part named for an effect (`smoke_*`, `steam_*`, `jet_*`,
  `pour_*`, `grain_*`, `sparkle_*`: `DecorMotion.EFFECTS`) starts that effect where it stands; `spin_<speed>_*` turns about
  its own upright (the speed in hundredths of a radian a second); `clock_*` is a clock face's two hands, the hour
  hand and then the minute hand, each built pointing up, turned to the farm's hour (`ClockHands`); `sway_*` floats:
  rises, falls and leans a little (`Swayer`: a moored balloon). The file holds the part and its name, never the effect.
- States: a part named `when_<state>_<value>` shows only in that state (§10.4). States that come and go (ready,
  at work, how full) are switched on the model that stands. A building's level and its construction stage are
  a file each (`{level}` and `{stage}` in its paths in data/assets.json), so only what stands is loaded.
- What a building does not have yet: a part named `when_plan_true` holds the shapes its next size adds, drawn
  as a timber frame with the kit's `kit_frame` material (`BuildingModel._plan`). The builder makes it for every
  building with a next look; a file carries it like any state part, and it shows only on the farm.
- Which kinds may come from files today: buildings, trees, plain decorations and blooms
  (`Objects3D.FILE_KINDS`). Animals, vehicles, young ones and joining fences and hedges get their file path
  with their own step, as they need more than a model (clips, implements, joins).
- Animals: one skeleton per family with standard bone names (`root, hips, spine, neck, head, jaw, tail_*,
  leg_{fl,fr,hl,hr}_{upper,lower,foot}, ear_{l,r}, wing_{l,r}, eye_{l,r}`), so clips are shared by every breed
  of a family (retargeting by name).
- Clips by standard names: `idle, walk, run, graze, eat, peck, hop, waddle, sleep, react, blink, ear_flick,
  wing_flap, display`. Any clip may be missing (see §4).

## 2. Import: rules applied once, when the game is built

Godot's importer turns each `.glb` into a game resource. Per asset type, an import script
(`EditorScenePostImport`, one per type) applies the same rules every time:
- **Levels of detail**: Godot generates them (`meshes/generate_lods`), plus a **shadow mesh**
  (`meshes/create_shadow_meshes`) so shadows cost the low level.
- **Far stand-in (impostor)**: for things seen from the farm's zoomed-out view (trees, buildings, animals), a
  pre-rendered picture from the game's fixed camera angle, drawn as a camera-facing card at far zoom. This is
  how Hay Day/Township-style games keep huge farms cheap: detail costs nothing when it is too small to see.
- **Materials**: every plain material becomes an instance of the master material (§3) with its colour and
  texture (`AssetRegistry.master_for`, as the asset is drawn); a ShaderMaterial the artist chose is kept.
  Textures are compressed for phones (ETC2/ASTC) and given mipmaps.
- **Collision/picking** shape from the footprint, not the mesh.
- **Validation**: triangles, bones, textures and size against the type's budget; a failing asset fails the build.

A building with `thinned` in its record (data/building_models.json) is made lighter once more as it is exported
(`tools/cull_hidden.py`: needs python's numpy and meshoptimizer; without them the export fails and is not stamped).

## 3. Materials: a few master shaders, many instances

All assets draw with a handful of **master shaders** (`shaders/master_*.gdshader`): `solid` (painted, baked
light, rim, optional outline), `foliage` (sway, translucency), `water`, `glass`, `glow`. A material is an
instance with parameters (colour, texture set, shine), never a new shader. All of them read the global shader
values (`wetness`, `snow_cover`, `dark`) so weather and night apply to every asset. Textures of a kind share an
atlas or texture array, so a building is one or two draws whatever its detail.

Today: `master_solid` is the master every plain material in a file becomes (`AssetRegistry.master_for`). A
builder names its materials `paint` or `wall` (`ModelKit.FILE_PAINT`, `FILE_WALL`); those get the parameters
that read each part's shine or surface pattern from its vertex alpha (`alpha_holds`; the patterns are
shaders/surface_patterns.gdshaderinc, shared with the builders' own wall shader). Glass, pools of light, the
shade at a building's foot and water are the kit's single shared materials, put back by the names the file
gives them (`kit_glass`, `kit_glow`, `kit_shade`, `kit_water`, `kit_pond`, `kit_shine`, `kit_frame`: `ModelKit.adopt`). A crafting building is 6 to
10 draws: walls, paint and glass, the yard's lawn, the light pools, the shade, its storage look and its animated parts.

### How a building is put together (30 Dec, measured from the buildings pack; the owner: "poorly assembled")
- Walls carry the building: seen under the eave they stand about as tall as the roof or taller. No size is lower than
  the one before it.
- The side wall is shared out in equal bays, a window in the middle of each, taller than wide, the tops level with the
  door's (`BuildingModel._windows`). A wing, a lean-to or an ell takes its part of the wall and no window stands there
  (`_free_wall`). Main doors go in the gable end where the building allows it: a body deeper than wide turns it to the front.
- Every part ends where the next begins: a corner board under the roof (`_drop`), a slope facing the sky (test 1009).
- What dresses a roof is `GableKit`, told by the roof itself (`crest`): the truss, the brackets, the hayloft door. A small
  or busy gable says `"truss": false`.
- A file has only the faces the camera sees (a building never turns) and one plain shape, `shade_only`, that casts its
  shadow (`ExportBuildings._seen_only`). Tests 1008 to 1010.

## 4. Animation: clips, blended, with layers; crowds on the GPU

- **Near animals** (on screen and close): a `Skeleton3D` driven by an `AnimationTree` state machine
  (idle ↔ walk ↔ graze...), blended, with **additive layers** on top that code drives: look-at, blink, breathing,
  tail sway, the springs we already have (`AnimalMotion`: lean, lag, squash). `AnimalBehaviour` (the mind) only
  chooses states; it never poses bones.
- **Missing clips fall back** along a chain: `waddle → walk → idle`, `peck → graze → eat → idle`,
  `wing_flap → (skip)`. An animal without ears simply never flicks them.
- **Crowds and far animals**: the clips are baked into **vertex animation textures** (every frame's pose stored
  in a texture, read by the vertex shader), and animals are drawn as `MultiMesh` batches with per-instance
  clip, time and tint. Hundreds of animals cost a few draws and almost no CPU (the technique in GPU Gems 3,
  "Animated crowd rendering").
- **Animation LOD**: close animals update every frame, mid every other, far ones run on the GPU only.

## 5. The registry: one way to ask for an asset

`AssetRegistry` (scripts/world3d/asset_registry.gd) maps an asset id to its file and budget, from
`data/assets.json` (budgets per kind live there too):

    "cow": {"model": "res://art/animals/cow.glb", "family": "cow", "impostor": true, "budget": "animal"}

`AssetRegistry.instance(id, state)` returns a ready node in that state (from a shared, already-loaded
resource); `Objects3D` and `ItemIcons` ask it first. (Batches for `MultiMesh` crowds come with the animals.) Callers never load paths. If the file is missing, the
registry returns today's code-built model (`ModelKit`) as the stand-in, so moving to files can go one asset at a
time and nothing ever breaks.

## 6. Loading: in the background, before it is needed

- A farm's **asset list** (every id on it) is known from the save. The loading screen loads them on worker
  threads (`ResourceLoader.load_threaded_request`) and shows progress; the farm appears whole, nothing pops in.
- The Market and inbox preload what their visible cards need, and whatever is being placed.
- Loaded resources are shared and counted; ones no longer on the farm are let go past a memory budget.

## 7. Budgets per quality level (data/perf_budget.json)

| | low | mid | high |
| --- | --- | --- | --- |
| animal, near (triangles) | 2,500 | 5,000 | 8,000 |
| building, near | 8,000 | 15,000 | 30,000 |
| texture per asset | 256² | 512² | 1024² |
| draws on the showcase | 600 | 900 | 1,400 |

Lower levels use lower LODs sooner (`Quality`), not different assets. CI renders the showcase on every level and
fails a change that breaks a budget.

## 8. Pictures and sound

- **Item pictures** are rendered from the same assets by CI (`tools/bake_icons`), never on a phone.
- **People's pictures** (`art/portraits`: the two farmers, the six neighbours) are drawn by
  `tools/make_portraits.py`; a look's `portrait` names one and `PortraitIcon` shows it.
- **Loading pictures** (`art/loading`: the app icon's farm, wide, at dusk, dawn and night, and the windmill's
  sails) are drawn by `tools/make_loading_art.py` from the icon's own drawing (`tools/make_app_icon.py`);
  `data/loading_screens.json` lists them and what moves in each, and `LoadingScene` shows one at random.
- **Fallen leaves** (`art/textures/fallen_leaves.png`, 27 Dec): our own drawing, by `tools/make_fallen_leaves.py`:
  the leaves that fall, lie and float in autumn, and one now and then all year.
- **A tree's clump of leaves** (`art/textures/leaf_clump.png`, 11 Dec): our own drawing, by
  `tools/make_leaf_clump.py`. Every leafy crown is covered in it (`TreeModel._sprayed`, `shaders/crown3d.gdshader`):
  its red is how light each leaf is, its alpha the cut-out. Nothing in it comes from a kit or another game.
- **One of each part** (11 Dec): a part that turns up in more than one place is made once, in `FarmParts`
  (the fence's post and arm) or as the placed decoration itself (`FarmParts.decor`: hay bale, lamp post), and
  used everywhere at that one size. A new building or decoration takes its fence, bale, lamp from there.
- **The animals' fine coats** (`art/textures/coat_grain.png`, 22 Dec): our own drawing, by
  `tools/make_coat_grain.py`: hair, wool and feathers, a coat to a channel. An animal's file says which it wears
  (`weave_of` in `tools/animal_art/animal_art/export.py`, by its material's name) and where each point lies on it;
  `master_solid.gdshader` draws it over the painted colour. Fine, even and combed one way (owner, 31 Dec: it was
  "too haphazard and coarse"): no strand, curl or feather has a hard edge or a dark line round it, and the tufts that
  stand on the skin (`locks.KINDS`) lie as their neighbours do.
- **The water's ripples** (`art/textures/water_ripples.png`, 23 Dec): our own drawing, by
  tools/make_water_ripples.py: one tile, red and green its slope, blue the light it gathers on the bed, alpha clouds.
- **The shaders' noise** (`art/textures/value_noise.png`, 23 Dec): a table of random numbers, our own, by
  `tools/make_value_noise.py`; every shader's patches read it (`shaders/value_noise.gdshaderinc`), none works out its own.
- **The ground's grass** (`art/textures/grass_tuft.png`, `grass_grain.png`, 11 Dec): our own drawings, by
  `tools/make_grass_art.py`: a soft tuft the lawn's tufts are cut from, and a tiling grain laid over the painted lawn.
- **Sound**: recordings (`.ogg`) or recipes baked by CI; the registry maps sound ids the same way.

## 9. Checks in CI

- `tests/suites/assets_test.gd`: every listed asset loads and fits its triangle and draw budgets and its
  footprint; a real glTF fixture (tests/fixtures, made by tools/make_asset_fixture.gd) goes through Godot's
  import (shadow meshes) and the registry's rules; states, named parts, kept materials and the stand-in
  fallback work. (Bone and clip names come with the animals.)
- Contact sheet and turntables of every asset; screenshot comparison against the last build.
- The performance probe on the showcase per quality level, against the budgets.

## 10. Contracts the rest depends on

These decide whether the system holds up for years. Each is fixed once and checked in CI.

1. **Art direction bible** (`docs/ART_BIBLE.md`: the new animals' style, with reference sheets): shape language, proportions per family,
   palette, how light and colour are painted, line and outline, how cute vs real, how readable at the farthest
   zoom (silhouette test). Every asset, from any source, is reviewed against it. Without it, assets from our
   builders, Blender and bought packs never look like one game.
2. **The camera contract**: orthographic, turned 45° and tilted 30° down (`IsoProjection.PITCH`: tiles are
   twice as wide as tall, the 2:1 view of FarmVille), looking toward the farm's back corner; zoom from about
   `CLOSEST_TILES` (3.5) tiles across to `FURTHEST_OUT` past the whole farm; never rotated. Impostors, item pictures and the bible's readability rules are made for exactly this
   view; if the camera ever rotates, impostors need several angles, so the contract is written down.
3. **The lighting model**: a real-time sun (elevation 9°–58° over the day, `Farm3D.SUN_*`, the moon at night), a
   soft fill from the other side and a coloured ambient (day, night, weather move them, `Farm3D`), soft ambient occlusion
   baked into each asset's colours (never lightmaps: things on a farm move), contact shades under everything,
   real shadows from the sun on mid and up. The master shaders implement it; assets never bring their own lights.
4. **Asset states**: every way a thing changes on the farm is one mechanism, named in the file: building levels
   and construction stages (named child nodes `level_2`, `stage_1`...), ready, withered, empty or full, door
   open, seasons and snow (master material parameters), and animal clips. The game sets a state by name; an asset
   without that state ignores it.
5. **Gameplay is not art**: footprint, picking shape, slots and attach points come from the catalog; the art must
   fit inside its footprint (checked), and saves never name an art file. Replacing all the art never touches a
   save or a rule.
6. **Variation without new files**: tint, pattern and wear per placed thing are per-instance shader values; a new
   breed colour is a row of numbers, not a model.
7. **One world**: the 2D world is retired when the registry lands; keeping it would double every asset.

## 11. Production realities

- **Store size**: an Android App Bundle's base module may be up to 500 MB compressed (4 GB a device in all;
  developer.android.com/guide/app-bundle/faq, checked November 2026), so
  the 250 MB target ships as one module with no asset packs.
- **Repository**: generated files are not committed; CI builds them from their sources (builder code, `.blend`
  files) and caches them by the sources' hash. Hand-made binary sources (`.blend`, bought packs) live in Git LFS.
  Every builder is deterministic: the same source gives the same file.
- **Provenance**: the registry records each asset's source and licence (made here, bought, commissioned).
- **Shader warm-up**: the loading screen draws every master material with every mesh format once, off screen,
  so the first time a thing appears never hitches (Godot's ubershaders cover most of it; this removes the rest).
- **Effects, interface, sound** follow the same rules: particles and effects are assets with budgets; the
  interface's pictures, fonts and nine-slices are one atlas; music and ambience are recordings, loudness-matched.
- **Real phones decide**: CI measures CPU and draw calls but not a phone's GPU, heat or battery. A low and a mid
  reference phone run the showcase after each big change (the in-game readout, Settings > Testing); their numbers
  set the budgets in §7, and the frame rate held after 10 minutes is the number that counts.
- **Godot gaps we fill ourselves**: far impostors and vertex-animation crowds are not built into Godot; both are
  well-known techniques we write once (a baker tool and two shaders). An `AnimationTree` per animal costs CPU on a
  phone, so only near animals get one; mid animals play plain clips; far ones run on the GPU.
- **Moving over safely**: one family at a time, behind a switch, each with a before-and-after screenshot and
  performance comparison; the stand-in stays until the file version wins on both.

## Licensed models (a pack whose licence forbids re-uploading its files)
- The LowPoly_Farm_02 pack's looks are decoration variants kept beside ours (owner, 16 Dec): each catalog entry
  names its model (`pack`) and the decoration it is a variant of (`fallback`); data/pack_looks.json holds how each
  is coloured and sized. Only names are in git, never a pack file or anything made from one.
- `tools/pack_import.tscn` makes each into `art/licensed/<id>.scn` (git-ignored) from the original download
  (`--fbx=`, default tools/_lowpoly/farm02.fbx, also ignored): its pieces coloured by our rules in our paint, its
  lantern glass the kit's live glass, sized to its original, one draw a material, held to the decoration budget
  (2,500 triangles a tile, at most a building's; a look over it is simplified with Godot's own levels of detail).
- `DecorModel.build` draws the file where it exists and otherwise the original, whole (test 842): CI and any build
  without the files show our own decorations in their place. Market pictures are drawn by tools/make_item_icons.py
  (our own art) and the in-game pictures are made from the model on the device, so no picture of a pack file is
  kept either.
- The files live in the private repository aniket-patra-1998/farm-game-licensed; the phone build (apk.yml) clones
  it with its read-only deploy key, the secret `LICENSED_ART_KEY`, and keeps no Play bundle without them (the
  testers' APKs are still made, with the originals).
- The licence's terms (it says "no AI") are the owner's to settle before release.

## Licensed models (bought, or free under a licence that forbids re-uploading the file)
The owner's decision, 9 Dec 2026: this repository is public, so a model whose licence forbids redistribution is
NEVER committed, not even reduced or restyled (a changed copy is still the artist's work, and a public repository is
a download page; git history cannot be undone). Shipping it inside the game is the permitted use.
- Its file lives in `art/licensed/` (ignored by git), made from the original download by `tools/make_statue.py`
  (ours, in the repository). `DecorModel._carved_statue` draws it; where the file is missing (CI, a tester build)
  the farm's own lion stands there in the same stone.
- How builds get the file (owner, 10 Dec: the bought lion stays, from a private store): the private repository
  `aniket-patra-1998/farm-game-licensed` holds the game-ready files (`lion_statue.obj`) at its top. The phone and
  the desktop builds (apk.yml, desktop.yml; tools/fetch_licensed.sh) clone it with the secret `LICENSED_ART_KEY` (the private half of that repository's
  read-only deploy key "farm-game build") before the import, and refuses to sign a Play bundle without the lion. With no secret, a
  build goes on with our own lion. A new licensed file: make it with `tools/make_statue.py`, push it there.
- Keep with each: where it came from, its licence as shown on the day, and who may use it.

| File | From | Licence (as shown 9 Dec 2026) |
|---|---|---|
| `art/licensed/lion_statue.obj` | CGTrader, "Stone Lion Statue" (free), downloaded by the owner as `Lion_statue_printready.stl` | Royalty Free License (no AI): own projects, remixing and commercial use allowed; no selling or re-uploading the file; no training of AI models |

## Standing together (borders, entrances, anything that joins)

Players build with these pieces: a ring of hedge with an arch in it, a paddock with a gate, a walled court. A
piece is finished when it looks right **alone and in a run**, never one of the two.

1. **One piece cut in two.** What a run reaches up to (an arch) is made of the run's own stuff where they meet:
   the same thickness, paints, height at the join, capping and trim (a hedge arch is a hedge that rises and turns
   over; a stone arch is the wall's stones; a ranch arch has the fence's wood). Build it from the run's constants
   and paints (`LinkModels`), not from look-alikes.
2. **Out to the tile's edge.** A run ends at its tile's edge, so the other piece's posts stand there too
   (`Linking.is_met`: such a piece is not shrunk inside the tile's border). No gap, no step.
3. **Joined by data.** data/linking.json: `joins` for pieces of a run, `meets` for what a run reaches up to (at
   its posts, never across its way through: `LinksSystem._reaches`). No piece names in code.
4. **All four turns.** A piece turns a quarter at a time, four ways round (`GameState.turn_of`): true turns,
   never a mirror, lit and read the same each way. Give anything with a face a back worth looking at.
5. **The check.** `tools/border_shot.tscn` lays every such piece in a ring of every run that meets it, turned and
   not, and alone beside it, on a real farm. Look at its pictures before a joined piece is shown to the owner,
   and again after any change to a run's shape or paints. Tests 703 (links) and 704 (world3d) hold the joining
   and the edges; the eye holds the rest.

## Order of work

1. The contracts (§10: art bible, camera, lighting, states), then the registry with stand-in fallback, master
   shaders, import scripts with LODs and validation (no visible change).
2. Animals on it: the animal builder writes `.glb` with family skeletons and clips; AnimationTree near, vertex
   animation crowds far; impostors.
3. Background loading and the loading screen's asset list.
4. Buildings, trees, decor and crops moved to files, family by family.
5. Budgets per level enforced in CI; old code-built models kept only as stand-ins.

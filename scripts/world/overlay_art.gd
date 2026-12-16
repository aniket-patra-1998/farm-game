class_name OverlayArt
extends RefCounted
## What the farm's 2D overlay draws over the 3D farm (FarmGrid.draw_overlay_on): a placing footprint, the homes lit
## up for what is carried, a home's count sign, the layout bonus's tag and a stray's heart. These are all the 2D
## drawing the 3D game still uses, so the old 2D world's drawing (PlaceholderArt, AnimalArt) is never compiled on a
## phone.

const DASH := 14.0          # px, a dash of the next land's border (and the gap after it)
const DASH_WIDTH := 3.0     # px, its white line
const DASH_UNDER := 6.0     # px, the soft dark line under it, so it reads on bright grass
const OWNER_TINT := 0.16     # how strongly a refused place's owner's plot is tinted red
const CROSS_WIDTH := 3.0   # px, the white cross over a place that can't be used (colour-blind players)


## Tinted footprint shown while placing: green where it fits, red, crossed, where it doesn't.
static func draw_footprint(ci: CanvasItem, corners: PackedVector2Array, ok: bool) -> void:
	var fill := Color(0.45, 0.95, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.25, 0.4)
	ci.draw_colored_polygon(corners, fill)
	var edge := PackedVector2Array(corners)
	edge.append(corners[0])
	ci.draw_polyline(edge, Color(1, 1, 1, 0.9), 2.5)
	if not ok:
		_cross(ci, corners)


## The whole plot of whatever a refused place belongs to: a soft red over it and a white dashed ring round it (a
## building's own ground can look like open grass: this shows where it ends; never colour alone).
static func draw_owner_ground(ci: CanvasItem, corners: PackedVector2Array) -> void:
	ci.draw_colored_polygon(corners, Color(1.0, 0.3, 0.25, OWNER_TINT))
	var ring := PackedVector2Array(corners)
	ring.append(corners[0])
	draw_dashed_outline(ci, ring)


## A white cross corner to corner over a place that can't be used, so it never rests on red against green alone
## (colour-blind players, 4 Dec).
static func _cross(ci: CanvasItem, corners: PackedVector2Array) -> void:
	ci.draw_line(corners[0], corners[2], Color(1, 1, 1, 0.9), CROSS_WIDTH, true)
	ci.draw_line(corners[1], corners[3], Color(1, 1, 1, 0.9), CROSS_WIDTH, true)


## A home that will take what is carried, picked out the way the original does: a glowing line round the building
## itself (`hull` is its outline on screen), pulsing faster under the finger.
static func draw_home_outline(ci: CanvasItem, hull: PackedVector2Array, hovered: bool, t: float) -> void:
	var col := Color(0.45, 1.0, 0.45)
	var pulse := 0.5 + 0.5 * sin(t * (6.0 if hovered else 3.0))
	if hovered:
		ci.draw_colored_polygon(hull, Color(col, 0.10 + 0.08 * pulse))
	ci.draw_polyline(hull, Color(col, 0.30 + 0.15 * pulse), 10.0 if hovered else 7.0, true)
	ci.draw_polyline(hull, Color(col.lightened(0.45), 0.95), 3.5 if hovered else 2.5, true)


## A home lit up while an animal (or tree, or vehicle) is dragged: a glowing ring on its ground, green
## if it has room, amber if not; brighter, with a pulse that grows, under the finger.
static func draw_home_highlight(ci: CanvasItem, corners: PackedVector2Array, fits: bool, hovered: bool,
		t: float) -> void:
	var col := Color(0.45, 1.0, 0.45) if fits else Color(1.0, 0.72, 0.25)
	var pulse := 0.5 + 0.5 * sin(t * (6.0 if hovered else 3.0))
	var centre := (corners[0] + corners[2]) / 2.0
	var grow := 1.0 + (0.06 + 0.05 * pulse if hovered else 0.02 * pulse)
	var ring := PackedVector2Array()
	for v in corners:
		ring.append(centre + (v - centre) * grow)
	ci.draw_colored_polygon(ring, Color(col, (0.28 if hovered else 0.14) + 0.1 * pulse))
	var edge := PackedVector2Array(ring)
	edge.append(ring[0])
	ci.draw_polyline(edge, Color(col, 0.35), 9.0 if hovered else 6.0, true)
	ci.draw_polyline(edge, Color(col.lightened(0.4), 0.95), 3.0 if hovered else 2.0, true)
	if not fits:   # (full: a cross as well as amber, never colour alone)
		_cross(ci, ring)


## The "inside / spaces" sign in front of a building. Drawn after the whole farm,
## because it hangs past the footprint and the ground in front would cover it.
static func draw_count_sign(ci: CanvasItem, g: PackedVector2Array, inside: int, capacity: int) -> void:
	var c := (g[0] + g[2]) / 2.0
	var sign_pos := c.lerp(g[2], 0.78) + Vector2(-34, 22)
	ci.draw_rect(Rect2(sign_pos, Vector2(68, 24)), Color("#fbefd2"))
	ci.draw_rect(Rect2(sign_pos, Vector2(68, 24)), Color("#5c3a1e"), false, 2)
	ci.draw_string(
		ThemeDB.fallback_font,
		sign_pos + Vector2(0, 18),
		"%d/%d" % [inside, capacity],
		HORIZONTAL_ALIGNMENT_CENTER,
		68,
		16,
		Color("#3a2614")
	)


## A small green tag over a spot, for a bonus (the layout's "+10%").
static func draw_bonus_tag(ci: CanvasItem, at: Vector2, text: String) -> void:
	var box := Rect2(at + Vector2(-32, -12), Vector2(64, 24))
	ci.draw_rect(box, Color("#e4f4c8"))
	ci.draw_rect(box, Color("#3f7a2a"), false, 2)
	ci.draw_string(ThemeDB.fallback_font, box.position + Vector2(0, 18), text, HORIZONTAL_ALIGNMENT_CENTER, 64, 16,
		Color("#24501a"))


## A heart in a bubble over a stray animal: tap to adopt.
static func draw_stray_marker(ci: CanvasItem, at: Vector2) -> void:
	ci.draw_circle(at, 16, Color("#fffaf0"))
	ci.draw_arc(at, 16, 0, TAU, 24, Color("#5c3a1e"), 2)
	var red := Color("#e2453c")
	ci.draw_circle(at + Vector2(-4, -2), 5, red)
	ci.draw_circle(at + Vector2(4, -2), 5, red)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, 0), at + Vector2(9, 0), at + Vector2(0, 10)]), red)


## The land the next expansion adds (FarmGrid.next_land_outline): a white dashed line round it, over a soft dark
## one so it reads on grass in any light (FarmVille 3's border). An empty outline draws nothing.
static func draw_dashed_outline(ci: CanvasItem, outline: PackedVector2Array) -> void:
	for k in range(outline.size() - 1):
		ci.draw_dashed_line(outline[k], outline[k + 1], Color(0, 0, 0, 0.18), DASH_UNDER, DASH, true, true)
	for k in range(outline.size() - 1):
		ci.draw_dashed_line(outline[k], outline[k + 1], Color(1, 1, 1, 0.9), DASH_WIDTH, DASH, true, true)

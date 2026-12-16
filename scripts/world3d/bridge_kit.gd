class_name BridgeKit
extends RefCounted
## An arched wooden footbridge, built as the pack's arched bridges are (owner, 16 Dec; claude/duck-pond-design):
## two curved side beams carry it and make its arch, planks lie across between them, a few capped posts stand up
## each side (taller ones at the ends) under one slim handrail that follows the arch. Its ends come down flush
## onto what they stand on.

const BEAM_DEEP := 0.05     # a side beam: this deep, this thick
const BEAM_THICK := 0.024
const PLANK := 0.06         # a plank's width along the bridge, a gap between each, its thickness, its tones
const PLANK_GAP := 0.008
const PLANK_THICK := 0.012
const PLANK_TONE := 0.08
const POSTS := 4            # posts up each side, ends included
const POST := 0.014         # half a post's width; an end post stands this much taller, under a cap
const END_TALLER := 0.04
const RAIL := 0.018         # the handrail's thickness, this high over the deck
const RAIL_HIGH := 0.2
const SEGMENTS := 12        # the arch drawn in this many straight pieces


## A bridge from `a` to `b` (its two ends, the tops of what they stand on), `width` across, its middle `rise`
## over the straight line between its ends; its posts and beams `wood`, its planks `deck`.
static func arched(root: Node3D, a: Vector3, b: Vector3, width: float, rise: float, wood: Color,
		deck: Color) -> void:
	var run := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := run.length()
	if length < 0.05:
		return
	var along := run / length
	var across := Vector3.UP.cross(along).normalized()
	var beam := ModelKit.paint(wood)
	# The planks, each across the deck, tilted with the arch where it lies.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(a) + str(b))
	var n := maxi(3, roundi(length / PLANK))
	var plank := length / n
	for k in n:
		var t := (k + 0.5) / n
		var dir := _dir(a, b, rise, along, length, t)
		var tone := rng.randf_range(-PLANK_TONE, PLANK_TONE)
		var mi := ModelKit.box(root, Vector3(-width / 2.0, -PLANK_THICK, -(plank - PLANK_GAP) / 2.0),
			Vector3(width / 2.0, 0, (plank - PLANK_GAP) / 2.0),
			ModelKit.paint(deck.lightened(tone) if tone > 0.0 else deck.darkened(-tone)))
		if mi != null:
			mi.transform = Transform3D(_basis(dir, across), _at(a, b, rise, t))
	# The two side beams and the handrail over each, piece by piece along the arch.
	for side: float in [-1.0, 1.0]:
		var edge := across * side * (width / 2.0 + BEAM_THICK / 2.0)
		for k in SEGMENTS:
			var p0 := _at(a, b, rise, float(k) / SEGMENTS) + edge
			var p1 := _at(a, b, rise, float(k + 1) / SEGMENTS) + edge
			_piece(root, p0 + Vector3(0, -BEAM_DEEP / 2.0 + 0.004, 0), p1 + Vector3(0, -BEAM_DEEP / 2.0 + 0.004, 0),
				Vector2(BEAM_THICK, BEAM_DEEP), across, beam)
			_piece(root, p0 + Vector3(0, RAIL_HIGH, 0), p1 + Vector3(0, RAIL_HIGH, 0), Vector2(RAIL, RAIL), across,
				beam)
		# The posts, a cap on each end one.
		for k in POSTS:
			var t := float(k) / (POSTS - 1)
			var p := _at(a, b, rise, t) + edge
			var end := k == 0 or k == POSTS - 1
			var top := p.y + RAIL_HIGH + (END_TALLER if end else RAIL / 2.0)
			ModelKit.box(root, Vector3(p.x - POST, p.y - BEAM_DEEP + 0.004, p.z - POST), Vector3(p.x + POST, top,
				p.z + POST), beam, false)
			if end:
				ModelKit.box(root, Vector3(p.x - POST * 1.6, top, p.z - POST * 1.6), Vector3(p.x + POST * 1.6,
					top + 0.012, p.z + POST * 1.6), ModelKit.paint(wood.darkened(0.2)), false)


## The deck's top at `t` along the bridge (0 at `a`, 1 at `b`): on the line between its ends, lifted by the arch.
static func _at(a: Vector3, b: Vector3, rise: float, t: float) -> Vector3:
	var p := a.lerp(b, t)
	p.y += rise * 4.0 * t * (1.0 - t)
	return p


## Which way the deck runs at `t`, climbing with the arch.
static func _dir(a: Vector3, b: Vector3, rise: float, along: Vector3, length: float, t: float) -> Vector3:
	return (along * length + Vector3(0, b.y - a.y + rise * 4.0 * (1.0 - 2.0 * t), 0)).normalized()


## A turn that lays a box's length along `dir`, its width along `across`.
static func _basis(dir: Vector3, across: Vector3) -> Basis:
	return Basis(across, dir.cross(across).normalized(), dir)   # (`across` level and square to `dir`: its up is up)


## A straight timber from `p0` to `p1`, `size` (its width across, its depth) thick.
static func _piece(root: Node3D, p0: Vector3, p1: Vector3, size: Vector2, across: Vector3, mat: Material) -> void:
	var length := p0.distance_to(p1)
	if length < 0.001:
		return
	var mi := ModelKit.box(root, Vector3(-size.x / 2.0, -size.y / 2.0, -length / 2.0 - 0.002), Vector3(size.x / 2.0,
		size.y / 2.0, length / 2.0 + 0.002), mat, false)
	if mi != null:
		mi.transform = Transform3D(_basis((p1 - p0) / length, across), (p0 + p1) / 2.0)

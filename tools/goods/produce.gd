# gdlint: disable=max-line-length
extends "res://tools/goods/kit.gd"
## What the goods are made from, each as it lies on a table, its foot at `at` and `s` times its own size (about a sixth of
## a unit). Any ingredient may stand beside any good: `beside` finds its maker by the ingredient's id.


func beside(id: String, at := Vector3(0.23, 0, 0.1), s := 1.0) -> void:
	group(at, Vector3.ZERO, s, func() -> void: call(id))


func _grapes(col: String, light: String) -> void:
	for k in 34:
		var t := k / 33.0
		var wide := 0.11 * sin(PI * clampf(0.94 - t * 0.9, 0, 1)) + 0.004
		ball(Vector3(0.3 * (t - 0.5), 0.055 + wide * 0.55 * (1.0 + sin(k * GOLDEN)), wide * cos(k * GOLDEN) * 1.05), 0.053,
			col if k % 3 else light, Vector3.ONE, 0.35)
	rod([Vector3(-0.14, 0.11, 0), Vector3(-0.18, 0.22, -0.01), Vector3(-0.15, 0.26, 0)], [0.012, 0.01, 0.012], "7a5a36")
	leaf(Vector3(-0.15, 0.2, 0.02), 0.19, 1.2, "5f9f3c", -0.15)


func grapes() -> void:
	_grapes("6a2f8f", "834aa6")


func white_grapes() -> void:
	_grapes("a9c94a", "c3dc6c")


func _plum(at: Vector3, col: String, s: float, turn: float) -> void:
	ball(at + Vector3(0, 0.085 * s, 0), 0.09 * s, col, Vector3(0.95, 1.0, 0.95), 0.35)
	rod([at + Vector3(0, 0.165, 0) * s, at + Vector3(0.012, 0.215, 0) * s], [0.007 * s, 0.008 * s], "6b4a2a", 0.0, 8)
	leaf(at + Vector3(0.0, 0.18, 0) * s, 0.13 * s, turn, "62a33e", -0.3)


func plums() -> void:
	_plum(Vector3(-0.08, 0, 0), "6b3fb0", 1.15, 0.9)
	_plum(Vector3(0.07, 0, -0.1), "5b3299", 1.05, 2.0)
	_plum(Vector3(0.05, 0, 0.1), "7a4dc0", 0.95, 0.2)


func _bramble(at: Vector3, s: float, col: String, light: String, turn: float) -> void:
	group(at + Vector3(0, 0.07 * s, 0), Vector3(0, turn, 1.1), s, func() -> void:
		for k in 34:
			ball(spread(k, 34) * Vector3(0.056, 0.078, 0.056), 0.0235, col if k % 3 else light, Vector3.ONE, 0.4)
		for k in 5:
			ball(Vector3(cos(TAU * k / 5) * 0.03, 0.088, sin(TAU * k / 5) * 0.03), 0.022, "6aa843", Vector3(1, 0.4, 1), 0.05)
		rod([Vector3(0, 0.085, 0), Vector3(0.01, 0.13, 0)], [0.007, 0.006], "6aa843", 0, 8))


func blackberries() -> void:
	_bramble(Vector3(-0.1, 0, 0.04), 1.25, "3b1b46", "5c2a66", 0.3)
	_bramble(Vector3(0.05, 0, -0.05), 1.3, "3b1b46", "5c2a66", -0.5)
	_bramble(Vector3(0.07, 0, 0.12), 1.2, "44204f", "66306f", 1.0)
	leaf(Vector3(-0.08, 0.05, -0.1), 0.2, 0.9, "5f9f3c", 0.45)


func raspberries() -> void:
	_bramble(Vector3(-0.1, 0, 0.04), 1.3, "d4315c", "e9557c", 0.3)
	_bramble(Vector3(0.05, 0, -0.05), 1.3, "c92852", "e9557c", -0.5)
	_bramble(Vector3(0.07, 0, 0.12), 1.2, "d4315c", "f0688c", 1.0)
	leaf(Vector3(-0.08, 0.05, -0.1), 0.2, 0.9, "5f9f3c", 0.45)


func _berries(col: String, light: String, r: float, crowned: bool) -> void:
	for k in 9:
		var at := strewn(k, 9, 0.15) + Vector3(0, r, 0)
		if k > 5:
			at = strewn(k - 6, 3, 0.07) + Vector3(0, r * 2.55, 0)
		ball(at, r, col if k % 3 else light, Vector3(1, 0.94, 1), 0.4)
		if crowned:
			ball(at + Vector3(0.1, 0.8, 0.5) * r, r * 0.34, "26305f", Vector3(1, 0.6, 1), 0.0)
	leaf(Vector3(-0.08, 0.06, -0.06), 0.15, 2.4, "5f9f3c", 0.5)
	leaf(Vector3(0.1, 0.05, 0.02), 0.14, 1.0, "6aa843", 0.2)


func blueberries() -> void:
	_berries("3f55b5", "5d74d0", 0.058, true)


func cranberries() -> void:
	_berries("b3152f", "d2344a", 0.05, false)


func pumpkins() -> void:
	for k in 10:
		ball(Vector3(cos(TAU * k / 10) * 0.095, 0.12, sin(TAU * k / 10) * 0.095), 0.125, "ee8420" if k % 2 else "e2721a",
			Vector3(0.78, 0.95, 0.78), 0.2)
	rod([Vector3(0, 0.2, 0), Vector3(0.006, 0.26, 0), Vector3(0.044, 0.31, 0.012)], [0.037, 0.021, 0.025], "6f8a3a", 0.05)


func squash() -> void:   # a yellow crookneck
	for k in 2:
		group(Vector3(-0.02 + 0.07 * k, 0, -0.05 + 0.13 * k), Vector3(0, -0.3 + 0.5 * k, 0), 1.0, func() -> void:
			rod([Vector3(0.17, 0.07, 0), Vector3(0.1, 0.08, 0), Vector3(-0.02, 0.07, 0), Vector3(-0.1, 0.09, 0),
				Vector3(-0.15, 0.15, 0)], [0.01, 0.075, 0.058, 0.032, 0.026], "f6c93a", 0.25, 18)
			rod([Vector3(-0.15, 0.15, 0), Vector3(-0.17, 0.19, 0)], [0.02, 0.016], "7fa04a", 0, 8))


func acorn_squash() -> void:
	for k in 10:
		ball(Vector3(cos(TAU * k / 10) * 0.06, 0.12, sin(TAU * k / 10) * 0.06), 0.09, "2f5d33" if k % 2 else "3c7040",
			Vector3(0.8, 1.35, 0.8), 0.2)
	rod([Vector3(0, 0.22, 0), Vector3(0.01, 0.28, 0)], [0.022, 0.016], "a58a4a", 0.0)


func bananas() -> void:
	for k in 4:
		group(Vector3(0, 0, (k - 1.5) * 0.045), Vector3(0, (k - 1.5) * -0.16, 0), 1.15, func() -> void:
			var up := 0.02 * k
			rod([Vector3(-0.15, 0.17 + up, 0), Vector3(-0.13, 0.13 + up, 0), Vector3(-0.06, 0.055 + up * 0.6, 0),
				Vector3(0.05, 0.04 + up * 0.4, 0), Vector3(0.14, 0.09 + up * 0.5, 0), Vector3(0.165, 0.125 + up * 0.5, 0)],
				[0.012, 0.018, 0.037, 0.038, 0.022, 0.01], "f6cb2f" if k % 2 else "ffd945", 0.15, 14)
			ball(Vector3(0.166, 0.128 + up * 0.5, 0), 0.012, "5b4326", Vector3.ONE, 0))
	ball(Vector3(-0.17, 0.23, 0), 0.034, "8a7a30", Vector3(0.7, 1, 1.9), 0.05)


func strawberry(at: Vector3, s := 1.0, turn := Vector3(0.5, 0, 0.9)) -> void:
	group(at, turn, s, func() -> void:
		turned([[0.001, -0.095], [0.02, -0.084], [0.048, -0.035], [0.066, 0.02], [0.056, 0.05], [0.001, 0.058]], "e0342c")
		for k in 22:
			var y := -0.07 + 0.105 * (k / 21.0)
			var r := lerpf(0.03, 0.0665, clampf((y + 0.07) / 0.09, 0.0, 1.0))
			ball(Vector3(cos(k * GOLDEN) * r, y, sin(k * GOLDEN) * r), 0.0055, "ffdf7a", Vector3.ONE, 0)
		for k in 7:
			leaf(Vector3(0, 0.06, 0), 0.075, TAU * k / 7, "5aa13a", -0.15)
		rod([Vector3(0, 0.055, 0), Vector3(0.008, 0.1, 0)], [0.006, 0.006], "5aa13a", 0, 8))


func strawberries() -> void:
	strawberry(Vector3(-0.07, 0.08, 0.06), 1.3, Vector3(0.35, 0, 1.25))
	strawberry(Vector3(0.09, 0.075, -0.04), 1.2, Vector3(0.3, 0, -1.0))


func apple(at: Vector3, s := 1.0, col := "d8342b") -> void:
	turned([[0.0, 0.012], [0.02, 0.006], [0.06, 0.02], [0.09, 0.085], [0.085, 0.135], [0.045, 0.168], [0.0, 0.15]].map(
		func(p: Array) -> Array: return [p[0] * s, p[1] * s]), col, at, 0.35)
	rod([at + Vector3(0, 0.15, 0) * s, at + Vector3(0.015, 0.205, 0) * s], [0.006 * s, 0.007 * s], "6b4a2a", 0, 8)
	leaf(at + Vector3(0.005, 0.175, 0) * s, 0.1 * s, 1.2, "62a33e", -0.1)


func apples() -> void:
	apple(Vector3(-0.05, 0, 0.05), 1.15)
	apple(Vector3(0.1, 0, -0.06), 1.05, "e0503a")


func _stone_fruit(at: Vector3, s: float, col: String, blush: String) -> void:
	ball(at + Vector3(0, 0.1, 0) * s, 0.1 * s, col, Vector3(1, 0.96, 1), 0.1)
	for k in 5:   # (its blush, a little deeper to one side)
		ball(at + Vector3(0.006 * k, 0.1, 0.0045 * k) * s, (0.1 - 0.0051 * k) * s, Color(col).lerp(Color(blush), (k + 1) / 5.0).to_html(false),
			Vector3(1, 0.96, 1), 0.1)
	rod([at + Vector3(-0.02, 0.193, 0.03) * s, at + Vector3(-0.04, 0.12, 0.094) * s, at + Vector3(-0.03, 0.04, 0.078) * s], [0.001, 0.0035, 0.001],
		"d9703f", 0, 6)
	rod([at + Vector3(0, 0.19, 0) * s, at + Vector3(0.008, 0.225, 0) * s], [0.007 * s, 0.007 * s], "6b4a2a", 0, 8)
	leaf(at + Vector3(0, 0.19, 0) * s, 0.15 * s, 1.0, "62a33e", -0.1)


func peaches() -> void:
	_stone_fruit(Vector3(-0.06, 0, 0.05), 1.1, "ffc07a", "ff9a72")
	_stone_fruit(Vector3(0.11, 0, -0.06), 1.0, "ffc988", "ff8f6e")


func oranges() -> void:
	for k in 2:
		var at := Vector3(-0.06 + 0.17 * k, 0, 0.05 - 0.1 * k)
		ball(at + Vector3(0, 0.1, 0), 0.103, "ff9a1f", Vector3.ONE, 0.2)
		for j in 30:
			ball(at + Vector3(0, 0.1, 0) + spread(j, 30) * 0.1025, 0.004, "f0840f", Vector3.ONE, 0)
		ball(at + Vector3(0, 0.2, 0), 0.012, "5aa13a", Vector3(1, 0.4, 1), 0)
		leaf(at + Vector3(0, 0.2, 0), 0.14, 1.3 - k, "4f9438", -0.1)
	half_fruit(Vector3(0.0, 0.0, 0.2), 0.075, "ff9a1f", "ffb648")


func lemons() -> void:
	for k in 2:
		group(Vector3(-0.05 + 0.15 * k, 0.08, 0.04 - 0.11 * k), Vector3(0, 0.5 - k, 1.45), 1.0, func() -> void:
			turned([[0, -0.15], [0.02, -0.14], [0.05, -0.1], [0.082, 0], [0.05, 0.1], [0.02, 0.135], [0, 0.145]], "ffdd2e"))
	leaf(Vector3(0.02, 0.13, -0.02), 0.15, 1.0, "4f9438", 0.1)
	half_fruit(Vector3(0.02, 0, 0.19), 0.07, "ffdd2e", "fff2a0")


## Half a citrus fruit, its cut side to the viewer.
func half_fruit(at: Vector3, r: float, skin: String, flesh: String) -> void:
	group(at + Vector3(0, r, 0), Vector3(1.35, 0, 0), r / 0.07, func() -> void:
		turned([[0, -0.066], [0.045, -0.052], [0.068, -0.018], [0.07, 0]], skin)
		turned([[0.07, 0], [0.066, 0.003], [0, 0.003]], "fff8e6", Vector3.ZERO, 0.0, false)
		for k in 8:
			var a := TAU * k / 8
			ball(Vector3(cos(a) * 0.036, 0.003, sin(a) * 0.036), 0.0265, flesh, Vector3(1, 0.14, 0.62), 0.3).rotation.y = -a)


func slice(at: Vector3, r: float, skin: String, flesh: String, turn := Vector3.ZERO) -> void:
	group(at, turn, r / 0.07, func() -> void:
		drum(Vector3(0, -0.006, 0), 0.07, 0.012, skin)
		drum(Vector3(0, -0.0068, 0), 0.0635, 0.0136, "fff8e6")
		for k in 8:
			var a := TAU * k / 8
			ball(Vector3(cos(a) * 0.035, 0, sin(a) * 0.035), 0.0255, flesh, Vector3(1, 0.33, 0.62), 0.3).rotation.y = -a)


func cherries() -> void:
	for k in 3:
		var at: Vector3 = [Vector3(-0.1, 0.075, 0.07), Vector3(0.05, 0.075, 0.1), Vector3(0.11, 0.07, -0.05)][k]
		ball(at, 0.073, "c01a34", Vector3(1.04, 0.95, 1), 0.5)
		rod([at + Vector3(0, 0.055, 0), at.lerp(Vector3(0.0, 0.2, 0), 0.5) + Vector3(0, 0.03, 0), Vector3(0.0, 0.28, 0)],
			[0.007, 0.006, 0.009], "7a9a3a", 0, 8)
	leaf(Vector3(0, 0.27, 0), 0.17, 1.4, "5f9f3c", 0.0)


func pineapples() -> void:
	turned([[0, 0], [0.07, 0.01], [0.105, 0.08], [0.105, 0.16], [0.075, 0.235], [0, 0.25]], "e9a72a", Vector3.ZERO, 0.1)
	for k in 64:
		var y := 0.02 + 0.21 * (k / 63.0)
		var r := 0.108 * pow(sin(PI * clampf(y / 0.25 * 0.8 + 0.12, 0, 1)), 0.5)
		ball(Vector3(cos(k * GOLDEN) * r, y, sin(k * GOLDEN) * r), 0.016, "f7c64c" if k % 2 else "c98420", Vector3.ONE, 0)
	for tier in 3:
		for k in 7:
			var a := TAU * (k + tier * 0.5) / 7
			rod([Vector3(0, 0.235, 0), Vector3(cos(a) * 0.03, 0.29 + tier * 0.03, sin(a) * 0.03),
				Vector3(cos(a) * (0.1 - tier * 0.03), 0.34 + tier * 0.05, sin(a) * (0.1 - tier * 0.03))], [0.016, 0.016, 0.002],
				"4f9a3c" if k % 2 else "67b04a", 0.05, 8)


func watermelon() -> void:
	group(Vector3(0, 0.2, 0), Vector3(0.12, 0, 0), 1.0, func() -> void:
		var rind := []
		var flesh := []
		for k in 17:
			var a := PI + PI * k / 16.0
			rind.append(Vector2(cos(a), sin(a)) * 0.2)
			flesh.append(Vector2(cos(a), sin(a)) * 0.168)
		slab(rind, 0.035, "3f8f3a", 0.01)
		group(Vector3(0, 0.001, 0), Vector3.ZERO, 0.93, func() -> void: slab(rind, 0.0395, "dff0b0", 0.004))
		slab(flesh, 0.04, "ef4b4b", 0.004)
		for k in 7:
			var a := PI + PI * (k + 0.5) / 7.0
			ball(Vector3(cos(a) * (0.1 + 0.025 * (k % 2)), sin(a) * (0.1 + 0.025 * (k % 2)), 0.041), 0.009, "3a1d18",
				Vector3(0.7, 1.2, 0.5), 0.3))


func yellow_melon() -> void:
	ball(Vector3(0, 0.12, 0), 0.12, "f6d04a", Vector3(1.25, 1, 1), 0.2)
	rod([Vector3(-0.145, 0.13, 0), Vector3(-0.19, 0.16, 0)], [0.014, 0.011], "8a9a4a", 0, 8)


func carrots() -> void:
	for k in 3:
		group(Vector3(0.02, 0.045 + 0.05 * float(k == 1), -0.07 + 0.07 * k), Vector3(0, -0.25 + 0.25 * k, 0), 1.0,
			func() -> void:
				rod([Vector3(0.17, 0, 0), Vector3(0.1, 0, 0), Vector3(-0.03, 0, 0), Vector3(-0.1, 0, 0), Vector3(-0.115, 0, 0)],
					[0.006, 0.022, 0.04, 0.044, 0.02], "f4801f", 0.15, 16)
				for j in 4:
					ring_at(Vector3(0.1 - 0.05 * j, 0, 0), 0.022 + 0.007 * j, "d96a12")
				for j in 5:
					rod([Vector3(-0.11, 0, 0), Vector3(-0.16, 0.02 + 0.012 * j, -0.02 + 0.01 * j),
						Vector3(-0.21, 0.02 + 0.02 * j, -0.05 + 0.025 * j)], [0.007, 0.01, 0.004], "5aa13a", 0, 6))


## A thin crease round something that lies along x.
func ring_at(at: Vector3, r: float, col: String) -> void:
	var points := []
	for s in 13:
		var a := -0.3 + 2.0 * s / 12.0
		points.append(at + Vector3(0, sin(a), cos(a)) * r)
	rod(points, [0.0012, 0.003, 0.0012], col, 0, 6)


func corn() -> void:
	for k in 2:
		group(Vector3(0.0, 0.065, -0.05 + 0.13 * k), Vector3(0, 0.25 - 0.4 * k, 0), 1.0, func() -> void:
			rod([Vector3(0.18, 0, 0), Vector3(0.13, 0, 0), Vector3(-0.05, 0, 0), Vector3(-0.15, 0, 0)],
				[0.014, 0.04, 0.056, 0.04], "f4c22e", 0.1, 14)
			for j in 12:
				for a in 9:
					var x := 0.15 - 0.021 * j
					var r := lerpf(0.032, 0.056, clampf(j / 6.0, 0, 1))
					ball(Vector3(x, sin(TAU * a / 9 + j * 0.35) * r, cos(TAU * a / 9 + j * 0.35) * r), 0.0145, "ffd84a",
						Vector3.ONE, 0.25)
			for side: float in [-1.0, 1.0]:
				rod([Vector3(-0.17, -0.01, 0), Vector3(-0.08, 0.01, 0.055 * side), Vector3(0.05, 0.02, 0.085 * side)],
					[0.02, 0.05, 0.004], "8abf4a", 0, 10)
			rod([Vector3(-0.15, 0, 0), Vector3(-0.2, 0, 0)], [0.022, 0.018], "a8cf68", 0, 8))


func ear(from: Vector3, to: Vector3, col := "e9b64a") -> void:   # one stalk of grain
	rod([from, from.lerp(to, 0.5), to], [0.005, 0.005, 0.004], "d9a441", 0, 6)
	var along := (to - from).normalized()
	for k in 11:
		var a := k * PI + 0.4 * (k % 3)
		var out := along.cross(Vector3(0.2, 0.1, 1)).normalized().rotated(along, a)
		ball(to + along * (0.014 * k - 0.02) + out * 0.014, 0.015, col, Vector3(0.75, 1.5, 0.75), 0.1).rotation = \
			Vector3(0, 0, -atan2(along.x, along.y))


func wheat() -> void:
	group(Vector3(-0.02, 0.03, 0), Vector3(0, 0.2, 0), 1.0, func() -> void:
		for k in 7:
			ear(Vector3(-0.17, 0.0, -0.045 + 0.015 * k), Vector3(0.07 + 0.012 * (k % 3), 0.01 + 0.014 * (k % 3), -0.1 + 0.033 * k),
				"e9b64a" if k % 2 else "f3c864")
		rod([Vector3(-0.08, -0.02, 0.06), Vector3(-0.08, 0.045, 0.0), Vector3(-0.08, -0.02, -0.06)], [0.01, 0.012, 0.01],
			"c0573f", 0, 8))


func oats() -> void:
	wheat()


func rice() -> void:   # a heaped bowl
	turned([[0, 0], [0.06, 0], [0.07, 0.012], [0.12, 0.07], [0.145, 0.13], [0.138, 0.132], [0.12, 0.1]], "4f86b8", Vector3.ZERO,
		0.5)
	ring(Vector3(0, 0.1, 0), 0.136, 0.005, "f7f2e6")
	for k in 110:
		var at := strewn(k, 110, 0.13)
		ball(at + Vector3(0, 0.12 + 0.055 * (1.0 - pow(Vector2(at.x, at.z).length() / 0.13, 2.0)), 0), 0.014, "fffdf4",
			Vector3(1.5, 0.75, 0.75), 0.2).rotation.y = k * 1.7


func tomatoes() -> void:
	for k in 2:
		var at := Vector3(-0.07 + 0.17 * k, 0, 0.05 - 0.1 * k)
		for j in 6:
			ball(at + Vector3(cos(TAU * j / 6) * 0.03, 0.09, sin(TAU * j / 6) * 0.03), 0.085, "e2372a", Vector3(0.95, 0.95, 0.95),
				0.4)
		for j in 5:
			leaf(at + Vector3(0, 0.172, 0), 0.075, TAU * j / 5, "4f9438", -0.15)
		rod([at + Vector3(0, 0.17, 0), at + Vector3(0.01, 0.21, 0)], [0.008, 0.008], "4f9438", 0, 8)


func bell_peppers() -> void:
	for k in 2:
		var at := Vector3(-0.07 + 0.17 * k, 0, 0.05 - 0.1 * k)
		for j in 4:
			ball(at + Vector3(cos(TAU * j / 4 + 0.6) * 0.04, 0.1, sin(TAU * j / 4 + 0.6) * 0.04), 0.07,
				["e2372a", "f4b52a"][k], Vector3(0.9, 1.4, 0.9), 0.4)
		rod([at + Vector3(0, 0.17, 0), at + Vector3(0.0, 0.2, 0), at + Vector3(0.03, 0.24, 0)], [0.025, 0.012, 0.014], "5a9a3c")


func chili(at: Vector3, turn: float, s := 1.0, col := "d92a1f") -> void:
	group(at, Vector3(0, turn, 0), s, func() -> void:
		rod([Vector3(0.15, 0.05, 0), Vector3(0.09, 0.025, 0), Vector3(0, 0.03, 0), Vector3(-0.07, 0.045, 0)],
			[0.002, 0.018, 0.03, 0.022], col, 0.45, 12)
		rod([Vector3(-0.07, 0.045, 0), Vector3(-0.095, 0.055, 0), Vector3(-0.13, 0.085, 0)], [0.022, 0.011, 0.007], "5a9a3c"))


func ghost_chili() -> void:
	chili(Vector3(0, 0, -0.06), 0.5, 1.25)
	chili(Vector3(0.0, 0.0, 0.05), -0.25, 1.35, "ec4422")
	chili(Vector3(0.03, 0.0, 0.16), 0.2, 1.15)


func peanuts() -> void:
	for k in 4:
		group([Vector3(-0.09, 0.04, 0.08), Vector3(0.05, 0.04, 0.12), Vector3(0.05, 0.04, -0.03), Vector3(-0.02, 0.1, 0.05)][k],
			Vector3(0, k * 1.2, 0), 1.25, func() -> void:
				rod([Vector3(-0.072, 0, 0), Vector3(-0.045, 0, 0), Vector3(0, 0, 0), Vector3(0.045, 0, 0), Vector3(0.072, 0, 0)],
					[0.006, 0.032, 0.022, 0.032, 0.006], "d9a862", 0, 12)
				for j in 5:
					rod([Vector3(-0.055, 0.026 * sin(j * 0.63), 0.026 * cos(j * 0.63)), Vector3(0, 0.0235 * sin(j * 0.63),
						0.0235 * cos(j * 0.63)), Vector3(0.055, 0.026 * sin(j * 0.63), 0.026 * cos(j * 0.63))],
						[0.002, 0.003, 0.002], "b98640", 0, 6))


func walnut(at: Vector3, s := 1.0) -> void:
	ball(at + Vector3(0, 0.045, 0) * s, 0.05 * s, "b98650", Vector3(1.1, 0.95, 0.95), 0.05)
	for k in 3:
		rod([at + Vector3(-0.05, 0.05, (k - 1) * 0.022) * s, at + Vector3(0, 0.094 - absf(k - 1.0) * 0.006, (k - 1) * 0.03) * s,
			at + Vector3(0.05, 0.05, (k - 1) * 0.022) * s], [0.003 * s, 0.006 * s, 0.003 * s], "8f6236", 0, 6)


func almond(at: Vector3, turn: float, s := 1.0) -> void:
	group(at, Vector3(0, turn, 0), s, func() -> void:
		rod([Vector3(-0.06, 0.026, 0), Vector3(-0.035, 0.026, 0), Vector3(0.02, 0.026, 0), Vector3(0.07, 0.026, 0)],
			[0.004, 0.026, 0.032, 0.002], "b06a30", 0.05, 14))


func almonds() -> void:
	for k in 5:
		almond([Vector3(-0.1, 0, 0.06), Vector3(0.05, 0, 0.13), Vector3(0.08, 0, -0.03), Vector3(-0.03, 0, -0.05),
			Vector3(0.0, 0.045, 0.04)][k], k * 1.1, 1.35)


func eggs() -> void:
	for k in 3:
		group([Vector3(-0.08, 0.075, 0.06), Vector3(0.07, 0.075, 0.09), Vector3(0.04, 0.075, -0.07)][k],
			Vector3(0.2, 0, 0.5 - 0.5 * k), 1.0, func() -> void:
				turned([[0, -0.08], [0.045, -0.066], [0.066, -0.015], [0.055, 0.04], [0.03, 0.078], [0, 0.092]],
					["fff4de", "d6925c", "fbe2bd"][k], Vector3.ZERO, 0.15))


func milk() -> void:
	turned([[0, 0], [0.075, 0], [0.083, 0.012], [0.083, 0.16], [0.06, 0.215], [0.042, 0.245], [0.042, 0.275], [0.05, 0.28],
		[0.05, 0.295], [0, 0.295]], "fdfcf6", Vector3.ZERO, 0.6)
	drum(Vector3(0, 0.29, 0), 0.05, 0.02, "4f86b8", 0.3)
	label(Vector3.ZERO, 0.0845, 0.0845, 0.06, 0.13, 1.0, "4f86b8")


func goat_milk() -> void:
	milk()


func honey() -> void:
	turned([[0, 0], [0.08, 0], [0.11, 0.05], [0.11, 0.11], [0.085, 0.16], [0.09, 0.175], [0, 0.175]], "ffb21c", Vector3.ZERO, 0.7)
	label(Vector3.ZERO, 0.113, 0.113, 0.05, 0.11, 0.7, "fff6e0")
	ring(Vector3(0, 0.172, 0), 0.085, 0.011, "ffc54a", 0.5)
	rod([Vector3(0.03, 0.15, 0), Vector3(0.1, 0.3, 0)], [0.011, 0.013], "a8743f", 0.1)
	for k in 4:
		group(Vector3(0.045 + 0.007 * k, 0.185 + 0.016 * k, 0), Vector3(0, 0, -0.44), 1.0, func() -> void:
			ring(Vector3.ZERO, 0.026, 0.008, "c98a45"))


func sugarcane() -> void:
	for k in 3:
		group(Vector3(0, 0.04 + 0.06 * float(k == 1), -0.06 + 0.06 * k), Vector3(0, 0.2 - 0.2 * k, 0), 1.0, func() -> void:
			rod([Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0)], [0.036, 0.036], "a9c95a", 0.15, 14)
			for j in 4:
				group(Vector3(-0.12 + 0.08 * j, 0, 0), Vector3(0, 0, PI / 2), 1.0, func() -> void:
					ring(Vector3.ZERO, 0.0365, 0.006, "7f9c38"))
			group(Vector3(0.1705, 0, 0), Vector3(0, 0, -PI / 2), 1.0, func() -> void: drum(Vector3.ZERO, 0.03, 0.003, "f6f0c8")))


func leafy(col: String, light: String, n: int, size: float) -> void:   # a bunch of leaves, tied
	for k in n:
		var a := -1.1 + 2.2 * k / (n - 1.0)
		var tip := Vector3(sin(a) * size, cos(a) * size * 0.95 + 0.05, 0.03 * (k % 3) - 0.03)
		rod([Vector3(0, 0.03, 0), tip * 0.5, tip * 0.8], [0.008, 0.007, 0.005], light, 0, 8)
		group(tip * 0.55, Vector3(0, 0, -a), 1.0, func() -> void:
			ball(Vector3(0, size * 0.34, 0.01), size * 0.34, col if k % 2 else light, Vector3(0.62, 1.05, 0.16), 0.1)
			rod([Vector3(0, 0, 0.015), Vector3(0, size * 0.6, 0.058 * size / 0.24)], [0.005, 0.002], "b9dc84", 0, 6))
	rod([Vector3(-0.04, 0.05, 0.03), Vector3(0, 0.045, 0.045), Vector3(0.04, 0.05, 0.03)], [0.012, 0.014, 0.012], "c0573f")


func spinach() -> void:
	leafy("3f8a35", "56a343", 7, 0.24)


func basil() -> void:
	leafy("4c9c3a", "6bbb4d", 9, 0.22)


func lemon_balm() -> void:
	leafy("86bf4a", "a5d868", 9, 0.21)


func green_tea() -> void:
	for k in 3:
		group(Vector3(-0.08 + 0.08 * k, 0.0, 0.05 - 0.05 * k), Vector3(0, 0.6 * k, 0), 1.0, func() -> void:
			rod([Vector3(0, 0, 0), Vector3(0.01, 0.1, 0)], [0.006, 0.005], "6aa843", 0, 8)
			for j in 5:
				leaf(Vector3(0.008, 0.06 + 0.012 * j, 0), 0.13 - 0.012 * j, TAU * j / 5 + k, "5d9f3a" if j % 2 else "7cbc4c", 0.35 + 0.16 * j))


func soybeans() -> void:
	for k in 4:
		group(Vector3(-0.03 + 0.02 * k, 0.035 + 0.035 * (k % 2), -0.09 + 0.065 * k), Vector3(0, 0.3 - 0.25 * k, 0), 1.2, func() -> void:
			for j in 3:
				ball(Vector3(-0.055 + 0.055 * j, 0.006 * (j % 2), 0), 0.035, "8fbf4a" if k % 2 else "a3cf5c", Vector3(1.15, 0.9, 0.75), 0.1)
			rod([Vector3(-0.09, 0, 0), Vector3(-0.125, 0.015, 0)], [0.01, 0.006], "6f9c38", 0, 8))


func peas() -> void:
	group(Vector3(0, 0.05, 0.03), Vector3(0.5, 0.2, 0), 1.2, func() -> void:
		rod([Vector3(-0.17, 0.02, -0.01), Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0), Vector3(0.17, 0.03, -0.01)],
			[0.004, 0.04, 0.04, 0.003], "5aa13a", 0.15, 14)
		for j in 5:
			ball(Vector3(-0.1 + 0.05 * j, 0.022, 0.024), 0.03, "9ed35a", Vector3.ONE, 0.3)
		rod([Vector3(-0.17, 0.02, -0.01), Vector3(-0.21, 0.05, -0.01)], [0.008, 0.005], "4f9438", 0, 8))


func eggplant() -> void:
	rod([Vector3(0.17, 0.09, 0), Vector3(0.1, 0.095, 0), Vector3(0.0, 0.08, 0), Vector3(-0.1, 0.1, 0), Vector3(-0.14, 0.13, 0)],
		[0.02, 0.09, 0.075, 0.045, 0.03], "4d2a6b", 0.5, 18)
	for k in 5:
		var a := TAU * k / 5
		rod([Vector3(-0.14, 0.13, 0), Vector3(-0.1, 0.105 + 0.045 * sin(a), 0.045 * cos(a)), Vector3(-0.05, 0.09 + 0.052 * sin(a),
			0.056 * cos(a))], [0.02, 0.016, 0.003], "5a9a3c", 0, 8)
	rod([Vector3(-0.14, 0.13, 0), Vector3(-0.19, 0.19, 0)], [0.016, 0.013], "5a9a3c", 0, 8)


func onions() -> void:
	for k in 2:
		group(Vector3(-0.07 + 0.17 * k, 0, 0.05 - 0.11 * k), Vector3.ZERO, 1.0 - 0.1 * k, func() -> void:
			turned([[0, 0], [0.03, 0.004], [0.09, 0.05], [0.095, 0.09], [0.06, 0.135], [0.02, 0.165], [0.012, 0.215], [0, 0.22]],
				["d9903e", "a13a6a"][k], Vector3.ZERO, 0.3)
			for j in 9:
				var a := TAU * j / 9
				rod([Vector3(cos(a) * 0.09, 0.05, sin(a) * 0.09), Vector3(cos(a) * 0.096, 0.09, sin(a) * 0.096),
					Vector3(cos(a) * 0.06, 0.137, sin(a) * 0.06)], [0.001, 0.003, 0.001], ["b9742a", "7f2a52"][k], 0, 6))


func potatoes() -> void:
	for k in 3:
		var at: Vector3 = [Vector3(-0.09, 0.07, 0.06), Vector3(0.09, 0.065, 0.02), Vector3(0.0, 0.065, -0.1)][k]
		ball(at, 0.08, "c99a5c" if k % 2 else "d6aa6a", Vector3(1.25, 0.86, 0.95), 0.0).rotation.y = k
		for j in 6:
			ball(at + spread(j, 6) * Vector3(0.09, 0.066, 0.075), 0.006, "9a6f3a", Vector3.ONE, 0)


func ginger() -> void:
	rod([Vector3(-0.16, 0.06, 0), Vector3(-0.08, 0.055, 0.02), Vector3(0.02, 0.06, 0), Vector3(0.14, 0.055, 0.02)],
		[0.03, 0.055, 0.05, 0.03], "d9b47a", 0, 14)
	for p: Array in [[-0.08, -0.1, 0.13, 0.05], [0.03, 0.06, 0.16, 0.0], [0.05, 0.1, 0.05, 0.11], [-0.06, -0.08, 0.05, 0.12]]:
		rod([Vector3(p[0], 0.06, 0.01), Vector3(p[1], p[2], p[3])], [0.042, 0.027], "e3c48c", 0, 12)
		ball(Vector3(p[1], p[2], p[3]), 0.027, "e3c48c", Vector3.ONE, 0)
	for k in 6:
		group(Vector3(-0.12 + 0.045 * k, 0.057, 0.01), Vector3(0, 0, PI / 2), 1.0, func() -> void:
			ring(Vector3.ZERO, 0.05 - 0.005 * absf(k - 2.0), 0.0025, "b98d52", 0))


func cucumber() -> void:
	rod([Vector3(-0.17, 0.05, 0.05), Vector3(-0.1, 0.055, 0.03), Vector3(0.06, 0.055, -0.03), Vector3(0.15, 0.05, -0.07)],
		[0.02, 0.055, 0.055, 0.02], "4f8a2c", 0.25, 16)
	for k in 16:
		var t := k / 15.0
		ball(Vector3(-0.13 + 0.24 * t, 0.055 + 0.05 * sin(k * 2.4 + 0.8), 0.045 - 0.1 * t + 0.052 * cos(k * 2.4)), 0.007, "8dba52",
			Vector3.ONE, 0)
	for k in 2:
		drum(Vector3(-0.06 + 0.1 * k, 0, 0.15), 0.052, 0.02, "5d8f2f", 0.2)
		drum(Vector3(-0.06 + 0.1 * k, 0.018, 0.15), 0.044, 0.006, "dff0a4", 0.1)


func asparagus() -> void:
	for k in 7:
		var x := -0.075 + 0.025 * k
		rod([Vector3(x * 0.8, 0.0, 0.02 * (k % 2)), Vector3(x, 0.17, 0.02 * (k % 2)), Vector3(x * 1.15, 0.25, 0.02 * (k % 2))],
			[0.016, 0.016, 0.014], "7fb04a", 0.1, 10)
		ball(Vector3(x * 1.17, 0.265, 0.02 * (k % 2)), 0.02, "5f8f4a", Vector3(0.95, 1.9, 0.95), 0.1)
		for j in 3:
			ball(Vector3(x * 1.05, 0.1 + 0.05 * j, 0.016 + 0.02 * (k % 2)), 0.007, "5f8f4a", Vector3(0.9, 1.6, 0.5), 0)
	rod([Vector3(-0.09, 0.08, 0.02), Vector3(0, 0.08, 0.045), Vector3(0.09, 0.08, 0.02)], [0.014, 0.014, 0.014], "8a5fb0")


func broccoli() -> void:
	rod([Vector3(0, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0.13, 0)], [0.035, 0.035, 0.05], "a5cc70", 0, 12)
	for k in 22:
		ball(Vector3(0, 0.17, 0) + spread(k, 22) * Vector3(0.1, 0.065, 0.085), 0.038, "3f8a3a" if k % 3 else "55a04a", Vector3.ONE, 0)


func pattypan_squash() -> void:
	turned([[0, 0.0], [0.06, 0.01], [0.12, 0.05], [0.13, 0.07], [0.1, 0.1], [0.04, 0.125], [0, 0.12]], "f7e27a", Vector3.ZERO, 0.2)
	for k in 12:
		ball(Vector3(cos(TAU * k / 12) * 0.122, 0.067, sin(TAU * k / 12) * 0.122), 0.024, "f2d65c", Vector3.ONE, 0.2)
	rod([Vector3(0, 0.12, 0), Vector3(0.01, 0.16, 0)], [0.02, 0.014], "7fa04a", 0, 8)


func truffles() -> void:
	for k in 2:
		var at := Vector3(-0.07 + 0.16 * k, 0.07, 0.05 - 0.1 * k)
		for j in 24:
			ball(at + spread(j, 24) * 0.05, 0.028, "4b3123" if j % 2 else "5d3d2b", Vector3.ONE, 0)
	drum(Vector3(0.02, 0, 0.17), 0.055, 0.018, "4b3123", 0)
	drum(Vector3(0.02, 0.016, 0.17), 0.046, 0.004, "a8835e", 0)


func cotton() -> void:   # two open bolls on a twig
	rod([Vector3(-0.17, 0.02, 0.1), Vector3(-0.05, 0.05, 0.02), Vector3(0.1, 0.1, -0.04), Vector3(0.16, 0.2, -0.06)], [0.011, 0.01, 0.009, 0.007], "7a5a36", 0, 8)
	for p: Array in [[-0.08, 0.1, 0.07, 1.0], [0.1, 0.15, 0.0, 1.05]]:
		group(Vector3(p[0], p[1], p[2]), Vector3(0.75, 0, 0), p[3], func() -> void:
			for j in 5:
				var a := TAU * (j + 0.5) / 5 + 0.3
				rod([Vector3(0, -0.03, 0), Vector3(cos(a) * 0.07, -0.012, sin(a) * 0.07), Vector3(cos(a) * 0.115, 0.016, sin(a) * 0.115)], [0.02, 0.026, 0.003], "8a5a30", 0, 10)
			for j in 4:
				ball(Vector3(cos(TAU * j / 4 + 0.3) * 0.042, 0.018, sin(TAU * j / 4 + 0.3) * 0.042), 0.052, "fffdf6", Vector3.ONE, 0)
			ball(Vector3(0, 0.05, 0), 0.042, "fffdf6", Vector3.ONE, 0))
	leaf(Vector3(0.13, 0.17, -0.05), 0.13, 1.5, "6f9f45", 0.2)


func wool() -> void:   # a ball of yarn
	ball(Vector3(0, 0.12, 0), 0.118, "f3e4cc", Vector3.ONE, 0)
	for k in 12:
		group(Vector3(0, 0.12, 0), Vector3(k * 0.9, k * 1.7, k * 0.5), 1.0, func() -> void:
			ring(Vector3(0, 0.02 * ((k % 3) - 1), 0), 0.117, 0.0075, "fbf1df" if k % 2 else "e6d2b2", 0))
	rod([Vector3(0.08, 0.02, 0.08), Vector3(0.16, 0.01, 0.13), Vector3(0.1, 0.01, 0.19), Vector3(0.2, 0.01, 0.21)], [0.008, 0.008],
		"fbf1df", 0, 8)


func feathers() -> void:
	for k in 3:
		group(Vector3(-0.07 + 0.07 * k, 0.02 + 0.01 * k, 0.03 * k), Vector3(-0.15, 0, 0.5 - 0.45 * k), 1.0, func() -> void:
			ball(Vector3(0, 0.17, 0), 0.13, ["f7f4ec", "d5dfe8", "fffdf6"][k], Vector3(0.34, 1.0, 0.06), 0.05)
			rod([Vector3(0, -0.01, 0.0), Vector3(0, 0.15, 0.012), Vector3(0, 0.29, 0.006)], [0.006, 0.005, 0.002], "c9b48c", 0, 6))


# ---------------------------------------------------------------- flowers


## A flower's head: `n` petals `long` and `wide` round a middle, tipped toward the viewer.
func bloom(at: Vector3, n: int, long: float, wide: float, col: String, heart: String, r: float, tip := 1.0, cup := 0.1) -> void:
	group(at, Vector3(tip, 0, 0), 1.0, func() -> void:
		for k in n:
			var a := TAU * k / n
			group(Vector3.ZERO, Vector3(0, -a, 0), 1.0, func() -> void:
				var p := ball(Vector3(r * 0.5 + long * 0.5, cup * long, 0), long * 0.5, col, Vector3(1.0, 0.16, wide / long), 0.05)
				p.rotation.z = cup)
		ball(Vector3(0, 0.006, 0), r, heart, Vector3(1, 0.55, 1), 0.0))


func stalk(at: Vector3, to: Vector3, col := "5f9f3c") -> void:
	rod([at, at.lerp(to, 0.5) + Vector3(0.01, 0, 0), to], [0.007, 0.007, 0.006], col, 0, 8)


func sunflowers() -> void:
	group(Vector3(0, 0.145, 0.06), Vector3(1.05, 0.1, -0.15), 1.2, func() -> void:
		for tier in 2:
			for k in 16:
				var a := TAU * (k + tier * 0.5) / 16
				ball(Vector3(cos(a) * 0.12, 0.012 - tier * 0.014, sin(a) * 0.12), 0.06, "ffc527" if tier else "ffb216",
					Vector3(1.0, 0.12, 0.42), 0.05).rotation.y = -a
		ball(Vector3(0, 0.006, 0), 0.08, "5c3a1e", Vector3(1, 0.3, 1), 0.0)
		for k in 40:
			var r := 0.072 * sqrt((k + 0.5) / 40.0)
			ball(Vector3(cos(k * GOLDEN) * r, 0.027 - r * r * 1.6, sin(k * GOLDEN) * r), 0.0075, "8a5a2c" if k > 14 else "3f2815",
				Vector3.ONE, 0))


func cut_daisies() -> void:
	for k in 3:
		var at: Vector3 = [Vector3(-0.1, 0.13, 0.05), Vector3(0.07, 0.17, 0.0), Vector3(0.05, 0.07, 0.13)][k]
		stalk(Vector3(-0.02, 0, 0.0), at - Vector3(0, 0, 0.02))
		bloom(at, 13, 0.075, 0.028, "fffdf6", "ffc527", 0.028)
	leaf(Vector3(0, 0.04, 0.02), 0.13, 2.0, "5f9f3c", 0.3)


func _rose(at: Vector3, s: float, col: String, light: String) -> void:   # open petals round a rolled heart
	group(at, Vector3(0.95, 0, 0), s, func() -> void:
		for tier in 2:
			for k in 5:
				var a := TAU * (k + tier * 0.5) / 5
				var r := 0.058 - 0.018 * tier
				var p := ball(Vector3(cos(a) * r, 0.012 * tier, sin(a) * r), 0.046, light if tier else col, Vector3(0.75, 0.5, 1.05), 0.1)
				p.rotation.y = -a
		ball(Vector3(0, 0.016, 0), 0.046, col, Vector3(1, 0.75, 1), 0.1)
		var coil := []
		for k in 22:
			var t := k / 21.0
			coil.append(Vector3(cos(t * 13.0) * lerpf(0.004, 0.044, t), lerpf(0.058, 0.03, t), sin(t * 13.0) * lerpf(0.004, 0.044, t)))
		rod(coil, [0.007, 0.01, 0.009], light, 0.1, 8))


func _roses(col: String, light: String) -> void:
	_rose(Vector3(-0.08, 0.085, 0.07), 1.2, col, light)
	_rose(Vector3(0.09, 0.08, 0.04), 1.1, col, light)
	_rose(Vector3(0.0, 0.16, -0.03), 1.1, col, light)
	for k in 4:
		leaf(Vector3(-0.02 + 0.03 * k, 0.03, 0.04), 0.17, -1.6 + 1.1 * k, "4f9438", 0.15)


func cut_roses() -> void:
	_roses("c8203c", "e0465c")


func pink_roses() -> void:
	_roses("ef7fa6", "ffa9c4")


func _tulips(cols: Array) -> void:
	for k in 3:
		var at: Vector3 = [Vector3(-0.1, 0.16, 0.03), Vector3(0.01, 0.21, 0.0), Vector3(0.11, 0.15, 0.04)][k]
		stalk(Vector3(0.0, 0, 0.0), at)
		group(at, Vector3(0, 0, [0.35, 0.0, -0.4][k]), 1.0, func() -> void:
			for j in 6:
				var a := TAU * j / 6
				ball(Vector3(cos(a) * 0.026, 0.045, sin(a) * 0.026), 0.032, cols[j % 2], Vector3(0.85, 1.7, 0.85), 0.15))
		leaf(Vector3(0, 0.0, 0.01), 0.17, [-1.3, 0.3, 1.3][k], "4f9a3c", 1.0)


func cut_tulips() -> void:
	_tulips(["f58a1f", "ffae42"])


func red_tulips() -> void:
	_tulips(["d8303a", "f0575c"])


func cut_lilies() -> void:
	for k in 2:
		var at := Vector3(-0.08 + 0.17 * k, 0.12 + 0.06 * k, 0.06 - 0.05 * k)
		stalk(Vector3(0, 0, 0), at - Vector3(0, 0, 0.02))
		bloom(at, 6, 0.11, 0.045, "ffc3d6", "ffe9a0", 0.016, 1.0, 0.25)
		for j in 5:
			rod([at, at + Vector3(0.022 * (j - 2), 0.02, 0.06)], [0.003, 0.003], "f6d36a", 0, 6)
			ball(at + Vector3(0.022 * (j - 2), 0.02, 0.06), 0.007, "c9702a", Vector3.ONE, 0)
	leaf(Vector3(0, 0.03, 0.02), 0.17, 0.2, "5f9f3c", 0.2)


func lilies() -> void:
	cut_lilies()


func iris() -> void:   # three petals up, three falling, a gold tongue on each
	for k in 2:
		var at := Vector3(-0.07 + 0.16 * k, 0.17 + 0.07 * k, 0.05 - 0.05 * k)
		stalk(Vector3(0, 0, 0), at)
		group(at, Vector3(0.1, 0.3 * k, 0), 1.15, func() -> void:
			for j in 3:
				var a := TAU * j / 3 + PI / 2
				var out := Vector3(cos(a), 0, sin(a))
				rod([Vector3(0, 0.01, 0), out * 0.055 + Vector3(0, 0.022, 0), out * 0.085 + Vector3(0, -0.03, 0), out * 0.08 + Vector3(0, -0.075, 0)], [0.012, 0.03, 0.038, 0.012], "6a4bc8", 0.05, 12)
				rod([out * 0.03 + Vector3(0, 0.035, 0), out * 0.07 + Vector3(0, 0.045, 0)], [0.009, 0.006], "ffd23f", 0, 8)
				var b := a + PI / 3
				ball(Vector3(cos(b) * 0.026, 0.065, sin(b) * 0.026), 0.048, "8f70e6", Vector3(0.75, 1.3, 0.75), 0.05))
	for k in 2:
		rod([Vector3(0.01, 0, 0), Vector3(-0.05 + 0.14 * k, 0.12, 0.02), Vector3(-0.13 + 0.3 * k, 0.2, 0.05)], [0.014, 0.017, 0.002], "5f9f5c", 0.05, 8)


func cut_irises() -> void:
	iris()


func spire(at: Vector3, high: float, col: String, light: String, fat := 0.02) -> void:   # lavender, lilac: many small flowers
	stalk(at, at + Vector3(0, high * 0.5, 0), "7fa05a")
	for k in 26:
		var t := k / 25.0
		ball(at + Vector3(cos(k * GOLDEN) * fat * (1.15 - t), high * (0.42 + 0.58 * t), sin(k * GOLDEN) * fat * (1.15 - t)), fat * 0.72,
			col if k % 3 else light, Vector3.ONE, 0)


func lavender() -> void:
	for k in 7:
		group(Vector3(0, 0, 0.02 * (k % 2)), Vector3(0, 0, 0.45 - 0.15 * k), 1.0, func() -> void:
			spire(Vector3.ZERO, 0.27 - 0.01 * absf(k - 3.0), "8a62c9", "ab87e0", 0.016))
	rod([Vector3(-0.035, 0.07, 0.02), Vector3(0, 0.07, 0.035), Vector3(0.035, 0.07, 0.02)], [0.012, 0.013, 0.012], "e6d2b2")


func lilac() -> void:
	for k in 3:
		group(Vector3(0, 0, 0.03 * (k % 2)), Vector3(0, 0, 0.5 - 0.5 * k), 1.0, func() -> void:
			spire(Vector3.ZERO, 0.27, "b07ad6", "cfa2ea", 0.05))
	leaf(Vector3(0, 0.04, 0.05), 0.16, 1.2, "5f9f3c", 0.2)
	leaf(Vector3(0, 0.04, 0.05), 0.16, -1.2, "5f9f3c", 0.2)


func morning_glory() -> void:
	for k in 3:
		var at: Vector3 = [Vector3(-0.1, 0.09, 0.07), Vector3(0.08, 0.1, 0.06), Vector3(0.0, 0.19, 0.0)][k]
		group(at, Vector3(1.0, 0, 0), 1.0, func() -> void:
			turned([[0.008, -0.07], [0.018, -0.03], [0.04, 0.0], [0.082, 0.018], [0.078, 0.021], [0.036, 0.006], [0.0, -0.012]],
				"4f6fe0", Vector3.ZERO, 0.05)
			ball(Vector3(0, -0.004, 0), 0.025, "fff6d0", Vector3(1, 0.3, 1), 0)
			for j in 5:
				rod([Vector3(0, 0.0, 0), Vector3(cos(TAU * j / 5) * 0.04, 0.012, sin(TAU * j / 5) * 0.04), Vector3(cos(TAU * j / 5) * 0.075,
					0.024, sin(TAU * j / 5) * 0.075)], [0.004, 0.006, 0.002], "a9bcff", 0, 6))
	for k in 3:
		leaf(Vector3(0, 0.05, 0.02), 0.16, -1.5 + 1.5 * k, "5f9f3c", 0.25)


func daffodils() -> void:
	for k in 2:
		var at := Vector3(-0.08 + 0.17 * k, 0.12 + 0.07 * k, 0.06 - 0.05 * k)
		stalk(Vector3(0, 0, 0), at - Vector3(0, 0, 0.02))
		bloom(at, 6, 0.09, 0.055, "ffe04a", "ffb216", 0.02)
		group(at, Vector3(1.0, 0, 0), 1.0, func() -> void:
			turned([[0.024, 0.0], [0.03, 0.03], [0.042, 0.055], [0.036, 0.054], [0.022, 0.02]], "ff9f1c", Vector3.ZERO, 0.05))
	for k in 3:
		leaf(Vector3(0, 0, 0), 0.24, -0.9 + 0.9 * k, "5f9f5c", 1.15)


func purple_poppies() -> void:
	for k in 2:
		var at := Vector3(-0.08 + 0.17 * k, 0.12 + 0.06 * k, 0.06 - 0.05 * k)
		stalk(Vector3(0, 0, 0), at - Vector3(0, 0, 0.02))
		bloom(at, 5, 0.085, 0.085, "9a4bc0", "3b1b46", 0.03)
	leaf(Vector3(0, 0.03, 0.02), 0.16, 0.6, "5f9f3c", 0.2)


func aloe_vera() -> void:
	turned([[0, 0], [0.06, 0], [0.075, 0.07], [0.085, 0.07], [0.085, 0.09], [0, 0.09]], "c9703c", Vector3.ZERO, 0.0, false)
	for tier in 2:
		for k in 7:
			var a := TAU * (k + tier * 0.5) / 7
			var out := 0.13 - 0.06 * tier
			rod([Vector3(0, 0.08, 0), Vector3(cos(a) * out * 0.6, 0.15 + 0.03 * tier, sin(a) * out * 0.6),
				Vector3(cos(a) * out, 0.24 + 0.05 * tier, sin(a) * out)], [0.022, 0.021, 0.002], "6fae62" if k % 2 else "86c476", 0.1, 10)


func coffee() -> void:
	for k in 9:
		group(strewn(k, 9, 0.15) * (1.0 if k < 7 else 0.3) + Vector3(0, 0.03 if k < 7 else 0.075, 0), Vector3(0.5, k * 1.3, 0), 1.25, func() -> void:
			ball(Vector3.ZERO, 0.036, "5d351c", Vector3(1.3, 0.72, 0.95), 0.25)
			rod([Vector3(-0.04, 0.02, 0), Vector3(0, 0.0265, 0.003), Vector3(0.04, 0.02, 0)], [0.002, 0.004, 0.002], "341b0d", 0, 6))

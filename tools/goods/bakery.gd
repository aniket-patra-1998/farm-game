# gdlint: disable=max-line-length
extends "res://tools/goods/produce.gd"
## The Bakery's goods: each a bake of its own, cut or topped so what is in it shows.

const CRUST := "9a5428"
const PASTRY := "dfa055"
const CREAM := "fff6e6"


func board(wide := 0.58) -> void:
	box(Vector3(-0.07 - wide / 2, 0, -0.24), Vector3(-0.07 + wide / 2, 0.028, 0.25), "e3b67a", 0.012)


func plate(r := 0.27, col := "f6f4ee") -> void:
	turned([[0, 0], [r * 0.6, 0], [r, 0.025], [r, 0.032], [r * 0.62, 0.012], [0, 0.012]], col, Vector3(-0.08, 0, 0), 0.5, false)


## One piece of bread standing on its edge, its cut face to +z: `outline` in its crust, then a little smaller in crumb.
func piece(at: Vector3, outline: Array, half: float, crumb: String, crust: String, lean := 0.0) -> void:
	group(at, Vector3(-lean, 0, 0), 1.0, func() -> void:
		slab(outline, half, crust, 0.02)
		slab(outline.map(func(p: Vector2) -> Vector2: return Vector2(p.x * 0.89, p.y * 0.9 + 0.012)), half + 0.003, crumb, 0.003))


func _round_top() -> Array:
	return smooth([Vector2(-0.13, 0.0), Vector2(0.13, 0.0), Vector2(0.14, 0.1), Vector2(0.175, 0.15), Vector2(0.15, 0.24),
		Vector2(0.0, 0.285), Vector2(-0.15, 0.24), Vector2(-0.175, 0.15), Vector2(-0.14, 0.1), Vector2(-0.13, 0.0)], 5)


func _tin_top() -> Array:
	return smooth([Vector2(-0.11, 0.0), Vector2(0.11, 0.0), Vector2(0.135, 0.15), Vector2(0.1, 0.19), Vector2(0.0, 0.205),
		Vector2(-0.1, 0.19), Vector2(-0.135, 0.15), Vector2(-0.11, 0.0)], 4)


func pumpkin_bread() -> void:
	board()
	group(Vector3(-0.1, 0.028, -0.02), Vector3(0, 0.6, 0), 1.0, func() -> void:
		piece(Vector3(0, 0, -0.1), _round_top(), 0.17, "f2b46a", CRUST)
		for k in 3:
			rod([Vector3(-0.09, 0.27, -0.22 + k * 0.1), Vector3(0.0, 0.302, -0.2 + k * 0.1), Vector3(0.09, 0.27, -0.18 + k * 0.1)],
				[0.004, 0.016, 0.004], "f0b86a")
		piece(Vector3(0, 0, 0.13), _round_top(), 0.02, "f2b46a", CRUST, -0.04)
		piece(Vector3(0, 0, 0.22), _round_top(), 0.02, "f2b46a", CRUST, 0.16))
	beside("pumpkins", Vector3(0.28, 0, 0.1), 0.95)


func banana_nut_loaf() -> void:
	board()
	group(Vector3(-0.12, 0.028, -0.02), Vector3(0, 0.6, 0), 1.15, func() -> void:
		piece(Vector3(0, 0, -0.1), _tin_top(), 0.18, "f2d08c", "8a4f22")
		for k in 4:
			drum(Vector3(0.03 * (1 if k % 2 else -1), 0.206, -0.24 + k * 0.088), 0.045, 0.02, "fff0b8")
			walnut(Vector3(0.05 * (-1 if k % 2 else 1), 0.19, -0.2 + k * 0.088), 0.5)
		piece(Vector3(0, 0, 0.13), _tin_top(), 0.02, "f2d08c", "8a4f22", -0.04)
		piece(Vector3(0, 0, 0.21), _tin_top(), 0.02, "f2d08c", "8a4f22", 0.16))
	walnut(Vector3(-0.3, 0.028, 0.2), 0.85)
	beside("bananas", Vector3(0.26, 0, 0.12), 1.0)


func corn_bread() -> void:   # golden squares, butter melting on the top one
	plate(0.29)
	for p: Array in [[-0.17, 0.0, 0.0, 0.1], [0.01, 0.0, 0.03, -0.15], [-0.08, 0.125, 0.0, 0.3]]:
		group(Vector3(p[0], 0.015 + p[1], p[2]), Vector3(0, p[3], 0), 1.0, func() -> void:
			box(Vector3(-0.085, 0, -0.085), Vector3(0.085, 0.085, 0.085), "f7c94c", 0.014)
			box(Vector3(-0.088, 0.075, -0.088), Vector3(0.088, 0.12, 0.088), "d98f2e", 0.018)
			for k in 10:
				ball(Vector3(-0.07 + 0.015 * k, 0.02 + 0.045 * fposmod(k * 0.618, 1.0), 0.0855), 0.006, "fff0b0", Vector3.ONE, 0))
	box(Vector3(-0.12, 0.262, -0.04), Vector3(-0.05, 0.29, 0.03), "fff3a8", 0.008, 0.3)
	ball(Vector3(-0.085, 0.262, 0.0), 0.06, "ffe98a", Vector3(1, 0.13, 1), 0.6)
	rod([Vector3(-0.07, 0.262, 0.05), Vector3(-0.065, 0.25, 0.092), Vector3(-0.065, 0.19, 0.096)], [0.014, 0.015, 0.012], "ffe98a", 0.6)
	beside("corn", Vector3(0.25, 0, 0.16), 1.05)


func potato_and_onion_bread() -> void:   # a round country loaf, crossed, onion and herbs on it
	board()
	group(Vector3(-0.1, 0.028, 0), Vector3.ZERO, 1.0, func() -> void:
		turned([[0, 0], [0.16, 0], [0.215, 0.05], [0.21, 0.12], [0.14, 0.2], [0, 0.225]], "b06a30", Vector3.ZERO, 0.05)
		for a: float in [0.6, 0.6 + PI / 2]:
			var out := Vector3(cos(a), 0, sin(a))
			rod([out * -0.17 + Vector3(0, 0.155, 0), Vector3(0, 0.222, 0), out * 0.17 + Vector3(0, 0.155, 0)], [0.006, 0.028, 0.006],
				"f6ddA0".to_lower(), 0.0)
		for k in 7:
			var at := strewn(k, 7, 0.14)
			group(Vector3(at.x, 0.222 - 3.2 * (at.x * at.x + at.z * at.z), at.z + 0.01), Vector3(at.z * 3, 0, -at.x * 3), 1.0, func() -> void:
				ring(Vector3.ZERO, 0.026, 0.006, "e9c9dc", 0.2)))
	beside("onions", Vector3(0.25, 0, 0.1), 0.95)


func pizza_bread() -> void:   # a long flat bread, tomato and basil
	box(Vector3(-0.42, 0, -0.16), Vector3(0.22, 0.028, 0.2), "c98f55", 0.012)
	group(Vector3(-0.1, 0.028, 0.02), Vector3(0, 0.12, 0), 1.0, func() -> void:
		ball(Vector3(0, 0.02, 0), 0.28, "dfa055", Vector3(1, 0.17, 0.55), 0.0)
		ball(Vector3(0, 0.035, 0), 0.25, "e8553a", Vector3(1, 0.15, 0.5), 0.2)
		for k in 9:
			var at := strewn(k, 9, 0.2)
			ball(Vector3(at.x, 0.066, at.z * 0.48), 0.036, "fff3c8", Vector3(1.2, 0.35, 0.9), 0.2)
		for k in 5:
			drum(Vector3(-0.17 + 0.085 * k, 0.07, 0.035 * (1 if k % 2 else -1)), 0.036, 0.011, "f0402e", 0.3)
			leaf(Vector3(-0.14 + 0.08 * k, 0.085, -0.03 * (1 if k % 2 else -1)), 0.085, k * 1.3, "4c9c3a", 0.1))
	beside("basil", Vector3(0.28, 0, 0.1), 1.05)


func _layered(sponge: String, cream: String, r := 0.2) -> void:
	drum(Vector3(-0.08, 0.014, 0), r, 0.085, sponge, 0.0)
	drum(Vector3(-0.08, 0.095, 0), r * 1.02, 0.03, cream, 0.1)
	drum(Vector3(-0.08, 0.122, 0), r, 0.085, sponge, 0.0)


func _dollops(y: float, r: float, n: int, col: String) -> void:
	for k in n:
		var a := TAU * k / n
		turned([[0, 0], [0.034, 0.004], [0.034, 0.016], [0.02, 0.034], [0.006, 0.052], [0, 0.056]], col,
			Vector3(-0.08 + cos(a) * r, y, sin(a) * r), 0.1)


func strawberry_shortcake() -> void:
	plate()
	_layered("f3cf86", CREAM)
	for k in 12:
		var a := TAU * k / 12
		ball(Vector3(-0.08 + cos(a) * 0.185, 0.113, sin(a) * 0.185), 0.027, "e0342c", Vector3(1, 0.85, 1), 0.3)
	turned([[0, 0], [0.19, 0], [0.215, 0.015], [0.2, 0.04], [0, 0.05]], CREAM, Vector3(-0.08, 0.205, 0), 0.1)
	for k in 5:
		strawberry(Vector3(-0.08 + cos(TAU * k / 5) * 0.1, 0.315, sin(TAU * k / 5) * 0.1), 0.72, Vector3(PI, 0, 0))
	strawberry(Vector3(-0.08, 0.335, 0), 0.85, Vector3(PI, 0, 0))
	beside("strawberries", Vector3(0.26, 0, 0.14), 0.95)


func raspberry_blondie() -> void:   # thick pale squares stacked, raspberries baked in
	plate(0.28)
	for p: Array in [[-0.17, 0.0, 0.02, 0.15], [0.02, 0.0, 0.0, -0.1], [-0.08, 0.1, 0.0, 0.4]]:
		group(Vector3(p[0], 0.015 + p[1], p[2]), Vector3(0, p[3], 0), 1.0, func() -> void:
			box(Vector3(-0.09, 0, -0.09), Vector3(0.09, 0.07, 0.09), "f3d79a", 0.012)
			box(Vector3(-0.092, 0.06, -0.092), Vector3(0.092, 0.095, 0.092), "e0ac58", 0.014)
			for k in 5:
				ball(Vector3(-0.07 + 0.035 * k, 0.035 + 0.012 * (k % 2), 0.088), 0.014, "d4315c", Vector3(1, 1, 0.5), 0.3)
			for k in 4:
				ball(strewn(k, 4, 0.07) + Vector3(0, 0.097, 0), 0.018, "d4315c", Vector3(1, 0.7, 1), 0.3))
	_bramble(Vector3(-0.08, 0.205, 0.0), 0.85, "d4315c", "e9557c", 0.6)
	beside("raspberries", Vector3(0.25, 0, 0.13), 1.0)


func cherry_almond_cake() -> void:   # a ring cake under white glaze
	plate(0.29)
	var c := Vector3(-0.08, 0.014, 0)
	turned([[0.07, 0.02], [0.1, 0.0], [0.2, 0.0], [0.245, 0.05], [0.235, 0.13], [0.165, 0.18], [0.1, 0.14], [0.07, 0.05]], "c98443", c, 0.0)
	for k in 14:
		var a := TAU * k / 14
		rod([c + Vector3(cos(a) * 0.235, 0.02, sin(a) * 0.235), c + Vector3(cos(a) * 0.245, 0.09, sin(a) * 0.245),
			c + Vector3(cos(a) * 0.17, 0.178, sin(a) * 0.17)], [0.01, 0.026, 0.012], "d6934f", 0.0, 8)
	turned([[0.105, 0.145], [0.165, 0.19], [0.215, 0.165], [0.235, 0.125]], "fffaf0", c, 0.4)
	for k in 9:
		var a := TAU * k / 9 + 0.2
		rod([c + Vector3(cos(a) * 0.2, 0.17, sin(a) * 0.2), c + Vector3(cos(a) * 0.245, 0.12, sin(a) * 0.245),
			c + Vector3(cos(a) * 0.256, 0.085 - 0.025 * (k % 3), sin(a) * 0.256)], [0.02, 0.019, 0.015], "fffaf0", 0.4)
	for k in 6:
		var a := TAU * k / 6
		ball(c + Vector3(cos(a) * 0.165, 0.205, sin(a) * 0.165), 0.032, "c01a34", Vector3.ONE, 0.5)
		group(c + Vector3(cos(a + 0.5) * 0.165, 0.185, sin(a + 0.5) * 0.165), Vector3(0, -a, 0), 0.75, func() -> void:
			almond(Vector3.ZERO, 0.0, 1.0))
	beside("cherries", Vector3(0.28, 0, 0.1), 1.0)


func honey_carrot_cake() -> void:   # one tall slice, honey running down
	plate(0.27)
	group(Vector3(-0.08, 0.015, 0), Vector3(0, -0.55, 0), 1.0, func() -> void:
		var wedge := [Vector2(-0.22, -0.02), Vector2(0.17, -0.15), Vector2(0.17, 0.15)]
		for tier in 3:
			for part: Array in [[0.072, "d98a3c", 0.0], [0.016, CREAM, 0.072]]:
				_wedge(wedge, tier * 0.09 + part[2], part[0], part[1])
		_wedge(wedge, 0.27, 0.03, CREAM)
		for k in 16:
			ball(Vector3(-0.1 + 0.016 * k, 0.03 + 0.09 * (k % 3) + 0.012 * (k % 2), 0.0 + 0.055 + 0.0053 * k), 0.008, "f4801f", Vector3.ONE, 0)
		for k in 4:
			var x := -0.09 + 0.075 * k
			var z := 0.046 + 0.027 * k
			rod([Vector3(x, 0.302, z - 0.05), Vector3(x, 0.302, z - 0.008), Vector3(x, 0.24 - 0.035 * (k % 2), z + 0.016)],
				[0.018, 0.02, 0.016], "ffb21c", 0.7))
	beside("honey", Vector3(0.16, 0, -0.06), 1.05)
	beside("carrots", Vector3(0.27, 0, 0.19), 0.85)


## A wedge of cake: `outline` on the table, from `y` up by `high`.
func _wedge(outline: Array, y: float, high: float, col: String) -> void:
	group(Vector3(0, y + high / 2, 0), Vector3(PI / 2, 0, 0), 1.0, func() -> void: slab(outline, high / 2, col, 0.006))


func mocha_blackberry_cake() -> void:
	plate()
	_layered("5a3420", "c9a07a", 0.19)
	turned([[0, 0], [0.18, 0], [0.198, 0.01], [0.19, 0.03], [0, 0.036]], "3b2115", Vector3(-0.08, 0.205, 0), 0.5)
	for k in 9:
		var a := TAU * k / 9
		rod([Vector3(-0.08 + cos(a) * 0.17, 0.225, sin(a) * 0.17), Vector3(-0.08 + cos(a) * 0.197, 0.2, sin(a) * 0.197),
			Vector3(-0.08 + cos(a) * 0.199, 0.165 - 0.03 * (k % 3), sin(a) * 0.199)], [0.02, 0.02, 0.014], "3b2115", 0.5)
	for k in 4:
		_bramble(Vector3(-0.08, 0.225, 0) + strewn(k, 4, 0.1), 0.85, "3b1b46", "5c2a66", k * 1.4)
	beside("blackberries", Vector3(0.26, 0, 0.13), 1.0)


func carrot_cake() -> void:   # white icing, a slice out of it, little carrots on top
	plate()
	var c := Vector3(-0.08, 0.014, 0)
	for tier in 2:
		drum(c + Vector3(0, tier * 0.1, 0), 0.19, 0.085, "c9783a", 0.0)
		drum(c + Vector3(0, tier * 0.1 + 0.08, 0), 0.192, 0.025, CREAM, 0.1)
	turned([[0.196, 0.0], [0.206, 0.02], [0.206, 0.2], [0.19, 0.225], [0, 0.228]], CREAM, c, 0.1, false)
	group(c + Vector3(0, 0, 0), Vector3(0, 0.25, 0), 1.0, func() -> void:   # (the cut, its layers showing)
		for tier in 2:
			box(Vector3(-0.07, 0.004 + tier * 0.1, 0.15), Vector3(0.07, 0.09 + tier * 0.1, 0.2085), "c9783a", 0.004)
			box(Vector3(-0.07, 0.088 + tier * 0.1, 0.15), Vector3(0.07, 0.106 + tier * 0.1, 0.209), CREAM, 0.003))
	_dollops(0.24, 0.155, 9, CREAM)
	for k in 9:
		group(Vector3(-0.08 + cos(TAU * k / 9) * 0.155, 0.3, sin(TAU * k / 9) * 0.155), Vector3(0, 0, -1.3), 0.33, func() -> void:
			rod([Vector3(0.15, 0, 0), Vector3(0.0, 0, 0), Vector3(-0.1, 0, 0)], [0.01, 0.05, 0.05], "f4801f")
			ball(Vector3(-0.13, 0, 0), 0.05, "5aa13a", Vector3.ONE, 0))
	beside("carrots", Vector3(0.27, 0, 0.13), 1.0)


## A pie in its dish: `fill` showing through the top `lid` lays over it.
func _pie(dish: String, fill: String, lid: Callable) -> void:
	group(Vector3(-0.09, 0, 0), Vector3.ZERO, 1.0, func() -> void:
		turned([[0, 0], [0.17, 0], [0.235, 0.085], [0.25, 0.09], [0.24, 0.095]], dish, Vector3.ZERO, 0.5, false)
		turned([[0.225, 0.085], [0.15, 0.115], [0, 0.125]], fill, Vector3.ZERO, 0.4)
		for k in 22:
			var a := TAU * k / 22
			ball(Vector3(cos(a) * 0.228, 0.1, sin(a) * 0.228), 0.034, PASTRY if k % 2 else "e9b168", Vector3(1, 0.72, 1), 0.05)
		lid.call())


func three_berry_pie() -> void:   # a lattice, berries between
	_pie("dfe8ee", "a81d33", func() -> void:
		for k in 30:
			var at := strewn(k, 30, 0.19)
			ball(at + Vector3(0, 0.125, 0), 0.023, ["d4315c", "b3152f", "e0342c"][k % 3], Vector3.ONE, 0.4)
		for k in 5:
			var x := -0.15 + 0.075 * k
			var far := sqrt(0.215 * 0.215 - x * x)
			rod([Vector3(x, 0.115, -far), Vector3(x, 0.15, 0), Vector3(x, 0.115, far)], [0.015, 0.017, 0.015], "e9b168", 0.05, 8)
			rod([Vector3(-far, 0.118, x), Vector3(0, 0.157, x), Vector3(far, 0.118, x)], [0.015, 0.017, 0.015], PASTRY, 0.05, 8))
	beside("strawberries", Vector3(0.28, 0, 0.14), 0.9)


func apple_pie() -> void:   # a high golden lid, slits in it, a pastry apple leaf
	_pie("c9703c", PASTRY, func() -> void:
		turned([[0.225, 0.095], [0.19, 0.145], [0.1, 0.19], [0, 0.2]], "e2a556", Vector3.ZERO, 0.1)
		for k in 6:
			var a := TAU * k / 6
			rod([Vector3(cos(a) * 0.06, 0.198, sin(a) * 0.06), Vector3(cos(a) * 0.15, 0.172, sin(a) * 0.15)], [0.005, 0.011, 0.005], "8a4a20", 0, 8)
		for k in 3:
			group(Vector3(0, 0.2, 0), Vector3(0, TAU * k / 3 + 0.5, 0), 1.0, func() -> void:
				ball(Vector3(0, 0.0, 0.035), 0.036, "c9833a", Vector3(0.6, 0.25, 1), 0.05)))
	beside("apples", Vector3(0.28, 0, 0.11), 1.05)


func triple_berry_pie() -> void:   # dark, with pastry stars, a slice out
	_pie("7a8fc0", "3b1b46", func() -> void:
		for k in 40:
			var at := strewn(k, 40, 0.19)
			ball(at + Vector3(0, 0.125, 0), 0.024, ["3f55b5", "3b1b46", "b3152f"][k % 3], Vector3.ONE, 0.4)
		for k in 6:
			var at := strewn(k, 6, 0.16) + Vector3(0, 0.152, 0)
			group(at, Vector3(-PI / 2 + 0.05, 0, k * 0.7), 1.0, func() -> void:
				var star := []
				for j in 10:
					star.append(Vector2.from_angle(TAU * j / 10 + PI / 2) * (0.062 if j % 2 == 0 else 0.03))
				slab(star, 0.01, "e9b168", 0.006)))
	beside("blueberries", Vector3(0.28, 0, 0.12), 1.0)


func peach_cobbler() -> void:   # a deep oblong dish, biscuits on peach slices
	var c := Vector3(-0.1, 0, 0)
	box(c + Vector3(-0.25, 0, -0.17), c + Vector3(0.25, 0.12, 0.17), "4f86b8", 0.03, 0.5)
	box(c + Vector3(-0.262, 0.105, -0.182), c + Vector3(0.262, 0.128, 0.182), "5d97ca", 0.011, 0.5)
	box(c + Vector3(-0.23, 0.11, -0.15), c + Vector3(0.23, 0.134, 0.15), "f08a2c", 0.008, 0.5)
	for k in 26:
		var at := c + Vector3(-0.2 + 0.4 * fposmod(k * 0.618, 1.0), 0.138, -0.125 + 0.25 * fposmod(k * 0.381, 1.0))
		ball(at, 0.036, "ffb04a" if k % 2 else "ff9a62", Vector3(1.3, 0.45, 0.6), 0.4).rotation.y = k * 1.3
	for k in 6:
		ball(c + Vector3(-0.15 + 0.15 * (k % 3), 0.155, -0.07 + 0.14 * (k / 3)), 0.066, "e9b168" if k % 2 else PASTRY, Vector3(1, 0.6, 1), 0.0)
	beside("peaches", Vector3(0.29, 0, 0.1), 0.95)


func truffle_pie() -> void:   # a small raised pie, tall, slices of truffle on it
	plate(0.26)
	var c := Vector3(-0.08, 0.014, 0)
	turned([[0, 0], [0.165, 0], [0.175, 0.02], [0.18, 0.19], [0.17, 0.2], [0, 0.205]], "c9843f", c, 0.05, false)
	for k in 20:
		var a := TAU * k / 20
		rod([c + Vector3(cos(a) * 0.178, 0.01, sin(a) * 0.178), c + Vector3(cos(a) * 0.184, 0.185, sin(a) * 0.184)], [0.012, 0.014], "d6934f", 0.0, 8)
		ball(c + Vector3(cos(a) * 0.172, 0.2, sin(a) * 0.172), 0.03, "e2a556" if k % 2 else PASTRY, Vector3(1, 0.8, 1), 0.05)
	for k in 5:
		group(c + strewn(k, 5, 0.09) + Vector3(0, 0.212 + 0.004 * k, 0), Vector3(0.1, 0, 0.08), 1.0, func() -> void:
			drum(Vector3.ZERO, 0.046, 0.012, "3d2a1e", 0.1)
			drum(Vector3(0, 0.0105, 0), 0.037, 0.003, "a8835e", 0.1))
	leaf(c + Vector3(0.02, 0.24, 0.02), 0.09, 0.8, "5f9f3c", 0.2)
	beside("truffles", Vector3(0.25, 0, 0.1), 1.1)


## A muffin at `at`: its paper `cup`, its top `crumb`.
func _muffin(at: Vector3, s: float, cup: String, crumb: String, bits: String) -> void:
	group(at, Vector3.ZERO, s, func() -> void:
		turned([[0, 0], [0.085, 0], [0.118, 0.11], [0.112, 0.115]], cup, Vector3.ZERO, 0.05, false)
		for k in 18:
			var a := TAU * k / 18
			rod([Vector3(cos(a) * 0.086, 0.004, sin(a) * 0.086), Vector3(cos(a) * 0.119, 0.11, sin(a) * 0.119)], [0.006, 0.008],
				Color(cup).darkened(0.15).to_html(false), 0, 6)
		turned([[0.1, 0.095], [0.145, 0.12], [0.145, 0.155], [0.1, 0.215], [0, 0.24]], crumb, Vector3.ZERO, 0.0)
		for k in 14:
			var at2 := strewn(k, 14, 0.12)
			ball(at2 + Vector3(0, 0.235 - 5.0 * at2.length_squared(), 0), 0.014, bits, Vector3(1.3, 0.7, 0.8), 0.1).rotation.y = k)


func carrot_muffins() -> void:
	_muffin(Vector3(-0.2, 0, -0.07), 1.15, "7cc3a2", "c27a34", "f4801f")
	_muffin(Vector3(0.0, 0, 0.05), 1.25, "4f9fb8", "c27a34", "f4801f")
	for p: Array in [[-0.2, 0.265, -0.07], [0.0, 0.29, 0.05]]:   # (iced, a little carrot on each)
		turned([[0, 0], [0.1, 0.0], [0.11, 0.018], [0.08, 0.045], [0.04, 0.06], [0, 0.065]], CREAM, Vector3(p[0], p[1], p[2]), 0.1)
		group(Vector3(p[0], p[1] + 0.09, p[2] + 0.03), Vector3(0.3, 0, -0.5), 0.6, func() -> void:
			rod([Vector3(0.13, 0, 0), Vector3(0.0, 0, 0), Vector3(-0.08, 0, 0)], [0.008, 0.04, 0.042], "f4801f", 0.15)
			for j in 4:
				rod([Vector3(-0.08, 0, 0), Vector3(-0.15, 0.03, -0.045 + 0.03 * j)], [0.009, 0.006], "5aa13a", 0, 6))
	beside("carrots", Vector3(0.27, 0, 0.14), 0.95)


func spicy_muffins() -> void:   # dark, a chili standing in each
	_muffin(Vector3(-0.2, 0, -0.07), 1.15, "3a2f28", "a8502a", "ffd84a")
	_muffin(Vector3(0.0, 0, 0.05), 1.25, "d8483a", "a8502a", "5aa13a")
	group(Vector3(-0.2, 0.34, -0.07), Vector3(0, 0, -1.9), 0.9, func() -> void: chili(Vector3.ZERO, 0.0))
	group(Vector3(0.0, 0.37, 0.05), Vector3(0, 0, -1.9), 0.95, func() -> void: chili(Vector3.ZERO, 0.0))
	beside("ghost_chili", Vector3(0.28, 0, 0.1), 0.95)


func _tart(fill: String, top: Callable) -> void:
	group(Vector3(-0.09, 0, 0), Vector3(0.3, 0, 0), 1.0, func() -> void:
		turned([[0, 0.08], [0.2, 0.08], [0.25, 0.135], [0.258, 0.14], [0.245, 0.145], [0.235, 0.13]], PASTRY, Vector3.ZERO, 0.0, false)
		for k in 26:
			var a := TAU * k / 26
			ball(Vector3(cos(a) * 0.248, 0.13, sin(a) * 0.248), 0.024, "e9b168" if k % 2 else "c98a45", Vector3(1, 1, 1), 0.0)
		turned([[0.238, 0.13], [0.15, 0.14], [0, 0.142]], fill, Vector3.ZERO, 0.3, false)
		top.call())


func summer_squash_tart() -> void:   # thin rounds laid in a spiral
	_tart("ffe9a0", func() -> void:
		for tier in 3:
			var n: int = [14, 9, 4][tier]
			for k in n:
				var a := TAU * k / n + tier
				var r: float = [0.185, 0.115, 0.045][tier]
				group(Vector3(cos(a) * r, 0.152 + 0.006 * tier, sin(a) * r), Vector3(0.25 * sin(a + PI / 2), 0, 0.25 * cos(a)), 1.0, func() -> void:
					drum(Vector3.ZERO, 0.046, 0.01, "f0b21c" if k % 4 else "7fae45", 0.2)
					drum(Vector3(0, 0.0095, 0), 0.038, 0.003, "ffe06a", 0.1)))
	beside("squash", Vector3(0.28, 0, 0.1), 0.95)


func pattypan_tart() -> void:   # one pattypan in the middle, onion rings round it
	_tart("f3dfae", func() -> void:
		for k in 8:
			var a := TAU * k / 8
			ring(Vector3(cos(a) * 0.165, 0.15, sin(a) * 0.165), 0.046, 0.009, "c86a9a" if k % 2 else "fff6e0", 0.2)
		turned([[0.07, 0.15], [0.105, 0.165], [0.09, 0.19], [0.03, 0.205], [0, 0.202]], "f7e27a", Vector3.ZERO, 0.2)
		for k in 10:
			ball(Vector3(cos(TAU * k / 10) * 0.098, 0.168, sin(TAU * k / 10) * 0.098), 0.02, "f2d65c", Vector3.ONE, 0.2)
		for k in 9:
			leaf(Vector3(cos(k * 2.1) * 0.13, 0.155, sin(k * 2.1) * 0.13), 0.04, k, "5f9f3c", 0.2))
	beside("pattypan_squash", Vector3(0.28, 0, 0.1), 1.1)


func vegetable_tart() -> void:   # an oblong, asparagus laid in a row
	group(Vector3(-0.1, 0, 0), Vector3(0.28, 0.12, 0), 1.0, func() -> void:
		box(Vector3(-0.28, 0.06, -0.17), Vector3(0.28, 0.12, 0.17), PASTRY, 0.02)
		box(Vector3(-0.25, 0.1, -0.14), Vector3(0.25, 0.126, 0.14), "fff0b8", 0.004, 0.2)
		for k in 9:
			var x := -0.21 + 0.0525 * k
			rod([Vector3(x, 0.138, 0.12), Vector3(x, 0.138, -0.06)], [0.015, 0.014], "7fb04a", 0.15, 10)
			ball(Vector3(x, 0.14, -0.09), 0.02, "5f8f4a", Vector3(0.9, 0.8, 1.9), 0.1)
		for k in 14:
			ball(Vector3(-0.235 + 0.036 * k, 0.142, 0.06 * sin(k * 2.3)), 0.015, "9ed35a", Vector3.ONE, 0.3)
		for k in 4:
			ball(Vector3(-0.18 + 0.12 * k, 0.15, 0.02 - 0.05 * (k % 2)), 0.026, "e2372a", Vector3(1, 0.7, 1), 0.4))
	beside("asparagus", Vector3(0.3, 0, 0.05), 1.05)


func baked_cucumber() -> void:   # halves in a green dish, stuffed
	var c := Vector3(-0.1, 0, 0)
	ball(c + Vector3(0, 0.05, 0), 0.28, "e9e2d0", Vector3(1, 0.2, 0.66), 0.5)
	ball(c + Vector3(0, 0.075, 0), 0.25, "cfe0b0", Vector3(1, 0.14, 0.58), 0.2)
	for k in 3:
		group(c + Vector3(0, 0.11, -0.085 + 0.085 * k), Vector3.ZERO, 1.0, func() -> void:
			ball(Vector3.ZERO, 0.2, "4f8a2c", Vector3(1, 0.2, 0.2), 0.25)
			ball(Vector3(0, 0.014, 0), 0.185, "dff0a4", Vector3(1, 0.17, 0.17), 0.1)
			for j in 11:
				ball(Vector3(-0.14 + 0.028 * j, 0.046, 0.008 * (j % 3 - 1)), 0.02, ["e2372a", "fff3c8", "5aa13a"][j % 3], Vector3.ONE, 0.1))
	for k in 3:
		leaf(c + Vector3(-0.1 + 0.1 * k, 0.17, 0.0), 0.09, k * 1.8, "4c9c3a", 0.1)
	beside("cucumber", Vector3(0.29, 0, 0.1), 0.95)


func _cookie(at: Vector3, r: float, col: String, tilt := Vector3.ZERO) -> Node3D:
	return group(at, tilt, r / 0.13, func() -> void:
		turned([[0, 0], [0.12, 0], [0.132, 0.012], [0.12, 0.03], [0, 0.038]], col, Vector3.ZERO, 0.0))


func peanut_butter_cookies() -> void:   # crossed with a fork
	plate(0.28)
	for k in 5:
		var at: Vector3 = [Vector3(-0.2, 0.015, -0.02), Vector3(0.02, 0.015, -0.06), Vector3(-0.08, 0.015, 0.11), Vector3(-0.15, 0.05, 0.03),
			Vector3(-0.04, 0.085, 0.02)][k]
		group(at, Vector3(0.12 * (k % 3), k, 0), 1.0, func() -> void:
			_cookie(Vector3.ZERO, 0.125, "d9a050")
			for j in 3:
				rod([Vector3(-0.08, 0.034, -0.04 + 0.04 * j), Vector3(0.08, 0.034, -0.04 + 0.04 * j)], [0.006, 0.006], "b0762e", 0, 6)
				rod([Vector3(-0.04 + 0.04 * j, 0.0345, -0.08), Vector3(-0.04 + 0.04 * j, 0.0345, 0.08)], [0.006, 0.006], "b0762e", 0, 6))
	beside("peanuts", Vector3(0.27, 0, 0.1), 1.1)


func oatmeal_cookies() -> void:   # a tall stack tied with twine
	for k in 6:
		var at := Vector3(-0.1 + 0.006 * (k % 3 - 1), 0.042 * k, 0.005 * (k % 2))
		_cookie(at, 0.155, "c98a45" if k % 2 else "d69a55")
		for j in 16:
			var a := j * GOLDEN + k
			ball(at + Vector3(cos(a) * 0.15, 0.02, sin(a) * 0.15), 0.012, "f3deb0" if j % 3 else "6b3a1a", Vector3(1, 0.6, 1), 0)
	for k in 18:
		ball(Vector3(-0.1, 0.25, 0) + strewn(k, 18, 0.13), 0.013, "f3deb0" if k % 3 else "6b3a1a", Vector3(1.3, 0.6, 0.9), 0)
	for a: float in [0.3, 0.3 + PI / 2]:
		var out := Vector3(cos(a), 0, sin(a))
		rod([Vector3(-0.1, 0.002, 0) + out * 0.17, Vector3(-0.1, 0.13, 0) + out * 0.172, Vector3(-0.1, 0.262, 0) + out * 0.1, Vector3(-0.1, 0.268, 0),
			Vector3(-0.1, 0.262, 0) - out * 0.1, Vector3(-0.1, 0.13, 0) - out * 0.172], [0.006, 0.006], "c0573f", 0, 8)
	bow(Vector3(-0.1, 0.285, 0.01), 0.07, "c0573f")
	beside("oats", Vector3(0.25, 0, 0.12), 1.1)


func ginger_snaps() -> void:   # a gingerbread man among stars
	var man := func(at: Vector3, s: float) -> void:
		group(at, Vector3(-0.22, 0.1, 0), s, func() -> void:
			for p: Array in [[0, 0.34, 0.072, 1.0, 1.0], [0, 0.2, 0.085, 1.0, 1.25]]:
				ball(Vector3(p[0], p[1], 0), p[2], "a8622e", Vector3(p[3], p[4], 0.3), 0)
			for side: float in [-1.0, 1.0]:
				rod([Vector3(0.04 * side, 0.24, 0), Vector3(0.15 * side, 0.265, 0)], [0.034, 0.034], "a8622e", 0, 12)
				rod([Vector3(0.035 * side, 0.15, 0), Vector3(0.075 * side, 0.035, 0)], [0.042, 0.038], "a8622e", 0, 12)
				ball(Vector3(0.026 * side, 0.36, 0.022), 0.009, "3a2018", Vector3.ONE, 0.2)
				ring_cuff(Vector3(0.14 * side, 0.263, 0.0), side)
			for k in 3:
				ball(Vector3(0, 0.25 - 0.045 * k, 0.027), 0.012, ["d8303a", "5aa13a", "d8303a"][k], Vector3.ONE, 0.3)
			rod([Vector3(-0.032, 0.325, 0.022), Vector3(0, 0.313, 0.024), Vector3(0.032, 0.325, 0.022)], [0.005, 0.005], "fffaf0", 0, 6))
	_cookie(Vector3(-0.27, 0.0, -0.05), 0.11, "b9702f")
	man.call(Vector3(-0.1, 0.0, 0.0), 1.1)
	for k in 2:
		group(Vector3(0.05 - 0.33 * k, 0.012, 0.17), Vector3(-PI / 2, 0, 0.3 + k), 1.0, func() -> void:
			var star := []
			for j in 10:
				star.append(Vector2.from_angle(TAU * j / 10 + PI / 2) * (0.085 if j % 2 == 0 else 0.046))
			slab(star, 0.012, "b9702f", 0.008)
			for j in 5:
				ball(Vector3(Vector2.from_angle(TAU * j / 5 + PI / 2).x * 0.055, Vector2.from_angle(TAU * j / 5 + PI / 2).y * 0.055, 0.013), 0.008, "fffaf0", Vector3.ONE, 0))
	beside("ginger", Vector3(0.24, 0, 0.02), 1.1)


func ring_cuff(at: Vector3, side: float) -> void:
	rod([at + Vector3(0, -0.033, 0.018), at + Vector3(0.008 * side, 0, 0.034), at + Vector3(0, 0.033, 0.018)], [0.005, 0.006, 0.005], "fffaf0", 0, 6)


func farmhouse_pizza() -> void:   # leaning to us, a slice drawn out
	group(Vector3(-0.07, 0.02, 0), Vector3(0.42, 0, 0), 1.0, func() -> void:
		drum(Vector3(0, 0.05, 0), 0.31, 0.02, "c98f55", 0)
		turned([[0, 0.072], [0.25, 0.072], [0.285, 0.085], [0.28, 0.115], [0.25, 0.108], [0.24, 0.095]], "dfa055", Vector3.ZERO, 0.0)
		turned([[0.25, 0.1], [0, 0.102]], "ffd25a", Vector3.ZERO, 0.2, false)
		for k in 10:
			var at := strewn(k, 10, 0.21)
			if k % 2 == 0:
				drum(at + Vector3(0, 0.101, 0), 0.044, 0.012, "e2372a", 0.3)
			else:
				ball(at + Vector3(0, 0.104, 0), 0.03, "fffaf0", Vector3(1.3, 0.3, 1), 0.2)
		for k in 7:
			ring(strewn(k + 1, 9, 0.2) + Vector3(0.02, 0.11, 0.03), 0.026, 0.007, "4f9438" if k % 2 else "f4b52a", 0.3)
		for k in 8:
			var a := TAU * k / 8 + 0.2
			rod([Vector3(0, 0.103, 0), Vector3(cos(a) * 0.245, 0.101, sin(a) * 0.245)], [0.003, 0.003], "c9762e", 0, 6))
	beside("tomatoes", Vector3(0.31, 0, 0.14), 0.95)

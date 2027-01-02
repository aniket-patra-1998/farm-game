# gdlint: disable=max-line-length
extends "res://tools/goods/produce.gd"
## The Feed Mill's rich feeds: each in the sack, bucket, trough or cart it is carried out in, its makings on top.

const AT := Vector3(-0.1, 0, -0.02)
const BURLAP := "d8b577"


func open_sack(at := AT, s := 1.0, tag := "") -> void:
	group(at, Vector3.ZERO, s, func() -> void:
		turned([[0, 0.0], [0.15, 0.0], [0.2, 0.05], [0.205, 0.15], [0.185, 0.25], [0.18, 0.3], [0.205, 0.335], [0.215, 0.33], [0.212, 0.3], [0.2, 0.285]], BURLAP, Vector3.ZERO, 0.0)
		turned([[0.18, 0.29], [0.17, 0.3], [0.12, 0.3], [0, 0.3]], "9a7440", Vector3.ZERO, 0.0, false)
		for k in 9:
			var a := TAU * k / 9 + 0.2
			rod([Vector3(cos(a) * 0.19, 0.02, sin(a) * 0.19), Vector3(cos(a) * 0.2075, 0.12, sin(a) * 0.2075), Vector3(cos(a + 0.06) * 0.186, 0.25, sin(a + 0.06) * 0.186)], [0.002, 0.007, 0.003], "c49f60", 0, 6)
		if tag != "":
			label(Vector3.ZERO, 0.2135, 0.2045, 0.1, 0.215, 0.42, tag))


func heap(at: Vector3, r: float, high: float, n: int, cols: Array, size := 0.017) -> void:
	for k in n:
		var p := strewn(k, n, r)
		ball(at + p + Vector3(0, high * (1.0 - pow(p.length() / r, 2.0)) + 0.005 * (k % 3), 0), size, cols[k % cols.size()], Vector3(1.3, 0.8, 0.8), 0.1).rotation.y = k * 1.7


func tied_sack(at: Vector3, s: float, turn: float, mark: String) -> void:
	group(at, Vector3(0, turn, 0), s, func() -> void:
		turned([[0, 0], [0.14, 0], [0.185, 0.05], [0.185, 0.17], [0.13, 0.27], [0.05, 0.31], [0.075, 0.36], [0.09, 0.39], [0.06, 0.38], [0, 0.34]], BURLAP, Vector3.ZERO, 0.0)
		ring(Vector3(0, 0.305, 0), 0.056, 0.013, "c0392b")
		label(Vector3.ZERO, 0.1885, 0.187, 0.07, 0.19, 0.5, mark)
		for k in 3:
			ear(Vector3(-0.02 + 0.02 * k, 0.085, 0.19), Vector3(-0.035 + 0.035 * k, 0.135, 0.191)))


func animal_feed_sacks() -> void:
	tied_sack(AT + Vector3(-0.1, 0, -0.06), 1.05, 0.15, "f7ecd2")
	tied_sack(AT + Vector3(0.14, 0, 0.06), 0.9, -0.1, "f7ecd2")
	beside("wheat", Vector3(0.3, 0, 0.2), 0.95)


func rich_grain_mix() -> void:
	open_sack(AT, 1.0, "f7ecd2")
	heap(AT + Vector3(0, 0.3, 0), 0.19, 0.08, 150, ["e9b64a", "ffd84a", "b9783a"])
	for k in 3:
		ear(AT + Vector3(-0.02 + 0.02 * k, 0.115, 0.207), AT + Vector3(-0.035 + 0.035 * k, 0.165, 0.207))
	group(AT + Vector3(0.05, 0.4, 0.04), Vector3(0.3, 0.5, 0.75), 1.0, func() -> void:   # (a scoop stuck in)
		rod([Vector3(0, 0, 0), Vector3(0, 0.2, 0)], [0.018, 0.022], "a8743f")
		ball(Vector3.ZERO, 0.06, "c3ced7", Vector3(0.8, 1, 0.5), 0.6))
	beside("corn", Vector3(0.25, 0, 0.16), 0.95)


func rich_green_mash() -> void:   # a stave bucket of greens
	for k in 16:
		var a := TAU * k / 16
		var out := Vector3(cos(a), 0, sin(a))
		rod([AT + out * 0.135, AT + out * 0.18 + Vector3(0, 0.25, 0)], [0.03, 0.036], "b07a44" if k % 2 else "c98f55", 0.0, 8)
	for p: Array in [[0.05, 0.175], [0.2, 0.203]]:
		ring(AT + Vector3(0, p[0], 0), p[1], 0.012, "8a949c", 0.5)
	rod([AT + Vector3(-0.19, 0.24, 0), AT + Vector3(-0.17, 0.42, 0), AT + Vector3(0, 0.5, 0), AT + Vector3(0.17, 0.42, 0), AT + Vector3(0.19, 0.24, 0)], [0.009, 0.009], "8a949c", 0.5)
	for k in 30:
		var p := strewn(k, 30, 0.17)
		leaf(AT + p * 0.7 + Vector3(0, 0.25 + 0.04 * (1.0 - p.length() / 0.17), 0), 0.15, atan2(p.x, p.z) + 0.3 * (k % 3), ["3f8a35", "5fb04a", "8fcf5a"][k % 3], 0.35 + 0.3 * (k % 3))
	for k in 9:
		ball(AT + strewn(k, 9, 0.12) + Vector3(0, 0.31, 0), 0.022, "a3cf5c", Vector3.ONE, 0.2)
	beside("spinach", Vector3(0.25, 0, 0.1), 1.05)


func rich_root_meal() -> void:   # carrots standing in a sack
	open_sack(AT, 1.0, "f7ecd2")
	for k in 7:
		var p := strewn(k, 7, 0.14)
		group(AT + p + Vector3(0, 0.3, 0), Vector3(p.z * 2.2, 0, PI / 2 - p.x * 2.2), 0.85, func() -> void:
			rod([Vector3(-0.14, 0, 0), Vector3(-0.03, 0, 0), Vector3(0.05, 0, 0), Vector3(0.068, 0, 0)], [0.03, 0.045, 0.045, 0.02], "f4801f", 0.15, 14)
			for j in 5:
				rod([Vector3(0.06, 0, 0), Vector3(0.13, 0.02 - 0.01 * j, 0.02 - 0.01 * j), Vector3(0.2, 0.05 - 0.025 * j, 0.03 - 0.02 * j)], [0.008, 0.011, 0.004], "5aa13a" if j % 2 else "7cbc4c", 0, 6))
	group(AT + Vector3(0, 0.12, 0.215), Vector3.ZERO, 0.24, pumpkins)
	beside("carrots", Vector3(0.25, 0, 0.15), 0.95)


func rich_fruit_blend() -> void:
	open_sack(AT, 1.0, "f7ecd2")
	strawberry(AT + Vector3(0, 0.16, 0.208), 0.62, Vector3(0.1, 0, 0.15))
	apple(AT + Vector3(-0.07, 0.28, -0.04), 1.05)
	apple(AT + Vector3(0.09, 0.27, -0.07), 0.95, "f0b32e")
	for k in 6:
		strawberry(AT + Vector3([0.1, 0.0, -0.1, 0.13, -0.14, 0.05][k], [0.345, 0.35, 0.335, 0.33, 0.32, 0.37][k], [0.07, 0.1, 0.09, 0.0, 0.03, 0.03][k]), 1.05, Vector3(0.45, 0, [1.9, 0.5, -1.7, -2.2, 2.3, -0.4][k]))
	beside("strawberries", Vector3(0.23, 0, 0.16), 0.95)


func rich_nectar_cake() -> void:   # pressed cakes of seed, honey over them
	group(AT + Vector3(0, 0, 0.02), Vector3(0, 0.4, 0), 1.0, func() -> void:
		for k in 3:
			var x := [0.0, 0.015, -0.01][k] as float
			var y := 0.105 * k
			box(Vector3(-0.19 + x, y, -0.14), Vector3(0.19 + x, y + 0.1, 0.14), ["d79a3a", "e2a844", "d79a3a"][k], 0.022)
			for j in 26:
				ball(Vector3(fposmod(j * 0.618, 1.0) * 0.34 - 0.17 + x, y + 0.02 + 0.06 * fposmod(j * 0.381, 1.0), 0.1405), 0.0095, ["6b4523", "f6dd9a", "3f2a18"][j % 3], Vector3(0.7, 1.2, 0.4), 0)
				if j < 16:
					ball(Vector3(-0.1905 + x, y + 0.02 + 0.06 * fposmod(j * 0.381, 1.0), fposmod(j * 0.73, 1.0) * 0.24 - 0.12), 0.0095, ["f6dd9a", "6b4523", "3f2a18"][j % 3], Vector3(0.4, 1.2, 0.7), 0)
		for x: float in [-0.1, -0.02, 0.08]:
			rod([Vector3(x, 0.318, 0.1), Vector3(x, 0.31, 0.139), Vector3(x, 0.25 - 0.3 * absf(x), 0.148)], [0.022, 0.02, 0.016], "ffb41f", 0.7, 10)
			ball(Vector3(x, 0.245 - 0.3 * absf(x), 0.15), 0.018, "ffb41f", Vector3(1, 1.2, 0.8), 0.7)
		turned([[0, 0.0], [0.1, 0.0], [0.125, 0.006], [0.1, 0.018], [0, 0.022]], "ffb41f", Vector3(0, 0.313, 0.01), 0.7))
	beside("sunflowers", Vector3(0.24, 0, 0.12), 1.0)


func grain_feast() -> void:   # a trough heaped in three colours
	box(AT + Vector3(-0.27, 0.05, -0.14), AT + Vector3(0.27, 0.08, 0.14), "a8743f", 0.008)
	for z: float in [-0.16, 0.13]:
		box(AT + Vector3(-0.28, 0.05, z), AT + Vector3(0.28, 0.2, z + 0.03), "c98f55", 0.01)
	for x: float in [-0.29, 0.26]:
		box(AT + Vector3(x, 0.0, -0.17), AT + Vector3(x + 0.03, 0.24, 0.17), "b07a44", 0.01)
	box(AT + Vector3(-0.005, 0.05, -0.14), AT + Vector3(0.0, 0.2, 0.14), "b07a44", 0.002)
	for p: Array in [[-0.17, ["fffdf4", "f3ecd6"]], [0.0, ["e9b64a", "d79a3a"]], [0.17, ["ffd84a", "ffc22e"]]]:
		heap(AT + Vector3(p[0], 0.17, 0), 0.115, 0.1, 90, p[1], 0.018)
	beside("wheat", Vector3(0.3, 0, 0.2), 1.0)


func garden_feast() -> void:   # a slatted crate of vegetables
	for y: float in [0.02, 0.09, 0.16]:
		box(AT + Vector3(-0.25, y, 0.13), AT + Vector3(0.25, y + 0.052, 0.15), "c98f55", 0.008)
		box(AT + Vector3(-0.25, y, -0.17), AT + Vector3(0.25, y + 0.052, -0.15), "b07a44", 0.008)
	for x: float in [-0.26, 0.23]:
		box(AT + Vector3(x, 0, -0.17), AT + Vector3(x + 0.03, 0.23, 0.16), "b98650", 0.008)
	box(AT + Vector3(-0.24, 0.02, -0.15), AT + Vector3(0.24, 0.16, 0.13), "6b4a2a", 0.004)
	for p: Array in [["eggplant", -0.12, 0.17, 0.04, 0.9], ["spinach", 0.1, 0.15, -0.04, 1.0], ["bell_peppers", 0.14, 0.14, 0.05, 0.75], ["broccoli", -0.16, 0.14, -0.07, 1.0], ["tomatoes", 0.01, 0.15, 0.06, 0.7]]:
		beside(p[0], AT + Vector3(p[1], p[2], p[3]), p[4])
	beside("eggplant", Vector3(0.3, 0, 0.17), 0.95)


func harvest_feast() -> void:   # a barrow of pumpkins
	group(AT + Vector3(0.02, 0, 0), Vector3(0, 0.3, 0), 1.0, func() -> void:
		var side := [Vector2(-0.2, 0.1), Vector2(0.14, 0.1), Vector2(0.24, 0.27), Vector2(-0.26, 0.24)]
		slab(side, 0.13, "c0473a", 0.012, 0.1)
		box(Vector3(-0.22, 0.22, -0.11), Vector3(0.2, 0.235, 0.11), "6b2f26", 0.004)
		group(Vector3(0.24, 0.075, 0), Vector3(PI / 2, 0, 0), 1.0, func() -> void:
			ring(Vector3.ZERO, 0.06, 0.02, "3a2f28", 0.1)
			drum(Vector3(0, -0.02, 0), 0.03, 0.04, "8a949c", 0.5))
		for z: float in [-0.1, 0.1]:
			rod([Vector3(0.24, 0.075, z * 0.4), Vector3(-0.1, 0.12, z), Vector3(-0.4, 0.2, z)], [0.014, 0.014], "a8743f", 0, 8)
			rod([Vector3(-0.17, 0.11, z), Vector3(-0.19, 0.0, z)], [0.014, 0.014], "a8743f", 0, 8))
	for p: Array in [["pumpkins", -0.12, 0.23, 0.0, 0.85], ["pumpkins", 0.08, 0.24, -0.03, 0.72], ["squash", 0.06, 0.25, 0.08, 0.7], ["pumpkins", -0.02, 0.33, -0.02, 0.6]]:
		beside(p[0], AT + Vector3(p[1], p[2], p[3]), p[4])
	beside("carrots", Vector3(0.28, 0, 0.19), 0.8)


func orchard_feast() -> void:   # a wicker basket, its handle over it
	turned([[0, 0], [0.16, 0], [0.215, 0.17], [0.205, 0.17], [0.16, 0.03]], "a86f35", AT, 0.0, false)
	for k in 7:
		var wave := []
		var r := 0.167 + 0.0075 * k
		for s in 41:
			wave.append(AT + Vector3(cos(TAU * s / 40) * (r + 0.005 * (1 if (s + k) % 2 else -1)), 0.014 + 0.0245 * k, sin(TAU * s / 40) * (r + 0.005 * (1 if (s + k) % 2 else -1))))
		rod(wave, [0.0145, 0.0145], "d9a75c" if k % 2 else "c08a42", 0.0, 8)
	ring(AT + Vector3(0, 0.18, 0), 0.216, 0.018, "c08a42", 0)
	rod([AT + Vector3(-0.21, 0.18, 0), AT + Vector3(-0.17, 0.4, 0), AT + Vector3(0, 0.49, 0), AT + Vector3(0.17, 0.4, 0), AT + Vector3(0.21, 0.18, 0)], [0.018, 0.018], "c08a42", 0)
	for p: Array in [[-0.09, 0.17, 0.05, 1.0], [0.08, 0.17, -0.05, 1.0]]:
		_stone_fruit(AT + Vector3(p[0], p[1], p[2]), p[3], "ffc07a", "ff9a72")
	for k in 7:
		_bramble(AT + Vector3([0.07, 0.13, 0.0, -0.14, -0.03, 0.02, 0.1][k], 0.17, [0.1, 0.04, 0.13, -0.06, -0.1, 0.04, 0.11][k]), 0.95, "d4315c", "e9557c", k * 1.1)
	beside("raspberries", Vector3(0.25, 0, 0.14), 1.0)

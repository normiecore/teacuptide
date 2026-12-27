class_name NativeTrees
extends RefCounted
## The island's own trees and bushes as they grow at home from a cutting (core/cuttings.gd), drawn as those in PlantModels:
## `g` is the tree, `f` is what can be picked, `k` its size. Each has the outline of the wild one, about three quarters of
## its size, and narrow enough for what stands on the next square. What spreads past its own does so above head height.

const HEIGHT := {"beach_hibiscus": 2.35, "tree_fern": 2.05, "tea_tree": 1.95, "boronia": 0.95, "white_boronia": 0.95, "mangrove": 1.9}
const LEAF := {"beach_hibiscus": Color("4f8f4c"), "tree_fern": Color("8fbf5f"), "tea_tree": Color("8c9468"), "boronia": Color("5f9a58"), "white_boronia": Color("6fa362"), "mangrove": Color("6f9a4c")}


static func has(id: String) -> bool:
	return HEIGHT.has(id)


## The big old tree at the river: mossy roots like fins, boughs that fork low, and heart-shaped leaves in pads.
static func _beach_hibiscus(g: MeshKit, f: MeshKit, k: float) -> void:
	var bark := Color("6b5442")
	var moss := func(_u: float, v: float, _p: Vector3) -> Color: return bark.lerp(Color("6f8f3f"), smoothstep(0.75, 0.1, v) * 0.75)
	var fork := Vector3(0.05, 1.0, 0.02) * k
	g.tube([Vector3.ZERO, Vector3(-0.03, 0.45, 0) * k, fork], [0.15 * k, 0.10 * k, 0.085 * k], moss, 7, 5)
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		g.tube([Vector3(0, 0.26, 0) * k, (out * 0.15 + Vector3(0, 0.09, 0)) * k, (out * 0.30 - Vector3(0, 0.03, 0)) * k], [0.055 * k, 0.045 * k, 0.02 * k], moss, 5, 3)
	g.sway = 0.02
	for i in 9:  # Five pads round the outside and four piled over the middle.
		var high := i >= 5
		var a := i * TAU / (4.0 if high else 5.0) + 0.5 * float(high)
		var at := (Vector3(cos(a), 0, sin(a)) * (0.20 if high else 0.43) + Vector3(0, (1.98 if high else 1.60) + 0.07 * sin(i * 2.2), 0)) * k
		if not high:
			g.tube([fork, fork.lerp(at, 0.55) + Vector3(0, 0.04, 0) * k, at], [0.055 * k, 0.04 * k, 0.02 * k], bark, 5, 3)
		var c := g.vary(Color("2f7048"), 0.03).lerp(Color("86ad4a"), 0.12 * (i % 3) + 0.16 * float(high))
		_pad(g, at, Vector3(0.30, 0.19, 0.29) * k, c, 13 if high else 17)
	f.sway = 0.02
	for i in 11:
		var a := i * 2.4 + 0.5
		var low := i % 3 == 0
		var d := Vector3(cos(a), 0.0, sin(a))
		_cup(f, d * (0.64 if low else 0.46) + Vector3(0, 1.66 if low else 2.06, 0), (d + Vector3(0, 0.55, 0)).normalized())


## A dark cushion under a coat of single leaves that hides its shape.
static func _pad(g: MeshKit, at: Vector3, half: Vector3, c: Color, count: int) -> void:
	g.ball(at - Vector3(0, half.y * 0.1, 0), half * 0.84, func(_u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.12).lerp(Color("1d4a38"), smoothstep(0.35, 0.8, v)), 7, 5, 0.1)
	for i in count:
		var a := i * 2.4 + at.x * 9.0
		var up := 0.92 - 1.25 * float(i) / count
		var ring := sqrt(1.0 - up * up)
		var d := Vector3(cos(a) * ring, up, sin(a) * ring)
		g.blade(at + d * half * 0.72, Vector3(d.x, 0.12 + up * 0.35, d.z).normalized() * half.x * g.rng.randf_range(0.46, 0.62), half.x * 0.20, c.darkened(0.08), c.lerp(Color("c6d66e"), 0.25 + 0.25 * up), 0.1, 0.02)


## A yellow flower with a dark red heart, open towards `d`.
static func _cup(f: MeshKit, at: Vector3, d: Vector3) -> void:
	var side := d.cross(Vector3.UP).normalized()
	var over := side.cross(d)
	f.surf(12, 4, func(u: float, v: float) -> Vector3:
		var wide := (0.012 + 0.085 * pow(v, 1.4)) * (1.0 + 0.10 * cos(u * TAU * 5.0))
		return at + d * 0.085 * v + (side * cos(u * TAU) + over * sin(u * TAU)) * wide,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("7a2632").lerp(Color("f6cf45"), smoothstep(0.30, 0.55, v)).lerp(Color("fbe58a"), 0.6 * smoothstep(0.7, 1.0, v)), true, false)
	f.stick(at, at + d * 0.10, 0.011, Color("a8374a"), 5)


## A dark furry trunk with a wide crown of fronds. What can be picked are the new ones, still rolled up.
static func _tree_fern(g: MeshKit, f: MeshKit, k: float) -> void:
	var top := Vector3(0.05, 1.42, 0.03) * k
	g.stuff = "bark"
	g.tube([Vector3.ZERO, Vector3(-0.02, 0.7, 0) * k, top], [0.12 * k, 0.085 * k, 0.10 * k], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("54453a").lerp(Color("7d6549"), 0.45 * float(int(v * 13.0) % 2)), 8, 12)
	g.stuff = "frond"
	var c := Color("2f7a4a")
	for i in 11:
		var a := i * TAU / 11.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var long := (0.84 if i % 2 else 0.72) * k
		var lift := (0.36 if i % 2 else 0.50) * k
		var way := func(v: float) -> Vector3:
			return top + d * long * sin(v * 1.45) + Vector3(0, lift * sin(v * 2.5) - 0.12 * v * v * k, 0)
		g.tube([way.call(0.0), way.call(0.35), way.call(0.7), way.call(1.0)], [0.017 * k, 0.012 * k, 0.008 * k, 0.003 * k], Color("8aa556"), 4, 5)
		for j in 9:  # Leaflets both ways off the rib, longest in the middle.
			var v := 0.16 + j * 0.098
			var from: Vector3 = way.call(v)
			var on := ((way.call(minf(v + 0.06, 1.0)) as Vector3) - from).normalized()
			var reach := (0.055 + 0.15 * sin(PI * clampf(v * 0.9 + 0.08, 0.0, 1.0))) * k
			for s: float in [-1.0, 1.0]:
				g.blade(from, (side * s + on * 0.55 + Vector3(0, -0.16, 0)).normalized() * reach, 0.034 * k, g.vary(c, 0.04).lerp(Color("7fb85a"), 0.35 * v), Color("a9d272"), 0.12, 0.03)
	g.stuff = ""
	f.stuff = "frond"
	for i in 5:
		var a := i * TAU / 5.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var from := Vector3(0.05, 1.42, 0.03) + d * 0.05
		var path := [from, from + Vector3(0, 0.22, 0) + d * 0.03]
		for turn in 7:  # The tip winds in on itself.
			var b := turn * 0.95
			var r := 0.062 - 0.0075 * turn
			path.append(from + Vector3(0, 0.32, 0) + d * (0.075 - cos(b) * r) + Vector3(0, sin(b) * r, 0))
		f.tube(path, [0.022, 0.020, 0.019, 0.018, 0.017, 0.016, 0.015, 0.014, 0.011], func(_u: float, v: float, _p: Vector3) -> Color: return Color("8a6a43").lerp(Color("a9cf6a"), smoothstep(0.1, 0.5, v)), 6, 18)
	f.stuff = ""


## Leaning, as if the wind were still on it, with small grey-green leaves in clouds and white flowers all over them.
static func _tea_tree(g: MeshKit, f: MeshKit, k: float) -> void:
	var bark := func(u: float, v: float, _p: Vector3) -> Color: return Color("6a5a4e").lerp(Color("b3a596"), 0.5 + 0.5 * sin(u * TAU * 2.0 + v * 14.0))
	var trunk := [Vector3.ZERO, Vector3(-0.10, 0.42, 0.05) * k, Vector3(0.06, 0.88, -0.05) * k, Vector3(0.02, 1.30, 0.03) * k, Vector3(0.22, 1.60, 0.0) * k]
	g.stuff = "bark"
	g.tube(trunk, [0.11 * k, 0.085 * k, 0.07 * k, 0.05 * k, 0.025 * k], bark, 7, 10)
	g.sway = 0.015
	var clouds := [[2, Vector3(-0.30, 1.20, 0.16), 0.27], [2, Vector3(0.30, 1.28, -0.24), 0.26], [3, Vector3(-0.16, 1.56, -0.16), 0.28], [3, Vector3(0.24, 1.52, 0.22), 0.27], [4, Vector3(0.20, 1.76, -0.02), 0.30]]
	f.sway = 0.015
	for i in clouds.size():
		var at: Vector3 = clouds[i][1] * k
		var size: float = clouds[i][2] * k
		g.stuff = "bark"
		g.tube([trunk[clouds[i][0]], (trunk[clouds[i][0]] as Vector3).lerp(at, 0.6) - Vector3(0, 0.03, 0), at], [0.035 * k, 0.026 * k, 0.012 * k], bark, 5, 3)
		g.stuff = "leaf_clump"
		var c := g.vary(Color("6f7c52").lerp(Color("949a62"), 0.12 * i), 0.03)
		g.ball(at, Vector3(size, size * 0.48, size * 0.9), func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("c3c288"), 0.4 * smoothstep(0.4, 0.05, v)).darkened(0.35 * smoothstep(0.5, 0.85, v)), 10, 6, 0.14)
		g.stuff = ""
		for j in 20:
			var a := j * 2.4
			var up := 0.95 - 1.2 * j / 20.0
			var ring := sqrt(1.0 - up * up)
			var d := Vector3(cos(a) * ring, up * 0.5, sin(a) * ring * 0.9)
			g.blade(at + d * size * 0.86, (d + Vector3(0.35, 0.2, 0)).normalized() * 0.125 * k, 0.026 * k, g.vary(Color("78845a")), Color("cdcb94"), 0.05, 0.02)
			if j < 5:
				var on: Vector3 = clouds[i][1] + d * float(clouds[i][2]) * 1.04
				f.daisy(on + Vector3(0, 0.02, 0), 0.050, Color("fdf8ee"), Color("a7b06a"), 5)
	g.stuff = ""


## A round bush of fine leaves, hung all over with small bells.
static func _boronia_in(g: MeshKit, f: MeshKit, k: float, bell: Color, inside: Color) -> void:
	for i in 5:
		var a := i * TAU / 5.0
		g.tube([Vector3.ZERO, Vector3(cos(a) * 0.10, 0.22, sin(a) * 0.10) * k, Vector3(cos(a) * 0.20, 0.50, sin(a) * 0.20) * k], [0.03 * k, 0.024 * k, 0.014 * k], Color("7a5a48"), 6, 4)
	g.sway = 0.015
	g.ball(Vector3(0, 0.50, 0) * k, Vector3(0.30, 0.27, 0.30) * k, Color("41713f"), 12, 8, 0.08)
	for i in int(84 * k):
		var up := 1.0 - (i + 0.5) / (84 * k) * 1.4
		var ring := sqrt(maxf(0.0, 1.0 - up * up))
		var a := i * 2.4
		var d := Vector3(cos(a) * ring, up, sin(a) * ring)
		g.blade(Vector3(0, 0.50, 0) * k + d * 0.25 * k, (d + Vector3(0, 0.35, 0)).normalized() * (0.19 + 0.04 * (i % 3)) * k, 0.030 * k, g.vary(Color("4f8a4a"), 0.05), Color("a9cf78"), 0.05, 0.02)
	f.sway = 0.015
	for i in 26:
		var up := 0.96 - i * 0.052
		var ring := sqrt(maxf(0.0, 1.0 - up * up))
		var a := i * 2.4 + 0.8
		var at := Vector3(0, 0.51, 0) + Vector3(cos(a) * ring, up, sin(a) * ring) * 0.41
		var hang := Vector3(cos(a) * 0.35, -1.0, sin(a) * 0.35).normalized()
		var side := hang.cross(Vector3(-sin(a), 0, cos(a))).normalized()
		var over := side.cross(hang)
		f.surf(8, 3, func(u: float, v: float) -> Vector3:
			var wide := (0.010 + 0.036 * sqrt(v)) * (1.0 - 0.16 * v * cos(u * TAU * 4.0))
			return at + hang * 0.066 * v + (side * cos(u * TAU) + over * sin(u * TAU)) * wide,
			func(_u: float, v: float, _p: Vector3) -> Color: return bell.lerp(inside, v * 0.8), true, false)


static func _boronia(g: MeshKit, f: MeshKit, k: float) -> void:
	_boronia_in(g, f, k, Color("d8487f"), Color("f7a3c0"))


static func _white_boronia(g: MeshKit, f: MeshKit, k: float) -> void:
	_boronia_in(g, f, k, Color("e9e2c8"), Color("fffaf0"))


## Up on arched roots, which go down through the water, with long green pods hanging under the leaves.
static func _mangrove(g: MeshKit, f: MeshKit, k: float) -> void:
	var bark := func(_u: float, _v: float, p: Vector3) -> Color: return Color("7c6653").lerp(Color("453b34"), smoothstep(0.22, 0.02, p.y))
	var fork := Vector3(0, 0.66, 0) * k
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		var far := (0.33 + 0.10 * (i % 3) / 2.0) * k
		var out := Vector3(cos(a), 0, sin(a))
		g.tube([fork + Vector3(0, 0.03 + 0.06 * (i % 3), 0) * k, fork + out * far * 0.62 - Vector3(0, 0.07, 0) * k, out * far + Vector3(0, 0.10, 0) * k, out * far * 1.08 - Vector3(0, 0.22, 0)], [0.045 * k, 0.034 * k, 0.028 * k, 0.022 * k], bark, 5, 6)
	g.tube([fork - Vector3(0, 0.06, 0) * k, fork + Vector3(0.06, 0.36, 0.04) * k, fork + Vector3(0, 0.78, 0) * k], [0.085 * k, 0.062 * k, 0.04 * k], bark, 6, 5)
	g.sway = 0.015
	for i in 6:
		var a := i * 2.4
		var mid := i == 0
		var at := Vector3(cos(a) * 0.36 * float(not mid), 1.44 + 0.09 * sin(i * 2.0) + 0.22 * float(mid), sin(a) * 0.36 * float(not mid)) * k
		_pad(g, at, Vector3(0.31, 0.19, 0.30) * k, g.vary(Color("4c8248").lerp(Color("94a64c"), 0.11 * i), 0.03), 15)
	f.sway = 0.015
	for i in 9:
		var a := i * 2.4 + 0.4
		var at := Vector3(cos(a) * (0.24 + 0.032 * i), 1.34, sin(a) * (0.24 + 0.032 * i))
		f.tube([at, at - Vector3(0, 0.05, 0), at - Vector3(0, 0.20, 0), at - Vector3(0, 0.33, 0)], [0.020, 0.028, 0.022, 0.004], func(_u: float, v: float, _p: Vector3) -> Color: return Color("8a4a34").lerp(Color("a5bf55"), smoothstep(0.1, 0.25, v)), 6, 8)


## The first shoot of a mangrove: one pod standing in the water with two pairs of leaves at the top.
static func pod(g: MeshKit, leaf: Color) -> void:
	g.tube([Vector3(0, -0.12, 0), Vector3(0.01, 0.15, 0), Vector3(0.02, 0.36, 0)], [0.018, 0.026, 0.012], Color("8a9a4c"), 6, 5)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		g.blade(Vector3(0.02, 0.28 + 0.08 * (i / 2), 0), Vector3(cos(a), 0.6, sin(a)) * 0.2, 0.07, leaf, leaf.lightened(0.25), 0.1, 0.03)

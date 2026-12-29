class_name FruitTrees
extends RefCounted
## The fruit trees that are each one island's own, and the quince of the old orchard, drawn as those in PlantModels: `g` is the tree, `f` is what can be
## picked, `k` its size. Each has an outline of its own, so that it can be told from the others without its colour.

const HEIGHT := {"mango": 1.95, "fig": 1.45, "lychee": 1.7, "starfruit": 1.6, "papaya": 2.05, "quince": 1.7}
const LEAF := {"mango": Color("7f9a4a"), "fig": Color("7fae62"), "lychee": Color("9a8a52"), "starfruit": Color("a3c86a"), "papaya": Color("93c25e"), "quince": Color("8aab62")}


static func has(id: String) -> bool:
	return HEIGHT.has(id)


static func _trunk(g: MeshKit, k: float, tall: float, thick: float, lean: float, bark: Color) -> void:
	g.tube([Vector3.ZERO, Vector3(lean, tall * 0.5, 0) * k, Vector3(lean * 0.4, tall, 0.02) * k], [thick * k, thick * 0.72 * k, thick * 0.5 * k], bark, 7, 5)


## A great round dome, dark, with new leaves in copper. Fruit hangs below it on long stalks.
static func _mango(g: MeshKit, f: MeshKit, k: float) -> void:
	_trunk(g, k, 1.5, 0.11, 0.03, Color("7d6350"))
	g.sway = 0.02
	for i in 13:
		var a := i * 2.4
		var r := (0.05 + 0.021 * i) * k  # Slim enough underneath for the hat of whoever waters it.
		var c := g.vary(Color("3f7a48"), 0.05).lerp(Color("b8683f"), 0.5 * float(i % 5 == 2))
		g.ball(Vector3(cos(a) * r, (1.72 - 0.0019 * i * i) * k, sin(a) * r), Vector3(0.215, 0.19, 0.215) * k, c, 8, 6, 0.1)
	f.sway = 0.02
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		var at := Vector3(cos(a) * 0.33, 1.04 + 0.09 * (i % 3), sin(a) * 0.33)
		f.stick(at + Vector3(-cos(a) * 0.05, 0.27, -sin(a) * 0.05), at + Vector3(0, 0.07, 0), 0.009, Color("8a9a50"), 4)
		f.ball(at, Vector3(0.072, 0.095, 0.066), Color("f3a63a").lerp(Color("e2603f"), 0.5 * float(i % 2)), 9, 7)


## Low and wide on a forked trunk, with big leaves held apart from one another.
static func _fig(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		g.tube([Vector3.ZERO, out * 0.10 * k + Vector3(0, 0.32, 0) * k, out * 0.30 * k + Vector3(0, 0.92, 0) * k], [0.075 * k, 0.055 * k, 0.025 * k], Color("a39a8a"), 6, 5)
	g.sway = 0.02
	for i in 34:
		var a := i * 2.4
		var r := (0.06 + 0.068 * sqrt(i)) * k
		var at := Vector3(cos(a) * r, (1.26 - 0.0145 * i) * k, sin(a) * r)
		var out := Vector3(cos(a), 0.28, sin(a)).normalized()
		var side := Vector3(-sin(a), 0, cos(a))
		var c := g.vary(Color("5a9a4c"), 0.05)
		# Three fingers to a leaf.
		for finger: float in [-0.75, 0.0, 0.75]:
			g.blade(at, (out + side * finger).normalized() * (0.27 if finger == 0.0 else 0.20) * k, 0.080 * k, c, Color("a9cf78"), 0.12, 0.02)
	f.sway = 0.02
	for i in 9:
		var a := i * 2.4 + 0.6
		var at := Vector3(cos(a) * (0.20 + 0.027 * i), 0.98 - 0.045 * (i % 4), sin(a) * (0.20 + 0.027 * i))
		f.ball(at, Vector3(0.058, 0.062, 0.058), Color("5b3563"), 8, 6)
		f.ball(at + Vector3(0, 0.058, 0), Vector3(0.024, 0.034, 0.024), Color("8b6a7c"), 6, 4)


## Two heaps of leaves, one above the other, with red bunches spilling out between them.
static func _lychee(g: MeshKit, f: MeshKit, k: float) -> void:
	_trunk(g, k, 1.1, 0.10, -0.05, Color("85705c"))
	g.sway = 0.022
	for tier in 2:
		for i in 7:
			var a := i * TAU / 7.0 + tier * 0.45
			var r := (0.33 - 0.15 * tier) * k
			var c := g.vary(Color("4d8c50"), 0.05).lightened(0.06 * tier)
			g.ball(Vector3(cos(a) * r, (0.92 + 0.50 * tier) * k, sin(a) * r), Vector3(0.18, 0.15, 0.18) * k, c, 8, 6, 0.1)
	g.ball(Vector3(0, 1.58, 0) * k, Vector3(0.16, 0.13, 0.16) * k, Color("5f9d58"), 8, 6, 0.1)
	f.sway = 0.022
	for i in 6:
		var a := i * TAU / 6.0 + 0.2
		var at := Vector3(cos(a) * 0.40, 1.20, sin(a) * 0.40)
		for j in 5:
			var b := j * 2.4
			f.ball(at + Vector3(cos(b) * 0.045, -0.045 * j, sin(b) * 0.045), Vector3(0.043, 0.043, 0.043), Color("d8405a").lerp(Color("f08a84"), 0.18 * j), 6, 5)


## Thin and airy: arching sprays of small leaves, and long yellow fruit with five sharp ribs.
static func _starfruit(g: MeshKit, f: MeshKit, k: float) -> void:
	_trunk(g, k, 0.85, 0.07, 0.04, Color("9a7f62"))
	g.sway = 0.03
	for i in 9:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var foot := Vector3(0.016, 0.62 + 0.03 * i, 0) * k
		var long := (0.50 - 0.018 * i) * k
		var spray := func(t: float) -> Vector3:
			return foot + out * long * t + Vector3(0, (0.72 + 0.03 * i) * k * sin(t * 2.2), 0)
		g.tube([foot, spray.call(0.35), spray.call(0.7), spray.call(1.0)], [0.022 * k, 0.017 * k, 0.012 * k, 0.006 * k], Color("8f9a58"), 5, 6)
		for j in 6:
			var t := 0.38 + j * 0.12
			var c := g.vary(Color("74b04e"), 0.05)
			for s: float in [-1.0, 1.0]:
				g.blade(spray.call(t), (side * s + out * 0.45 + Vector3(0, -0.25, 0)).normalized() * 0.17 * k, 0.045 * k, c, Color("c6e48a"), 0.1, 0.02)
	f.sway = 0.03
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		var at := Vector3(cos(a) * 0.33, 0.93 + 0.10 * (i % 2), sin(a) * 0.33)
		f.surf(20, 6, func(u: float, v: float) -> Vector3:
			var r := 0.074 * sin(PI * clampf(v * 0.94 + 0.03, 0, 1)) * (0.62 + 0.38 * cos(u * TAU * 5.0))
			return at + Vector3(cos(u * TAU) * r, 0.11 - 0.22 * v, sin(u * TAU) * r),
			func(u: float, _v: float, _p: Vector3) -> Color: return Color("d9c234").lerp(Color("f8ee7a"), 0.5 + 0.5 * cos(u * TAU * 5.0)), true, false)


## One straight stem with a parasol of long-stalked leaves, and the fruit packed close against it underneath.
static func _papaya(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.03, 0.8, 0) * k, Vector3(0.0, 1.62, 0) * k], [0.095 * k, 0.075 * k, 0.045 * k], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("a99c80").lerp(Color("9fb268"), smoothstep(0.45, 1.0, v)).darkened(0.09 * float(int(v * 22.0) % 2)), 9, 22)
	g.sway = 0.025
	for i in 10:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var top := Vector3(0, 1.60, 0) * k
		var hand := top + (out * 0.34 + Vector3(0, 0.27 - 0.045 * i, 0)) * k
		g.tube([top, top.lerp(hand, 0.5) + Vector3(0, 0.05, 0) * k, hand], [0.016 * k, 0.013 * k, 0.010 * k], Color("b9c878"), 5, 4)
		var c := g.vary(Color("5fa64c"), 0.05)
		for finger: float in [-1.3, -0.65, 0.0, 0.65, 1.3]:
			g.blade(hand, (out + side * finger + Vector3(0, -0.22, 0)).normalized() * (0.28 - 0.03 * absf(finger)) * k, 0.062 * k, c, Color("b9de80"), 0.1, 0.02)
	for i in 8:
		var a := i * 2.4
		var at := Vector3(cos(a) * 0.115, 1.40 - 0.052 * i, sin(a) * 0.115)
		f.ball(at, Vector3(0.068, 0.105, 0.068), Color("f29a4a").lerp(Color("a9bd55"), 0.12 * (7 - i)), 9, 7)


## Old wood that forks low and leans, a loose crown of round leaves in five clumps, and big lumpy yellow fruit out at the ends.
static func _quince(g: MeshKit, f: MeshKit, k: float) -> void:
	var bark := Color("7a6452")
	var fork := Vector3(-0.07, 0.72, 0.03)
	g.tube([Vector3.ZERO, Vector3(0.05, 0.36, 0) * k, fork * k], [0.11 * k, 0.082 * k, 0.07 * k], bark, 7, 5)
	var clumps := []
	for i in 5:
		var a := i * TAU / 5.0 - 0.31  # None straight in front, where whoever waters it has their hat.
		var at := Vector3(cos(a) * 0.36, 1.18 + 0.11 * (i % 2), sin(a) * 0.27) if i < 4 else Vector3(0.02, 1.48, 0.0)
		g.tube([fork * k, fork.lerp(at, 0.55) * k + Vector3(0, 0.03, 0) * k, at * k], [0.05 * k, 0.034 * k, 0.018 * k], bark, 5, 3)
		clumps.append(at)
	g.sway = 0.02
	for i in clumps.size():
		var c := g.vary(Color("5d8a47"), 0.04).lightened(0.05 * (i % 2))
		g.ball(clumps[i] * k, Vector3(0.20, 0.15, 0.20) * k, c.darkened(0.12), 8, 6, 0.12)
		for j in 16:
			var a := j * 2.4 + i
			var up := 0.9 - 1.3 * j / 16.0
			var ring := sqrt(1.0 - up * up)
			var d := Vector3(cos(a) * ring, up, sin(a) * ring)
			g.blade((clumps[i] + d * Vector3(0.17, 0.13, 0.17)) * k, Vector3(d.x, 0.10 + up * 0.4, d.z).normalized() * 0.13 * k, 0.052 * k, c, Color("b9cf84"), 0.1, 0.02)
	f.sway = 0.02
	for i in 7:
		var a := i * TAU / 7.0 + 0.6
		var at := Vector3(cos(a) * 0.45, 1.03 + 0.10 * (i % 3), sin(a) * 0.32)
		var c := Color("f0cc4a").lerp(Color("cfc558"), 0.5 * float(i % 2))
		f.ball(at, Vector3(0.076, 0.080, 0.074), c, 9, 7, 0.07)
		f.ball(at + Vector3(0.006, 0.076, 0), Vector3(0.026, 0.026, 0.026), c.darkened(0.12), 6, 4)

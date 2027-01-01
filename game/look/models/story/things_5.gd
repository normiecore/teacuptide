extends RefCounted
## What stands where something is done by hand in the last part of the main story (look/models/story/story_things.gd asks).

const LEATHER := Color("9c5a3c")
const CLAY := Color("c98a63")


static func draw(m: MeshKit, what: String, _at: Transform3D, ground: Callable) -> bool:
	match what:
		"oven_broken": _oven(m, 0, ground)
		"oven": _oven(m, 1, ground)
		"oven_lit": _oven(m, 2, ground)
		"letterbox": _letterbox(m)
		"bench_mark": _bench_mark(m, ground)
		"bench": ObjectModels._bench(m)
		"socks_blown": _socks(m, ground)
		"case": case(m, 0.0)
		"case_open": case(m, 1.2)
		_: return false
	return true


## A round bread oven of stones and clay, as high as a knee. Broken, its front lies on the ground before it. Lit, its mouth glows.
static func _oven(m: MeshKit, how: int, ground: Callable) -> void:
	m.part(1, "lay")
	m.ball(Vector3(0, 0.06, 0), Vector3(0.66, 0.16, 0.56), Color("a7a59a"), 12, 5, 0.06)
	m.part(2, "set")
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := cos(v * PI * 0.5)
		var back := sin(a) < 0.35
		var high := sin(v * PI * 0.5) * 0.62
		if how == 0 and not back:  # What has fallen out of it.
			high = minf(high, 0.16 + 0.05 * sin(a * 7.0))
		return Vector3(cos(a) * r * 0.55, 0.14 + high, sin(a) * r * 0.46), CLAY, true)
	if how == 0:
		for i in 8:
			var x := -0.5 + 0.145 * i
			var z := 0.56 + 0.13 * sin(i * 2.3)
			m.ball(Vector3(x, float(ground.call(x, z)) + 0.05, z), Vector3(0.085, 0.06, 0.07), m.vary(Color("a7a59a"), 0.06), 7, 5, 0.1)
		return
	for i in 9:  # An arch of stones round its mouth.
		var a := PI * i / 8.0
		m.ball(Vector3(cos(a) * 0.25, 0.20 + sin(a) * 0.25, 0.43 - 0.06 * sin(a)), Vector3(0.062, 0.055, 0.06), m.vary(Color("b7b2a4"), 0.05), 7, 5, 0.08)
	m.glow = 0.9 if how == 2 else 0.0
	m.ball(Vector3(0, 0.27, 0.40), Vector3(0.20, 0.17, 0.05), Color("f0a050") if how == 2 else Color("3a2c2a"), 12, 6)
	m.glow = 0.0
	m.tube([Vector3(0.05, 0.66, -0.16), Vector3(0.05, 0.92, -0.18)], [0.09, 0.075], CLAY.darkened(0.12), 9, 2)
	if how == 2:
		for i in 2:
			m.ball(Vector3(-0.42 + 0.14 * i, 0.20, 0.36), Vector3(0.045, 0.030, 0.035), Color("d9694a"), 8, 5)


## On a door, a little over half way up.
static func _letterbox(m: MeshKit) -> void:
	m.box(Vector3(0, 0.70, -0.06), Vector3(0.34, 0.15, 0.06), Color("c96a4e"))
	m.box(Vector3(0, 0.71, -0.025), Vector3(0.23, 0.035, 0.02), Color("3a2c2a"), Vector3.ZERO, 0.0)
	m.box(Vector3(0.03, 0.735, 0.005), Vector3(0.17, 0.09, 0.012), Color("f7f1e4"), Vector3(0.5, 0, 0.06))


## Four pebbles where its feet would go.
static func _bench_mark(m: MeshKit, ground: Callable) -> void:
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.25, 0.25]:
			m.ball(Vector3(x, float(ground.call(x, z)) + 0.02, z), Vector3(0.06, 0.035, 0.05), Color("d8d2c2"), 7, 4)


static func _socks(m: MeshKit, ground: Callable) -> void:
	for i in 6:
		var a := i * 2.4
		var r := 0.12 + 0.075 * i
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = float(ground.call(p.x, p.z)) + 0.05
		var way := Vector3(cos(a * 1.7), 0, sin(a * 1.7))
		var side := Vector3(-way.z, 0, way.x)
		var c: Color = Cove.SOCKS[i % Cove.SOCKS.size()]
		m.tube([p - way * 0.15, p, p + way * 0.10 + side * 0.02, p + way * 0.12 + side * 0.13], [0.05, 0.055, 0.055, 0.035], func(_u: float, v: float, _q: Vector3) -> Color:
			return c if sin(v * 26.0) > -0.2 else Color("f7f1e4"), 7, 10)


## One of four, each with a label tied to it. `open` is how far its lid is turned back.
static func case(m: MeshKit, open: float) -> void:
	m.part(1, "set")
	m.box(Vector3(0, 0.15, 0), Vector3(0.50, 0.28, 0.30), LEATHER)
	for x: float in [-0.15, 0.15]:
		m.box(Vector3(x, 0.15, 0), Vector3(0.05, 0.29, 0.315), Color("5f3a2a"))
	if open > 0.0:
		m.box(Vector3(0, 0.292, 0), Vector3(0.45, 0.01, 0.25), Color("e8c9a0"))
	m.part(2, "lay")
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.RIGHT, -open), Vector3(0, 0.29, -0.15))
	m.box(Vector3(0, 0.035, 0.15), Vector3(0.51, 0.07, 0.31), LEATHER.lightened(0.05))
	m.xf = was
	m.box(Vector3(0.20, 0.17, 0.165), Vector3(0.10, 0.07, 0.01), Color("f2e4c6"), Vector3(0, 0, 0.2))


## What came up out of the sea: a card, very neatly folded, and the weed it was tied on with.
static func label(m: MeshKit) -> void:
	m.box(Vector3(0, 0.16, 0), Vector3(0.36, 0.20, 0.012), Color("efe2c2"), Vector3(-0.12, 0, 0))
	m.box(Vector3(0, 0.16, -0.018), Vector3(0.35, 0.19, 0.010), Color("dccfa9"), Vector3(-0.05, 0, 0))
	for i in 3:
		m.box(Vector3(-0.02 * i, 0.20 - 0.04 * i, 0.012 + 0.004 * i), Vector3(0.24 - 0.04 * i, 0.010, 0.006), Color("4a5a6a"), Vector3(-0.12, 0, 0))
	m.tube([Vector3(0.14, 0.24, 0.0), Vector3(0.20, 0.30, 0.02), Vector3(0.26, 0.24, 0.03), Vector3(0.23, 0.12, 0.05), Vector3(0.28, 0.03, 0.04)], [0.010, 0.014, 0.016, 0.014, 0.006], Color("6f8a4a"), 6, 14)

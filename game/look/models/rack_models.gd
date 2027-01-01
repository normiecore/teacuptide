class_name RackModels
extends RefCounted
## The wood rack at Long Sand, broken, whole and made wider, the wood in it, and the deck on the flat with the chairs that
## stand on it. world/rack_view.gd puts them where they belong.

const POST := Color("8f7355")
const RAIL := Color("b89468")
const DRIFT := Color("c9b79c")
const WASHED := Color("e6d8bd")  ## Paler than the posts and the sand, so that a full rack shows from afar.
const CORD := Color("e8d6ae")
const RAG := Color("d9492f")
## Where each piece lies: the bottom row, the next, and on top. The last two only fit in the wider one.
const LIE := [[0.0, 0.12, -0.38, 0.04], [0.05, 0.12, -0.12, -0.06], [0.0, 0.31, -0.28, -0.05], [-0.04, 0.12, 0.14, 0.10], [0.03, 0.31, -0.02, 0.07],
	[0.0, 0.50, -0.15, 0.03], [0.02, 0.12, 0.40, -0.08], [-0.03, 0.31, 0.25, 0.05]]
const DECK_TOP := 0.28  ## From its foot to what people stand on.
const LOGS := 11


## For tests/collect.gd.
static func make_all() -> void:
	for wide: bool in [false, true]:
		rack(wide)
	broken()
	for n in LIE.size():
		wood(n + 1)
	rag()
	chair()
	tape()
	for n: int in [4, 8, LOGS]:
		deck(n)
	marks()


## Two rows of posts that open towards the sea, so that what floats in stays in. The wider one has a post more on each side,
## bound on with new cord.
static func rack(wide: bool) -> ArrayMesh:
	var m := MeshKit.new(5)
	m.stuff = "wood"
	var many := 5 if wide else 4
	for side: float in [-1.0, 1.0]:
		for i in many:
			var x := side * (0.42 + i * 0.28)
			var z := -0.55 + i * 0.34
			m.stick(Vector3(x, -0.15, z), Vector3(x + side * 0.03, 0.78 - i * 0.06, z), 0.055, m.vary(POST if i < 4 else DRIFT, 0.08), 8)
		var end := 0.34 * (many - 1) - 0.47
		var out := 0.42 + 0.28 * (many - 1) + 0.09
		for h: float in ([0.16, 0.38, 0.58] if wide else [0.16, 0.38]):
			m.stick(Vector3(side * 0.36, h, -0.62), Vector3(side * out, h * 0.88, end), 0.034, m.vary(RAIL, 0.08), 7)
	m.stick(Vector3(-0.50, 0.13, -0.58), Vector3(0.50, 0.15, -0.58), 0.036, m.vary(RAIL, 0.08), 7)  # Only one, low down: from the beach the wood is seen over it.
	m.stuff = "rope"
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(side * 0.42, 0.33, -0.55), Vector3(side * 0.425, 0.43, -0.55)], [0.070, 0.070], CORD, 9, 1)
		if wide:
			m.tube([Vector3(side * 1.55, 0.30, 0.81), Vector3(side * 1.555, 0.40, 0.81)], [0.068, 0.068], CORD, 9, 1)
	m.stuff = ""
	return m.mesh()


## What is left of the old one: some posts, two of them leaning, and a rail that has come down at one end.
static func broken() -> ArrayMesh:
	var m := MeshKit.new(6)
	m.stuff = "wood"
	var old := POST.lerp(Color("9a9084"), 0.35)
	m.stick(Vector3(-0.42, -0.15, -0.55), Vector3(-0.45, 0.76, -0.55), 0.055, m.vary(old, 0.06), 8)
	m.stick(Vector3(-0.72, -0.15, -0.19), Vector3(-0.98, 0.56, -0.05), 0.055, m.vary(old, 0.06), 8)
	m.stick(Vector3(0.42, -0.15, -0.55), Vector3(0.45, 0.44, -0.52), 0.055, m.vary(old, 0.06), 8)
	m.stick(Vector3(1.02, -0.15, 0.17), Vector3(1.24, 0.52, 0.27), 0.055, m.vary(old, 0.06), 8)
	m.stick(Vector3(-0.46, 0.44, -0.60), Vector3(0.30, 0.05, -0.34), 0.036, m.vary(old, 0.06), 7)
	m.stick(Vector3(-0.30, 0.05, 0.20), Vector3(0.58, 0.05, 0.42), 0.036, m.vary(old, 0.06), 7)
	m.stuff = "rope"
	m.tube([Vector3(-0.425, 0.40, -0.55), Vector3(-0.43, 0.49, -0.55)], [0.068, 0.068], CORD.darkened(0.15), 9, 1)
	m.stick(Vector3(-0.38, 0.41, -0.52), Vector3(-0.33, 0.16, -0.47), 0.012, CORD.darkened(0.15), 5)
	m.stuff = ""
	return m.mesh()


## So many pieces of wood, as they lie in it. One by itself, on the way there or out, is wood(1).
static func wood(n: int) -> ArrayMesh:
	var m := MeshKit.new(7)
	m.stuff = "wood"
	for i in mini(n, LIE.size()):
		var a: Array = LIE[i]
		var long := 0.94 + 0.10 * (i % 3)
		m.xf = Transform3D(Basis(Vector3.UP, a[3] + (PI if i % 2 else 0.0)).scaled(Vector3(long, 1.0, 1.0)), Vector3(a[0], a[1], a[2]))
		var c := m.vary(WASHED, 0.08)
		m.tube([Vector3(-0.44, 0.0, 0.0), Vector3(-0.14, 0.015, 0.02), Vector3(0.18, 0.0, -0.015), Vector3(0.45, 0.01, 0.0)], [0.080, 0.102, 0.096, 0.070], c, 9, 8)
		if i % 3 == 0:
			m.stick(Vector3(0.14, 0.03, 0.02), Vector3(0.24, 0.12, 0.09), 0.026, c.darkened(0.08), 6)
	m.xf = Transform3D.IDENTITY
	m.stuff = ""
	return m.mesh()


## A bit of red cloth on the tallest post, tied there by whoever minds it.
static func rag() -> ArrayMesh:
	var m := MeshKit.new(8)
	m.stuff = "wood"
	m.stick(Vector3(0.45, 0.60, -0.55), Vector3(0.45, 1.28, -0.55), 0.028, POST, 6)
	m.stuff = ""
	for front: float in [0.0, 1.0]:
		m.surf(6, 4, func(u: float, v: float) -> Vector3:
			return Vector3(0.46 + 0.46 * u, 1.26 - 0.25 * v - 0.08 * u + 0.03 * sin(u * PI * 1.5), -0.55 + 0.05 * u + 0.04 * sin(u * TAU * 0.8) - 0.006 * front), RAG, false, front > 0.5)
	return m.mesh()


## So many of its logs, from the left, on two long ones, with short posts under them.
static func deck(logs: int) -> ArrayMesh:
	var m := MeshKit.new(9)
	m.stuff = "wood"
	for z: float in [-0.66, 0.66]:
		m.stick(Vector3(-1.46, 0.10, z), Vector3(1.46, 0.10, z), 0.075, m.vary(POST, 0.08), 8)
		for x: float in [-1.30, 0.0, 1.30]:
			m.stick(Vector3(x, -0.22, z), Vector3(x, 0.10, z), 0.085, m.vary(POST, 0.08), 8)
	for i in logs:
		var x := -1.35 + i * 0.27
		m.stick(Vector3(x, 0.165, -0.93 - 0.05 * (i % 2)), Vector3(x + 0.02, 0.165, 0.95 + 0.06 * (i % 3)), 0.122, m.vary(DRIFT, 0.12), 10)
	if logs == LOGS:
		m.stuff = "rope"
		for z: float in [-0.66, 0.66]:
			for x: float in [-1.35, 1.35]:
				m.tube([Vector3(x, 0.165, z - 0.05), Vector3(x + 0.005, 0.165, z + 0.05)], [0.134, 0.134], CORD, 10, 1)
	m.stuff = ""
	return m.mesh()


## Four pegs and a cord round them, where it is to go.
static func marks() -> ArrayMesh:
	var m := MeshKit.new(10)
	m.stuff = "wood"
	var at := [Vector3(-1.40, 0, -0.95), Vector3(1.40, 0, -0.95), Vector3(1.40, 0, 0.95), Vector3(-1.40, 0, 0.95)]
	for p: Vector3 in at:
		m.stick(p + Vector3(0, -0.12, 0), p + Vector3(0.02, 0.36, 0.01), 0.040, m.vary(DRIFT, 0.08), 7)
	m.stuff = "rope"
	for i in 4:
		var a: Vector3 = at[i] + Vector3(0, 0.28, 0)
		var b: Vector3 = at[(i + 1) % 4] + Vector3(0, 0.28, 0)
		m.tube([a, a.lerp(b, 0.5) - Vector3(0, 0.07, 0), b], [0.014, 0.014, 0.014], CORD, 5, 8)
	m.stuff = ""
	return m.mesh()


## A tape measure, hung over the arm of a chair: a round case, and the end of it dangling.
static func tape() -> ArrayMesh:
	var m := MeshKit.new(12)
	var brown := Color("8a3f34")
	m.usual = "wood"
	m.surf(14, 4, func(u: float, v: float) -> Vector3:
		var r := 0.075 * sqrt(maxf(0.0, sin(v * PI)))
		return Vector3(0.05 + lerpf(-0.022, 0.022, v), -0.11 + cos(u * TAU) * r, sin(u * TAU) * r), brown, true)
	m.stuff = "cloth"
	m.surf(2, 10, func(u: float, v: float) -> Vector3:
		return Vector3(0.05 - 0.10 * smoothstep(0.25, 0.55, v), (-0.05 if v < 0.25 else 0.01) - 0.34 * maxf(0.0, v - 0.5), (u - 0.5) * 0.035), Color("f0dca0"), false, true)
	m.stuff = ""
	return m.mesh()


## Mr Dace's, opened. He sits in it, so it is as low as it looks.
static func chair() -> ArrayMesh:
	var m := MeshKit.new(11)
	m.stuff = "wood"
	var w := Color("c98f52")
	for s: float in [-0.34, 0.34]:
		m.stick(Vector3(s, 0.0, 0.50), Vector3(s, 1.02, -0.52), 0.032, w, 7)
		m.stick(Vector3(s * 0.88, 0.0, -0.42), Vector3(s * 0.88, 0.46, 0.44), 0.030, w, 7)
	for q: Array in [[1.02, -0.52, 0.34], [0.46, 0.44, 0.30], [0.03, -0.40, 0.30], [0.03, 0.47, 0.34]]:
		m.stick(Vector3(-q[2], q[0], q[1]), Vector3(q[2], q[0], q[1]), 0.028, w, 7)
	m.stuff = ""
	m.surf(8, 14, func(u: float, v: float) -> Vector3:
		var c := Vector3(0, 0.46, 0.44).lerp(Vector3(0, 1.02, -0.52), v) + Vector3(0, -0.24 * sin(v * PI), 0.0)
		var k := u * TAU
		return c + Vector3(cos(k) * 0.29, sin(k) * 0.012, 0), func(_u: float, v: float, _p: Vector3) -> Color: return Color("e4574a") if roundi(v * 14.0) % 2 else Color("fbf6ea"), true)
	return m.mesh()

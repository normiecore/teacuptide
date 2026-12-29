class_name ShopModels
extends RefCounted
## Doris's shop: the sign outside, the pile of stone, the patterns she has drawn, and what she has pressed into her walls.
## world/shop_view.gd puts them where they belong. The furniture itself is in look/models/home/dug.gd.

const POST := Color("6f5237")
const RIM := Color("f6ecd6")
const GLAZE := Color("1f6f78")
const YELLOW := Color("f2b632")


## For tests/collect.gd.
static func make_all() -> void:
	sign_()
	stones()
	patterns()


## A round board of glazed clay with a chair on it.
static func sign_() -> ArrayMesh:
	var m := MeshKit.new(41)
	m.stuff = "wood"
	m.stick(Vector3(0, -0.2, 0), Vector3(0.02, 2.05, 0), 0.06, POST, 9)
	m.stick(Vector3(-0.12, 1.86, 0), Vector3(1.02, 1.93, 0), 0.042, POST, 8)
	m.stuff = ""
	for x: float in [0.24, 0.86]:
		m.stick(Vector3(x, 1.90, 0), Vector3(x, 1.60, 0), 0.012, Color("cbb894"), 5)
	m.ball(Vector3(0.55, 1.24, 0), Vector3(0.50, 0.46, 0.055), RIM, 28, 10)
	for s: float in [-1.0, 1.0]:  # Seen from the hill as well.
		m.ball(Vector3(0.55, 1.24, 0.022 * s), Vector3(0.425, 0.385, 0.055), GLAZE, 28, 10)
		var z := 0.092 * s
		m.stick(Vector3(0.40, 1.48, z), Vector3(0.40, 0.99, z), 0.026, YELLOW, 7)
		m.stick(Vector3(0.70, 1.24, z), Vector3(0.70, 0.99, z), 0.026, YELLOW, 7)
		m.stick(Vector3(0.39, 1.24, z), Vector3(0.72, 1.24, z), 0.034, YELLOW, 7)
		m.stick(Vector3(0.33, 1.47, z), Vector3(0.47, 1.47, z), 0.026, YELLOW, 7)
	return m.mesh()


static func stones() -> ArrayMesh:
	var m := MeshKit.new(42)
	m.stuff = "stone"
	for i in 9:
		var a := i * 2.4
		var r := 0.21 if i < 6 else 0.09
		m.ball(Vector3(cos(a) * r, 0.09 if i < 6 else 0.24, sin(a) * r), Vector3(0.14, 0.10, 0.12), m.vary(HomeKit.STONE, 0.08), 9, 6, 0.10)
	return m.mesh()


## Rolled up in a basket, each with a band round it.
static func patterns() -> ArrayMesh:
	var m := MeshKit.new(43)
	m.stuff = "wood"
	HomeKit.turned(m, Vector3.ZERO, [[0, 0], [0, 0.17], [0.15, 0.21], [0.30, 0.20], [0.32, 0.22], [0.32, 0.18], [0.1, 0.15], [0.08, 0.0]], HomeKit.PALE_WOOD, 18)
	m.stuff = ""
	var bands := [HomeKit.CORAL, HomeKit.SEA, HomeKit.GOLD, HomeKit.PLUM, HomeKit.CORAL]
	for i in 5:
		var a := i * TAU / 5.0
		var foot := Vector3(cos(a) * 0.08, 0.08, sin(a) * 0.08)
		var top := Vector3(cos(a) * 0.17, 0.60 + 0.05 * (i % 3), sin(a) * 0.17)
		m.tube([foot, top], [0.042, 0.042], Color("e6d8b8") if i == 3 else HomeKit.CREAM, 10, 1)
		var mid := foot.lerp(top, 0.74)
		var way := (top - foot).normalized() * 0.014
		m.tube([mid - way, mid + way], [0.047, 0.047], bands[i], 10, 1)
	return m.mesh()


## `what` is a list of materials and `where` as many [point on the wall, the way into the earth].
static func pressed(what: Array, where: Array) -> ArrayMesh:
	var m := MeshKit.new(44)
	for i in what.size():
		_press(m, what[i], where[i][0], where[i][1], i)
	return m.mesh()


static func _press(m: MeshKit, what: String, at: Vector3, out: Vector3, i: int) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var was := m.xf
	m.xf = was * Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)).rotated(out, sin(i * 2.7) * 0.5), at)
	match what:
		"shells":
			var c: Color = [HomeKit.CREAM, Color("f0a58f"), Color("f3d2b4"), HomeKit.CORAL.lightened(0.25)][i % 4]
			for k in 5:
				var a := PI * 0.5 + (k - 2) * 0.42
				m.tube([Vector3(0, -0.05, 0), Vector3(cos(a), sin(a), 0) * 0.085], [0.012, 0.024], c.darkened(0.06 * (k % 2)), 5, 1)
		"reeds":
			for x: float in [-0.028, 0.0, 0.028]:
				m.tube([Vector3(x, -0.17, 0), Vector3(x * 1.4, 0.17 + x, 0)], [0.014, 0.012], Color("b7a552").darkened(absf(x) * 3.0), 5, 1)
		"wax":
			m.ball(Vector3.ZERO, Vector3(0.062, 0.062, 0.030), HomeKit.GOLD, 6, 5)
		"fibre":
			for k in 5:
				m.tube([Vector3((k - 2) * 0.012, -0.10, 0), Vector3((k - 2) * 0.034, 0.13 - absf(k - 2) * 0.02, 0.01)], [0.010, 0.003], Color("cdb869"), 4, 1)
		"glass":
			m.glow = 0.25
			m.ball(Vector3.ZERO, Vector3(0.055, 0.045, 0.030), [Color("7fc8b4"), Color("9ad1e0"), Color("cfe6c4")][i % 3], 7, 5, 0.08)
			m.glow = 0.0
		"clay":
			m.box(Vector3.ZERO, Vector3(0.13, 0.10, 0.05), Color("b9694a"), Vector3.ZERO, 0.012)
		"bark":
			m.box(Vector3.ZERO, Vector3(0.09, 0.24, 0.03), Color("efdcc6"), Vector3.ZERO, 0.010)
		_:
			m.ball(Vector3.ZERO, Vector3(0.075, 0.055, 0.050), Color("d9b277"), 7, 5, 0.10)
	m.xf = was

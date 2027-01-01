extends RefCounted
## What stands at the Sounding Caves while everybody gets ready for a wedding (data/story/jobs_beside_3.json): a blanket for two, a cake
## with a name on it, and the table they end up on. The cake and the blanket are also what is carried in the scenes (play/view_things_beside.gd).

const WOOL := Color("8fb0a6")
const STRIPE := Color("f1e7d2")
const ICING := Color("fbf3e6")
const PINK := Color("d9697a")
const SPONGE := Color("d9a860")
const WOOD := Color("a98a64")
## INGRID in strokes, each letter on a square of its own.
const NAME := [
	[[[0.5, 0], [0.5, 1]]],
	[[[0.1, 0], [0.1, 1], [0.9, 0], [0.9, 1]]],
	[[[0.95, 0.8], [0.5, 1], [0.08, 0.5], [0.5, 0], [0.92, 0.2], [0.92, 0.48], [0.55, 0.48]]],
	[[[0.1, 0], [0.1, 1], [0.8, 0.82], [0.1, 0.5], [0.9, 0]]],
	[[[0.5, 0], [0.5, 1]]],
	[[[0.1, 0], [0.1, 1], [0.85, 0.65], [0.8, 0.25], [0.1, 0]]]]


static func draw(m: MeshKit, what: String, _at: Transform3D, _ground: Callable) -> bool:
	match what:
		"gift_mark": m.ball(Vector3(0, 0.008, 0), Vector3(0.30, 0.012, 0.26), Color("bfa47a"), 14, 3)
		"gift_blanket":
			blanket(m, Vector3.ZERO)
			scarf(m, Vector3(0.02, 0.30, 0.0))
		"gift_cake": cake(m, Vector3(0, 0.0, 0), false)
		"party_mark": _mark(m)
		"party_table": _table(m, false)
		"party_cut": _table(m, true)
		_: return false
	return true


## Folded in four, and still too thick to see over.
static func blanket(m: MeshKit, at: Vector3) -> void:
	for i in 4:
		HomeKit.cushion(m, at + Vector3(0.008 * (i % 2), 0.04 + i * 0.072, 0), Vector3(0.58 - i * 0.012, 0.085, 0.44 - i * 0.01), WOOL if i % 2 == 0 else WOOL.darkened(0.06), STRIPE)


static func scarf(m: MeshKit, at: Vector3, color := Color("a9adaf")) -> void:
	m.stuff = "knit"
	for i in 3:
		m.tube([at + Vector3(-0.17, 0.02 + i * 0.030, -0.09 + i * 0.07), at + Vector3(0.0, 0.035 + i * 0.030, -0.07 + i * 0.07), at + Vector3(0.17, 0.02 + i * 0.030, -0.09 + i * 0.07)], [0.034, 0.038, 0.034], color, 8, 6)
	m.stuff = ""


## Two layers on a board, with the name round the front of the lower one. `cut` leaves out a slice at the back.
static func cake(m: MeshKit, at: Vector3, cut: bool, size := 1.0) -> void:
	var to := m.xf
	m.xf = to * Transform3D(Basis().scaled(Vector3.ONE * size), at)
	m.stuff = "wood"
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.34], [0.02, 0.35], [0.035, 0.34], [0.035, 0.0]], WOOD, 28)
	m.stuff = ""
	_layer(m, 0.035, 0.27, 0.17, cut)
	_layer(m, 0.205, 0.175, 0.11, cut)
	for i in 14:
		var a := i * TAU / 14.0
		if not (cut and _is_out(a)):
			m.ball(Vector3(cos(a) * 0.255, 0.212, sin(a) * 0.255), Vector3(0.026, 0.020, 0.026), PINK if i % 2 else ICING, 8, 5)
	m.ball(Vector3(0.0, 0.345, 0.0), Vector3(0.036, 0.034, 0.036), PINK, 10, 7)
	for i in NAME.size():
		var a := PI * 0.5 - (i - 2.5) * 0.345
		for line: Array in NAME[i]:
			var path := []
			for p: Array in line:
				var b: float = a - (p[0] - 0.5) * 0.25
				path.append(Vector3(cos(b) * 0.277, 0.062 + p[1] * 0.095, sin(b) * 0.277))
			for k in path.size() - 1:
				m.stick(path[k], path[k + 1], 0.0095, PINK, 5)
	m.xf = to


const OUT := [PI * 1.38, PI * 1.62]  ## The slice that is gone, at the back.


static func _is_out(a: float) -> bool:
	return a > OUT[0] - 0.05 and a < OUT[1] + 0.05


static func _layer(m: MeshKit, foot: float, wide: float, tall: float, cut: bool) -> void:
	var from: float = OUT[1] if cut else 0.0
	var round_: float = TAU - (OUT[1] - OUT[0]) if cut else TAU
	m.surf(30, 6, func(u: float, v: float) -> Vector3:
		var a := from + u * round_
		var r: float = [1.0, 1.0, 0.985, 0.94, 0.5, 0.0][mini(int(v * 5.0 + 0.5), 5)]
		var h: float = [0.0, 0.80, 0.94, 1.0, 1.0, 1.0][mini(int(v * 5.0 + 0.5), 5)]
		return Vector3(cos(a) * wide * r, foot + tall * h, sin(a) * wide * r), ICING, not cut)
	if cut:
		for a: float in OUT:
			var out := Vector3(cos(a), 0, sin(a)) * wide * 0.985
			var in_ := Vector3(cos(OUT[0] + PI * 0.12 + PI), 0, sin(OUT[0] + PI * 0.12 + PI))
			m.quad(Vector3(0, foot, 0), out + Vector3(0, foot, 0), out + Vector3(0, foot + tall * 0.97, 0), Vector3(0, foot + tall * 0.97, 0), SPONGE, in_)


static func _mark(m: MeshKit) -> void:
	m.stuff = "wood"
	HomeKit.plank(m, Vector3(-0.72, 0.06, 0.12), Vector3(0.70, 0.07, -0.04), 0.26, 0.05, WOOD)
	HomeKit.plank(m, Vector3(-0.60, 0.11, -0.10), Vector3(0.74, 0.12, 0.10), 0.24, 0.05, WOOD.darkened(0.08))
	m.stuff = ""


## Long enough for everybody, from left to right.
static func _table(m: MeshKit, cut: bool) -> void:
	m.stuff = "wood"
	for x: float in [-0.74, 0.74]:
		for z: float in [-0.24, 0.24]:
			m.stick(Vector3(x * 1.04, 0, z * 1.1), Vector3(x, 0.50, z), 0.036, WOOD.darkened(0.12), 7)
	m.stuff = "cloth"
	m.surf(22, 10, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var z := (v - 0.5) * 2.0
		var over := maxf(absf(z) - 0.72, 0.0) / 0.28
		return Vector3(x * 0.92, 0.545 - over * (0.19 + 0.02 * sin(x * 11.0)), signf(z) * minf(absf(z) / 0.72, 1.0) * 0.35 + signf(z) * 0.02 * over * (1.0 + sin(x * 11.0))), Color("f1e7d2"), false)
	m.stuff = ""
	var to := m.xf
	m.xf = to * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)  # The name faces away from whoever comes up the beach.
	cake(m, Vector3(0, 0.55, 0), cut, 0.86)
	m.xf = to
	for i in 4:
		var at := Vector3([-0.72, -0.46, 0.46, 0.72][i], 0.55, 0.10 if i % 2 else -0.12)
		HomeKit.turned(m, at, [[0.0, 0.0], [0.0, 0.07], [0.016, 0.10], [0.022, 0.096], [0.012, 0.0]], Color("7fa9b0") if i % 2 else Color("e7c6a4"), 16)
		if cut and i < 3:
			m.box(at + Vector3(0, 0.045, 0), Vector3(0.05, 0.06, 0.09), SPONGE, Vector3(0, i * 0.9, 0), 0.004)
			m.box(at + Vector3(0, 0.080, 0), Vector3(0.052, 0.014, 0.092), ICING, Vector3(0, i * 0.9, 0), 0.004)

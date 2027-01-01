class_name ViewThingsMiddle
extends RefCounted
## What people hold and touch in the scenes of parts 2 and 3: see ViewThings, which asks here for what it doesn't have.

const ALL := ["bath", "bath_water", "bell", "fig_branch", "leaf", "blues", "blues_down", "spoon", "brush", "stool", "suds", "prints", "wide_door", "ticket", "ticket_back", "flannel", "spring_water", "glow"]
const BLUES := [Color("2f6fb5"), Color("5a9bd8"), Color("264f92"), Color("7db7e3"), Color("3b86a8")]
const PAPER := Color("f3e7c8")


static var _made := {}


static func has(id: String) -> bool:
	return id in ALL


static func mesh(id: String) -> Mesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		Callable(ViewThingsMiddle, "_" + id).call(m)
		_made[id] = m.mesh()
	return _made[id]


static func _bath(m: MeshKit) -> void:
	BathModels.tin(m, 1.0)


static func _bath_water(m: MeshKit) -> void:
	BathModels.tin_water(m, 1.0)


static func _bell(m: MeshKit) -> void:
	ChamberModels.bell(m, 1.0)


## A bough of the fig, from its thick end at 0 out along -x, with leaves at its tip and figs under them.
static func _fig_branch(m: MeshKit) -> void:
	var bark := Color("85705a")
	m.stuff = "bark"
	m.tube([Vector3(0.9, -0.35, -0.1), Vector3(0, 0, 0), Vector3(-0.9, 0.10, 0.05), Vector3(-1.8, 0.06, 0), Vector3(-2.5, 0.16, -0.05)], [0.15, 0.115, 0.085, 0.060, 0.022], bark, 8, 14)
	m.tube([Vector3(-1.3, 0.10, 0.02), Vector3(-1.7, 0.36, -0.28), Vector3(-2.0, 0.48, -0.42)], [0.04, 0.028, 0.012], bark, 6, 5)
	m.stuff = "leaf"
	for each: Array in [[-2.45, 0.20, 0.0], [-2.0, 0.50, -0.42], [-0.55, 0.16, 0.10], [-2.75, 0.24, -0.10]]:
		for i in 9:
			var a := i * 2.4
			m.blade(Vector3(each[0], each[1], each[2]), Vector3(cos(a) * 0.34, 0.10 + 0.16 * sin(i * 1.7), sin(a) * 0.34), 0.13, Color("2f7449"), Color("6fae55"), 0.35, 0.0)
	m.stuff = ""
	for each: Array in [[-0.62, -0.05, 0.10], [-2.2, 0.02, 0.06], [-2.35, 0.03, -0.08]]:
		m.ball(Vector3(each[0], each[1], each[2]), Vector3(0.045, 0.055, 0.045), Color("7d3f5c"), 9, 7)


static func _leaf(m: MeshKit) -> void:
	m.stuff = "leaf"
	m.blade(Vector3(-0.10, 0, 0), Vector3(0.24, 0.02, 0), 0.13, Color("3b8450"), Color("8cc063"), 0.3, 0.0)
	m.stuff = ""


## An armful, about where his wings meet.
static func _blues(m: MeshKit) -> void:
	for i in 8:
		var a := i * 2.4
		var p := Vector3(cos(a) * 0.055, 0.022 * (i % 4), sin(a) * 0.035)
		if i % 3 == 0:
			m.box(p, Vector3(0.045, 0.016, 0.06), BLUES[i % 5], Vector3(0.3, a, 0.2), 0.004)
		else:
			m.ball(p, Vector3(0.028, 0.022, 0.026), BLUES[i % 5], 9, 7)


## The same on the ground, as far as they rolled.
static func _blues_down(m: MeshKit) -> void:
	for i in 11:
		var a := i * 2.4
		var r := 0.10 + 0.045 * i
		var p := Vector3(cos(a) * r, 0.018, sin(a) * r)
		if i % 3 == 0:
			m.box(p, Vector3(0.05, 0.018, 0.066), BLUES[i % 5], Vector3(0, a, 0), 0.004)
		else:
			m.ball(p, Vector3(0.030, 0.022, 0.028), BLUES[i % 5], 9, 7)


static func _spoon(m: MeshKit) -> void:
	SpringModels.spoon(m)


## Long in the handle, with its middle at 0 and its bristles at the far end, along +z.
static func _brush(m: MeshKit) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0, 0.05, -0.42), Vector3(0, 0.0, 0.42), 0.017, Color("a87f55"), 7)
	m.ball(Vector3(0, 0.0, 0.50), Vector3(0.050, 0.030, 0.11), Color("94704c"), 11, 7)
	m.stuff = "cloth"
	m.ball(Vector3(0, -0.035, 0.50), Vector3(0.046, 0.038, 0.10), Color("efe3c0"), 11, 7, 0.06)
	m.stuff = ""


static func _stool(m: MeshKit) -> void:
	m.stuff = "wood"
	m.ball(Vector3(0, 0.46, 0), Vector3(0.27, 0.04, 0.27), Color("a87f55"), 16, 5)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		m.stick(Vector3(cos(a) * 0.14, 0.45, sin(a) * 0.14), Vector3(cos(a) * 0.22, 0, sin(a) * 0.22), 0.028, Color("94704c"), 6)
	m.stuff = ""


static func _suds(m: MeshKit) -> void:
	for i in 9:
		var a := i * 2.4
		m.ball(Vector3(cos(a) * 0.022, 0.006 * (i % 3), sin(a) * 0.014), Vector3.ONE * (0.016 + 0.005 * sin(i * 1.9)), Color("fbfdff"), 9, 7)


## Wet marks of eight points each, two and two, away from 0 along -x.
static func _prints(m: MeshKit) -> void:
	for i in 9:
		for s: float in [-1.0, 1.0]:
			for k in 2:
				m.ball(Vector3(-i * 0.42 - 0.13 * k, 0.004, s * (0.30 + 0.13 * k) + 0.03 * sin(i * 2.0)), Vector3(0.050, 0.004, 0.034), Color("4f6a78"), 9, 4)
	for i in 14:  # And what ran off it.
		m.ball(Vector3(-0.27 * i, 0.003, 0.22 * sin(i * 2.7)), Vector3(0.07 + 0.05 * sin(i * 1.3), 0.003, 0.05), Color("5f7f90"), 11, 4)


## The doorway after somebody large went out of it: daylight, and stones pushed to both sides. It faces +x, its foot at 0.
static func _wide_door(m: MeshKit) -> void:
	m.glow = 0.9
	m.surf(20, 8, func(u: float, v: float) -> Vector3:
		var a := PI * u
		return Vector3(0.0, sin(a) * 1.75 * v, cos(a) * 1.20 * v), func(_u: float, v: float, _p: Vector3) -> Color: return Color("eaf4f2").lerp(Color("bcd8dc"), v), false, true)
	m.glow = 0.0
	m.stuff = "stone"
	for i in 19:
		var a := PI * i / 18.0
		m.ball(Vector3(0.05, sin(a) * 1.80, cos(a) * 1.26), Vector3(0.20, 0.17 + 0.05 * sin(i * 2.9), 0.19 + 0.05 * sin(i * 1.7)), m.vary(Color("b9ab90"), 0.07), 9, 7, 0.14)
	for each: Array in [[0.55, 1.35, 0.17], [0.85, -1.45, 0.20], [0.40, -1.62, 0.13], [1.10, 1.20, 0.10], [0.5, 1.72, 0.12]]:
		m.ball(Vector3(each[0], each[2] * 0.6, each[1]), Vector3(each[2] * 1.2, each[2] * 0.8, each[2]), m.vary(Color("b9ab90"), 0.07), 10, 7, 0.16)
	m.stuff = ""


## Upright, with its writing to +z. Too small to read, and the crab with a cap that both of them have.
static func _ticket(m: MeshKit) -> void:
	_card(m, Color("d9694a"))


static func _ticket_back(m: MeshKit) -> void:
	_card(m, Color("3f83a8"))


static func _card(m: MeshKit, mark: Color) -> void:
	m.box(Vector3.ZERO, Vector3(0.098, 0.060, 0.003), PAPER, Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(0, s * 0.024, 0.002), Vector3(0.088, 0.003, 0.001), mark, Vector3.ZERO, 0.0)
	m.ball(Vector3(-0.030, 0, 0.002), Vector3(0.012, 0.010, 0.002), mark, 10, 5)
	for i in 3:
		m.box(Vector3(0.014, 0.010 - 0.010 * i, 0.002), Vector3(0.046 - 0.010 * (i % 2), 0.0035, 0.001), Color("6b5f58"), Vector3.ZERO, 0.0)


static func _flannel(m: MeshKit) -> void:
	m.stuff = "cloth"
	for i in 2:
		m.box(Vector3(0, 0.012 + 0.020 * i, 0), Vector3(0.24 - 0.01 * i, 0.018, 0.16), Color("f4eee0") if i == 0 else Color("7fb0cf"), Vector3(0, 0.05 * i, 0), 0.006)
	m.stuff = ""


## Those two are drawn with a shader of their own: see SceneProp.
static func _spring_water(m: MeshKit) -> void:
	m.ball(Vector3.ZERO, Vector3.ONE * 0.001, Color.WHITE, 4, 3)


static func _glow(m: MeshKit) -> void:
	m.ball(Vector3.ZERO, Vector3.ONE * 0.001, Color.WHITE, 4, 3)

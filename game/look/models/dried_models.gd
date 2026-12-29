class_name DriedModels
extends RefCounted
## Fruit on a string, fresh or dried (core/dried.gd): on the drying rack, and a few pieces of it on a garland. What is large is
## in slices, as it has to be to dry through. Drying makes it smaller, darker and a little crooked.

const FRESH := {"starfruit": Color("f3dc4a"), "lychee": Color("d8495a"), "mango": Color("f59a2c"), "fig": Color("6d3d6e"), "banana": Color("f7e6a4"), "papaya": Color("f27a45"), "finger_lime": Color("7da046"), "quince": Color("f6e6a6")}
const DRY := {"starfruit": Color("eda52a"), "lychee": Color("a0503a"), "mango": Color("dd7418"), "fig": Color("70404a"), "banana": Color("d99a45"), "papaya": Color("cf5426"), "finger_lime": Color("7f7a34"), "quince": Color("d98a5c")}
const EDGE := {"starfruit": Color("b8b53a"), "mango": Color("e0762a"), "banana": Color("e9cf7a"), "papaya": Color("e8a23c"), "quince": Color("dcb83c")}  ## The rim of a fresh slice.
const WHOLE := ["lychee", "fig", "finger_lime"]
const CORD := Color("e2cfa4")


## A whole string of one kind, hanging from its top at (0, 0, 0).
static func string(m: MeshKit, id: String, dried: bool) -> void:
	var was := m.stuff
	m.stuff = "rope"
	m.tube([Vector3(0, 0.075, 0), Vector3(0.004, -0.10, 0), Vector3(-0.004, -0.33, 0)], [0.006, 0.006, 0.005], CORD, 4, 4)
	m.stuff = was
	var many: int = {"lychee": 7, "finger_lime": 7, "fig": 5, "banana": 4}.get(id, 5)
	for i in many:
		var t := float(i) / (many - 1)
		var a := i * 2.4 + 0.5
		var out: float = {"lychee": 0.031, "finger_lime": 0.019, "fig": 0.026, "banana": 0.019}.get(id, 0.006)
		var at := Vector3(cos(a) * out, lerpf(-0.055, -0.315, t), sin(a) * out)
		var turn := Basis(Vector3.UP, 0.75 * sin(i * 2.1 + 0.4)) * Basis(Vector3.BACK, 0.45 * sin(i * 1.7))
		if id == "banana":
			at.y = -0.17 - 0.02 * i
			turn = Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, 0.12 * sin(i * 3.0))
		piece(m, id, dried, Transform3D(turn, at))
	m.stuff = was


## One piece of fruit about the middle of `at`, its face along +z. `rough` draws it with fewer points, for a garland.
static func piece(m: MeshKit, id: String, dried: bool, at: Transform3D, size := 1.0, rough := false) -> void:
	var from := m.xf
	var stuff := m.stuff
	var shrunk := size * (0.90 if dried else 1.0)
	m.xf = from * at * Transform3D(Basis.from_scale(Vector3.ONE * shrunk), Vector3.ZERO)
	m.stuff = "smooth"
	var main: Color = m.vary((DRY if dried else FRESH)[id], 0.03)
	var edge: Color = main.darkened(0.34) if dried else EDGE.get(id, main.darkened(0.2))
	var nu := 10 if rough else 20
	match id:
		"starfruit":
			_slice(m, func(a: float) -> Vector2:
				var r := 0.030 + 0.026 * pow(0.5 + 0.5 * cos(a * 5.0), 0.8)
				return Vector2(sin(a), cos(a)) * r, 0.007, 0.010 if dried else 0.0, edge, main, main.lerp(Color("fff3c0"), 0.55), nu)
			for i in 5 if not rough else 0:  # A pip in each arm.
				var a := i * TAU / 5.0
				m.ball(Vector3(sin(a) * 0.017, cos(a) * 0.017, 0.0085), Vector3(0.0035, 0.006, 0.003), Color("7a4a24"), 5, 3)
		"mango":
			_slice(m, func(a: float) -> Vector2: return Vector2(sin(a) * 0.034, cos(a) * 0.054), 0.008, 0.016 if dried else 0.004, edge, main, main.lightened(0.16), nu)
		"quince":  # Cut across, with the core in the middle.
			_slice(m, func(a: float) -> Vector2: return Vector2(sin(a), cos(a)) * (0.041 + 0.002 * cos(a * 5.0)), 0.008, 0.012 if dried else 0.0, edge, main, main.lerp(Color("a5673f"), 0.55), nu)
		"papaya":
			_slice(m, func(a: float) -> Vector2:  # A half moon, hollow where the seeds were.
				var p := Vector2(sin(a) * 0.036, cos(a) * 0.056)
				return Vector2(p.x if p.x > 0.0 else p.x * 0.10, p.y) + Vector2(0.018 * pow(absf(cos(a)), 2.0) - 0.016, 0), 0.010, 0.012 if dried else 0.0, edge, main, main.lightened(0.10), nu)
		"banana":  # Split along its length, a line of small seeds down the middle.
			_slice(m, func(a: float) -> Vector2:
				var p := Vector2(sin(a) * 0.018, cos(a) * 0.090)
				return p + Vector2(0.020 * pow(p.y / 0.09, 2.0), 0), 0.008, 0.012 if dried else 0.0, edge, main, main.lerp(Color("7a4a24"), 0.35), nu)
		"lychee":
			m.ball(Vector3.ZERO, Vector3(0.032, 0.034, 0.032), func(u: float, v: float, _p: Vector3) -> Color: return main.lightened(0.16) if (roundi(u * nu) + roundi(v * 8)) % 2 else main.darkened(0.12), nu / 2 + 2, 6, 0.05 if not dried else 0.09)
			m.tube([Vector3(0, 0.030, 0), Vector3(0.004, 0.052, 0)], [0.006, 0.004], Color("8a6a44"), 4, 1)
		"fig":
			m.surf(nu / 2 + 2, 6, func(u: float, v: float) -> Vector3:
				var r := 0.036 * pow(sin(PI * clampf(pow(v, 0.72), 0.0, 1.0)), 0.8) * (1.0 + (0.10 if dried else 0.03) * cos(u * TAU * 5.0))
				return Vector3(cos(u * TAU) * r, 0.045 - 0.082 * v, sin(u * TAU) * r * (0.62 if dried else 0.95)), func(u: float, v: float, _p: Vector3) -> Color:
					return main.lerp(Color("9a9a52") if not dried else Color("b98a5a"), 0.75 * smoothstep(0.30, 0.0, v)).lightened(0.09 * (0.5 + 0.5 * cos(u * TAU * 5.0))), true)
		"finger_lime":
			m.surf(7 if not rough else 6, 5, func(u: float, v: float) -> Vector3:
				var r := 0.0155 * pow(sin(PI * clampf(v * 0.92 + 0.04, 0.0, 1.0)), 0.55) * (1.0 + (0.16 if dried else 0.0) * cos(u * TAU * 3.0))
				return Vector3(cos(u * TAU) * r + 0.010 * sin(v * PI), 0.052 - 0.104 * v, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color:
					return main.lerp(Color("5a3f34"), 0.30 * smoothstep(0.7, 1.0, v)).lightened(0.10 * cos(u * TAU)), true)
	m.xf = from
	m.stuff = stuff


## A flat slice with a skin round its edge: `outline` takes how far round it is and gives where. `curl` bends it.
static func _slice(m: MeshKit, outline: Callable, thick: float, curl: float, edge: Color, flesh: Color, middle: Color, nu: int) -> void:
	var rows := [[0.0, 1.0], [0.55, 1.0], [0.88, 0.85], [1.0, 0.0], [0.88, -0.85], [0.0, -1.0]]
	m.surf(nu, 5, func(u: float, v: float) -> Vector3:
		var row: Array = rows[roundi(v * 5)]
		var p: Vector2 = outline.call(u * TAU) * row[0]
		return Vector3(p.x, p.y, row[1] * thick * 0.5 + curl * (sin(p.x * 60.0) * 0.4 + sin(p.y * 38.0 + 0.6) * 0.6) * float(row[0])),
		func(_u: float, v: float, _p: Vector3) -> Color: return [middle, flesh, edge.lerp(flesh, 0.35), edge, edge.lerp(flesh, 0.35), flesh][roundi(v * 5)], true)

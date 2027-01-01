extends RefCounted
## What lies about for Mr Dace's and Fitch's story: a peg for the end of the tape, and last year's paper.


static func draw(m: MeshKit, what: String, at: Transform3D, _ground: Callable) -> bool:
	match what:
		"tape_peg": _peg(m, false)
		"tape_tied": _peg(m, true)
		"old_paper": _paper(m)
		"bun_bag": _bag(m)
		_: return false
	m.xf = at
	return true


## A stick with a strip of yellow cloth on it. Once it has been measured to, the cloth is tied round.
static func _peg(m: MeshKit, tied: bool) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0, -0.10, 0), Vector3(0.02, 0.62, 0.01), 0.030, StoryThings.WOOD, 8)
	m.stuff = "cloth"
	var yellow := Color("e9b44c")
	if tied:
		m.tube([Vector3(0.015, 0.46, 0), Vector3(0.016, 0.54, 0)], [0.046, 0.046], yellow, 9, 1)
	else:
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			return Vector3(0.03 + 0.30 * u, 0.58 - 0.12 * v - 0.03 * sin(u * PI), 0.035 * sin(u * 6.0)), yellow, false, true)
		m.surf(6, 2, func(u: float, v: float) -> Vector3:
			return Vector3(0.03 + 0.30 * u, 0.58 - 0.12 * v - 0.03 * sin(u * PI), 0.035 * sin(u * 6.0) - 0.004), yellow, false, false)
	m.stuff = ""


static func _paper(m: MeshKit) -> void:
	m.stuff = "cloth"
	var page := Color("efe6cf")
	for i in 2:
		m.box(Vector3(0.01 * i, 0.016 + 0.014 * i, 0), Vector3(0.40, 0.012, 0.30), page.darkened(0.06 * (1 - i)), Vector3(0, 0.10 * i, 0), 0.0)
	for i in 4:
		m.box(Vector3(-0.09 if i < 3 else 0.10, 0.040, -0.09 + 0.05 * (i % 3)), Vector3(0.15, 0.002, 0.014), Color("8d8678"), Vector3(0, 0.10, 0), 0.0)
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(0.10 + 0.055 * cos(i * TAU / 12.0), 0.041, 0.03 + 0.055 * sin(i * TAU / 12.0))), range(13).map(func(_i: int) -> float: return 0.005), Color("a5764e"), 4, 12)
	m.stuff = ""


## A bun in a paper bag with its top turned over.
static func _bag(m: MeshKit) -> void:
	var paper := Color("d9bd92")
	m.surf(14, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := lerpf(0.115, 0.125, sin(v * PI)) * (1.0 - 0.75 * smoothstep(0.72, 1.0, v))
		return Vector3(cos(a) * r, 0.01 + v * 0.22, sin(a) * r * 0.75 + 0.012 * sin(a * 5.0) * v), paper, true)
	m.box(Vector3(0, 0.222, 0.012), Vector3(0.13, 0.035, 0.03), paper.darkened(0.08), Vector3(0.25, 0, 0))


## One as they come off the tray, on a cloth on an upturned box.
static func bun(m: MeshKit) -> void:
	m.part(1, "set")
	m.stuff = "wood"
	for i in 3:
		m.box(Vector3(0, 0.05 + 0.10 * i, 0), Vector3(0.40, 0.088, 0.32), m.vary(StoryThings.WOOD, 0.05), Vector3(0, 0.02 * (i - 1), 0))
	m.stuff = "cloth"
	m.box(Vector3(0, 0.305, 0), Vector3(0.36, 0.014, 0.35), Color("f6ead0"), Vector3(0, 0.1, 0))
	for x: float in [-0.11, 0.11]:
		m.box(Vector3(x, 0.3065, 0), Vector3(0.035, 0.015, 0.352), Color("d9694a"), Vector3(0, 0.1, 0))
	m.stuff = ""
	m.part(2, "lay")
	m.ball(Vector3(0, 0.375, 0), Vector3(0.115, 0.068, 0.110), Color("c98a46"), 16, 9, 0.03)
	m.ball(Vector3(0, 0.408, 0), Vector3(0.084, 0.042, 0.082), Color("a9662e"), 14, 6, 0.03)
	for i in 5:
		m.ball(Vector3(0.050 * cos(i * 1.3), 0.444 - 0.004 * (i % 2), 0.045 * sin(i * 1.3)), Vector3(0.012, 0.006, 0.010), Color("f6ead0"), 6, 4)

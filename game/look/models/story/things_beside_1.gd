extends RefCounted
## What lies about for Mr Dace's and Fitch's story: a peg for the end of the tape, and last year's paper.


static func draw(m: MeshKit, what: String, at: Transform3D, _ground: Callable) -> bool:
	match what:
		"tape_peg": _peg(m, false)
		"tape_tied": _peg(m, true)
		"old_paper": _paper(m)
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

class_name SceneThings
extends RefCounted
## What small scenes leave lying about (data/scenes.json, "things"; play/scenes.gd puts it out).

const TIMBER := Color("a98a66")
const STRING := Color("f1e2bf")
const CLAY := Color("b9603f")
const LINEN := Color("f3ead6")
const SAND := Color("e2bd82")


static func draw(m: MeshKit, what: String, at: Transform3D) -> void:
	m.xf = at
	match what:
		"pegs": _pegs(m)
		"pot": _pot(m, 0.0)
		"pot_low": _pot(m, 0.24)
		"hole": _hole(m)
		"pages": _pages(m)
		"soup": _bowl(m, true)
		"bowl": _bowl(m, false)
		"sticks": _sticks(m)
		"sack": _sack(m)
		"leaves": _leaves(m)
		"slate": _slate(m, false)
		"slate_after": _slate(m, true)
	m.xf = Transform3D.IDENTITY


## Three pegs with a string between them, as straight as a ruler, and a fourth a good way off the line.
static func _pegs(m: MeshKit) -> void:
	var tops := []
	for p: Vector3 in [Vector3(-1.05, 0, 0), Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0), Vector3(1.0, 0, 0.62)]:
		m.stick(p - Vector3(0, 0.05, 0), p + Vector3(0, 0.30, 0), 0.028, TIMBER, 6)
		m.ball(p + Vector3(0, 0.31, 0), Vector3(0.034, 0.018, 0.034), Color("c23a34"), 7, 4)
		tops.append(p + Vector3(0, 0.25, 0))
	for i in 3:
		var middle: Vector3 = (tops[i] + tops[i + 1]) * 0.5 - Vector3(0, 0.035, 0)
		m.tube([tops[i], middle, tops[i + 1]], [0.008, 0.008, 0.008], STRING, 4, 6)


static func _pot(m: MeshKit, low: float) -> void:
	var y := -low
	m.tube([Vector3(0, y, 0), Vector3(0, y + 0.24, 0), Vector3(0, y + 0.25, 0), Vector3(0, y + 0.33, 0)], [0.17, 0.235, 0.27, 0.27], CLAY, 14, 3)
	m.ball(Vector3(0, y + 0.325, 0), Vector3(0.235, 0.03, 0.235), Color("5b4030"), 12, 4)
	for i in 7:
		var a := i * TAU / 7.0
		m.blade(Vector3(cos(a) * 0.05, y + 0.33, sin(a) * 0.05), Vector3(cos(a) * 0.26, 0.40 + 0.05 * (i % 3), sin(a) * 0.26), 0.075, Color("3f7d4e"), Color("8fb95a"), 0.4)
	if low > 0.0:  # The ground has come up round it.
		for i in 9:
			var a := i * TAU / 9.0 + 0.2
			m.ball(Vector3(cos(a) * 0.33, 0.01, sin(a) * 0.33), Vector3(0.10, 0.05, 0.085), Color("8a6a48"), 7, 4, 0.12)


static func _hole(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.008, 0), Vector3(0.44, 0.014, 0.38), Color("7a5a3a"), 18, 4)
	m.ball(Vector3(0.03, 0.017, 0.02), Vector3(0.33, 0.012, 0.28), Color("4c3626"), 16, 4)
	for i in 11:  # What came out of it, more of it at the back.
		var a := PI + i * TAU / 11.0
		var much := 0.62 + 0.38 * -sin(a)
		m.ball(Vector3(cos(a) * 0.47, 0.03, sin(a) * 0.42), Vector3(0.17, 0.12 * much, 0.14), SAND.darkened(0.04 * (i % 3)), 9, 5, 0.10)


## Six leaves of a notebook, each under a pebble.
static func _pages(m: MeshKit) -> void:
	for i in 6:
		var p := Vector3((i % 3) * 0.33 - 0.33, 0.012, (i / 3) * 0.40 - 0.20)
		var turn := 0.22 * sin(i * 2.4)
		m.box(p, Vector3(0.23, 0.010, 0.30), LINEN.darkened(0.03 * (i % 2)), Vector3(0, turn, 0), 0.0)
		for row in 4:
			m.box(p + Basis(Vector3.UP, turn) * Vector3(0.01 * (row % 2), 0.008, row * 0.045 - 0.10), Vector3(0.15, 0.004, 0.010), Color("6b6478"), Vector3(0, turn, 0), 0.0)
		m.ball(p + Vector3(0.02, 0.035, 0.09), Vector3(0.055, 0.035, 0.045), Color("9fb0b4").darkened(0.06 * (i % 3)), 8, 5)


static func _bowl(m: MeshKit, full: bool) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 0.03, 0), Vector3(0, 0.10, 0), Vector3(0, 0.125, 0)], [0.07, 0.10, 0.165, 0.170], Color("33687c"), 14, 4)
	if full:
		m.ball(Vector3(0, 0.124, 0), Vector3(0.150, 0.014, 0.150), Color("d9a441"), 12, 4)
		for i in 4:
			m.ball(Vector3(cos(i * 1.9) * 0.07, 0.138, sin(i * 1.9) * 0.07), Vector3(0.026, 0.010, 0.022), Color("6f9a52"), 6, 3)
	else:
		m.ball(Vector3(0, 0.122, 0), Vector3(0.150, 0.008, 0.150), Color("f7f0de"), 12, 4)
	m.stick(Vector3(0.05, 0.11, 0.04), Vector3(0.22, 0.17, 0.10), 0.011, Color("c9cfcb"), 5)


## Where rows of seats are going to be.
static func _sticks(m: MeshKit) -> void:
	for i in 9:
		var p := Vector3((i % 3) * 0.62 - 0.62, 0.022, (i / 3) * 0.46 - 0.46)
		var way := Vector3(0.21, 0, 0.018 * ((i * 5) % 7 - 3))
		m.stick(p - way, p + way + Vector3(0, 0.008, 0), 0.034, Color("e6c896").darkened(0.05 * (i % 3)), 6)
	m.blade(Vector3(0.52, 0.07, 0.42), Vector3(0.74, 0.10, 0.50), 0.11, Color("4f8a4a"), Color("9cc466"), 0.2)  # Reserved.



## A sack of flour that has stood in the wet, with what came out of it set hard.
static func _sack(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.20, 0), Vector3(0.25, 0.23, 0.20), Color("d8c49a"), 12, 8, 0.06)
	m.tube([Vector3(0.02, 0.38, 0), Vector3(0.04, 0.44, 0), Vector3(0.05, 0.52, 0.01)], [0.12, 0.05, 0.11], Color("cdb788"), 9, 3)
	m.tube([Vector3(0.036, 0.425, 0), Vector3(0.044, 0.455, 0)], [0.062, 0.062], Color("c23a34"), 9, 1)
	m.ball(Vector3(0.24, 0.02, 0.10), Vector3(0.24, 0.035, 0.17), Color("f6f0e2"), 13, 4, 0.10)


## Three banksia leaves side by side, and only the last one whole.
static func _leaves(m: MeshKit) -> void:
	for i in 3:
		var whole := i == 2
		var from := Vector3(i * 0.27 - 0.27, 0.02, 0.14)
		m.blade(from, from + Vector3(0.03 * (i - 1), 0.025, -0.38 if whole else -0.17 - 0.04 * i), 0.13 if whole else 0.10, Color("3f7d4e"), Color("8fb95a"), 0.15)
		m.stick(from + Vector3(0, 0, 0.07), from, 0.010, TIMBER, 5)


## A roof slate stood on its edge, with a line of chalk, an arrow, and smaller letters under them. `turned` has the arrow the
## other way, over the smear of the first.
static func _slate(m: MeshKit, turned: bool) -> void:
	var lean := Vector3(-0.26, 0, 0)
	var face := Transform3D(Basis.from_euler(lean), Vector3(0, 0.24, 0))
	m.box(face.origin, Vector3(0.52, 0.46, 0.030), Color("4a5560"), lean, 0.012)
	var chalk := Color("f1ead8")
	var way := -1.0 if turned else 1.0
	var write := func(x: float, y: float, wide: float, high: float, colour: Color) -> void:
		m.box(face * Vector3(x, y, 0.018), Vector3(wide, high, 0.004), colour, lean, 0.0)
	if turned:
		write.call(0.04, 0.0, 0.34, 0.090, Color("66717a"))
	for i in 7:
		write.call(-0.17 + i * 0.054, 0.12, 0.030, 0.052 if i % 3 else 0.066, chalk)
	write.call(-0.02 * way, 0.002 if turned else 0.0, 0.30, 0.024, chalk)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			write.call(way * (0.13 - i * 0.022), side * i * 0.016, 0.026, 0.020, chalk)
	for i in 9:
		write.call(-0.14 + i * 0.034, -0.13, 0.018, 0.026, chalk.darkened(0.06))

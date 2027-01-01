extends RefCounted
## What stands about in the town on the hill for its side story (data/story/jobs_beside_5.json): the table in the square, and slates.

const SLATE := Color("55626d")
const PAPER := Color("fbf3df")
const TEN := 10


static func draw(m: MeshKit, what: String, _at: Transform3D, ground: Callable) -> bool:
	match what:
		"hill_table":
			HillTable.table(m)
			HillTable.stools(m, ["keyholder"])
			HillTable.laid_for_one(m)
		"hill_table_all":
			HillTable.table(m)
			HillTable.stools(m, ["keyholder", "roofer", "pianist"])
			HillTable.laid_for_all(m)
		"sitting_wall":
			_wall(m, ground)
		_:
			return false
	return true


## The player's own place: at the end of the table, or on the board they brought.
static func own_place(m: MeshKit, at: Transform3D, on_board: bool) -> void:
	m.xf = at
	var x := -0.80
	if on_board:
		HillTable.board(m)
		x = HillTable.BOARD - 0.16
	HillTable.plate(m, Vector3(x, HillTable.TOP, 0.02), HillTable.CREAM)
	HillTable.toast(m, Vector3(x, HillTable.TOP, 0.02), 0.9)
	HillTable.cup(m, Vector3(x + 0.05, HillTable.TOP, 0.21), HillTable.BLUE, 2.0)
	var seat := seat_at(on_board)
	m.xf = at * Transform3D(Basis.IDENTITY, seat - HillTable.SEATS.roofer[0])
	HillTable.stools(m, ["roofer"])
	m.xf = Transform3D.IDENTITY


static func seat_at(on_board: bool) -> Vector3:
	return HillTable.ON_BOARD if on_board else HillTable.SEATS.you[0]


## So many tens of slates, each ten stood on edge and leaning on the one before.
static func slates(m: MeshKit, at: Transform3D, tens: int) -> void:
	m.xf = at
	for k in tens:
		ten(m, Transform3D(Basis(Vector3.UP, 0.05 * (k % 3 - 1)), Vector3(0.02 * (k % 2), 0.0, 0.40 * (tens - 1) * 0.5 - 0.40 * k)))
	m.xf = Transform3D.IDENTITY


static func ten(m: MeshKit, at: Transform3D) -> void:
	var was := m.xf
	m.xf = was * at
	for i in TEN:
		m.box(Vector3(0.012 * sin(i * 2.3), 0.145, 0.032 * (i - 4.5)), Vector3(0.40, 0.29, 0.016), m.vary(SLATE, 0.07), Vector3(-0.13, 0, 0), 0.0)
	m.xf = was


## Somebody's card, sticking out of one of the boxes at the gate.
static func envelope(m: MeshKit, at: Vector3) -> void:
	m.box(at, Vector3(0.17, 0.012, 0.20), PAPER, Vector3(0.45, 0.12, 0.06), 0.0)
	m.box(at + Vector3(0.05, 0.035, 0.068), Vector3(0.035, 0.008, 0.035), Color("c4553c"), Vector3(0.45, 0.12, 0.06), 0.0)


## A low dry wall, two tiles long, with flat stones on top, as high as a stool.
static func _wall(m: MeshKit, ground: Callable) -> void:
	for row in 2:
		for i in 7 + row:
			var x := -0.90 + 0.30 * i - 0.15 * row
			var low: float = minf(ground.call(x, 0.12), ground.call(x, -0.12))
			m.box(Vector3(x, low + 0.08 + 0.15 * row, 0.01 * sin(i * 2.7)), Vector3(0.285, 0.155 + (0.16 if row == 0 else 0.0), 0.30 + 0.02 * sin(i * 1.9 + row)), m.vary(StoryThings.STONE, 0.10), Vector3(0, 0.05 * sin(i * 3.1), 0), 0.035)
	for i in 4:
		m.box(Vector3(-0.78 + 0.52 * i, 0.355, 0), Vector3(0.50, 0.085, 0.40), m.vary(Color("b9b6a8"), 0.07), Vector3(0, 0.03 * sin(i * 2.0), 0.01 * sin(i * 3.0)), 0.03)


static func shoe(m: MeshKit, at: Transform3D) -> void:
	m.xf = at
	m.tube([Vector3(0, 0.17, -0.05), Vector3(0, 0.07, -0.05), Vector3(0, 0.05, 0.0), Vector3(0, 0.042, 0.10)], [0.056, 0.054, 0.056, 0.042], Color("7a4a30"), 9, 10)
	m.ball(Vector3(0, 0.172, -0.05), Vector3(0.048, 0.008, 0.048), Color("3f2f2a"), 9, 3)
	m.xf = Transform3D.IDENTITY


## Over somebody's head and shoulders, in their own space.
static func towel(m: MeshKit) -> void:
	var c := Color("3f8fa6")
	m.surf(18, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.30, TAU - 0.30, u)
		var r: float = [0.02, 0.24, 0.37, 0.405, 0.40, 0.385, 0.38, 0.39, 0.41, 0.42][roundi(v * 9.0)]
		var y: float = [1.66, 1.63, 1.52, 1.36, 1.24, 1.13, 1.06, 1.01, 0.96, 0.91][roundi(v * 9.0)]
		return Vector3(sin(a) * r, y + 0.012 * sin(u * 23.0), cos(a) * r * 0.95), func(_u: float, v: float, _p: Vector3) -> Color: return Color("f4ead2") if v > 0.84 and v < 0.93 else c)


const BOARD := 0.52  ## How high the board on its trestles is.


static func trestle(m: MeshKit, flour := false) -> void:
	m.box(Vector3(0, BOARD - 0.02, 0), Vector3(0.80, 0.04, 0.46), m.vary(StoryThings.WOOD, 0.05), Vector3.ZERO, 0.012)
	for x: float in [-0.30, 0.30]:
		for z: float in [-1.0, 1.0]:
			m.stick(Vector3(x, 0.0, 0.20 * z), Vector3(x, BOARD - 0.04, 0.06 * z), 0.020, StoryThings.WOOD, 5)
	if flour:
		m.ball(Vector3(0.10, BOARD + 0.002, 0.04), Vector3(0.24, 0.006, 0.15), Color("fdf8ea"), 12, 3)


## The player has hold of it, on their own side of the board.
static func bowl(m: MeshKit) -> void:
	m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.02, 0), Vector3(0, 0.07, 0), Vector3(0, 0.115, 0), Vector3(0, 0.118, 0)], [0.05, 0.075, 0.118, 0.135, 0.125], Color("f4ead2"), 16, 10)
	m.ball(Vector3(0, 0.116, 0), Vector3(0.118, 0.012, 0.118), Color("fdf8ea"), 14, 3)
	m.tube(range(17).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 16.0) * 0.134, 0.098, sin(i * TAU / 16.0) * 0.134)), range(17).map(func(_i: int) -> float: return 0.006), Color("3f8fa6"), 5, 16)


static func dough(m: MeshKit) -> void:
	var c := Color("f1deb4")
	m.ball(Vector3(0, 0.065, 0), Vector3(0.125, 0.072, 0.115), c, 16, 9)
	m.ball(Vector3(0.05, 0.10, 0.03), Vector3(0.060, 0.045, 0.055), c, 12, 7)
	m.ball(Vector3(-0.06, 0.085, -0.02), Vector3(0.060, 0.045, 0.055), c, 12, 7)


static func sulky_pot(m: MeshKit) -> void:
	m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.02, 0), Vector3(0, 0.20, 0), Vector3(0, 0.235, 0)], [0.10, 0.11, 0.155, 0.165], Color("c46f4a"), 14, 8)
	m.ball(Vector3(0, 0.222, 0), Vector3(0.145, 0.015, 0.145), Color("5b4333"), 12, 3)
	for i in 6:
		var a := i * TAU / 6.0 + 0.3
		m.tube([Vector3(0, 0.22, 0), Vector3(cos(a) * 0.09, 0.40, sin(a) * 0.09), Vector3(cos(a) * 0.20, 0.34 + 0.03 * sin(i * 2.0), sin(a) * 0.20)], [0.012, 0.034, 0.008], Color("5f9a5b"), 6, 7)


## A towel on the board: out flat, in half, and in half again.
static func folded(m: MeshKit, by: int) -> void:
	var c := Color("3f8fa6")
	var size: Vector3 = [Vector3(0.34, 0.014, 0.42), Vector3(0.34, 0.034, 0.22), Vector3(0.18, 0.066, 0.22)][by]
	m.box(Vector3(0, size.y * 0.5, 0), size, c, Vector3.ZERO, 0.002)
	m.box(Vector3(0, size.y + 0.001, size.z * 0.32), Vector3(size.x * 0.99, 0.003, 0.030), Color("f4ead2"), Vector3.ZERO, 0.0005)


## The same, as somebody does it who has never folded one.
static func knotted(m: MeshKit, by: int) -> void:
	var c := Color("d98a5c")
	if by == 0:
		m.box(Vector3(0, 0.007, 0), Vector3(0.33, 0.014, 0.40), c, Vector3(0, 0.2, 0), 0.004)
		return
	for i in 4:
		var a := i * 1.7 + 0.4
		var r := 0.10 if by == 1 else 0.055
		m.ball(Vector3(cos(a) * r, 0.045 + 0.012 * i, sin(a) * r), Vector3(0.095, 0.045, 0.080), m.vary(c, 0.06), 12, 7)
	if by == 2:
		m.ball(Vector3(0, 0.125, 0), Vector3(0.060, 0.050, 0.055), c, 12, 7)
		for side: float in [-1.0, 1.0]:
			m.tube([Vector3(0.03 * side, 0.12, 0), Vector3(0.11 * side, 0.17, 0.02), Vector3(0.17 * side, 0.12, 0.05)], [0.022, 0.036, 0.046], c, 7, 7)
			m.ball(Vector3(0.17 * side, 0.12, 0.05), Vector3(0.046, 0.046, 0.014), Color("f4ead2"), 9, 5)

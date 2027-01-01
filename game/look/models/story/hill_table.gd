class_name HillTable
extends RefCounted
## The table in the square of the town on the hill, with its four stools and what is laid on it. Two metres of it, in the middle
## of its own space, along x. It was never long enough: a third place goes on a board at its left end.

const WOOD := Color("b3875a")
const PALE := Color("d9bd8f")
const CREAM := Color("f6efdd")
const BLUE := Color("3f6fb0")
const GREEN := Color("7fa88c")
const TOP := 0.56  ## Metres up to what stands on it.
const SEAT := 0.19  ## How far over the ground somebody is who sits on a stool, as on a bench at home.
const BOARD := -1.31  ## The middle of the board.
const CUPS := [Vector3(0.30, TOP, -0.17), Vector3(0.62, TOP, 0.05)]  ## Hers, and one more.
## Who sits where: behind it, in front of it. In its own space, with the way they face.
const SEATS := {"keyholder": [Vector3(0.12, 0, -0.66), 0.0], "roofer": [Vector3(-0.62, 0, -0.66), 0.0], "pianist": [Vector3(-0.62, 0, 0.66), PI], "you": [Vector3(-1.28, 0, 0.0), PI * 0.5]}
const ON_BOARD := Vector3(-1.90, 0, 0.0)  ## The player's seat once there is a board.


static func table(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 3:
		HomeKit.plank(m, Vector3(-0.98, TOP - 0.025, -0.25 + i * 0.25), Vector3(0.98, TOP - 0.025, -0.25 + i * 0.25), 0.24, 0.05, m.vary(WOOD, 0.05))
	for x: float in [-0.80, 0.80]:
		m.stick(Vector3(x, 0, -0.30), Vector3(x, TOP - 0.05, 0.12), 0.032, WOOD.darkened(0.18), 7)
		m.stick(Vector3(x, 0, 0.30), Vector3(x, TOP - 0.05, -0.12), 0.032, WOOD.darkened(0.18), 7)
	m.stick(Vector3(-0.80, 0.27, 0), Vector3(0.80, 0.27, 0), 0.024, WOOD.darkened(0.12), 6)
	m.stuff = ""


static func stools(m: MeshKit, who: Array) -> void:
	m.stuff = "wood"
	for each: String in who:
		var at: Vector3 = SEATS[each][0]
		m.ball(at + Vector3(0, 0.345, 0), Vector3(0.19, 0.035, 0.19), WOOD.lightened(0.05), 14, 5)
		for i in 3:
			var a := i * TAU / 3.0 + at.x
			m.stick(at + Vector3(cos(a) * 0.10, 0.33, sin(a) * 0.10), at + Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), 0.022, WOOD.darkened(0.15), 6)
	m.stuff = ""


## For whoever comes to breakfast and wouldn't have had an edge to eat at.
static func board(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 2:
		HomeKit.plank(m, Vector3(BOARD - 0.30, TOP - 0.02, -0.13 + i * 0.27), Vector3(BOARD + 0.34, TOP - 0.02, -0.13 + i * 0.27), 0.26, 0.04, m.vary(PALE, 0.05))
	m.stick(Vector3(BOARD - 0.18, 0, 0.0), Vector3(BOARD - 0.16, TOP - 0.04, 0.0), 0.03, PALE.darkened(0.15), 7)
	m.stuff = ""


static func plate(m: MeshKit, at: Vector3, color := CREAM) -> void:
	m.stuff = "thrown"
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		var r := 0.135 * v
		return at + Vector3(cos(u * TAU) * r, 0.006 + 0.020 * v * v, sin(u * TAU) * r), color, true)
	m.stuff = ""


static func toast(m: MeshKit, at: Vector3, turn: float) -> void:
	m.box(at + Vector3(0, 0.030, 0), Vector3(0.12, 0.026, 0.10), Color("c98d4a"), Vector3(0, turn, 0), 0.01)
	m.box(at + Vector3(0, 0.046, 0), Vector3(0.10, 0.010, 0.08), Color("f0cf87"), Vector3(0, turn, 0), 0.01)


## A cup with a handle, its foot on `at`.
static func cup(m: MeshKit, at: Vector3, color: Color, turn := 0.0) -> void:
	m.stuff = "thrown"
	m.surf(16, 6, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.034, 0.055, pow(v, 0.55))
		return at + Vector3(cos(u * TAU) * r, 0.092 * v, sin(u * TAU) * r), color, true)
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var r := 0.050 * v
		return at + Vector3(cos(u * TAU) * r, 0.070 + 0.002 * v, sin(u * TAU) * r), Color("8a5a34"), true)
	var b := Basis(Vector3.UP, turn)
	m.tube([at + b * Vector3(0.050, 0.074, 0), at + b * Vector3(0.088, 0.060, 0), at + b * Vector3(0.042, 0.026, 0)], [0.009, 0.009, 0.009], color, 6, 8)
	m.stuff = ""


static func jug(m: MeshKit, at: Vector3) -> void:
	m.stuff = "thrown"
	HomeKit.turned(m, at, [[0.0, 0.055], [0.05, 0.085], [0.12, 0.075], [0.17, 0.045], [0.20, 0.055]], BLUE, 16)
	m.stuff = ""
	for i in 3:
		m.daisy(at + Vector3(-0.03 + 0.03 * i, 0.27 + 0.02 * (i % 2), 0.02 * (i - 1)), 0.040, CREAM, Color("e0a93a"), 7)
		m.stick(at + Vector3(0, 0.18, 0), at + Vector3(-0.03 + 0.03 * i, 0.26 + 0.02 * (i % 2), 0.02 * (i - 1)), 0.005, Color("6f8f4f"), 4)


## One place and a donkey's: a plate, a cup, his bowl.
static func laid_for_one(m: MeshKit) -> void:
	plate(m, Vector3(0.10, TOP, -0.17))
	toast(m, Vector3(0.10, TOP, -0.17), 0.3)
	jug(m, Vector3(-0.28, TOP, 0.02))
	m.stuff = "thrown"
	HomeKit.turned(m, Vector3(0.84, TOP, 0.0), [[0.0, 0.07], [0.04, 0.12], [0.085, 0.135]], GREEN, 16)
	m.stuff = ""
	for i in 3:
		m.stick(Vector3(0.78 + 0.05 * i, TOP + 0.06, -0.05 + 0.04 * i), Vector3(0.84 + 0.05 * i, TOP + 0.12, 0.05), 0.016, Color("e2833a"), 6)


## And what else there is when everybody sits down.
static func laid_for_all(m: MeshKit) -> void:
	laid_for_one(m)
	for c: Vector3 in CUPS:
		cup(m, c, BLUE if c == CUPS[0] else CREAM, 0.6)
	for at: Array in [[Vector3(-0.62, TOP, -0.17), 0.1], [Vector3(-0.62, TOP, 0.19), 0.7]]:
		plate(m, at[0], PALE.lightened(0.2))
		toast(m, at[0], at[1])
		cup(m, at[0] + Vector3(0.19, 0, 0.02), [GREEN, Color("c4553c"), Color("cf962f")][int(at[1] * 1.5)], at[1])

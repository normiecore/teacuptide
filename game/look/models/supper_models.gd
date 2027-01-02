class_name SupperModels
extends RefCounted
## What there is at the penguins' cafe of an evening, beside what is there all day (cafe_models.gd): the pot, what is laid on
## the table, the flags, a plate on the wall for each evening and the sign. y is up from the floor and +z is towards the view.

const POT := Vector3(0.10, 0.79, -1.98)
const TABLE := Vector3(-0.42, 0, 0.20)  ## The round one that people come to.
const SEATS := [[Vector3(-0.60, 0, 0.0), PI * 0.5], [Vector3(0.0, 0, -0.62), 0.0], [Vector3(0.60, 0, 0.0), -PI * 0.5]]  ## Chair and which way it faces.
const COOKS := [Vector3(-0.30, 0.14, -2.40), Vector3(0.56, 0.14, -2.40)]  ## Behind the counter, on either side of the pot.
const HELPS := [Vector3(0.86, 0, -1.05), Vector3(1.45, 0, -0.95)]  ## In front of it, for a third and a fourth.
const LONG := Vector3(-0.15, 0, 0.55)  ## Two tables pushed together, for when everybody sits down.
const ROUND := [[Vector3(-1.05, 0, 0.95), PI * 0.5], [Vector3(-1.05, 0, 0.15), PI * 0.5], [Vector3(0.78, 0, 0.15), -PI * 0.5], [Vector3(-0.15, 0, -0.80), 0.0], [Vector3(0.78, 0, 0.95), -PI * 0.5], [Vector3(-0.15, 0, 1.85), PI], [Vector3(0.85, 0, -0.75), -PI * 0.25]]  ## The three who came first, and then those who cooked.
const SIGN := Vector3(-0.05, 2.20, -0.5)  ## It hangs from the beam in the middle.
const FLOWERS := Vector3(0.20, 0, 0.30)  ## Where nobody sits, and not before anybody's bowl.


static func pot(m: MeshKit) -> void:
	m.stuff = "clay"
	HomeKit.turned(m, POT, [[0.0, 0.0], [0.0, 0.15], [0.05, 0.21], [0.20, 0.22], [0.25, 0.19], [0.27, 0.21], [0.28, 0.19], [0.24, 0.17], [0.23, 0.0]], func(_u: float, v: float, _q: Vector3) -> Color: return Color("d98a3c") if v > 0.90 else HomeKit.CORAL, 26)
	for s: float in [-1.0, 1.0]:
		m.tube([POT + Vector3(s * 0.20, 0.17, 0), POT + Vector3(s * 0.28, 0.20, 0), POT + Vector3(s * 0.21, 0.24, 0)], [0.018, 0.02, 0.018], HomeKit.CORAL.darkened(0.1), 6, 6)
	m.stuff = ""


## Its foot is where it goes round, in the pot.
static func spoon(m: MeshKit) -> void:
	m.stuff = "wood"
	m.stick(Vector3(0.05, 0.16, 0), Vector3(0.17, 0.50, -0.08), 0.016, HomeKit.PALE_WOOD, 6)
	m.stuff = ""


static func steam(m: MeshKit) -> void:
	for i in 6:
		m.ball(Vector3(0.04 * sin(i * 1.3), 0.32 + 0.09 * i, 0.03 * cos(i * 2.0)), 0.030 + 0.008 * i, Color("fbf6ec"), 8, 6)


## The first thing laid is a mat in the colour of the place, then a spoon and then a cup. `at` is the middle of the setting.
static func laid(m: MeshKit, n: int, cloth: Color) -> void:
	if n > 0:
		m.stuff = "cloth"
		HomeKit.turned(m, Vector3(0, 0.002, 0), [[0.0, 0.0], [0.0, 0.17], [0.006, 0.17], [0.007, 0.13], [0.007, 0.0]], func(_u: float, v: float, _q: Vector3) -> Color: return cloth if v < 0.72 else HomeKit.CREAM, 22)
	if n > 1:
		m.stuff = "wood"
		m.stick(Vector3(0.20, 0.014, 0.08), Vector3(0.20, 0.014, -0.05), 0.008, HomeKit.PALE_WOOD, 5)
		m.ball(Vector3(0.20, 0.016, -0.08), Vector3(0.022, 0.009, 0.030), HomeKit.PALE_WOOD, 8, 5)
	if n > 2:
		m.stuff = "clay"
		HomeKit.turned(m, Vector3(-0.20, 0, -0.08), [[0.0, 0.0], [0.0, 0.032], [0.085, 0.040], [0.085, 0.034], [0.06, 0.0]], cloth, 14)
	m.stuff = ""


## Strung across the room, over the table.
static func flags(m: MeshKit, cloth: Color) -> void:
	m.stuff = "cloth"
	var turn := [cloth, HomeKit.CREAM, cloth.lightened(0.28), HomeKit.GOLD]
	for i in 15:
		m.box(Vector3(-1.9 + i * 0.27, 2.62 - 0.10 * sin((i + 0.5) / 15.0 * PI), 0.35), Vector3(0.17, 0.20, 0.02), turn[i % 4], Vector3(0, 0, 0.1 * sin(i * 2.0)), 0.01)
	m.stuff = ""


## On the wall across from the window, the oldest first.
static func plates(m: MeshKit, n: int) -> void:
	m.stuff = "clay"
	for i in n:
		m.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(CafeModels.W - 0.06, 1.28 + 0.42 * (i % 2), 0.95 - 0.30 * i))
		HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.10], [0.02, 0.17], [0.03, 0.17], [0.015, 0.09], [0.012, 0.0]], func(_u: float, v: float, _q: Vector3) -> Color: return [HomeKit.CORAL, HomeKit.SEA, HomeKit.GOLD, HomeKit.LEAF, HomeKit.PLUM][(i * 3) % 5] if v < 0.72 else HomeKit.CREAM, 20)
	m.xf = Transform3D()
	m.stuff = ""


## A board on two ropes. The name is written on it by whoever hangs it.
static func board(m: MeshKit, wide: float) -> void:
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * (wide * 0.5 - 0.08), 0.12, 0), Vector3(s * (wide * 0.5 - 0.08), 0.46, 0), 0.008, HomeKit.DARK_WOOD, 5)
	m.box(Vector3.ZERO, Vector3(wide, 0.27, 0.05), HomeKit.DARK_WOOD, Vector3.ZERO, 0.012)
	m.box(Vector3(0, 0, 0.022), Vector3(wide - 0.06, 0.21, 0.02), HomeKit.PALE_WOOD, Vector3.ZERO, 0.008)
	m.stuff = ""

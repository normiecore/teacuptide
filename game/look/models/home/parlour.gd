extends RefCounted
## What a bathroom and a living room were short of. See FurnitureModels for what the constants mean. What hangs is drawn as
## in walls.gd, with its back at BACK.

const Walls := preload("res://look/models/home/walls.gd")
const Indoors := preload("res://look/models/home/indoors.gd")

const BACK := Walls.BACK
const HEIGHT := {"long_sofa": 0.96, "washstand": 1.22, "folding_screen": 1.56, "towel_rail": 1.45, "sofa": 0.96, "low_table": 0.42, "curtains": 2.02}
const SEATS := {"long_sofa": [[Vector3(0, 0.262, 0.13), 0.0, "sit"], [Vector3(-0.86, 0.262, 0.13), 0.0, "sit"], [Vector3(0.86, 0.262, 0.13), 0.0, "sit"]], "sofa": [[Vector3(-0.40, 0.262, 0.13), 0.0, "sit"], [Vector3(0.40, 0.262, 0.13), 0.0, "sit"]]}
const UNDER := {"long_sofa": [1.48, 0.46, 0.80], "washstand": [0.44, 0.34, 0.80], "folding_screen": [0.50, 0.26, 0.75], "towel_rail": [], "sofa": [1.0, 0.46, 0.80], "low_table": [0.48, 0.40, 0.80], "curtains": []}
const TOUCH := {"long_sofa": [Vector3(-0.9, 0.5, 0), Vector3(0.9, 0.5, 0), Vector3(0, 0.45, 0)], "washstand": [Vector3(0, 0.75, 0), Vector3(0, 0.35, 0)], "folding_screen": [Vector3(0, 0.8, 0), Vector3(0, 0.35, 0)],
	"towel_rail": [Vector3(0, 1.10, BACK)], "sofa": [Vector3(-0.45, 0.5, 0), Vector3(0.45, 0.5, 0), Vector3(0, 0.4, 0)],
	"curtains": [Vector3(-0.40, 1.3, BACK), Vector3(0.40, 1.3, BACK), Vector3(0, 1.3, BACK)]}
const PAINT := {"long_sofa": HomeKit.SEA, "washstand": HomeKit.SEA, "folding_screen": HomeKit.SEA, "towel_rail": HomeKit.CORAL, "sofa": HomeKit.SEA, "curtains": HomeKit.CORAL}
const MATTER := {"long_sofa": "cloth", "washstand": "wood", "folding_screen": "wood", "towel_rail": "wood", "sofa": "cloth", "low_table": "wood", "curtains": "cloth"}
const SHELF := {"low_table": [Vector3(-0.24, 0.42, 0.02), Vector3(0.24, 0.42, 0.02), Vector3(0, 0.42, -0.14)]}


static func drawn(thing: Dictionary, sim: Sim) -> String:
	if thing.id == "curtains" and not is_open(thing):
		return "curtains~shut"
	return ObjectModels.shown_as(thing.id, sim.is_on(thing))


static func is_open(thing: Dictionary) -> bool:
	return bool(HomeSet.own(thing, "open", true))


static func make_more() -> void:
	ObjectModels.get_mesh("curtains~shut")


## A bowl let into a small cupboard, with a jug beside it and a round tin mirror.
static func _washstand(m: MeshKit) -> void:
	var wood := HomeKit.PALE_WOOD
	m.part(1, "post")
	m.stuff = "wood"
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.23, 0.23]:
			m.tube([Vector3(x, 0, z), Vector3(x, 0.10, z), Vector3(x, 0.66, z)], [0.028, 0.040, 0.034], wood, 7, 3)
	m.part(2, "lay")
	m.box(Vector3(0, 0.43, 0), Vector3(0.72, 0.36, 0.46), PAINT.washstand, Vector3.ZERO, 0.004)
	for x: float in [-0.17, 0.17]:
		m.box(Vector3(x, 0.43, 0.235), Vector3(0.30, 0.29, 0.02), PAINT.washstand.lightened(0.12), Vector3.ZERO, 0.002)
	m.box(Vector3(0, 0.15, 0), Vector3(0.70, 0.03, 0.44), wood, Vector3.ZERO, 0.003)
	m.box(Vector3(0, 0.67, 0), Vector3(0.86, 0.06, 0.58), wood.lightened(0.10), Vector3.ZERO, 0.004)
	m.stuff = ""
	for x: float in [-0.05, 0.05]:
		m.ball(Vector3(x, 0.45, 0.255), 0.020, HomeKit.BRASS, 7, 5)
	m.part(3, "set")
	HomeKit.turned(m, Vector3(-0.10, 0.70, 0.04), [[0.0, 0.10], [0.03, 0.13], [0.11, 0.235], [0.135, 0.25], [0.13, 0.225], [0.05, 0.13], [0.045, 0.0]], HomeKit.CREAM, 20)
	m.surf(18, 1, func(u: float, v: float) -> Vector3: return Vector3(-0.10 + cos(u * TAU) * 0.20 * (1.0 - v), 0.802, 0.04 + sin(u * TAU) * 0.20 * (1.0 - v)), Color("8fd0d6"), true)
	HomeKit.turned(m, Vector3(0.28, 0.70, 0.02), [[0.0, 0.06], [0.03, 0.085], [0.12, 0.09], [0.20, 0.05], [0.25, 0.062], [0.24, 0.045], [0.18, 0.0]], HomeKit.CREAM, 14)
	m.tube([Vector3(0.36, 0.89, 0.02), Vector3(0.42, 0.86, 0.02), Vector3(0.41, 0.78, 0.02), Vector3(0.365, 0.76, 0.02)], [0.014, 0.014, 0.014, 0.012], HomeKit.CREAM, 6, 6)
	m.part(4, "hang")
	m.tube([Vector3(0, 0.70, -0.24), Vector3(0, 0.84, -0.24)], [0.020, 0.018], HomeKit.BRASS, 6, 1)
	m.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.02, -0.25))
	HomeKit.turned(m, Vector3.ZERO, [[0.0, 0.0], [0.0, 0.19], [0.03, 0.20], [0.045, 0.175], [0.030, 0.165]], HomeKit.BRASS, 22)
	HomeKit.turned(m, Vector3.ZERO, [[0.030, 0.170], [0.033, 0.0]], Color("dbe9ea"), 22)
	m.xf = Transform3D.IDENTITY


## Three leaves, the outer two turned a little to the front so that it stands.
static func _folding_screen(m: MeshKit) -> void:
	for i in 3:
		m.part(1 + i, "post")
		var bend: float = [0.62, 0.0, -0.62][i]
		var hinge: float = [-0.17, 0.0, 0.17][i]
		m.xf = Transform3D(Basis(Vector3.UP, bend), Vector3(hinge, 0, -0.10)) * Transform3D(Basis(), Vector3([-0.17, 0.0, 0.17][i], 0, 0))
		var tall: float = [1.42, 1.52, 1.42][i]
		m.stuff = "wood"
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * 0.158, tall * 0.5, 0), Vector3(0.032, tall, 0.045), HomeKit.DARK_WOOD, Vector3.ZERO, 0.002)
		for y: float in [0.14, 0.62, tall - 0.03]:
			m.box(Vector3(0, y, 0), Vector3(0.30, 0.045, 0.040), HomeKit.DARK_WOOD, Vector3.ZERO, 0.002)
		m.stuff = "cloth"
		m.box(Vector3(0, (0.62 + tall) * 0.5, 0), Vector3(0.29, tall - 0.68, 0.014), HomeKit.CANVAS, Vector3.ZERO, 0.0)
		m.box(Vector3(0, 0.38, 0), Vector3(0.29, 0.44, 0.014), PAINT.folding_screen, Vector3.ZERO, 0.0)
		m.stuff = ""
		for k in 3:  # Reeds, painted on both sides.
			var x := -0.08 + k * 0.08
			var high := 0.40 + 0.10 * ((k + i) % 3)
			for z: float in [-0.012, 0.012]:
				m.tube([Vector3(x, 0.66, z), Vector3(x + 0.012, 0.66 + high * 0.6, z), Vector3(x + 0.03 * (k - 1), 0.66 + high, z)], [0.006, 0.005, 0.004], HomeKit.LEAF, 4, 3)
				m.ball(Vector3(x + 0.03 * (k - 1), 0.70 + high, z), Vector3(0.014, 0.050, 0.010), HomeKit.DARK_WOOD, 6, 4)
	m.xf = Transform3D.IDENTITY


static func _towel_rail(m: MeshKit) -> void:
	m.part(1, "hang")
	for x: float in [-0.32, 0.32]:
		m.ball(Vector3(x, 1.36, BACK + 0.02), Vector3(0.05, 0.05, 0.022), HomeKit.BRASS, 8, 5)
		m.tube([Vector3(x, 1.36, BACK + 0.02), Vector3(x, 1.36, BACK + 0.11)], [0.016, 0.018], HomeKit.BRASS, 6, 1)
	m.tube([Vector3(-0.38, 1.36, BACK + 0.11), Vector3(0.38, 1.36, BACK + 0.11)], [0.020, 0.020], HomeKit.PALE_WOOD, 7, 1)
	m.part(2, "drape")
	m.stuff = "cloth"
	for front: bool in [true, false]:
		var low := 0.78 if front else 0.92
		m.box(Vector3(-0.02, (1.38 + low) * 0.5, BACK + (0.142 if front else 0.080)), Vector3(0.46, 1.38 - low, 0.024), PAINT.towel_rail, Vector3.ZERO, 0.004)
	m.box(Vector3(-0.02, 1.385, BACK + 0.11), Vector3(0.46, 0.026, 0.085), PAINT.towel_rail, Vector3.ZERO, 0.002)
	for y: float in [0.86, 0.92]:
		m.box(Vector3(-0.02, y, BACK + 0.150), Vector3(0.462, 0.026, 0.014), HomeKit.CREAM, Vector3.ZERO, 0.0)
	m.stuff = ""


## The armchair's wider sister: a low back that runs round into the arms, and two cushions.
static func _sofa(m: MeshKit) -> void:
	_seat_for(m, 0.93, [-0.36, 0.36], [0.0])


static func _long_sofa(m: MeshKit) -> void:
	_seat_for(m, 1.42, [-0.82, 0.0, 0.82], [-0.41, 0.41])


## A sofa that is twice `half` long, with a seat at each of `seats` and a small cushion at each of `between`.
static func _seat_for(m: MeshKit, half: float, seats: Array, between: Array) -> void:
	var cloth: Color = PAINT.sofa
	m.part(1, "post")
	for x: float in [0.15 - half, half - 0.15]:
		for z: float in [-0.26, 0.28]:
			m.tube([Vector3(x, 0.0, z), Vector3(x * 0.98, 0.13, z * 0.95)], [0.030, 0.045], HomeKit.DARK_WOOD, 8, 2)
	m.stuff = "cloth"
	m.part(2, "shape")
	Indoors._loaf(m, Vector3(0, 0.11, 0.01), Vector3(half * 2.0, 0.22, 0.84), cloth.darkened(0.10), 9.0, 28 if half < 1.0 else 22, 7)
	m.part(3, "shape")
	Indoors._loaf(m, Vector3(0, 0.24, -0.30), Vector3(half * 2.0 - 0.06, 0.70, 0.24), cloth, 7.0, 28 if half < 1.0 else 22, 9)
	for s: float in [-1.0, 1.0]:
		Indoors._loaf(m, Vector3(s * (half - 0.10), 0.24, 0.02), Vector3(0.22, 0.38, 0.82), cloth.lightened(0.04), 5.0, 18 if half < 1.0 else 16, 8)
	m.stuff = ""
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * (half - 0.10), 0.45, 0.425), Vector3(0.028, 0.028, 0.014), HomeKit.GOLD, 8, 5)
	m.part(4, "hang")
	for x: float in seats:
		HomeKit.cushion(m, Vector3(x, 0.315, 0.08), Vector3(minf(0.80, (half - 0.21) * 2.0 / seats.size() - 0.02), 0.13, 0.66), HomeKit.CREAM, HomeKit.GOLD, 0.0, 20 if half < 1.0 else 16)
	for x: float in between:  # Between those who sit there.
		HomeKit.cushion(m, Vector3(x, 0.48, -0.12), Vector3(0.26, 0.26, 0.12), HomeKit.CORAL, HomeKit.CREAM, 0.0, 20 if half < 1.0 else 14)
	for x: float in [-half * 0.484, 0.0, half * 0.484]:
		m.ball(Vector3(x, 0.74, -0.178), Vector3(0.022, 0.022, 0.014), HomeKit.GOLD, 7, 5)


## A slice of a big log on three short legs.
static func _low_table(m: MeshKit) -> void:
	m.part(1, "post")
	m.stuff = "wood"
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.tube([Vector3(cos(a) * 0.32, 0, sin(a) * 0.26), Vector3(cos(a) * 0.24, 0.35, sin(a) * 0.20)], [0.030, 0.045], HomeKit.DARK_WOOD, 7, 2)
	m.part(2, "lay")
	var cut := Color("dcc096")
	m.surf(30, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 1.0 + 0.045 * sin(a * 3.0 + 0.6) + 0.02 * sin(a * 7.0)
		if v < 0.4:
			return Vector3(cos(a) * 0.46 * r, 0.33 + 0.08 * v / 0.4, sin(a) * 0.38 * r)
		var k := 1.0 - (v - 0.4) / 0.6
		return Vector3(cos(a) * 0.46 * r * k, 0.418, sin(a) * 0.38 * r * k),
		func(_u: float, v: float, p: Vector3) -> Color:
			if v < 0.38:
				return m.vary(Color("7f624c"), 0.03)
			return cut.lerp(Color("b98f5c"), 0.45 * (0.5 + 0.5 * sin(Vector2(p.x - 0.03, p.z * 1.2).length() * 60.0))), true)
	m.stuff = ""


static func _curtains(m: MeshKit) -> void:
	_curtain(m, 0.17)


static func _curtains_shut(m: MeshKit) -> void:
	_curtain(m, 0.485)


## Two of them on a stick, each `wide`, in folds.
static func _curtain(m: MeshKit, wide: float) -> void:
	var cloth: Color = PAINT.curtains
	m.part(1, "hang")
	m.tube([Vector3(-0.47, 1.97, BACK + 0.08), Vector3(0.47, 1.97, BACK + 0.08)], [0.018, 0.018], HomeKit.PALE_WOOD, 7, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.47, 1.97, BACK + 0.08), 0.030, HomeKit.BRASS, 8, 5)
	m.part(2, "drape")
	m.stuff = "cloth"
	for s: float in [-1.0, 1.0]:
		var tied := wide < 0.3
		m.surf(26, 14, func(u: float, v: float) -> Vector3:
			var x0 := -0.475 if s < 0.0 else 0.475 - wide
			var waist := 1.0 - (0.42 * exp(-pow((v - 0.60) * 5.0, 2.0)) if tied else 0.0)
			var x := x0 + wide * (u if tied else u)
			if tied:
				x = s * 0.475 - s * wide * waist * (1.0 - u if s > 0.0 else u)
			return Vector3(x, lerpf(1.98, 0.66, v), BACK + 0.085 + 0.024 * sin(u * TAU * 4.0) * (0.6 + 0.4 * v)),
			func(u: float, v: float, _p: Vector3) -> Color:
				if v > 0.93:
					return HomeKit.CREAM
				return cloth.lightened(0.07 * sin(u * TAU * 4.0)), false, true)
		if tied:
			m.tube([Vector3(s * 0.475, 1.19, BACK + 0.12), Vector3(s * 0.42, 1.18, BACK + 0.125), Vector3(s * 0.37, 1.19, BACK + 0.12)], [0.018, 0.020, 0.018], HomeKit.GOLD, 6, 3)
	m.stuff = ""

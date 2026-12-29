class_name FolkThings
extends RefCounted
## What the people met ashore carry about with them. Each is drawn round the point it is placed by, as FolkPerson places it.

const SCARF := [Color("f0b440"), Color("fbf1da"), Color("d9573f"), Color("fbf1da")]


## Flat and round, with two loaves looking out from under a checked cloth.
static func basket(m: MeshKit) -> void:
	m.usual = "wicker"
	var straw := Color("c08a4c")
	var side := [[0.0, -0.066], [0.145, -0.066], [0.182, -0.030], [0.194, 0.014], [0.200, 0.046], [0.182, 0.054], [0.150, 0.030]]
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var at: Array = side[roundi(v * 6.0)]
		return Vector3(cos(u * TAU) * at[0], at[1], sin(u * TAU) * at[0]),
		func(u: float, v: float, _p: Vector3) -> Color: return straw.darkened(0.22) if (roundi(u * 18.0) + roundi(v * 6.0)) % 2 and v < 0.7 else straw.lightened(0.06), true)
	m.ball(Vector3(0.0, 0.046, -0.014), Vector3(0.172, 0.066, 0.162), func(u: float, v: float, _p: Vector3) -> Color:
		return Color("5f93b4") if roundi(u * 16.0) % 4 == 0 or roundi(v * 6.0) == 2 else Color("fbf6ea"), 16, 5)
	m.ball(Vector3(0.075, 0.066, 0.115), Vector3(0.072, 0.052, 0.056), Color("c9823e"), 8, 5)
	m.ball(Vector3(-0.040, 0.066, 0.132), Vector3(0.066, 0.050, 0.050), Color("d9984e"), 8, 5)


## A small drawing board with a map begun on it.
static func board(m: MeshKit) -> void:
	m.usual = "wood"
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.165, 0.013, 0.125), Color("a9723f"), Vector3.ZERO, 0.25, 12, 5)
	FolkClothes.block(m, Vector3(0.008, 0.014, 0.004), Vector3(0.138, 0.006, 0.102), Color("fbf3dc"), Vector3.ZERO, 0.22, 12, 3)
	m.tube([Vector3(-0.09, 0.022, -0.04), Vector3(-0.03, 0.022, 0.02), Vector3(0.03, 0.022, -0.02), Vector3(0.10, 0.022, 0.045)], [0.006, 0.007, 0.007, 0.006], Color("3f7f96"), 4, 5)
	m.ball(Vector3(0.055, 0.021, -0.050), Vector3(0.024, 0.008, 0.020), Color("c9543f"), 6, 3)
	m.ball(Vector3(0, 0.022, -0.112), Vector3(0.045, 0.012, 0.012), Color("e2bc62"), 6, 4)


## Points along +z.
static func pencil(m: MeshKit) -> void:
	m.usual = "smooth"
	m.tube([Vector3(0, 0, -0.095), Vector3(0, 0, 0.080)], [0.0165, 0.0165], Color("f0b93f"), 6, 1)
	m.tube([Vector3(0, 0, 0.078), Vector3(0, 0, 0.122)], [0.0165, 0.004], Color("3d3238"), 6, 1)
	m.ball(Vector3(0, 0, -0.100), 0.020, Color("d9573f"), 6, 4)


static func stripe(along: float) -> Color:
	return SCARF[posmod(floori(along), 4)]


## One end of the long scarf: twice round the neck, and down the front on the side `s`. The stripes are as wide on both.
static func scarf(m: MeshKit, outline: Array, deep: float, s: float, wide: float, low: float) -> void:
	for k in 2:
		m.surf(24, 5, func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var fat := 0.050
			return Vector3(cos(u * TAU) * (wide + 0.012 * k + fat * cos(a)), 0.930 + 0.070 * k + 0.018 * sin(u * TAU * (1.0 if k else -1.0) + 0.6) + fat * sin(a), 0.020 + sin(u * TAU) * (wide * 0.88 + 0.012 * k + fat * cos(a))),
			func(u: float, _v: float, _p: Vector3) -> Color: return stripe(u * 12.0 + k * 2.0 + 0.5), true)
	var long := 0.93 - low
	m.surf(4, 18, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var at := FolkClothes.on(outline, deep, PI * 0.5 - s * (0.36 + 0.10 * v), lerpf(0.93, low, v), 0.004 + 0.050 * pow(1.0 - pow(absf(x), 4.0), 0.5))
		return at + Vector3(x * 0.066, 0, 0), func(_u: float, v: float, _p: Vector3) -> Color: return stripe(v * long / 0.062))
	for i in 4:
		var end := FolkClothes.on(outline, deep, PI * 0.5 - s * 0.46, low, 0.034) + Vector3((i - 1.5) * 0.034, 0, 0)
		m.tube([end + Vector3(0, 0.02, 0), end - Vector3(0, 0.050, -0.006)], [0.013, 0.015], SCARF[0], 5, 1)


## The letter bag, by the middle of its body, with post looking out from under the flap.
static func bag(m: MeshKit) -> void:
	m.usual = "skin"
	var leather := Color("b87437")
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.080, 0.140, 0.185), leather, Vector3.ZERO, 0.42, 10, 5)
	FolkClothes.block(m, Vector3(-0.016, 0.055, 0.0), Vector3(0.082, 0.098, 0.196), leather.darkened(0.22), Vector3.ZERO, 0.42, 10, 5)
	FolkClothes.block(m, Vector3(0.0, 0.150, -0.070), Vector3(0.012, 0.068, 0.090), Color("fbf6ea"), Vector3(0.22, 0, 0.05), 0.25, 8, 4)
	FolkClothes.block(m, Vector3(0.028, 0.140, 0.050), Vector3(0.012, 0.062, 0.085), Color("bcd6e6"), Vector3(-0.18, 0, -0.06), 0.25, 8, 4)
	m.ball(Vector3(-0.098, -0.010, 0.0), Vector3(0.016, 0.030, 0.030), Color("e2bc62"), 7, 4)


## A bundle of letters, standing up in a hand.
static func letters(m: MeshKit) -> void:
	m.usual = "smooth"
	for i in 3:
		FolkClothes.block(m, Vector3(0.012 * (i - 1), 0.068 - 0.014 * i, -0.024 + 0.024 * i), Vector3(0.105, 0.072, 0.012), [Color("bcd6e6"), Color("f6d9c4"), Color("fbf6ea")][i], Vector3(0, 0, 0.10 * (1 - i)), 0.22, 10, 4)
	m.ball(Vector3(0.075, 0.075, 0.036), Vector3(0.020, 0.023, 0.007), Color("d9573f"), 6, 3)


## A plant in a clay pot, by the middle of the pot. It leans to one side, which is why it has to be turned.
static func pot(m: MeshKit) -> void:
	m.usual = "clay"
	var clay := Color("cf6f45")
	var side := [[0.0, -0.105], [0.082, -0.105], [0.112, 0.040], [0.132, 0.046], [0.134, 0.092], [0.112, 0.096], [0.0, 0.074]]
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var at: Array = side[roundi(v * 6.0)]
		return Vector3(cos(u * TAU) * at[0], at[1], sin(u * TAU) * at[0]), func(_u: float, v: float, _p: Vector3) -> Color: return Color("5a4034") if v > 0.95 else clay, true)
	for i in 7:
		var a := i * TAU / 6.0 + 0.3
		var up := 0.95 if i < 6 else 1.5
		var out := Vector3(cos(a), up, sin(a) * 0.9) if i < 6 else Vector3(0.15, 1, 0.1)
		out = out.normalized()
		var side_ := out.cross(Vector3.UP).normalized()
		m.xf = Transform3D(Basis(side_, out, side_.cross(out)), Vector3(0.012, 0.085, 0) + out * (0.105 if i < 6 else 0.14))
		m.ball(Vector3.ZERO, Vector3(0.058, 0.120, 0.022), Color("4f9a4a") if i % 2 else Color("7fbf58"), 6, 4)
	m.xf = Transform3D.IDENTITY
	for i in 5:
		var a := i * TAU / 5.0
		m.ball(Vector3(0.075 + cos(a) * 0.044, 0.330 + sin(a) * 0.044, 0.062), Vector3(0.034, 0.034, 0.018), Color("f0799a"), 6, 3)
	m.ball(Vector3(0.075, 0.330, 0.072), 0.024, Color("f6d36b"), 6, 4)


## A boat folded from a sheet of paper, bow to the side.
static func boat(m: MeshKit) -> void:
	m.usual = "wood"
	var paper := Color("fdf9ee")
	m.surf(12, 5, func(u: float, v: float) -> Vector3:
		var x := cos(u * TAU)
		var full := sqrt(maxf(0.0, 1.0 - pow(absf(x), 1.7)))
		var k := sin(v * PI * 0.5)
		return Vector3(x * lerpf(0.095, 0.175, k), lerpf(-0.050, 0.030 + 0.040 * x * x, v), signf(sin(u * TAU)) * full * lerpf(0.030, 0.072, k)),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("4f86b8") if v > 0.9 else paper, true)
	m.surf(10, 4, func(u: float, v: float) -> Vector3:
		var x := cos(u * TAU)
		return Vector3(x * 0.105 * (1.0 - v * 0.96), 0.005 + 0.170 * v, signf(sin(u * TAU)) * pow(absf(sin(u * TAU)), 0.6) * 0.036 * (1.0 - v * 0.8)), paper.darkened(0.04), true)
	FolkClothes.block(m, Vector3(0.038, 0.182, 0.0), Vector3(0.040, 0.022, 0.009), Color("e0503c"), Vector3(0, 0, -0.10), 0.5, 8, 4)


## A deck chair folded flat, long side along z.
static func deck_chair(m: MeshKit) -> void:
	var wood := Color("c98f52")
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0, s * 0.125, -0.430), Vector3(0, s * 0.125, 0.430)], [0.026, 0.026], wood, 6, 1)
	for z: float in [-0.385, 0.385]:
		m.tube([Vector3(0, -0.125, z), Vector3(0, 0.125, z)], [0.022, 0.022], wood.darkened(0.12), 6, 1)
	m.surf(8, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var x := cos(a)
		return Vector3(0.026 * signf(sin(a)) * pow(absf(sin(a)), 0.5) + 0.004 * sin(v * 9.0), x * 0.098, lerpf(-0.370, 0.370, v)),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("e4574a") if roundi(v * 12.0) % 2 else Color("fbf6ea"), true)


## Dark glasses in a white frame, by the point between the eyes.
static func dark_glasses(m: MeshKit) -> void:
	m.usual = "smooth"
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.108, 0.0, -0.012), Vector3(0.096, 0.076, 0.026), Color("fbf6ea"), 11, 5)
		m.ball(Vector3(s * 0.108, -0.002, 0.002), Vector3(0.078, 0.060, 0.026), Color("252033"), 11, 5)
		m.tube([Vector3(s * 0.190, 0.012, -0.030), Vector3(s * 0.285, 0.008, -0.150), Vector3(s * 0.325, -0.012, -0.270)], [0.013, 0.012, 0.010], Color("fbf6ea"), 5, 3)
	m.tube([Vector3(-0.030, 0.012, 0.004), Vector3(0.030, 0.012, 0.004)], [0.013, 0.013], Color("fbf6ea"), 5, 1)


## Thin round glasses, somewhat bent, by the middle of the head at the height of the eyes.
static func round_glasses(m: MeshKit) -> void:
	var brass := Color("e2bc62")
	for s: float in [-1.0, 1.0]:
		m.tube(range(9).map(func(i: int) -> Vector3:
			var a := i * TAU / 8.0
			return Vector3(s * 0.115 + cos(a) * 0.080, sin(a) * 0.080, 0.318 - 0.03 * absf(cos(a) * s + 0.4))), range(9).map(func(_i: int) -> float: return 0.0125), brass, 4, 14)
		m.tube([Vector3(s * 0.193, 0.010, 0.287), Vector3(s * 0.285, 0.005, 0.15), Vector3(s * 0.318, -0.015, 0.02)], [0.010, 0.010, 0.010], brass, 4, 3)
	m.tube([Vector3(-0.037, 0.010, 0.305), Vector3(0, 0.022, 0.312), Vector3(0.037, 0.010, 0.305)], [0.010, 0.010, 0.010], brass, 4, 2)


## A mug from an office, with room for a name on it. By its middle, with the handle to the left of whoever holds it.
static func mug(m: MeshKit) -> void:
	m.usual = "clay"
	var blue := Color("3f8fa8")
	var cream := Color("fbf1da")
	m.surf(14, 5, func(u: float, v: float) -> Vector3:
		var at: Array = [[0.0, -0.070], [0.062, -0.070], [0.068, 0.0], [0.070, 0.070], [0.058, 0.070], [0.0, 0.048]][roundi(v * 5.0)]
		return Vector3(cos(u * TAU) * at[0], at[1], -sin(u * TAU) * at[0]), blue, true)
	m.ball(Vector3(0, 0.050, 0), Vector3(0.056, 0.006, 0.056), Color("6b4028"), 10, 3)
	m.ball(Vector3(0, 0.002, 0.060), Vector3(0.044, 0.026, 0.012), cream, 8, 4)
	m.tube([Vector3(-0.064, 0.040, 0), Vector3(-0.112, 0.030, 0), Vector3(-0.112, -0.030, 0), Vector3(-0.064, -0.040, 0)], [0.013, 0.014, 0.014, 0.013], blue, 6, 7)


## A lantern hanging from its handle, which glows after dark.
static func lantern(m: MeshKit) -> void:
	m.usual = "brass"
	var brass := Color("d9a441")
	m.tube([Vector3(-0.066, -0.130, 0), Vector3(-0.058, -0.045, 0), Vector3(0, -0.006, 0), Vector3(0.058, -0.045, 0), Vector3(0.066, -0.130, 0)], [0.010, 0.010, 0.011, 0.010, 0.010], brass, 5, 7)
	m.ball(Vector3(0, -0.118, 0), Vector3(0.074, 0.044, 0.074), brass, 10, 5)
	m.ball(Vector3(0, -0.068, 0), Vector3(0.026, 0.022, 0.026), brass.darkened(0.1), 6, 4)
	m.glow = 1.0
	m.ball(Vector3(0, -0.205, 0), Vector3(0.076, 0.086, 0.076), Color("ffe08a"), 11, 7)
	m.glow = 0.0
	m.tube([Vector3(0, -0.275, 0), Vector3(0, -0.312, 0)], [0.076, 0.088], brass, 10, 1)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.tube([Vector3(cos(a) * 0.066, -0.130, sin(a) * 0.066), Vector3(cos(a) * 0.084, -0.205, sin(a) * 0.084), Vector3(cos(a) * 0.076, -0.280, sin(a) * 0.076)], [0.009, 0.009, 0.009], brass, 4, 3)


## A notebook, open.
static func book(m: MeshKit) -> void:
	m.usual = "cloth"
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.150, 0.014, 0.105), Color("8c4f42"), Vector3.ZERO, 0.25, 12, 4)
	for s: float in [-1.0, 1.0]:
		FolkClothes.block(m, Vector3(s * 0.070, 0.014, 0), Vector3(0.068, 0.013, 0.094), Color("fbf3dc"), Vector3(0, 0, s * -0.05), 0.30, 10, 4)
		for i in 2:
			m.tube([Vector3(s * 0.070 - 0.040, 0.030, -0.035 + i * 0.050), Vector3(s * 0.070 + 0.036, 0.030, -0.035 + i * 0.050)], [0.006, 0.006], Color("7f8a98"), 4, 1)


## Washing, hanging from two hands. Drawn opened out.
static func sheet(m: MeshKit) -> void:
	m.surf(12, 7, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var thick := 0.020 * pow(sin(v * PI), 0.3)
		return Vector3(cos(a) * 0.340, 0.030 - 0.440 * v - 0.030 * sin(u * TAU * 0.5) * (1.0 - v), signf(sin(a)) * pow(absf(sin(a)), 0.4) * thick + 0.022 * sin(cos(a) * 5.0) * v),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("5f93b4") if roundi(v * 7.0) in [5] else Color("fdf9ee"), true)


## A ring with nine keys hanging from it, no two alike.
static func keys(m: MeshKit) -> void:
	m.usual = "smooth"
	var iron := Color("6c6a70")
	m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.062, sin(i * TAU / 12.0) * 0.062 - 0.030, 0)), range(13).map(func(_i: int) -> float: return 0.0085), iron, 5, 14)
	for i in 9:
		var a := (i - 4) / 4.0
		var from := Vector3(a * 0.050, -0.030 - sqrt(maxf(0.0, 1.0 - a * a * 0.65)) * 0.062, (i % 3 - 1) * 0.012)
		var to := from + Vector3(a * 0.045, -0.115 - 0.022 * float((i * 5) % 3), (i % 3 - 1) * 0.010)
		var c: Color = [Color("e2bc62"), iron.lightened(0.15), Color("b5744a")][i % 3]
		m.ball(from, Vector3(0.022, 0.022, 0.009), c, 7, 4)
		m.tube([from, to], [0.0085, 0.0075], c, 5, 1)
		m.ball(to + Vector3(0.014, 0.012, 0), Vector3(0.018, 0.012, 0.006), c, 5, 3)


## One roof slate, split at the edges, with its two nail holes.
static func slate(m: MeshKit) -> void:
	m.usual = "rock"
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.150, 0.013, 0.215), Color("5d7283"), Vector3.ZERO, 0.12, 12, 4)
	FolkClothes.block(m, Vector3(0.006, 0.012, 0.008), Vector3(0.132, 0.006, 0.190), Color("6f8595"), Vector3(0, 0.03, 0), 0.12, 12, 3)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.055, 0.019, -0.160), Vector3(0.011, 0.004, 0.011), Color("2f3a44"), 6, 3)


## A few sheets of music in a worn cover.
static func music(m: MeshKit) -> void:
	m.usual = "cloth"
	FolkClothes.block(m, Vector3.ZERO, Vector3(0.150, 0.014, 0.200), Color("37707a"), Vector3.ZERO, 0.10, 12, 4)
	FolkClothes.block(m, Vector3(0.012, 0.014, 0.004), Vector3(0.140, 0.008, 0.188), Color("fbf3dc"), Vector3(0, 0.05, 0), 0.10, 12, 3)
	for i in 5:
		m.box(Vector3(0.012, 0.023, -0.120 + i * 0.058), Vector3(0.210, 0.003, 0.007), Color("4b4350"), Vector3(0, 0.05, 0), 0.0)
		m.ball(Vector3(-0.070 + 0.042 * ((i * 3) % 5), 0.024, -0.108 + i * 0.058), Vector3(0.011, 0.004, 0.009), Color("2c2530"), 5, 3)

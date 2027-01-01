extends RefCounted
## A spoonbill: a white wader that carries a long flat spoon before it and sweeps the shallows with it. The royal one has a
## black bill, a black face and black legs. The yellow-billed one is straw-coloured in all three, with a thin black line.

const KINDS := [
	{"id": "crested", "name": "Royal, crested", "big": 1.0, "bill": "2f2b31", "ridge": "56505a", "face": "2b2830", "legs": "322e35", "breast": "e2d0a4", "wash": 0.85, "eye": "9c4236"},
	{"id": "yellow", "name": "Yellow-billed", "big": 1.10, "bill": "cdb478", "ridge": "a68f62", "face": "d3c794", "legs": "aa9a6c", "breast": "f4efe4", "wash": 0.0, "eye": "eee2b0"},
	{"id": "plain", "name": "Royal, plain", "big": 0.95, "bill": "38343a", "ridge": "443f46", "face": "302d34", "legs": "3a363c", "breast": "f4efe4", "wash": 0.0, "eye": "7a3a2c"},
]
const ABOUT := {"size": 0.80, "coat": "feather", "speed": 0.35, "gait": "strut", "stride": 0.30, "flap": {"rate": 2.7, "high": 0.5, "low": 0.42, "glide": 0.25}, "perch": true, "reach": 0.7}
const Y := 0.330  ## The middle of its body.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var yellow: bool = k.id == "yellow"
	var crested: bool = k.id == "crested"
	var white := Color("f4efe4")
	var breast := Color(k.breast)
	var wash: float = k.wash
	var face := Color(k.face)
	var bill := Color(k.bill)
	var ridge := Color(k.ridge)
	var legs := Color(k.legs)
	var shade := white.lerp(Color("cfc8ba"), 0.6)
	var m := a.kit
	const CALM := -2.51  # Without the clay specks, which look like dirt on a white bird.
	m.glow = CALM
	a.joint("body", Vector3(0, Y, 0))
	a.loft([Vector3(0, Y - 0.010, -0.170), Vector3(0, Y + 0.012, -0.085), Vector3(0, Y + 0.040, 0.025), Vector3(0, Y + 0.080, 0.100)],
			[Vector2(0.032, 0.026), Vector3(0.076, 0.060, 0.066), Vector3(0.094, 0.078, 0.090), Vector2(0.064, 0.066)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return white.lerp(shade, smoothstep(-0.2, -1.0, up) * 0.6).lerp(breast, wash * smoothstep(0.25, -0.35, up) * smoothstep(0.025, 0.085, p.z)), 12, 8)
	# A shorter, thicker neck than a heron's, and no kink.
	var neck := [Vector3(0, Y + 0.095, 0.105), Vector3(0, Y + 0.230, 0.152), Vector3(0, Y + 0.335, 0.116), Vector3(0, Y + 0.412, 0.128)]
	var top: Vector3 = neck[3]
	a.bend("neck", neck, "body")
	a.loft([Vector3(0, Y + 0.055, 0.055)] + neck + [top + Vector3(0, 0.016, 0.018)], [0.070, 0.058, 0.038, 0.032, 0.031, 0.028],
			func(u: float, v: float, _p: Vector3) -> Color: return white.lerp(breast, wash * smoothstep(0.15, -0.35, Figure.up_of(u)) * smoothstep(0.52, 0.34, v)), 9, 12)
	# The bare face runs back to just behind the eye, and up over the forehead.
	a.joint("head", top + Vector3(0, 0.004, 0.0), "neck_3")
	m.glow = Figure.FACE
	a.loft([top + Vector3(0, 0.018, -0.020), top + Vector3(0, 0.022, 0.020), top + Vector3(0, 0.004, 0.056)],
			[Vector2(0.0275, 0.0265), Vector3(0.0350, 0.0310, 0.0300), Vector3(0.0215, 0.0180, 0.0170)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var z := p.z - top.z
				var edge := (0.018 if not yellow else 0.022) + 0.012 * smoothstep(0.35, 0.9, up) - 0.004 * smoothstep(-0.3, -0.9, up)
				var c := white.lerp(face, smoothstep(edge, edge + 0.005, z))
				if crested:
					c = c.lerp(Color("b5423a"), smoothstep(0.93, 0.98, up) * smoothstep(edge + 0.002, edge + 0.006, z))
				return c, 12, 9)
	if yellow:  # The black line round the bare face.
		a.sheet(18, 1, func(u: float, v: float) -> Vector3:
			var up := Figure.up_of(u)
			var z := 0.0215 + 0.012 * smoothstep(0.35, 0.9, up) - 0.004 * smoothstep(-0.3, -0.9, up) + 0.0042 * v
			var f := pow(clampf((z - 0.020) / 0.036, 0.0, 1.0), 1.4)
			return top + Vector3(sin(u * TAU) * lerpf(0.0362, 0.0225, f), 0.0215 - 0.018 * f + up * lerpf(0.0318, 0.0190, f), z), Color("2a262c"))
	if crested:  # A yellow patch over each eye.
		for s: float in [-1.0, 1.0]:
			m.ball(top + Vector3(0.0200 * s, 0.0438, 0.0290), Vector3(0.0080, 0.0050, 0.0100), Color("d8b860"), 6, 4)
	# The bill: a flat strap that spreads into a spoon, in two halves.
	var way := Vector3(0, -0.60, 0.80)
	var from := top + Vector3(0, 0.004, 0.050)
	var path := [from, from + way * 0.050, from + way * 0.110, from + way * 0.155, from + way * 0.188]
	var wide := [0.0190, 0.0125, 0.0120, 0.0235, 0.0170] if not yellow else [0.0185, 0.0115, 0.0105, 0.0190, 0.0140]
	var half := func(high: float, deep: float) -> Array:
		return range(5).map(func(i: int) -> Vector3: return Vector3(wide[i], maxf(high * [1.0, 0.62, 0.36, 0.28, 0.24][i], 0.0015), maxf(deep * [1.0, 0.62, 0.36, 0.28, 0.24][i], 0.0015)))
	a.loft(path, half.call(0.0150, 0.0030), func(u: float, v: float, _p: Vector3) -> Color:
		var bars := smoothstep(0.1, 0.8, sin(v * 62.0)) * smoothstep(0.72, 0.5, v)  # Fine wrinkles across the upper half.
		return bill.lerp(ridge, 0.7 * bars * smoothstep(0.1, 0.5, Figure.up_of(u))).lerp(ridge, 0.55 * smoothstep(0.82, 0.95, v)), 8, 10)
	a.joint("jaw", from + Vector3(0, -0.006, -0.014), "head")
	a.loft(path.map(func(p: Vector3) -> Vector3: return p + Vector3(0, -0.0045, -0.0034)), half.call(0.0020, 0.0120), bill.lerp(ridge, 0.25), 6, 6)
	m.glow = CALM
	a.on("head")
	a.eyes(top + Vector3(0.0262, 0.0300, 0.0290), 0.0100, Color(k.eye), Vector3(0.88, 0.10, 0.42), 0.58)
	if crested:  # A mop of long plumes from the nape, on a joint of its own so that they can stand up.
		a.joint("crest", top + Vector3(0, 0.038, -0.012), "head")
		for i in 11:
			var x := (i - 5) / 5.0
			var under := i % 2
			var long := 0.128 - 0.040 * x * x - 0.022 * under
			var root := top + Vector3(0.021 * x, 0.040 - 0.012 * x * x - 0.007 * under, -0.010)
			a.sheet(2, 4, func(u: float, v: float) -> Vector3:
				var w := (u * 2.0 - 1.0) * 0.0150 * sqrt(maxf(1.0 - v, 0.0)) * (0.7 + v)
				return root + Vector3(0.026 * x * v + w, 0.010 * sin(v * 2.4) - (0.070 + 0.030 * under) * v * v - 0.006 * absf(u * 2.0 - 1.0), -long * v * (1.0 - 0.25 * v)), func(_u: float, v: float, _p: Vector3) -> Color: return white.lerp(Color("e6d9b8"), 0.6 * v))
	# Folded wings. The yellow-billed one has black lace over them, the young royal one dark tips.
	a.joint("folded", Vector3(0, Y + 0.060, 0.0), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.064 * s, Y + 0.078, 0.085), Vector3(0.092 * s, Y + 0.044, 0.005), Vector3(0.068 * s, Y + 0.012, -0.115), Vector3(0.022 * s, Y - 0.022, -0.225)],
				[Vector2(0.020, 0.032), Vector2(0.024, 0.068), Vector2(0.022, 0.048), Vector2(0.007, 0.011)], func(u: float, v: float, _p: Vector3) -> Color:
					var c := white.lerp(shade, 0.8 * smoothstep(0.2, 0.9, sin(v * 30.0 + absf(sin(u * TAU * 1.5)) * 2.0)) * smoothstep(0.1, 0.3, v))
					return c.lerp(Color("4a4448"), 0.0 if yellow or crested else smoothstep(0.86, 0.94, v)), 8, 8)
		if yellow:
			for i in 5:
				a.sheet(2, 4, func(u: float, v: float) -> Vector3:
					var f := 0.18 + 0.105 * i + 0.72 * v
					var round_ := lerpf(1.45, 0.30, i / 4.0) - 0.35 * v + (u - 0.5) * 0.20 * sqrt(maxf(1.0 - v, 0.0))
					var c := Vector3(0.092, 0.044, 0.005).lerp(Vector3(0.068, 0.012, -0.115), f)
					return Vector3((c.x + cos(round_) * 0.0275) * s, Y + c.y + sin(round_) * lerpf(0.076, 0.054, f), c.z),
						func(_u: float, v: float, _p: Vector3) -> Color: return white.lerp(Color("2a262c"), smoothstep(0.30, 0.50, v)))
		Plumage.spread(a, s, Vector3(0.060, Y + 0.075, 0.040), 0.56, 0.205, func(along: float, across: float, _p: Vector3) -> Color:
			var c := white.lerp(shade, 0.8 * smoothstep(0.2, 0.9, sin(across * 26.0)))
			return c.lerp(Color("4a4448"), 0.0 if yellow or crested else smoothstep(0.86, 0.93, along)), 0.30, 0.18, 0, 10, 4)
		Plumage.leg(a, s, Vector3(0.038, Y - 0.035, -0.012), Vector3(0.040, 0, 0.006), 0.0098, 0.066, legs, 0.031, white)
	a.on("body")
	a.loft([Vector3(0, Y - 0.010, -0.150), Vector3(0, Y - 0.026, -0.205), Vector3(0, Y - 0.042, -0.248)], [Vector2(0.030, 0.018), Vector2(0.034, 0.011), Vector2(0.026, 0.006)], white, 8, 3)


## Bends the three neck joints one by one, and the head.
static func bow(a: Animal, neck: Vector3, head: float, k := 1.0) -> void:
	for i in 3:
		a.tilt("neck_%d" % (i + 1), Vector3(neck[i] * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


const SUNK := Vector3(0.44, -1.0, 0.49)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].big))
	match what:
		"go", "run":
			a.usual(what, t)
			var reach := sin(a.way / float(a.about.stride) * TAU * 2.0) * clampf(a.pace * 4.0, 0.0, 1.0)
			bow(a, Vector3(0.14 + 0.07 * reach, -0.05, 0.05), -0.12 - 0.07 * reach)
			a.tilt("crest", Vector3(0.05 * reach, 0, 0))
			a.glance("head", 0.25, 3.8, 0.05)
		"habit":  # Bill down and a little open, swung from side to side like a scythe, with a step for every swing.
			a.open_wings(0.0)
			var k := smoothstep(0.0, 1.0, t)
			var swing := sin(t * TAU * 0.55) * k
			var on := cos(t * TAU * 0.55) * k
			a.tilt("body", Vector3(0.50 * k, 0.06 * swing, 0))
			bow(a, Vector3(1.04, 1.12, -0.70), -1.22, k)
			a.tilt("body", Vector3(0, 0.14 * swing, 0))
			a.tilt("neck_1", Vector3(0, 0, -0.42 * swing))
			a.tilt("neck_2", Vector3(0, 0, -0.18 * swing))
			a.tilt("head", Vector3(0, 0.30 * swing, 0))
			a.tilt("jaw", Vector3(0.13 * k + 0.05 * sin(t * 9.0) * k, 0, 0))
			for s: float in [-1.0, 1.0]:
				var leg := "leg_l" if s < 0.0 else "leg_r"
				a.tilt(leg, Vector3(0.10 * s * swing, 0, 0))
				a.slide(leg, Vector3(0, 0.020 * maxf(0.0, s * on), 0))
		"gentle":  # Lifts its crest, if it has one, and shakes itself from the head down.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var shake := Animal.during(t, 1.3, 2.7, 0.3) * sin(t * 34.0)
			bow(a, Vector3(-0.10, 0.10, 0.10), 0.10, k)
			a.tilt("crest", Vector3(1.15 * k, 0, 0))
			a.swell("crest", Vector3(1.0 + 0.7 * k, 1.0, 1.0))
			a.tilt("head", Vector3(0, 0, 0.26 * shake))
			a.tilt("neck_2", Vector3(0, 0.10 * shake, 0))
			a.tilt("body", Vector3(0, 0, 0.035 * shake))
			a.swell("body", Vector3(1.0 + 0.05 * k, 1.0 + 0.02 * k, 1.0 + 0.03 * k))
			a.watch("neck_3", 0.35 * k, 0.6)
		"sleep":  # Hunched, on one leg, with its bill laid along its back.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.022, 0.2)
			bow(a, Vector3(0.62, -1.40, 0.75), -0.28)
			a.slide("neck_1", Vector3(0, -0.060, -0.015))
			a.tilt("neck_3", Vector3(0, 1.15, 0))
			a.tilt("head", Vector3(0, 1.45, 0))
			a.swell("leg_r", Vector3(0.9, 0.34, 0.6))
			a.tilt("all", Vector3(0, 0, 0.03))
		"fly":  # Neck and bill straight out in front, legs behind.
			a.usual(what, t)
			a.tilt("body", Vector3(0.22, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-0.22, 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.12, 0, 0))
			bow(a, Vector3(0.80, 0.55, -0.55), -1.20)
		"wary":
			a.usual(what, t)
			bow(a, Vector3(-0.12, 0.15, 0.05), -0.05)
		_:
			a.usual(what, t)
			var beat := a.clock / 8.0
			var now := lerpf(maxf(0.0, signf(a.chance(floorf(beat) - 1.0))), maxf(0.0, signf(a.chance(floorf(beat)))), smoothstep(0.0, 0.10, fposmod(beat, 1.0)))
			bow(a, SUNK * 0.6, 0.0, now * smoothstep(1.5, 3.0, t))

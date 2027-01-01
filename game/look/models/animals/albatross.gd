extends RefCounted
## An albatross: a goose-sized bird hung between two very long, very narrow wings that it hardly ever moves. Only ever seen on
## the wing or on the water, so it is drawn level, with the water line at y = 0.

const Eagle := preload("res://look/models/animals/sea_eagle.gd")
const KINDS := [
	{"id": "shy", "name": "Shy", "head": "f4efe4", "cheek": "c3c1bd", "brow": "57534f", "back": "716c69", "belly": "f4efe4", "rump": "f4efe4", "wing": "5e5957", "flight": "3a3638", "lining": "f0ebdf", "tail": "77726f", "bill": "a9ada4", "tip": "d6c47c", "feet": "b9b7b8", "big": 0.90},
	{"id": "black_browed", "name": "Black-browed", "head": "f4efe4", "cheek": "f4efe4", "brow": "2f2b2e", "back": "413c3f", "belly": "f4efe4", "rump": "f4efe4", "wing": "3d383b", "flight": "322e31", "lining": "f0ebdf", "tail": "69645f", "bill": "c9a27c", "tip": "bd7c6c", "feet": "b9b7b8", "big": 0.84},
	{"id": "wandering", "name": "Wandering", "head": "f4efe4", "cheek": "f4efe4", "brow": "f4efe4", "back": "f4efe4", "belly": "f4efe4", "rump": "f4efe4", "wing": "f0ebdf", "flight": "2f2b2e", "lining": "f0ebdf", "tail": "f4efe4", "bill": "dcb9a8", "tip": "e2d3b0", "feet": "c9b9b2", "big": 1.10},
	{"id": "sooty", "name": "Light-mantled sooty", "head": "4b4342", "cheek": "4b4342", "brow": "403938", "back": "ada59c", "belly": "8d857f", "rump": "aaa299", "wing": "6d6562", "flight": "4b4443", "lining": "6f6764", "tail": "4b4443", "bill": "332f33", "tip": "332f33", "feet": "a8a4a4", "big": 0.78},
]
const ABOUT := {"size": 1.0, "coat": "feather", "speed": 3.0, "gait": "waddle", "stride": 0.4, "only_flies": true, "floats": true, "flap": {"rate": 1.1, "high": 0.30, "low": 0.24, "glide": 0.90, "rhythm": 0.07}, "reach": 1.2}
const PLAIN := -2.51


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var sooty: bool = k.id == "sooty"
	var great: bool = k.id == "wandering"
	var browed: bool = k.id == "black_browed"
	var slim := 0.84 if sooty else (1.06 if great else 1.0)
	var m := a.kit
	m.glow = PLAIN
	a.joint("body", Vector3(0, 0.05, 0))
	var neck := [Vector3(0, 0.072, 0.125), Vector3(0, 0.080, 0.175), Vector3(0, 0.086, 0.220)]
	a.joint("neck_1", neck[0], "body")
	a.joint("neck_2", neck[1], "neck_1")
	var one: int = a.names["body"]
	a._from_here(Figure._along.bind([Vector3(0, 0.06, -0.28), Vector3(0, 0.065, 0.06)] + neck, PackedInt32Array([one, one, one, a.names["neck_1"], a.names["neck_2"]])))
	a.loft([Vector3(0, 0.072, -0.275), Vector3(0, 0.064, -0.180), Vector3(0, 0.058, -0.060), Vector3(0, 0.064, 0.060)] + neck,
			[Vector2(0.026, 0.018), Vector2(0.058 * slim, 0.048 * slim), Vector3(0.082, 0.066, 0.076) * slim, Vector3(0.082, 0.066, 0.074) * slim, Vector2(0.065 * slim, 0.058 * slim), Vector2(0.050, 0.049), Vector2(0.043, 0.044)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				m.glow = lerpf(Eagle.UNDER, PLAIN, smoothstep(-0.6, 0.1, up))
				var above := smoothstep(0.05, 0.30, up)
				if sooty:  # Dark hood and wings, with an ash-grey back between them.
					return c.belly.lerp(c.back, above).lerp(c.head, smoothstep(0.125 - 0.05 * up, 0.200 - 0.05 * up, p.z))
				var f: Color = c.belly.lerp(c.cheek, smoothstep(0.17, 0.21, p.z) * smoothstep(0.14, 0.19, p.z))
				if great:  # White, barred as finely as this will go.
					return f.lerp(Color("8f8983"), 0.55 * float(roundi(v * 24.0) % 2) * above * smoothstep(0.09, 0.05, p.z) * smoothstep(-0.20, -0.14, p.z))
				return f.lerp(c.back, above * smoothstep(0.115, 0.085, p.z) * smoothstep(-0.175, -0.145, p.z)), 14, 16)
	a.joint("head", neck[2], "neck_2")
	a.share("neck_2", "head", func(p: Vector3) -> float: return lerpf(0.5, 1.0, smoothstep(0.196, 0.246, p.z)))
	m.glow = Figure.FACE
	# A big round-browed head.
	a.loft([Vector3(0, 0.086, 0.198), Vector3(0, 0.098, 0.245), Vector3(0, 0.091, 0.298)],
			[Vector2(0.0410, 0.0415), Vector3(0.0510, 0.0480, 0.0480), Vector3(0.0290, 0.0290, 0.0310)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var f: Color = c.head.lerp(c.cheek, smoothstep(0.30, 0.10, up) * smoothstep(0.300, 0.285, p.z))
				# A soft smudge for a brow. The black-browed has a real one, laid on below.
				var line := 0.0
				if not browed:
					line = smoothstep(0.26, 0.06, absf(up - 0.36)) * smoothstep(0.250, 0.266, p.z) * smoothstep(0.302, 0.292, p.z) * 0.85
				return f.lerp(c.brow, line), 14, 11)
	a.on("head")
	# The bill, made in plates, with a heavy hook. The nose is two short tubes at the sides.
	a.loft([Vector3(0, 0.093, 0.290), Vector3(0, 0.091, 0.330), Vector3(0, 0.086, 0.372), Vector3(0, 0.087, 0.402), Vector3(0, 0.072, 0.420)],
			[Vector3(0.0225, 0.0225, 0.005), Vector3(0.0165, 0.0165, 0.005), Vector3(0.0130, 0.0125, 0.005), Vector3(0.0130, 0.0140, 0.010), Vector3(0.0030, 0.0050, 0.004)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.bill.lerp(c.tip, smoothstep(0.66, 0.76, v)), 9, 9)
	a.loft([Vector3(0, 0.086, 0.288), Vector3(0, 0.082, 0.334), Vector3(0, 0.078, 0.376), Vector3(0, 0.074, 0.400)],
			[Vector3(0.0210, 0.003, 0.0170), Vector3(0.0150, 0.002, 0.0110), Vector3(0.0115, 0.002, 0.0080), Vector3(0.0060, 0.002, 0.0040)],
			func(u: float, v: float, _p: Vector3) -> Color:
				if sooty:  # A pale blue line along the lower half.
					return c.bill.lerp(Color("8fb2c6"), smoothstep(-0.75, -0.40, Figure.up_of(u)) * smoothstep(0.98, 0.85, v))
				return c.bill.lerp(c.tip, smoothstep(0.80, 0.92, v)), 8, 6)
	for s: float in [-1.0, 1.0]:
		if browed:
			a.loft([Vector3(0.0425 * s, 0.1180, 0.2430), Vector3(0.0392 * s, 0.1200, 0.2630), Vector3(0.0318 * s, 0.1155, 0.2830)], [Vector2(0.0024, 0.0022), Vector2(0.0040, 0.0042), Vector2(0.0036, 0.0034)], c.brow.lightened(0.12), 5, 2)
		a.loft([Vector3(0.0130 * s, 0.0985, 0.322), Vector3(0.0118 * s, 0.0970, 0.343)], [0.0052, 0.0040], c.bill.darkened(0.12), 6, 1)
		if sooty:  # Half a white ring, behind the eye.
			m.ball(Vector3(0.0452 * s, 0.1075, 0.2535), Vector3(0.0060, 0.0145, 0.0120), Color("f4efe4"), 8, 4)
	a.eyes(Vector3(0.0392 if not sooty else 0.0415, 0.1065, 0.2670 if not sooty else 0.2625), 0.0114, null, Vector3(0.86, 0.06, 0.50))
	m.glow = PLAIN
	# Folded, the wings are so long that they cross over the tail.
	a.joint("folded", Vector3(0, 0.09, 0.08), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.050 * s * slim, 0.092, 0.100), Vector3(0.068 * s * slim, 0.088, 0.015), Vector3(0.050 * s * slim, 0.096, -0.150), Vector3(0.010 * s, 0.112, -0.345)],
				[Vector2(0.022, 0.026), Vector2(0.032, 0.050), Vector2(0.032, 0.034), Vector2(0.005, 0.006)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var f: Color = c.wing
					if great:
						f = f.lerp(Color("5c5653"), 0.42 * float(roundi(v * 14.0) % 2) * smoothstep(0.10, 0.2, v))
						f = f.lerp(c.flight, smoothstep(0.0, -0.5, Figure.up_of(u)) * smoothstep(0.30, 0.42, v))
					return f.lerp(c.flight, smoothstep(0.52, 0.62, v)), 8, 9)
	var paint := func(along: float, across: float, top: bool) -> Color:
		var hand := smoothstep(0.74, 0.80, along)
		var edge := smoothstep(0.66, 0.76, across)
		if sooty:
			return (c.wing if top else c.lining).lerp(c.flight, maxf(hand, edge))
		if top:
			if great:  # White at the body, then flecks, then black.
				var f: Color = c.wing.lerp(Color("5c5653"), 0.8 * float(roundi(along * 25.0) % 2) * smoothstep(0.20, 0.34, along + 0.12 * across))
				return f.lerp(c.flight, maxf(edge, smoothstep(0.50, 0.66, along + 0.12 * across)))
			return c.wing.lerp(c.flight, maxf(hand, edge) * 0.8)
		if browed:  # A broad dark front edge, widest halfway along the inner wing.
			var wide := lerpf(0.12, 0.34, smoothstep(0.0, 0.25, along) * smoothstep(0.66, 0.36, along))
			return c.lining.lerp(c.flight, maxf(maxf(hand, edge), smoothstep(wide + 0.06, wide - 0.02, across)))
		if great:
			return c.lining.lerp(c.flight, maxf(smoothstep(0.80, 0.86, along), smoothstep(0.76, 1.0, across)))
		# White right across, with the thinnest dark border, and a thumb mark where the wing meets the body.
		return c.lining.lerp(c.flight, maxf(maxf(smoothstep(0.83, 0.89, along), smoothstep(0.76, 1.0, across)), maxf(smoothstep(0.07, 0.0, across), smoothstep(0.05, 0.02, along) * smoothstep(0.30, 0.20, across))))
	var out := [[0.0, 0.074, -0.086], [0.20, 0.084, -0.076], [0.42, 0.100, -0.052], [0.60, 0.078, -0.040], [0.80, 0.030, -0.046], [0.93, -0.012, -0.056], [1.0, -0.042, -0.060]]
	for s: float in [-1.0, 1.0]:
		Eagle.wing(a, s, Vector3(0.050 * slim, 0.090, 0.030), 1.045, out, paint, 0.42, [0.0, 0.05, 0.16, 0.28, 0.36, 0.44, 0.53, 0.64, 0.74, 0.80, 0.88, 0.95, 1.0], [0.0, 0.07, 0.24, 0.42, 0.66, 0.76, 1.0], 0.095)
		a.on("body")  # Feet stowed under the tail.
		a.sheet(3, 2, func(u: float, v: float) -> Vector3: return Vector3((0.026 + (u - 0.5) * lerpf(0.010, 0.042, v)) * s, lerpf(0.018, 0.036, v) - 0.004 * absf(u - 0.5), -0.170 - 0.085 * v), c.feet)
	Plumage.tail(a, Vector3(0, 0.078, -0.240), Vector3(0, 0.078, -0.355 if not sooty else -0.420), 0.044, 0.090 if not sooty else 0.050, func(_x: float, y: float, _p: Vector3) -> Color:
		return c.rump.lerp(c.tail, smoothstep(0.15, 0.40, y)), 0.35 if not sooty else 2.6, 6, 4)


static func _bow(a: Animal, one: float, two: float, head: float, k := 1.0) -> void:
	a.tilt("neck_1", Vector3(one * k, 0, 0))
	a.tilt("neck_2", Vector3(two * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Stiff wings, drooping a little towards the ends, with only the wind to move them.
static func _hang(a: Animal, still := 0.0) -> void:
	a.flap(1.0, 0.3, 0.2, 1.0)
	_hold(a, 1.0, still)


static func _hold(a: Animal, k: float, still := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var stir := 0.015 * sin(a.clock * 1.1 + s * 0.7) * (1.0 - still)
		a.tilt("wing_" + side, Vector3(0, 0, s * (-0.03 + stir) * k))
		a.tilt("tip_" + side, Vector3(0, 0, s * (-0.17 + stir) * k))


static func _afloat(a: Animal, look: Vector2, tall := 0.0) -> void:
	a.open_wings(0.0)
	a.slide("body", Vector3(0, 0.006 + 0.005 * sin(a.clock * 1.5), 0))
	a.tilt("body", Vector3(-0.06 + 0.02 * sin(a.clock * 1.2), 0, 0.025 * sin(a.clock * 0.8)))
	_bow(a, -0.60 - 0.10 * tall, -0.60 - 0.10 * tall, 0.0)
	Eagle.face(a, -1.26 - 0.20 * tall, look.y, look.x)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].big))
	match what:
		"fly":
			a.usual(what, t)
			_hold(a, 1.0)
			a.tilt("all", Vector3(0, 0, 0.10 * sin(a.clock * 0.45)))
			a.glance("head", 0.22, 3.6, 0.10)
		"habit":  # Leans right over until one wing tip is almost in the water, comes up level and high, and leans again.
			_hang(a)
			var u := fposmod(t, 6.0)
			var over := smoothstep(0.0, 1.8, u) * smoothstep(5.4, 3.7, u)
			a.tilt("all", Vector3(0, 0, 1.02 * over))
			a.slide("all", Vector3(0, 0.16 * (1.0 - over) * smoothstep(0.0, 1.0, t), 0))
			a.tilt("head", Vector3(0.05, 0, -0.55) * over)  # The head stays level.
			a.tilt("tail", Vector3(0, 0, 0.18 * over))
		"gentle":  # Hangs in the wind beside you, quite still, and looks.
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			_hang(a, k)
			var side := 1.0 if a.near == Vector3.INF else signf(a.near.x + 0.001)
			a.tilt("neck_2", Vector3(0, 0.20 * side * k, 0))
			a.tilt("head", Vector3(0.04, 0.58 * side, 0) * k)
			a.slide("all", Vector3(0, 0.02 * sin(t * 1.4) * k, 0))
		"sleep":
			a.shut = true
			a.open_wings(0.0)
			a.slide("body", Vector3(0, 0.006 + 0.005 * sin(a.clock * 1.1), 0))
			a.breathe("body", 0.02, 0.18)
			a.tilt("neck_1", Vector3(-0.60, 0, 0))  # The neck turns half the way and the head the rest, about the upright.
			a.tilt("neck_2", (Basis(Vector3.RIGHT, 0.60) * Basis(Vector3.UP, 1.30) * Basis(Vector3.RIGHT, -1.05)).get_euler())
			a.tilt("head", (Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.UP, 1.50) * Basis(Vector3.RIGHT, 0.20)).get_euler())
		"wary":
			_afloat(a, Vector2(-0.05, 0.9 * Eagle.towards(a)), 1.0)
		_:
			_afloat(a, Eagle.about(a, 0.65, 3.4, 0.10))
			var push := sin(a.way * 10.0) * clampf(a.pace * 3.0, 0.0, 1.0)
			a.slide("all", Vector3(0, 0, 0.012 * push))
			a.tilt("neck_1", Vector3(-0.04 * push, 0, 0))

extends RefCounted
## A gannet, and its cousins the boobies: long, stiff-winged and pointed at both ends. Only ever seen on the wing or on the
## water, so it is drawn level, with the water line at y = 0. "habit" is the dive: the scene brings it down, and this folds it up.

const Eagle := preload("res://look/models/animals/sea_eagle.gd")
const KINDS := [
	{"id": "gannet", "name": "Australasian gannet", "head": "dfca9f", "back": "f4efe4", "belly": "f4efe4", "wing": "f4efe4", "flight": "2b272c", "lining": "f0ebdf", "tail": "f4efe4", "mid": "2b272c", "bill": "b4babb", "face": "2f3038", "ring": "93acb8", "eye": "d9d8cc", "feet": "4a4a4c", "big": 1.0},
	{"id": "young", "name": "Young gannet", "head": "8f867e", "back": "675d56", "belly": "e6dfd2", "wing": "655b54", "flight": "3d3634", "lining": "b9afa2", "tail": "4a423f", "mid": "3d3634", "bill": "57545a", "face": "45434a", "ring": "6f757c", "eye": "4a4038", "feet": "4a4a4c", "big": 0.98},
	{"id": "masked", "name": "Masked booby", "head": "f4efe4", "back": "f4efe4", "belly": "f4efe4", "wing": "f4efe4", "flight": "33292a", "lining": "f0ebdf", "tail": "33292a", "mid": "33292a", "bill": "cbbc82", "face": "2b2d38", "ring": "2b2d38", "eye": "d8c060", "feet": "7d8284", "big": 0.95},
	{"id": "brown", "name": "Brown booby", "head": "5a4439", "back": "5a4439", "belly": "f4efe4", "wing": "5f493d", "flight": "493830", "lining": "ece5d8", "tail": "4f3c33", "mid": "4f3c33", "bill": "b3bdb9", "face": "71858f", "ring": "71858f", "eye": "cfc8b4", "feet": "b9b56a", "big": 0.84},
]
const ABOUT := {"size": 0.62, "coat": "feather", "speed": 2.6, "gait": "waddle", "stride": 0.3, "only_flies": true, "floats": true, "flap": {"rate": 2.1, "high": 0.46, "low": 0.38, "glide": 0.62, "rhythm": 0.17}, "reach": 0.8}
const PLAIN := -2.51


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var young: bool = k.id == "young"
	var brown: bool = k.id == "brown"
	var masked: bool = k.id == "masked"
	var m := a.kit
	m.glow = PLAIN
	a.joint("body", Vector3(0, 0.035, 0))
	var neck := [Vector3(0, 0.050, 0.095), Vector3(0, 0.053, 0.138), Vector3(0, 0.055, 0.180), Vector3(0, 0.057, 0.215)]
	a.joint("neck_1", neck[0], "body")
	a.joint("neck_2", neck[1], "neck_1")
	a.joint("neck_3", neck[2], "neck_2")
	var one: int = a.names["body"]
	a._from_here(Figure._along.bind([Vector3(0, 0.045, -0.2), Vector3(0, 0.045, 0.045)] + neck, PackedInt32Array([one, one, one, a.names["neck_1"], a.names["neck_2"], a.names["neck_3"]])))
	# One long spindle from the tail to the nape.
	a.loft([Vector3(0, 0.050, -0.205), Vector3(0, 0.045, -0.130), Vector3(0, 0.040, -0.040), Vector3(0, 0.044, 0.050)] + neck,
			[Vector2(0.018, 0.013), Vector2(0.044, 0.036), Vector3(0.064, 0.050, 0.056), Vector3(0.063, 0.050, 0.054), Vector2(0.051, 0.045), Vector2(0.040, 0.038), Vector2(0.034, 0.034), Vector2(0.031, 0.032)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				m.glow = lerpf(Eagle.UNDER, PLAIN, smoothstep(-0.6, 0.1, up))
				var f: Color = c.belly.lerp(c.back, smoothstep(-0.02, 0.18, up))
				var spot := float(roundi(u * 14.0) % 2) * float(roundi(v * 21.0) % 2)
				if young:  # Dark above and pale below, starred all over with white.
					f = c.belly.lerp(c.back, smoothstep(-0.50, 0.05, up) * 0.95).lerp(c.head, smoothstep(0.10, 0.16, p.z))
					return f.lerp(Color("efe8da"), 0.70 * spot * smoothstep(-0.7, -0.2, up))
				if brown:  # The brown bib ends in a clean line.
					return f.lerp(c.head, smoothstep(0.082, 0.098, p.z))
				return f.lerp(c.head, smoothstep(0.125, 0.215, p.z)), 14, 18)
	a.joint("head", neck[3], "neck_3")
	a.share("neck_3", "head", func(p: Vector3) -> float: return lerpf(0.5, 1.0, smoothstep(0.198, 0.238, p.z)))
	m.glow = Figure.FACE
	# A long flat head that runs into the bill without a step.
	a.loft([Vector3(0, 0.058, 0.204), Vector3(0, 0.062, 0.238), Vector3(0, 0.058, 0.284)],
			[Vector2(0.0300, 0.0310), Vector3(0.0375, 0.0350, 0.0360), Vector3(0.0215, 0.0200, 0.0215)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var f: Color = c.head
				if young:
					f = f.lerp(Color("efe8da"), 0.55 * float(roundi(u * 14.0) % 2) * float(roundi(p.z * 170.0) % 2) * smoothstep(0.27, 0.26, p.z))
				# Bare skin round the bill: a thin edge in a gannet, a whole mask in a masked booby.
				var from := 0.282 if not masked else (0.252 + 0.016 * smoothstep(0.5, 0.9, up))
				if brown:
					from = 0.266
				return f.lerp(c.face, smoothstep(from - 0.005, from + 0.005, p.z)), 14, 12)
	a.on("head")
	# The bill: a long straight dagger, deep at the root.
	a.loft([Vector3(0, 0.058, 0.276), Vector3(0, 0.055, 0.318), Vector3(0, 0.050, 0.358), Vector3(0, 0.045, 0.388)],
			[Vector3(0.0200, 0.0185, 0.004), Vector3(0.0140, 0.0130, 0.003), Vector3(0.0080, 0.0085, 0.003), Vector3(0.0018, 0.0022, 0.002)],
			func(u: float, v: float, _p: Vector3) -> Color: return c.bill.lerp(c.face, 0.75 * smoothstep(-0.45, -0.70, Figure.up_of(u)) * smoothstep(1.0, 0.7, v)), 9, 6)
	a.loft([Vector3(0, 0.053, 0.274), Vector3(0, 0.050, 0.318), Vector3(0, 0.047, 0.356), Vector3(0, 0.044, 0.384)],
			[Vector3(0.0190, 0.003, 0.0150), Vector3(0.0130, 0.002, 0.0100), Vector3(0.0070, 0.002, 0.0060), Vector3(0.0015, 0.0015, 0.0018)],
			func(u: float, v: float, _p: Vector3) -> Color: return c.bill.lerp(c.face, smoothstep(-0.5, -0.9, Figure.up_of(u)) * smoothstep(0.55, 0.3, v)), 8, 5)
	for s: float in [-1.0, 1.0]:
		if not masked and not brown:  # A dark line from the eye to the bill, and a pale blue ring.
			a.loft([Vector3(0.0330 * s, 0.0665, 0.2570), Vector3(0.0272 * s, 0.0635, 0.2700), Vector3(0.0195 * s, 0.0600, 0.2840)], [0.0026, 0.0036, 0.0040], c.face, 6, 3)
		m.ball(Vector3(0.0298 * s, 0.0702, 0.2510), Vector3(0.0058, 0.0104, 0.0114), c.ring, 8, 4)
	a.eyes(Vector3(0.0292, 0.0704, 0.2515), 0.0088, c.eye, Vector3(0.90, 0.06, 0.42), 0.52 if not young else 0.7)
	m.glow = PLAIN
	# Wings folded along the back, for the water.
	a.joint("folded", Vector3(0, 0.07, 0.06), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.038 * s, 0.070, 0.082), Vector3(0.054 * s, 0.063, 0.015), Vector3(0.036 * s, 0.070, -0.110), Vector3(0.007 * s, 0.082, -0.262)],
				[Vector2(0.018, 0.022), Vector2(0.023, 0.041), Vector2(0.024, 0.026), Vector2(0.004, 0.005)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var f: Color = c.wing
					if young:
						f = f.lerp(Color("efe8da"), 0.7 * float(roundi(u * 8.0) % 2) * float(roundi(v * 12.0) % 2))
					var low := smoothstep(0.0, -0.5, Figure.up_of(u)) * smoothstep(0.30, 0.42, v) if not young else 0.0
					return f.lerp(c.flight, maxf(low, smoothstep(0.52, 0.60, v))), 8, 9)
	var paint := func(along: float, across: float, top: bool) -> Color:
		# Black fingers and a black back edge, with the line between as sharp as if it had been ruled.
		var hand := smoothstep(0.60, 0.66, along + 0.10 * (1.0 - across))
		var edge := smoothstep(0.56, 0.64, across)
		if young:
			var f: Color = (c.wing if top else c.lining).lerp(c.flight, maxf(hand, edge) * (1.0 if top else 0.75))
			return f.lerp(Color("efe8da"), (0.55 if top else 0.0) * float(roundi(along * 26.0) % 2) * (1.0 - maxf(hand, edge)))
		if brown:
			if top:
				return c.wing.lerp(c.flight, maxf(hand, edge))
			return c.lining.lerp(c.flight, maxf(maxf(hand, edge), smoothstep(0.10, 0.02, across)))
		return (c.wing if top else c.lining).lerp(c.flight, maxf(hand, edge * (1.0 if top else 0.85)))
	var out := [[0.0, 0.060, -0.074], [0.18, 0.074, -0.076], [0.38, 0.094, -0.050], [0.56, 0.072, -0.034], [0.76, 0.020, -0.050], [0.92, -0.036, -0.068], [1.0, -0.072, -0.080]]
	for s: float in [-1.0, 1.0]:
		Eagle.wing(a, s, Vector3(0.036, 0.064, 0.022), 0.615, out, paint, 0.38, [0.0, 0.08, 0.18, 0.28, 0.38, 0.48, 0.56, 0.60, 0.66, 0.76, 0.86, 0.94, 1.0], [0.0, 0.08, 0.30, 0.56, 0.64, 1.0], 0.085)
		a.on("body")  # Feet flat under the tail.
		a.sheet(3, 2, func(u: float, v: float) -> Vector3: return Vector3((0.018 + (u - 0.5) * lerpf(0.008, 0.034, v)) * s, lerpf(0.010, 0.022, v) - 0.004 * absf(u - 0.5), -0.115 - 0.062 * v), c.feet)
	# A pointed tail, black down the middle.
	Plumage.tail(a, Vector3(0, 0.054, -0.180), Vector3(0, 0.054, -0.315), 0.034, 0.040, func(x: float, _y: float, _p: Vector3) -> Color:
		return c.tail.lerp(c.mid, smoothstep(0.34, 0.16, absf(x * 2.0 - 1.0))), 2.6, 8, 5)


## Bends the neck: the three joints, and then the head.
static func _bow(a: Animal, one: float, two: float, three: float, head: float, k := 1.0) -> void:
	a.tilt("neck_1", Vector3(one * k, 0, 0))
	a.tilt("neck_2", Vector3(two * k, 0, 0))
	a.tilt("neck_3", Vector3(three * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Riding high on the water with its neck up and its tail cocked.
static func _afloat(a: Animal, look: Vector2, tall := 0.0, dip := 0.0) -> void:
	a.open_wings(0.0)
	a.slide("body", Vector3(0, 0.012 + 0.004 * sin(a.clock * 1.7), 0))
	a.tilt("body", Vector3(-0.08 + 0.025 * sin(a.clock * 1.3), 0, 0.03 * sin(a.clock * 0.9)))
	_bow(a, -0.62 - 0.12 * tall + 0.75 * dip, -0.62 - 0.12 * tall + 0.55 * dip, -0.02 + 0.15 * dip, 0.0)
	Eagle.face(a, -1.34 - 0.24 * tall + 1.45 * dip, look.y * (1.0 - dip), look.x + 1.05 * dip)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].big))
	match what:
		"fly":
			a.usual(what, t)
			a.glance("head", 0.30, 2.4, 0.16)
			_hold(a, 1.0)
		"habit":  # Looks down, tips over, folds its wings back and is an arrow.
			var see := smoothstep(0.0, 0.5, t) * smoothstep(1.2, 0.8, t)
			var over := smoothstep(0.6, 1.3, t)
			var shut_ := smoothstep(0.75, 1.7, t)
			a.flap(1.0, 0.5, 0.3, 1.0)
			_hold(a, 1.0 - shut_)
			a.tilt("head", Vector3(0.45 * see, 0, 0))
			a.tilt("all", Vector3(1.20 * over, 0, 0.35 * sin(minf(over, 1.0) * PI)))
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.slide("wing_" + side, Vector3(-s * 0.034, -0.006, 0.030) * shut_)
				a.tilt("wing_" + side, Vector3(0, s * 1.42 * shut_, -s * 0.12 * shut_))
				a.tilt("tip_" + side, Vector3(0, s * 0.08 * shut_, 0.0))
			a.swell("neck_1", Vector3(1.0 - 0.06 * shut_, 1.0 - 0.06 * shut_, 1.0 + 0.10 * shut_))
		"gentle":  # Holds level beside you and turns its whole head to look across.
			a.flap(1.0, 0.5, 0.3, 1.0)
			_hold(a, 1.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var side := 1.0 if a.near == Vector3.INF else signf(a.near.x + 0.001)
			a.tilt("neck_2", Vector3(0, 0.22 * side * k, 0))
			a.tilt("neck_3", Vector3(0, 0.22 * side * k, 0))
			a.tilt("head", Vector3(0.06, 0.62 * side, 0.26 * side * sin(clampf((t - 1.4) / 1.4, 0.0, 1.0) * PI)) * k)
		"sleep":  # Afloat, with its bill along its back.
			a.shut = true
			a.open_wings(0.0)
			a.slide("body", Vector3(0, 0.012 + 0.004 * sin(a.clock * 1.2), 0))
			a.tilt("body", Vector3(0, 0, 0.03 * sin(a.clock * 0.8)))
			a.breathe("body", 0.02, 0.2)
			_bow(a, -0.70, -0.60, 0.0, 0.0)
			a.tilt("neck_3", (Basis(Vector3.RIGHT, 1.30) * Basis(Vector3.UP, 1.30) * Basis(Vector3.RIGHT, -1.15)).get_euler())  # The neck turns half the way and the head the rest, about the upright.
			a.tilt("head", (Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.UP, 1.50) * Basis(Vector3.RIGHT, 0.22)).get_euler())
		"wary":
			_afloat(a, Vector2(-0.05, 0.9 * Eagle.towards(a)), 1.0)
		_:
			var dip := Animal.during(fposmod(a.clock, 11.0), 6.0, 8.2, 0.5) * (1.0 - clampf(a.pace * 3.0, 0.0, 1.0))
			_afloat(a, Eagle.about(a, 0.75, 2.8, 0.10), 0.0, dip)  # Now and then it puts its face under, to see who is in.
			var push := sin(a.way * 13.0) * clampf(a.pace * 3.0, 0.0, 1.0)
			a.slide("all", Vector3(0, 0, 0.010 * push))
			a.tilt("neck_1", Vector3(-0.04 * push, 0, 0))


## Held wings: a long flat line, the hands a little lower than the wrists.
static func _hold(a: Animal, k: float) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var stir := 0.018 * sin(a.clock * 1.6 + s)
		a.tilt("wing_" + side, Vector3(0, 0, s * (0.03 + stir) * k))
		a.tilt("tip_" + side, Vector3(0, 0, s * (-0.17 + stir) * k))

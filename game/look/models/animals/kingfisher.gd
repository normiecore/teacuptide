extends RefCounted
## Kingfishers: a big head and a dagger of a bill on a small upright bird with hardly any feet.

const KINDS := [
	{"id": "azure", "name": "Azure", "cap": "47597f", "mask": "47597f", "cheek": "47597f", "collar": "47597f", "throat": "ecdcc4", "breast": "d6a27a", "belly": "c48a64", "back": "4f6a98", "rump": "5f86b4", "wing": "425580", "edge": "343f5e", "tail": "425580", "bill": "2a262c", "jaw": "3a3236", "feet": "b86a56", "lore": "dcab80", "stripe": "e8c39c", "catch": "fish", "size": 0.84},
	{"id": "sacred", "name": "Sacred", "cap": "5f8a80", "mask": "27323a", "cheek": "27323a", "collar": "ecdcbc", "throat": "f1e6cf", "breast": "ecd6ae", "belly": "e3c390", "back": "648c82", "rump": "66a3ac", "wing": "5c97a0", "edge": "45677c", "tail": "558a9c", "bill": "2f2b30", "jaw": "cdb59c", "feet": "6f625c", "lore": "e6c998", "size": 0.96},
	{"id": "forest", "name": "Forest", "cap": "404f86", "mask": "24222e", "cheek": "24222e", "collar": "f4efe4", "throat": "f4efe4", "breast": "f4efe4", "belly": "f1eadc", "back": "6590b2", "rump": "6596bc", "wing": "485f98", "edge": "364268", "tail": "44568c", "bill": "2a272d", "jaw": "cbb4a4", "feet": "5a5254", "lore": "f6f1e6", "big_lore": true, "patch": "f4efe4", "size": 1.04},
	{"id": "paradise", "name": "Buff-breasted paradise", "cap": "4c66a2", "mask": "25212b", "cheek": "25212b", "collar": "25212b", "throat": "e2b484", "breast": "d8a474", "belly": "dcb084", "back": "28242e", "rump": "f3ede1", "wing": "4a649e", "edge": "26284a", "tail": "4c669e", "bill": "b85a4a", "jaw": "c0685a", "feet": "bc7460", "streamers": "f6f1e7"},
]
const ABOUT := {"size": 0.24, "coat": "feather", "speed": 2.6, "gait": "skip", "stride": 0.11, "leap": 0.022, "perch": true, "hidden": ["catch"], "reach": 0.8,
		"flap": {"rate": 8.0, "high": 0.75, "low": 0.6, "glide": 0.0}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each not in ["id", "name", "catch"]:
			c[each] = Color(k[each])
	var m := a.kit
	var azure: bool = k.id == "azure"
	var regal: bool = c.has("streamers")
	m.glow = SMOOTH
	# Upright, short and deep-chested.
	a.joint("body", Vector3(0, 0.0360, -0.010))
	a.loft([Vector3(0, 0.0370, -0.044), Vector3(0, 0.0560, -0.016), Vector3(0, 0.0860, 0.008), Vector3(0, 0.1140, 0.014)],
			[Vector2(0.018, 0.016), Vector2(0.0345, 0.0320), Vector2(0.0365, 0.0350), Vector2(0.0290, 0.0275)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var low: Color = c.belly.lerp(c.breast, smoothstep(0.35, 0.6, v)).lerp(c.throat, smoothstep(0.76, 0.88, v))
				var top: Color = c.rump.lerp(c.back, smoothstep(0.62, 0.70, v) if regal else smoothstep(0.40, 0.52, v)).lerp(c.collar, smoothstep(0.80, 0.86, v))
				return low.lerp(top, smoothstep(0.05, 0.36, Figure.up_of(u))), 14, 9)
	a.joint("head", Vector3(0, 0.1120, 0.012), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.1040, 0.1200, p.y))
	m.glow = Figure.FACE
	# The stripe through the eye runs level, right round the back of the head.
	a.loft([Vector3(0, 0.1060, 0.008), Vector3(0, 0.1240, 0.010), Vector3(0, 0.1370, 0.026), Vector3(0, 0.1350, 0.056)],
			[Vector2(0.0285, 0.0265), Vector3(0.0315, 0.0290, 0.0275), Vector3(0.0325, 0.0275, 0.0265), Vector3(0.0165, 0.0135, 0.0130)],
			func(_u: float, _v: float, p: Vector3) -> Color:
				var h: Color = c.throat.lerp(c.collar, smoothstep(0.034, 0.014, p.z) if not azure else smoothstep(0.022, 0.006, p.z))
				var edge := 0.1270 if azure else 0.1295
				h = h.lerp(c.cheek, smoothstep(edge - 0.005, edge + 0.002, p.y))
				return h.lerp(c.cap, smoothstep(0.1460, 0.1510, p.y)), 16, 10)
	a.on("head")
	# Bill: straight, deep where it starts and as long as the head. The azure's is thinner.
	var thick := 0.78 if azure else (0.95 if regal else 1.0)
	var long := 1.06 if azure else (0.80 if regal else 0.92)
	a.loft([Vector3(0, 0.1375, 0.062), Vector3(0, 0.1370, 0.062 + 0.034 * long), Vector3(0, 0.1345, 0.062 + 0.066 * long)], [Vector3(0.0100, 0.0078, 0.0024) * thick, Vector3(0.0068, 0.0054, 0.0018) * thick, Vector3(0.0014, 0.0014, 0.0010)], c.bill, 7, 3)
	a.joint("jaw", Vector3(0, 0.1330, 0.058), "head")
	a.loft([Vector3(0, 0.1340, 0.062), Vector3(0, 0.1335, 0.062 + 0.033 * long), Vector3(0, 0.1330, 0.062 + 0.062 * long)], [Vector3(0.0092, 0.0020, 0.0064) * thick, Vector3(0.0062, 0.0016, 0.0046) * thick, Vector3(0.0014, 0.0010, 0.0012)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.jaw.lerp(c.bill, smoothstep(0.45, 0.75, v)), 7, 3)
	a.on("head")
	for s: float in [-1.0, 1.0]:
		if c.has("lore"):  # The spot in front of the eye.
			var big := 1.0 if k.has("big_lore") else 0.66
			a.loft([Vector3(s * 0.0125, 0.1435, 0.0640), Vector3(s * 0.0190, 0.1445, 0.0560)], [Vector2(0.0030, 0.0046) * big, Vector2(0.0034, 0.0056) * big], c.lore, 7, 3)
		if c.has("stripe"):  # And the one down the side of an azure's neck.
			a.loft([Vector3(s * 0.0272, 0.1340, 0.0130), Vector3(s * 0.0282, 0.1230, 0.0110), Vector3(s * 0.0258, 0.1110, 0.0110)], [Vector2(0.0032, 0.0030), Vector2(0.0036, 0.0058), Vector2(0.0032, 0.0040)], c.stripe, 7, 4)
	m.glow = SMOOTH
	a.eyes(Vector3(0.0222, 0.1405, 0.0435), 0.0076, Color("40302c"), Vector3(0.82, 0.0900, 0.52), 0.74)
	# What it comes back with, held across the bill.
	a.joint("catch", Vector3(0, 0.1345, 0.110), "head")
	var at := Vector3(0, 0.1345, 0.112)
	if k.get("catch", "") == "fish":
		a.loft([at + Vector3(-0.024, 0.001, 0), at + Vector3(-0.006, 0, 0), at + Vector3(0.016, 0.001, 0)], [Vector2(0.0030, 0.0040), Vector2(0.0050, 0.0078), Vector2(0.0018, 0.0024)],
				func(u: float, _v: float, _p: Vector3) -> Color: return Color("e4e6e0").lerp(Color("7d9298"), smoothstep(0.1, 0.5, Figure.up_of(u))), 7, 5, Vector3.BACK)
		a.sheet(2, 2, func(u: float, v: float) -> Vector3: return at + Vector3(0.015 + 0.012 * v - 0.004 * v * (1.0 - absf(u * 2.0 - 1.0)), 0.001 + (u * 2.0 - 1.0) * (0.002 + 0.007 * v), 0.0006 * u), Color("8fa3a6"))
		for z: float in [-1.0, 1.0]:
			m.ball(at + Vector3(-0.021, 0.002, z * 0.0030), 0.0013, Figure.DARK, 4, 3)
	else:  # A grasshopper.
		a.loft([at + Vector3(-0.017, 0.001, 0), at + Vector3(-0.004, 0.001, 0), at + Vector3(0.018, 0.000, 0)], [0.0036, 0.0042, 0.0014], Color("8a9a4a"), 7, 5, Vector3.BACK)
		for z: float in [-1.0, 1.0]:
			m.tube([at + Vector3(-0.002, 0, z * 0.0034), at + Vector3(0.010, 0.010, z * 0.0058), at + Vector3(0.018, -0.006, z * 0.0062)], [0.0015, 0.0011, 0.0007], Color("6f7a3a"), 4, 4)
	for s: float in [-1.0, 1.0]:
		var feathers := func(along: float, low: float) -> Color:
			return c.wing.lerp(c.edge, clampf(smoothstep(0.55, 0.8, along) + 0.6 * smoothstep(0.55, 0.95, low), 0.0, 1.0)).lightened(0.10 * smoothstep(0.35, 0.15, along))
		Plumage.folded(a, s, [Vector3(0.0305, 0.1060, 0.008), Vector3(0.0370, 0.0810, -0.013), Vector3(0.0265, 0.0510, -0.041), Vector3(0.0120, 0.0340, -0.064)],
				[Vector2(0.0060, 0.0110), Vector2(0.0075, 0.0250), Vector2(0.0065, 0.0165), Vector2(0.0024, 0.0042)],
				func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, 1.0 - absf(u * 2.0 - 1.0) if u > 0.5 else 1.0 - u * 2.0), 7, 7)
		Plumage.spread(a, s, Vector3(0.026, 0.0960, 0.002), 0.128, 0.074, func(along: float, across: float, _p: Vector3) -> Color:
			var w: Color = feathers.call(maxf(along * 0.95, across * 0.8), across * 0.6)
			return w.lerp(c.patch, 0.95 * smoothstep(0.48, 0.56, along) * smoothstep(0.86, 0.78, along) * smoothstep(0.1, 0.25, across) * smoothstep(1.0, 0.8, across)) if c.has("patch") else w, 0.30, 0.18, 0, 9, 4)
		Plumage.leg(a, s, Vector3(0.0135, 0.0300, -0.008), Vector3(0.0155, 0, 0.000), 0.0030, 0.0155, c.feet, 0.011, c.belly)
	m.glow = SMOOTH
	# A stub of a tail. The paradise kingfisher has two white feathers in the middle of it, longer than the rest of the bird.
	var end := Vector3(0, 0.013, -0.082) if azure else Vector3(0, 0.011, -0.104)
	Plumage.tail(a, Vector3(0, 0.0400, -0.044), end, 0.020, 0.030, func(x: float, y: float, _p: Vector3) -> Color:
		return c.tail.darkened(0.10 * smoothstep(0.3, 0.9, sin(x * 19.0)) + 0.10 * y), 0.3, 6, 3)
	if regal:
		for s: float in [-1.0, 1.0]:
			a.loft([Vector3(s * 0.004, 0.0440, -0.050), Vector3(s * 0.006, 0.022, -0.110), Vector3(s * 0.010, 0.012, -0.175), Vector3(s * 0.016, 0.009, -0.245)],
					[Vector2(0.0065, 0.0026), Vector2(0.0058, 0.0022), Vector2(0.0046, 0.0019), Vector2(0.0085, 0.0018)], c.streamers, 6, 8)


## Stares down, bobbing its head: quick, then quite still.
static func _stare(a: Animal, t: float, much: float) -> void:
	var u := fposmod(t, 1.35)
	var bob := sin(clampf(u / 0.34, 0.0, 1.0) * PI) + 0.7 * sin(clampf((u - 0.40) / 0.30, 0.0, 1.0) * PI)
	a.tilt("body", Vector3(0.20 * much, 0, 0))
	a.tilt("head", Vector3((0.22 - 0.20 * bob) * much, 0.35 * a.chance(floorf(t / 2.7)) * much, 0))
	a.slide("head", Vector3(0, 0.011 * bob, -0.004 * bob) * much)
	a.tilt("tail", Vector3(0.28 * bob * much, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	var regal: bool = KINDS[a.kind].has("streamers")
	match what:
		"habit":
			if t < 0.05:  # Sometimes it only thinks about it.
				a.set_meta("goes", a.chance(floorf(a.clock)) > -0.4)
			if not a.get_meta("goes", true) or t > 7.0:
				a.open_wings(0.0)
				_stare(a, t, 1.0)
				return
			# Bobs and stares, dives off, is gone a moment, and comes back with something.
			var off := smoothstep(1.70, 2.15, t)
			var back := smoothstep(3.0, 3.75, t)
			var air := Animal.during(t, 1.66, 3.80, 0.14)
			if air > 0.0:
				a.flap(9.0, 0.75, 0.5, 0.6 * smoothstep(1.75, 1.95, t) * smoothstep(3.0, 2.9, t))
				a.open_wings(air)
			else:
				a.open_wings(0.0)
			_stare(a, t, smoothstep(1.7, 1.5, t))
			if t < 2.6:
				a.slide("all", Vector3(0, 0.07 * sin(minf(off * 1.25, 1.0) * PI) + 0.02 * off, 0.55 * off * off))
				a.tilt("all", Vector3(0.75 * off - 0.2 * sin(off * PI), 0, 0))
			else:  # Turns in the air and is facing you again as it lands.
				a.slide("all", Vector3(0, 0.16 * (1.0 - back), 0.55 * (1.0 - back)))
				a.tilt("all", Vector3(-0.35 * Animal.during(t, 3.0, 3.8, 0.3), PI * (1.0 - smoothstep(3.35, 3.75, t)), 0))
			a.swell("all", Vector3.ONE * maxf(1.0 - Animal.during(t, 2.02, 3.12, 0.13), 0.001))
			if air > 0.5:
				for leg: String in ["leg_l", "leg_r"]:
					a.tilt(leg, Vector3(1.0, 0, 0))
			if t > 2.5 and t < 6.12:
				a.show_part("catch", smoothstep(6.12, 5.95, t))
			# Knocks it on the branch, tips its head back, and that is that.
			var knock := Animal.during(t, 4.1, 5.2, 0.15)
			var side := sin(t * 17.0)
			a.tilt("body", Vector3(0.40 * knock, 0, 0))
			a.tilt("head", Vector3((0.10 + 0.22 * absf(side)) * knock, 0.65 * side * knock, 0))
			var gulp := Animal.during(t, 5.45, 6.55, 0.25)
			a.tilt("head", Vector3(-0.75 * gulp, 0, 0))
			a.tilt("jaw", Vector3(0.40 * Animal.during(t, 5.6, 6.2, 0.12), 0, 0))
			a.slide("catch", Vector3(0, 0, -0.045) * smoothstep(5.75, 6.1, t))
		"gentle":  # Turns round to show its back, looks at you over it, then turns to the front again.
			a.open_wings(0.0)
			var round_ := smoothstep(0.15, 0.75, t) + smoothstep(2.35, 2.95, t)
			var hop := sin(clampf((t - 0.15) / 0.6, 0.0, 1.0) * PI) + sin(clampf((t - 2.35) / 0.6, 0.0, 1.0) * PI)
			a.tilt("all", Vector3(0, PI * round_, 0))
			a.slide("all", Vector3(0, 0.020 * hop, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.4 * hop, 0, 0))
			var look := Animal.during(t, 0.95, 2.3, 0.25)
			a.tilt("head", Vector3(0, 1.9 * look, 0))
			var proud := Animal.during(t, 2.95, 3.8, 0.25)
			a.swell("body", Vector3(1.0 + 0.07 * proud, 1.0, 1.0 + 0.07 * proud))
			a.tilt("head", Vector3(-0.10 * proud, 0, 0.14 * proud))
			a.watch("head", 0.5 * proud)
		"fly":  # Low, straight and whirring, bill first.
			a.usual(what, t)
			for leg: String in ["leg_l", "leg_r"]:  # Feet drawn up into the feathers.
				a.swell(leg, Vector3.ONE * 0.6)
				a.slide(leg, Vector3(0, 0.016, -0.006))
				a.tilt(leg, Vector3(0.35, 0, 0))
			a.tilt("body", Vector3(0.80, 0, 0))
			a.tilt("head", Vector3(-0.72, 0, 0))
			a.tilt("wing_l", Vector3(-0.75, 0, 0))
			a.tilt("wing_r", Vector3(-0.75, 0, 0))
			a.tilt("tail", Vector3(-0.25, 0, 0))
		"sleep":  # Sunk down into its feathers, bill forward.
			a.shut = true
			a.open_wings(0.0)
			a.breathe("body", 0.03, 0.22)
			a.swell("body", Vector3(1.08, 0.97, 1.08))
			a.slide("head", Vector3(0, -0.012, 0))
			a.tilt("head", Vector3(0.16, 0, 0.06))
		"go", "run", "wary":
			a.usual(what, t)
		_:
			a.usual(what, t)
			# A bob of the head now and then, and the tail answers it.
			var n := floorf(a.clock / 1.9)
			var u := fposmod(a.clock / 1.9, 1.0)
			var bob := sin(clampf(u / 0.17, 0.0, 1.0) * PI) * float(a.chance(n) > -0.2)
			a.slide("head", Vector3(0, 0.009 * bob, 0))
			a.tilt("tail", Vector3((0.10 if regal else 0.25) * bob, 0, 0))

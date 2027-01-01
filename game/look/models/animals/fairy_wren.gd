extends RefCounted
## A fairy-wren: a tiny round bird on thin legs, with a long narrow tail held straight up behind it. The males shine.

const KINDS := [
	{"id": "superb", "name": "Superb", "cap": "6fa9cf", "ear": "85c0dc", "band": "24202c", "mantle": "6aa5cd", "rump": "24202c", "throat": "272a45", "breast": "27243a", "belly": "e6e0d3", "wing": "80695a", "tail": "33508c", "petal": "e3c148", "bill": "2a262c"},
	{"id": "brown", "name": "Brown", "cap": "9a7f68", "ear": "a88e76", "band": "9a7f68", "mantle": "94785f", "rump": "94785f", "throat": "efe6d6", "breast": "e9dcc8", "belly": "eee5d6", "wing": "836a56", "tail": "7b7568", "ring": "a2694e", "bill": "8e6450", "tail_long": 0.96},
	{"id": "variegated", "name": "Variegated", "cap": "5577c4", "ear": "74bcd6", "band": "24202c", "mantle": "4c66b4", "rump": "24202c", "throat": "25212c", "breast": "25212c", "belly": "ebe4d8", "wing": "80695a", "shoulder": "8c4c36", "tail": "44709a", "petal": "e3c148", "bill": "2a262c", "tail_long": 1.12},
	{"id": "splendid", "name": "Splendid", "cap": "4a86cc", "ear": "62b2dc", "band": "232030", "mantle": "3558b2", "rump": "3558b2", "throat": "4a43a4", "breast": "3a5cb8", "belly": "3f66bd", "wing": "4a5f93", "tail": "3a6cae", "petal": "c65f9c", "bill": "2a262c", "chest": "232030"},
	{"id": "red_backed", "name": "Red-backed", "cap": "2a252b", "ear": "2d272c", "band": "2a252b", "mantle": "c4382a", "rump": "c4382a", "throat": "2a252b", "breast": "2a252b", "belly": "2c272c", "wing": "5d463b", "shoulder": "b8382c", "nape": "2a252b", "tail": "2d282e", "petal": "cf4a38", "bill": "2a262c", "tail_long": 0.80, "size": 0.86},
]
const ABOUT := {"size": 0.17, "coat": "feather", "speed": 0.9, "gait": "skip", "stride": 0.095, "leap": 0.030, "tucks": true, "perch": true, "hidden": ["petal"], "reach": 0.25,
		"flap": {"rate": 9.0, "high": 0.75, "low": 0.55, "glide": 0.15, "rhythm": 0.6}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var m := a.kit
	m.glow = SMOOTH
	# As round as an egg, with hardly a neck.
	a.joint("body", Vector3(0, 0.050, -0.004))
	a.loft([Vector3(0, 0.063, -0.036), Vector3(0, 0.063, -0.012), Vector3(0, 0.074, 0.010), Vector3(0, 0.091, 0.020)],
			[Vector2(0.016, 0.014), Vector2(0.0295, 0.0265), Vector2(0.0300, 0.0285), Vector2(0.0225, 0.0215)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var low: Color = c.belly.lerp(c.breast, smoothstep(0.55, 0.66, v))
				if c.has("chest"):
					low = low.lerp(c.chest, smoothstep(0.11, 0.05, absf(v - 0.70)))
				var top: Color = c.rump.lerp(c.mantle, smoothstep(0.42, 0.52, v)).lerp(c.get("nape", c.band), smoothstep(0.80, 0.90, v))
				return low.lerp(top, smoothstep(0.02, 0.36, up)), 14, 9)
	a.joint("head", Vector3(0, 0.090, 0.018), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.086, 0.100, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.086, 0.013), Vector3(0, 0.104, 0.021), Vector3(0, 0.116, 0.031), Vector3(0, 0.114, 0.050)],
			[Vector2(0.0230, 0.0215), Vector3(0.0240, 0.0225, 0.0215), Vector3(0.0240, 0.0215, 0.0195), Vector3(0.0140, 0.0125, 0.0115)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.throat.lerp(c.band, smoothstep(-0.42, -0.12, up))
				h = h.lerp(c.breast, smoothstep(0.24, 0.12, v) * smoothstep(0.0, -0.3, up))
				if c.has("ring"):  # Rusty from the bill to the eye.
					h = h.lerp(c.ring, smoothstep(0.035, 0.048, p.z) * smoothstep(0.75, 0.45, absf(up)))
				return h.lerp(c.cap, smoothstep(0.42, 0.62, up) * smoothstep(0.30, 0.42, v)), 16, 11)
	a.on("head")
	a.loft([Vector3(0, 0.1145, 0.057), Vector3(0, 0.1138, 0.067), Vector3(0, 0.1123, 0.0755)], [Vector2(0.0052, 0.0034), Vector2(0.0031, 0.0022), Vector2(0.0010, 0.0010)], c.bill, 7, 4)
	a.joint("jaw", Vector3(0, 0.111, 0.057), "head")
	a.loft([Vector3(0, 0.1110, 0.057), Vector3(0, 0.1108, 0.065), Vector3(0, 0.1106, 0.072)], [Vector2(0.0046, 0.0024), Vector2(0.0034, 0.0020), Vector2(0.0010, 0.0008)], c.bill.lightened(0.05), 6, 3)
	# The ear feathers, on a joint of their own: he spreads them to be looked at.
	a.joint("cheeks", Vector3(0, 0.109, 0.028), "head")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(s * 0.0172, 0.1085, 0.0420), Vector3(s * 0.0215, 0.1070, 0.0310), Vector3(s * 0.0195, 0.1080, 0.0170)], [Vector2(0.0030, 0.0046), Vector2(0.0042, 0.0092), Vector2(0.0032, 0.0052)], c.ear, 8, 5)
	a.joint("petal", Vector3(0, 0.112, 0.073), "head")
	if c.has("petal"):
		# Held by its narrow end, hanging across the bill to one side.
		a.sheet(4, 6, func(u: float, v: float) -> Vector3:
			var wide := 0.0085 * sqrt(maxf(1.0 - pow(1.9 * v - 0.95, 2.0), 0.0)) * lerpf(0.45, 1.15, v) + 0.0008
			return Vector3(-0.002 + 0.017 * v, 0.1135 - 0.016 * v, 0.0735 + 0.006 * sin(v * 2.4)) + Vector3(0.68, 0.72, -0.10) * (u * 2.0 - 1.0) * wide - Vector3(0, 0, 0.003 * absf(u * 2.0 - 1.0)),
				func(_u: float, v: float, _p: Vector3) -> Color: return c.petal.lightened(0.20 * smoothstep(0.9, 0.2, v)))
	a.on("head")
	if c.has("ring"):
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.0156, 0.1172, 0.0436), Vector3(0.0036, 0.0078, 0.0078), c.ring, 9, 4)
	m.glow = SMOOTH
	a.eyes(Vector3(0.0167, 0.1176, 0.0440), 0.0057, Color("54382a"), Vector3(0.84, 0.12, 0.50), 0.68)
	for s: float in [-1.0, 1.0]:
		var feathers := func(along: float, across: float) -> Color:
			var w: Color = c.wing.lerp(c.wing.darkened(0.30), smoothstep(0.55, 1.0, along) + 0.5 * smoothstep(0.3, 0.9, sin(across * 21.0)) * smoothstep(0.3, 0.6, along))
			return w.lerp(c.shoulder, smoothstep(0.46, 0.34, along + (0.0 if k.id == "variegated" else 0.35 - 0.75 * smoothstep(0.1, 0.5, 0.5 - absf(across - 0.5))))) if c.has("shoulder") else w
		Plumage.folded(a, s, [Vector3(0.0215, 0.0880, 0.016), Vector3(0.0275, 0.0730, -0.004), Vector3(0.0210, 0.0600, -0.028), Vector3(0.0100, 0.0545, -0.047)],
				[Vector2(0.0050, 0.0090), Vector2(0.0060, 0.0165), Vector2(0.0050, 0.0105), Vector2(0.0020, 0.0030)],
				func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, u), 7, 6)
		Plumage.spread(a, s, Vector3(0.018, 0.082, 0.004), 0.080, 0.050, func(along: float, across: float, _p: Vector3) -> Color:
			return feathers.call(maxf(along, across * 0.9), across * 0.4), 0.15, 0.10, 0, 9, 4)
		Plumage.leg(a, s, Vector3(0.013, 0.046, -0.004), Vector3(0.015, 0, 0.004), 0.0024, 0.014, Color("6e5a50"), 0.0095, c.belly)
	# The tail: a narrow bundle of long feathers, wider and round at its end.
	m.glow = SMOOTH
	a.joint("tail", Vector3(0, 0.068, -0.038), "body")
	var long: float = k.get("tail_long", 1.0)
	var root := Vector3(0, 0.066, -0.034)
	a.loft([root, root + Vector3(0, 0.022, -0.012) * long, root + Vector3(0, 0.060, -0.024) * long, root + Vector3(0, 0.094, -0.028) * long],
			[Vector2(0.0080, 0.0070), Vector2(0.0066, 0.0036), Vector2(0.0085, 0.0028), Vector2(0.0062, 0.0016)],
			func(u: float, v: float, _p: Vector3) -> Color: return c.tail.darkened(0.14 * float(roundi(u * 8.0) % 2)).lightened(0.16 * smoothstep(0.90, 0.98, v)), 8, 6)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":
			a.open_wings(0.0)
			if KINDS[a.kind].has("petal"):  # Brings a petal, spreads his cheeks and turns from side to side so that all of it is seen.
				var show := smoothstep(0.2, 0.9, t)
				var beat := a.clock / 1.15
				var side := lerpf(1.0, -1.0, smoothstep(0.0, 0.28, fposmod(beat, 1.0))) * (1.0 if fposmod(beat, 2.0) < 1.0 else -1.0)
				a.show_part("petal")
				a.swell("cheeks", Vector3(1.0 + 0.24 * show, 1.0 + 0.32 * show, 1.0 + 0.12 * show))
				a.tilt("body", Vector3(0.10 * show, 0.55 * side * show, 0.12 * side * show))
				a.tilt("head", Vector3(-0.06 * show, 0.22 * side * show, 0.10 * side * show))
				a.tilt("tail", Vector3(0.10 * show, 0, 0.24 * side * show))
				a.swell("body", Vector3(1.0 + 0.05 * show, 1.0, 1.0 + 0.03 * show))
			else:  # She picks about in the grass, tail up, with a look round between.
				var n := floorf(a.clock / 1.5)
				var u := fposmod(a.clock / 1.5, 1.0)
				var dip := Animal.during(u, 0.10, 0.62, 0.14)
				a.tilt("body", Vector3(0.62 * dip, 0.30 * a.chance(n) * dip, 0))
				a.tilt("head", Vector3((0.42 + 0.16 * sin(a.clock * 24.0)) * dip, 0.7 * a.chance(n + 0.5) * (1.0 - dip), 0))
				a.tilt("tail", Vector3(-0.42 * dip, 0, 0))
		"gentle":  # Four quick hops nearer, tail up, then sings with his whole body.
			a.open_wings(0.0)
			var near := smoothstep(0.0, 0.9, t) * smoothstep(4.0, 3.3, t)
			var hops := maxf(Animal.during(t, 0.0, 0.92, 0.05), Animal.during(t, 3.28, 4.0, 0.05))
			var up := absf(sin(t * PI / 0.225)) * hops
			a.slide("all", Vector3(0, 0.020 * up, 0.075 * near))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.5 * up, 0, 0))
			var song := Animal.during(t, 1.0, 3.2, 0.3)
			var trill := sin(t * 52.0)
			a.watch("head", 0.5 * song)
			a.tilt("body", Vector3((-0.24 + 0.020 * trill) * song, 0, 0))
			a.tilt("head", Vector3(-0.30 * song, 0.10 * sin(t * 3.0) * song, 0))
			a.tilt("jaw", Vector3((0.42 + 0.16 * trill) * song, 0, 0))
			a.tilt("tail", Vector3((0.16 + 0.07 * trill) * song, 0, 0))
			a.swell("body", Vector3.ONE * (1.0 + (0.05 + 0.015 * trill) * song))
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, (-0.16 - 0.05 * trill) * s * song, 0))
		"fly":  # Low and whirring, with the tail trailing.
			a.usual(what, t)
			a.tilt("body", Vector3(0.45, 0, 0))
			a.tilt("head", Vector3(-0.35, 0, 0))
			a.tilt("tail", Vector3(-1.42, 0, 0))
			a.tilt("wing_l", Vector3(-0.40, 0, 0))
			a.tilt("wing_r", Vector3(-0.40, 0, 0))
		"sleep":  # A ball of fluff with the tail let down.
			a.usual(what, t)
			a.slide("body", Vector3(0, -0.008, 0))
			a.swell("body", Vector3(1.10, 1.0, 1.08))
			a.tilt("tail", Vector3(-0.55, 0, 0))
		_:
			a.usual(what, t)
			# The tail is never quite still: a flick, and now and then a lean.
			var n := floorf(a.clock / 0.9)
			var u := fposmod(a.clock / 0.9, 1.0)
			a.tilt("tail", Vector3(-0.30 * Animal.during(u, 0.0, 0.24, 0.10) * float(a.chance(n) > -0.1), 0, 0.10 * a.chance(floorf(a.clock / 2.3))))

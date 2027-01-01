extends RefCounted
## Honeyeaters: slim, sharp and busy, with a curved bill for flowers and a good deal to say.

const KINDS := [
	{"id": "new_holland", "name": "New Holland", "crown": "29252c", "throat": "29252c", "breast": "eee8dc", "streak": "2a262c", "belly": "eee8dc", "back": "4a423c", "wing": "38322f", "panel": "d8b444", "tail": "322d2e", "side": "d8b444", "tip": "eee8dc", "eye": "f4efe4", "bill_long": 0.030},
	{"id": "spinebill", "name": "Eastern spinebill", "crown": "2d2c33", "throat": "f2ecdf", "breast": "f2ecdf", "belly": "c4a27e", "back": "7a6a5a", "nape": "9a5a3a", "bib": "8f4a2c", "wing": "5b5a5e", "panel": "77767a", "tail": "38363b", "side": "f0eadc", "tip": "38363b", "eye": "8a3c32", "bill_long": 0.047, "girth": 0.93, "size": 0.86},
	{"id": "lewins", "name": "Lewin's", "crown": "585b4b", "throat": "7c7e6a", "breast": "7b7e68", "belly": "8d8f76", "back": "63674a", "wing": "5f6343", "panel": "8f9448", "tail": "5a5f38", "side": "7e8344", "tip": "5a5f38", "eye": "90a3b2", "bill_long": 0.026, "girth": 1.10, "size": 1.08},
	{"id": "scarlet", "name": "Scarlet", "crown": "a83a30", "throat": "a83a30", "breast": "a83a30", "belly": "ddd6ca", "back": "a0372e", "wing": "2b272c", "panel": "d8d2c6", "tail": "2b272c", "side": "2b272c", "tip": "2b272c", "lores": "2b272c", "eye": "3f2a24", "bill_long": 0.026, "girth": 0.94, "tail_long": 0.80, "size": 0.66},
]
const ABOUT := {"size": 0.22, "coat": "feather", "speed": 1.0, "gait": "skip", "stride": 0.12, "leap": 0.026, "tucks": true, "perch": true, "hidden": ["flower"], "reach": 0.3, "face": {"yaw": 0.74, "top": 0.10},
		"flap": {"rate": 8.0, "high": 0.75, "low": 0.55, "glide": 0.20, "rhythm": 0.6}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.
const MOUTH := Vector3(0, 0.132, 0.128)  ## The mouth of the flower.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var m := a.kit
	var g: float = k.get("girth", 1.0)
	m.glow = SMOOTH
	# Slim, sitting half upright.
	a.joint("body", Vector3(0, 0.056, -0.008))
	a.loft([Vector3(0, 0.058, -0.052), Vector3(0, 0.073, -0.024), Vector3(0, 0.096, 0.008), Vector3(0, 0.124, 0.024)],
			[Vector2(0.0120, 0.0105) * g, Vector2(0.0262, 0.0245) * g, Vector2(0.0292, 0.0282) * g, Vector2(0.0212, 0.0208)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var row := roundi(v * 16.0)
				var col := roundi(u * 16.0)
				var low: Color = c.belly.lerp(c.breast, smoothstep(0.52, 0.66, v))
				var top: Color = c.back
				if c.has("streak"):  # Long dark dashes down a white front, closing up towards the throat.
					var dash := float((col + (row / 4) % 2) % 2 == 0 and row % 4 != 0)
					low = low.lerp(c.streak, dash * smoothstep(0.16, 0.34, v) * 0.95).lerp(c.throat, smoothstep(0.80, 0.90, v))
					top = top.lerp(c.breast, 0.40 * dash * smoothstep(0.45, 0.60, v)).lerp(c.crown, smoothstep(0.86, 0.94, v))
				if c.has("bib"):  # White breast, with a black mark coming down each side of it and a rusty bib in the middle.
					low = low.lerp(c.crown, smoothstep(0.52, 0.60, v) * smoothstep(0.42, 0.26, absf(up + 0.22)))
					low = low.lerp(c.bib, smoothstep(0.70, 0.78, v) * smoothstep(-0.62, -0.86, up))
					top = top.lerp(c.nape, smoothstep(0.66, 0.82, v))
				if c.has("lores"):
					low = c.belly.lerp(c.breast, smoothstep(0.50, 0.62, v + 0.08 * sin(u * TAU * 4.0)))
				return low.lerp(top, smoothstep(0.02, 0.32, up)), 16, 10)
	a.joint("head", Vector3(0, 0.122, 0.022), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.118, 0.132, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.118, 0.019), Vector3(0, 0.135, 0.028), Vector3(0, 0.1455, 0.039), Vector3(0, 0.1435, 0.059)],
			[Vector2(0.0212, 0.0205), Vector3(0.0218, 0.0205, 0.0195), Vector3(0.0215, 0.0185, 0.0178), Vector3(0.0115, 0.0098, 0.0094)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.throat.lerp(c.crown, smoothstep(-0.30, 0.0, up))
				if c.has("nape"):
					h = h.lerp(c.nape, smoothstep(0.30, 0.16, v) * smoothstep(0.30, 0.60, up))
				if c.has("bib"):
					h = h.lerp(c.bib, smoothstep(0.32, 0.20, v) * smoothstep(-0.62, -0.86, up))
				if c.has("lores"):
					h = h.lerp(c.lores, smoothstep(0.050, 0.058, p.z) * smoothstep(0.55, 0.25, absf(up)))
				return h, 14, 10)
	a.on("head")
	# The bill, black and bent like a thorn.
	var l: float = k.bill_long
	a.loft([Vector3(0, 0.1445, 0.064), Vector3(0, 0.1440, 0.066 + l * 0.38), Vector3(0, 0.1415, 0.066 + l * 0.74), Vector3(0, 0.1370, 0.066 + l)],
			[Vector2(0.0050, 0.0040), Vector2(0.0033, 0.0026), Vector2(0.0021, 0.0017), Vector2(0.0007, 0.0007)], Color("29252b"), 6, 6)
	a.joint("jaw", Vector3(0, 0.1410, 0.062), "head")
	a.loft([Vector3(0, 0.1412, 0.064), Vector3(0, 0.1408, 0.066 + l * 0.38), Vector3(0, 0.1385, 0.066 + l * 0.72), Vector3(0, 0.1355, 0.066 + l * 0.94)],
			[Vector2(0.0044, 0.0024), Vector2(0.0029, 0.0017), Vector2(0.0018, 0.0011), Vector2(0.0006, 0.0006)], Color("353038"), 5, 3)
	a.on("head")
	for s: float in [-1.0, 1.0]:
		var line := func(path: Array, wide: Array, color: Color) -> void:
			a.loft(path.map(func(p: Vector3) -> Vector3: return Vector3(p.x * s, p.y, p.z)), wide.map(func(w: float) -> Vector2: return Vector2(0.0016, w)), color, 5, 3)
		match k.id:
			"new_holland":  # White: a brow, a whisker, and a tuft at the ear.
				line.call([Vector3(0.0125, 0.1525, 0.0590), Vector3(0.0180, 0.1540, 0.0460), Vector3(0.0212, 0.1440, 0.0310)], [0.0008, 0.0020, 0.0010], c.belly)
				line.call([Vector3(0.0105, 0.1385, 0.0620), Vector3(0.0170, 0.1345, 0.0500), Vector3(0.0200, 0.1290, 0.0380)], [0.0009, 0.0017, 0.0008], c.belly)
				m.ball(Vector3(s * 0.0208, 0.1365, 0.0290), Vector3(0.0022, 0.0058, 0.0030), c.belly, 6, 4)
			"lewins":  # A yellow half-moon behind the eye, and a pale line running back from the bill.
				line.call([Vector3(0.0213, 0.1500, 0.0320), Vector3(0.0224, 0.1410, 0.0290), Vector3(0.0205, 0.1330, 0.0400)], [0.0016, 0.0052, 0.0016], Color("dcc765"))
				line.call([Vector3(0.0095, 0.1410, 0.0640), Vector3(0.0170, 0.1395, 0.0520), Vector3(0.0202, 0.1385, 0.0430)], [0.0012, 0.0014, 0.0008], Color("ddd08c"))
	m.glow = SMOOTH
	Face.eyes(a, Vector3(0.0128, 0.1468, 0.0492), 0.0078, {"lid": c.crown.lightened(0.10), "iris": c.eye if c.eye != null else Color("5d4836"), "yaw": ABOUT.face.yaw, "pupil": 0.60, "white": (c.eye as Color).lightened(0.12)})
	for s: float in [-1.0, 1.0]:
		var feathers := func(along: float, across: float) -> Color:
			var w: Color = c.back.lerp(c.wing, smoothstep(0.18, 0.40, along)).darkened(0.22 * smoothstep(0.75, 1.0, along))
			if k.id == "scarlet":
				w = c.wing
				return w.lerp(c.panel, 0.8 * smoothstep(0.16, 0.05, absf(across - 0.22)) * smoothstep(0.45, 0.6, along) * smoothstep(0.98, 0.85, along))
			return w.lerp(c.panel, smoothstep(0.40, 0.50, along) * smoothstep(0.95, 0.84, along) * smoothstep(0.42, 0.28, across) * (1.0 if k.id == "new_holland" else 0.7))
		Plumage.folded(a, s, [Vector3(0.0215 * g, 0.1170, 0.016), Vector3(0.0270 * g, 0.0930, -0.012), Vector3(0.0200 * g, 0.0680, -0.046), Vector3(0.0100, 0.0530, -0.078)],
				[Vector2(0.0050, 0.0090), Vector2(0.0060, 0.0175), Vector2(0.0050, 0.0105), Vector2(0.0020, 0.0028)],
				func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, u * 2.0 if u < 0.5 else 2.0 - u * 2.0), 8, 6)
		Plumage.spread(a, s, Vector3(0.018, 0.106, 0.006), 0.120, 0.058, func(along: float, across: float, _p: Vector3) -> Color:
			return feathers.call(clampf(0.25 + 0.65 * along, 0.0, 1.0) if across > 0.2 else 0.2, clampf(0.75 - along * 0.8, 0.12, 1.0)), 0.50, 0.25, 0, 8, 4)
		Plumage.leg(a, s, Vector3(0.0125, 0.061, -0.012), Vector3(0.0140, 0, 0.002), 0.0027, 0.015, Color("3a353a"), 0.0092, c.belly)
	m.glow = SMOOTH
	var long: float = k.get("tail_long", 1.0)
	var root := Vector3(0, 0.0620, -0.0480)
	Plumage.tail(a, root, root + Vector3(0, -0.026, -0.072) * long, 0.016, 0.034, func(x: float, y: float, _p: Vector3) -> Color:
		var out := absf(x * 2.0 - 1.0)
		return c.tail.darkened(0.12 * float(roundi(x * 8.0) % 2)).lerp(c.side, smoothstep(0.60, 0.80, out) * smoothstep(0.10, 0.25, y)).lerp(c.tip, smoothstep(0.88, 0.96, y)), -0.10, 8, 5)
	# What it feeds from: a sprig with trumpet flowers, one of them just at the right height.
	a.joint("flower", Vector3(0, 0, 0.050), "all")
	m.tube([Vector3(0.004, 0, 0.158), Vector3(0.010, 0.070, 0.170), Vector3(0, 0.128, 0.166)], [0.0034, 0.0028, 0.0018], Color("6a7248"), 5, 4)
	for f: Array in [[MOUTH, Vector3(0, -0.10, 1.0)], [Vector3(0.036, 0.096, 0.146), Vector3(-0.76, -0.10, 0.65)]]:
		var d: Vector3 = (f[1] as Vector3).normalized()
		a.loft([f[0], f[0] + d * 0.006, f[0] + d * 0.022, f[0] + d * 0.040], [0.0105, 0.0072, 0.0068, 0.0032], func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("5c2a34").lerp(Color("f0e2c0"), smoothstep(0.06, 0.15, v)).lerp(Color("c4506a"), smoothstep(0.24, 0.42, v)).lerp(Color("7f8a50"), smoothstep(0.84, 0.94, v)), 7, 5, Vector3.RIGHT, 0.0)
	for w: float in [0.4, 2.3, 4.3]:
		var d := Vector3(sin(w), 0.55, cos(w) * 0.8)
		var e := Vector3(cos(w), 0, -sin(w))
		a.sheet(2, 3, func(u: float, v: float) -> Vector3: return Vector3(0.007, 0.020 + w * 0.008, 0.162) + d * v * 0.036 - Vector3(0, 0.014 * v * v, 0) + e * (u - 0.5) * 0.016 * sin(PI * clampf(v * 0.85 + 0.12, 0.0, 1.0)), Color("66753f"))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":  # Bill deep in a flower, a few times over. Then it wipes it on the branch, one side and the other.
			a.open_wings(0.0)
			a.show_part("flower", smoothstep(0.0, 0.35, t))
			var round_ := fposmod(t, 6.0)
			var deep: float = float(KINDS[a.kind].bill_long)
			var ready := Animal.during(round_, 0.2, 4.0, 0.4)
			var sip := maxf(Animal.during(round_, 0.7, 1.9, 0.22), Animal.during(round_, 2.3, 3.7, 0.22))
			# The head stays level and slides in, so that the bill goes straight down the flower.
			a.tilt("body", Vector3(0.30 * ready, 0, 0))
			a.tilt("head", Vector3(-0.26 * ready + 0.03 * sin(t * 26.0) * sip, 0, 0))
			a.slide("body", Vector3(0, 0.002 * ready, 0.044 * sip - (deep - 0.026) * 0.75 * ready - 0.002 * ready))
			a.tilt("tail", Vector3(-0.15 * sip, 0, 0))
			var wipe := Animal.during(round_, 4.2, 5.8, 0.28)
			var side := sin((round_ - 4.4) * 9.0)
			a.tilt("all", Vector3(0, 0.95 * wipe, 0))
			a.tilt("body", Vector3(0.95 * wipe, 0, 0))
			a.slide("body", Vector3(0, -0.006 * wipe, 0))
			a.tilt("head", Vector3(0.30 * wipe, 0.45 * side * wipe, 0.55 * side * wipe))
			a.tilt("tail", Vector3(-0.30 * wipe, 0, 0))
		"gentle":  # In the middle of an argument. Stops. Looks at you with one eye, then with the other.
			a.open_wings(0.0)
			var row := Animal.during(t, 0.0, 0.85, 0.12)
			var chip := maxf(0.0, sin(t * 34.0))
			a.tilt("jaw", Vector3(0.50 * chip * row, 0, 0))
			a.tilt("head", Vector3(-0.14 * chip * row, -0.6 * row, 0))
			a.tilt("body", Vector3(0.16 * chip * row, 0, 0))
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, -0.20 * s * row * (0.6 + 0.4 * chip), 0))
			var still := Animal.during(t, 0.85, 3.8, 0.25)
			var other := smoothstep(2.15, 2.35, t)
			a.watch("head", 0.8 * still)
			a.tilt("body", Vector3(-0.10 * still, 0, 0))
			a.tilt("head", Vector3(0.10, lerpf(0.75, -0.75, other), lerpf(-0.20, 0.20, other)) * still)
		"fly":
			a.usual(what, t)
			a.tilt("body", Vector3(0.45, 0, 0))
			a.tilt("head", Vector3(-0.35, 0, 0))
			a.tilt("tail", Vector3(-0.20, 0, 0))
			a.tilt("wing_l", Vector3(-0.40, 0, 0))
			a.tilt("wing_r", Vector3(-0.40, 0, 0))
		"sleep":
			a.usual(what, t)
			a.slide("body", Vector3(0, -0.007, 0))
			a.swell("body", Vector3(1.08, 1.0, 1.05))
		_:
			a.usual(what, t)
			var n := floorf(a.clock / 1.3)
			a.tilt("tail", Vector3(0.16 * Animal.during(fposmod(a.clock / 1.3, 1.0), 0.0, 0.22, 0.09) * float(a.chance(n) > 0.0), 0, 0))

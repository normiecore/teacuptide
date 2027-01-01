extends RefCounted
## A black cockatoo: big, long-tailed and unhurried, with a great bill for cones and a band of colour that shows when the tail opens.

const KINDS := [
	{"id": "yellow", "name": "Yellow-tailed", "cheek": "d3b74a", "panel": "d8c273", "bill": "bdb3a2", "ring": "8f868a", "scallop": "7d7440", "comb": 0.55, "speckle": true},
	{"id": "red_male", "name": "Red-tailed, male", "panel": "c23a2c", "bill": "4a474c", "ring": "6d676e", "comb": 1.0},
	{"id": "red_female", "name": "Red-tailed, female", "panel": "d98a3c", "bill": "bdb3a2", "ring": "6d676e", "spots": "d9c25c", "comb": 0.95, "bars": true},
	{"id": "glossy", "name": "Glossy", "head": "5f4d43", "breast": "443b39", "panel": "bf3f2e", "bill": "55504f", "ring": "77706f", "comb": 0.18, "big": 1.18, "size": 0.82},
	{"id": "carnaby", "name": "Carnaby's", "cheek": "ddd6c6", "panel": "e6dfcf", "bill": "bdb3a2", "ring": "8f868a", "scallop": "8b867d", "comb": 0.55, "size": 0.92},
]
const ABOUT := {"size": 0.62, "coat": "feather", "speed": 0.5, "gait": "strut", "stride": 0.22, "tucks": true, "perch": true, "hidden": ["cone"],
		"flap": {"rate": 1.5, "high": 0.72, "low": 0.55, "glide": 0.22, "rhythm": 0.22}}
const SMOOTH := -2.56  ## Kit glow for the feathers: just enough to keep the glaze's dark clay specks from landing on the pale parts.
const INK := Color("35313a")


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {"head": INK, "breast": INK}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var big: float = k.get("big", 1.0)  # A deeper bill for she-oak cones.
	var m := a.kit
	m.glow = SMOOTH
	a.joint("body", Vector3(0, 0.120, -0.015))
	a.loft([Vector3(0, 0.122, -0.160), Vector3(0, 0.166, -0.080), Vector3(0, 0.246, 0.004), Vector3(0, 0.340, 0.040)],
			[Vector2(0.048, 0.042), Vector2(0.094, 0.086), Vector2(0.110, 0.104), Vector2(0.083, 0.080)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var f: Color = c.breast.lerp(INK, smoothstep(-0.1, 0.4, Figure.up_of(u)))
				var row := roundi(v * 15.0)
				if c.has("scallop"):  # Pale feather edges, faint.
					f = f.lerp(c.scallop, 0.50 * float(row % 2 == 0 and (roundi(u * 14.0) + row / 2) % 2 == 0) * smoothstep(0.25, 0.4, v) * smoothstep(0.3, -0.2, Figure.up_of(u)))
				if k.has("bars"):
					f = f.lerp(c.panel, 0.20 * float(row % 2) * smoothstep(0.25, 0.4, v) * smoothstep(0.3, -0.2, Figure.up_of(u)))
				return f, 14, 9)
	a.joint("head", Vector3(0, 0.325, 0.030), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.315, 0.365, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.300, 0.004), Vector3(0, 0.364, 0.030), Vector3(0, 0.412, 0.072), Vector3(0, 0.414, 0.120)],
			[Vector2(0.075, 0.072), Vector3(0.0810, 0.078, 0.070), Vector3(0.0800, 0.074, 0.060), Vector3(0.058, 0.050, 0.048)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var h: Color = INK.lerp(c.head, smoothstep(0.10, 0.35, v))
				if c.has("spots"):
					var row := roundi(v * 16.0)
					h = h.lerp(c.spots, 0.62 * float(row % 2 == 0 and (roundi(u * 14.0) + row / 2) % 2 == 0) * smoothstep(0.15, 0.3, v))
				return h, 14, 10)
	a.on("head")
	if c.has("cheek"):  # A round patch over the ear, just proud of the head.
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.0670, 0.394, 0.056), Vector3(0.0190, 0.0250, 0.0290), c.cheek, 10, 4)
	# The bill is as deep as it is long, and hooks right over.
	a.loft([Vector3(0, 0.420, 0.138), Vector3(0, 0.416, 0.170), Vector3(0, 0.390, 0.193), Vector3(0, 0.352, 0.182)],
			[Vector2(0.0330 * big, 0.0290 * big), Vector2(0.0285 * big, 0.0250 * big), Vector2(0.0175 * big, 0.0175 * big), Vector2(0.0030, 0.0042)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.bill.darkened(0.25 * smoothstep(0.55, 1.0, v)), 9, 6)
	a.loft([Vector3(0, 0.384, 0.126), Vector3(0, 0.372, 0.156), Vector3(0, 0.371, 0.172)], [Vector2(0.0265 * big, 0.0200), Vector2(0.0205 * big, 0.0135), Vector2(0.0080, 0.0045)], c.bill.darkened(0.2), 7, 2)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.0635, 0.4270, 0.096), Vector3(0.0100, 0.0185, 0.0185), c.ring, 8, 3)
	a.eyes(Vector3(0.0660, 0.4285, 0.098), 0.0135, Color("54403a"), Vector3(0.88, 0.08, 0.42), 0.70)
	# The crest, a rounded comb from the forehead back, which can lift.
	a.joint("crest", Vector3(0, 0.448, 0.118), "head")
	var comb: float = k.comb
	a.loft([Vector3(0, 0.440, 0.124), Vector3(0, 0.462 + 0.012 * comb, 0.092), Vector3(0, 0.468 + 0.020 * comb, 0.040), Vector3(0, 0.448 + 0.014 * comb, -0.020 - 0.022 * comb)],
			[Vector2(0.022, 0.012), Vector2(0.034, 0.018 + 0.016 * comb), Vector2(0.030, 0.018 + 0.018 * comb), Vector2(0.006, 0.006)],
			func(u: float, v: float, _p: Vector3) -> Color:
				if c.has("spots"):
					var row := roundi(v * 9.0)
					return INK.lerp(c.spots, 0.62 * float(row % 2 == 0 and (roundi(u * 8.0) + row / 2) % 2 == 0))
				return c.head, 8, 5)
	m.glow = SMOOTH
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.082, 0.312, 0.028), Vector3(0.105, 0.234, -0.030), Vector3(0.068, 0.146, -0.145), Vector3(0.020, 0.098, -0.262)],
				[Vector2(0.020, 0.042), Vector2(0.023, 0.078), Vector2(0.020, 0.046), Vector2(0.007, 0.010)],
				func(_u: float, v: float, _p: Vector3) -> Color: return INK.lightened(0.03 * sin(v * 30.0)), 7, 7)
		if c.has("spots"):  # A few pale dots on the shoulder, laid on the feathers.
			for at_: Vector3 in [Vector3(0.1115, 0.286, 0.010), Vector3(0.1190, 0.240, 0.010), Vector3(0.1200, 0.268, -0.040), Vector3(0.1210, 0.212, -0.054)]:
				m.ball(Vector3(at_.x * s, at_.y, at_.z), Vector3(0.0050, 0.0090, 0.0090), c.spots, 4, 2)
		Plumage.spread(a, s, Vector3(0.070, 0.292, 0.006), 0.520, 0.235, func(along: float, across: float, _p: Vector3) -> Color:
			return INK.lerp(Color("4d4850"), 0.7 * smoothstep(0.5, 1.0, across)), 0.15, 0.12, 0, 10, 4)
		_leg(a, s, Vector3(0.046, 0.115, -0.018), 0.0120, 0.048, Color("5b565c"), 0.040, INK)
	# The tail in two layers: the long black feathers on top, and the coloured ones that slide out from under them.
	var at := Vector3(0, 0.132, -0.152)
	var tip := Vector3(0, 0.052, -0.400)
	Plumage.tail(a, at, tip, 0.070, 0.074, INK, 0.7, 6, 4)
	a.joint("fan", at, "tail")
	a.sheet(10, 8, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return at + Vector3(0, -0.006, 0) + (tip - at) * v * (0.97 - 0.14 * x * x) + Vector3(x * lerpf(0.034, 0.052, v), 0.004 * (1.0 - x * x), 0), func(u: float, v: float, _p: Vector3) -> Color:
			var x := absf(u * 2.0 - 1.0)
			var p: Color = c.panel
			if k.has("bars"):  # Yellow running to orange, crossed with black.
				p = Color("d9b850").lerp(Color("cf6a34"), smoothstep(0.35, 0.8, v)).lerp(INK, 0.80 * float(roundi(v * 8.0) % 2))
			elif k.has("speckle"):
				p = p.lerp(INK, 0.45 * float((roundi(v * 8.0) + roundi(u * 10.0)) % 2))
			return INK.lerp(p, smoothstep(0.26, 0.36, v) * smoothstep(0.90, 0.80, v) * smoothstep(0.18, 0.30, x) * (smoothstep(1.0, 0.86, x) if not k.has("bars") else 1.0)))
	# What it is eating. Only there while it eats, in the bird's left foot, as with nearly all of them.
	a.joint("cone", Vector3(-0.047, 0.004, 0.020), "leg_l")
	a.loft([Vector3(-0.047, -0.012, -0.012), Vector3(-0.047, -0.012, 0.022), Vector3(-0.047, -0.012, 0.062)], [0.022, 0.034, 0.016],
			func(u: float, v: float, _p: Vector3) -> Color: return Color("8f9a55").lerp(Color("6b5338"), 0.8 * float((roundi(u * 8.0) + roundi(v * 8.0)) % 2)), 8, 4)


## Two toes in front and two behind, as every parrot has.
static func _leg(a: Animal, s: float, hip: Vector3, thick: float, toe: float, color: Color, thigh: float, feather: Color) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(hip.x * s * 1.05, thick * 0.8, 0.0)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	a.kit.tube([from, to], [thick * 1.2, thick], color, 5, 2)
	a.loft([from + Vector3(-0.15 * s * thigh, hip.y * 0.18, 0), from.lerp(to, 0.25), from.lerp(to, 0.58)], [Vector2(thigh * 0.95, thigh * 1.5), Vector2(thigh * 0.85, thigh * 1.15), Vector2(thigh * 0.45, thigh * 0.55)], feather, 7, 3)
	for each: Vector2 in [Vector2(-0.30, 1.0), Vector2(0.34, 0.9), Vector2(-0.42, -0.70), Vector2(0.38, -0.75)]:
		a.kit.tube([to, to + Vector3(each.x * toe, -thick * 0.25, each.y * toe)], [thick * 0.95, thick * 0.60], color, 4, 1)


## Opens the tail, 0 to 1, so that the panels show.
static func _fan(a: Animal, k: float) -> void:
	a.swell("fan", Vector3(1.0 + 2.6 * k, 1, 1))
	a.swell("tail", Vector3(1.0 + 0.15 * k, 1, 1))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":  # Holds a cone up in one foot and takes it to bits, stopping now and then to look about.
			a.open_wings(0.0)
			a.breathe()
			var n := floorf(t / 2.8)
			var up := Animal.during(fposmod(t, 2.8), 2.0, 2.75, 0.2) * float(int(n) % 2)
			var chew := sin(a.clock * 15.0) * (1.0 - up)
			a.tilt("leg_l", Vector3(-1.75, 0, -0.10))
			a.slide("leg_l", Vector3(0.020, 0.120, 0.085))
			a.show_part("cone")
			a.tilt("all", Vector3(0, 0, -0.05))
			a.tilt("body", Vector3(0.02, 0, 0))
			a.tilt("head", Vector3(0.42 + 0.05 * chew, -0.10, 0.10 * a.chance(floorf(a.clock * 1.1))).lerp(Vector3(0.0, 0.5, 0), up))
			a.tilt("cone", Vector3(0, 0, 0.5 * a.chance(floorf(a.clock * 0.7))))
		"gentle":  # Spreads its tail so that the colour shows, and bows, twice.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var bow := Animal.during(t, 0.5, 1.7, 0.45) + 0.8 * Animal.during(t, 1.9, 3.1, 0.45)
			_fan(a, k)
			a.tilt("body", Vector3(0.40 * bow, 0, 0))
			a.tilt("tail", Vector3(0.42 * k, 0, 0))
			a.tilt("head", Vector3(0.25 * bow - 0.10 * k, 0, 0))
			a.watch("head", 0.3 * k * (1.0 - bow))
			a.tilt("crest", Vector3(0.24 * k, 0, 0))
		"fly":
			a.usual(what, t)
			_fan(a, 0.45 + 0.35 * a.chance(floorf(a.clock * 0.25)) * smoothstep(0.0, 0.2, fposmod(a.clock * 0.25, 1.0)) * smoothstep(1.0, 0.8, fposmod(a.clock * 0.25, 1.0)))
			a.tilt("body", Vector3(0.62, 0, 0))
			a.tilt("head", Vector3(-0.50, 0, 0))
			a.tilt("tail", Vector3(-0.32, 0, 0))
			a.tilt("wing_l", Vector3(-0.62, 0, 0))
			a.tilt("wing_r", Vector3(-0.62, 0, 0))
		_:
			a.usual(what, t)
			if what == "wary":
				a.tilt("crest", Vector3(0.24, 0, 0))

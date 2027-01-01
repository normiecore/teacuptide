extends RefCounted
## An Australian pelican: a great white boat of a bird on short legs, with black wings and the longest bill there is. The pouch
## hangs from the lower half of it on a joint of its own. In "swim" the water line is at y = 0. Everything else is on land.

const KINDS := [
	{"id": "adult", "name": "Adult", "coat": "f4efe4", "dark": "26232b", "panel": 1.0, "bill": "d9aba4", "edge": "93a0b2", "nail": "d39a58", "pouch": "dcb0a4", "throat": "dcb0a4", "ring": "dfc25c", "eye": "54382c", "crest": "aaa6a4", "breast": "f4efe4", "legs": "6f7886"},
	{"id": "breeding", "name": "In breeding colours", "coat": "f4efe4", "dark": "26232b", "panel": 1.0, "bill": "dc9d94", "edge": "7388a8", "nail": "dc8a40", "pouch": "b25a50", "throat": "56658c", "ring": "cc9650", "eye": "54382c", "crest": "8f8c90", "breast": "eed796", "legs": "5f6a7a"},
	{"id": "young", "name": "Young", "coat": "ece5d8", "dark": "5c4b41", "panel": 0.35, "bill": "cdb0a8", "edge": "b0a6a4", "nail": "b8a084", "pouch": "d2bab0", "throat": "d2bab0", "ring": "d5cabb", "eye": "3e2c26", "crest": "b8a898", "breast": "ece5d8", "legs": "8b8d92"},
]
const ABOUT := {"size": 1.05, "coat": "feather", "speed": 0.32, "gait": "waddle", "stride": 0.27, "flap": {"rate": 1.35, "high": 0.50, "low": 0.36, "glide": 0.62, "rhythm": 0.14}, "perch": true, "reach": 0.9}
const SINK := 0.275  ## How far it sits down when afloat.
const HIP := 0.27


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var dark := Color(k.dark)
	var panel: float = k.panel
	var bill := Color(k.bill)
	var edge := Color(k.edge)
	var pouch := Color(k.pouch)
	var throat := Color(k.throat)
	var crest := Color(k.crest)
	var breast := Color(k.breast)
	var bright: bool = k.id == "breeding"
	var m := a.kit
	m.glow = -2.51  # Without the clay specks, which look like dirt on a white bird.
	# Body and neck in one. The neck goes forward, back and up.
	var neck := [Vector3(0, 0.530, 0.195), Vector3(0, 0.655, 0.235), Vector3(0, 0.795, 0.180), Vector3(0, 0.925, 0.168)]
	a.joint("body", Vector3(0, 0.330, -0.030))
	a.joint("neck_1", neck[0], "body")
	a.joint("neck_2", neck[1], "neck_1")
	a.joint("neck_3", neck[2], "neck_2")
	var one: int = a.names["body"]
	a._from_here(Figure._along.bind([Vector3(0, 0.310, -0.310), Vector3(0, 0.440, 0.110)] + neck, PackedInt32Array([one, one, one, a.names["neck_1"], a.names["neck_2"], a.names["neck_3"]])))
	a.loft([Vector3(0, 0.322, -0.315), Vector3(0, 0.345, -0.165), Vector3(0, 0.395, 0.010), Vector3(0, 0.455, 0.125)] + neck + [Vector3(0, 0.950, 0.186)],
			[Vector2(0.050, 0.038), Vector3(0.132, 0.098, 0.118), Vector3(0.166, 0.125, 0.160), Vector3(0.134, 0.108, 0.136), 0.083, 0.056, 0.044, 0.039, 0.036],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat.lerp(breast, 0.40 * smoothstep(-0.1, -0.7, up) * smoothstep(0.40, 0.47, p.y) * smoothstep(0.66, 0.56, p.y))
				c = c.lerp(crest, 0.7 * smoothstep(0.55, 0.9, up) * smoothstep(0.70, 0.85, p.y))
				return c.darkened(0.035 * maxf(0.0, sin(v * 70.0 + sin(u * TAU * 6.0) * 1.4))), 12, 18)
	# Tail, short and square.
	a.on("body")
	a.loft([Vector3(0, 0.325, -0.290), Vector3(0, 0.312, -0.370), Vector3(0, 0.298, -0.430)], [Vector2(0.050, 0.030), Vector2(0.062, 0.016), Vector2(0.056, 0.007)], dark, 7, 2)
	# Head: small, drawn level, with the bill as long as the neck.
	a.joint("head", Vector3(0, 0.940, 0.176), "neck_3")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.950, 0.140), Vector3(0, 0.967, 0.205), Vector3(0, 0.957, 0.285)], [Vector2(0.036, 0.036), Vector3(0.0460, 0.0430, 0.0400), Vector3(0.0260, 0.0200, 0.0220)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := coat.lerp(breast, (0.95 if bright else 0.0) * smoothstep(0.35, 0.75, up) * smoothstep(0.165, 0.19, p.z))
				return c.lerp(crest, 0.7 * smoothstep(0.35, 0.8, up) * smoothstep(0.175, 0.150, p.z)), 12, 7)
	a.loft([Vector3(0, 0.988, 0.166), Vector3(0, 0.968, 0.118), Vector3(0, 0.925, 0.096)], [Vector2(0.018, 0.012), Vector2(0.015, 0.012), Vector2(0.004, 0.004)], crest, 6, 4)
	a.loft([Vector3(0, 0.9600, 0.262), Vector3(0, 0.9565, 0.370), Vector3(0, 0.9530, 0.500), Vector3(0, 0.9500, 0.620), Vector3(0, 0.9400, 0.668)],
			[Vector3(0.0275, 0.0190, 0.005), Vector3(0.0215, 0.0125, 0.004), Vector3(0.0210, 0.0090, 0.004), Vector3(0.0225, 0.0080, 0.005), Vector3(0.0090, 0.0060, 0.008)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var c := bill.lerp(edge, 0.85 * smoothstep(0.55, 0.25, absf(Figure.up_of(u) + 0.05)) * smoothstep(0.66, 0.45, p.z))
				return c.lerp(Color(k.nail), smoothstep(0.605, 0.650, p.z)), 9, 9)
	a.joint("jaw", Vector3(0, 0.948, 0.215), "head")
	a.loft([Vector3(0, 0.9480, 0.235), Vector3(0, 0.9480, 0.370), Vector3(0, 0.9455, 0.500), Vector3(0, 0.9440, 0.640)], [Vector3(0.0270, 0.004, 0.009), Vector3(0.0205, 0.003, 0.0075), Vector3(0.0185, 0.003, 0.0065), Vector3(0.0090, 0.002, 0.005)],
			func(_u: float, v: float, _p: Vector3) -> Color: return edge.lerp(bill, 0.35 + 0.5 * v), 6, 3)
	# The pouch, soft and folded, from the throat nearly to the tip.
	a.joint("pouch", Vector3(0, 0.945, 0.230), "jaw")
	a.loft([Vector3(0, 0.930, 0.182), Vector3(0, 0.941, 0.260), Vector3(0, 0.943, 0.370), Vector3(0, 0.943, 0.490), Vector3(0, 0.942, 0.610)],
			[Vector3(0.024, 0.010, 0.026), Vector3(0.0260, 0.005, 0.050), Vector3(0.0200, 0.004, 0.044), Vector3(0.0170, 0.004, 0.026), Vector3(0.0080, 0.002, 0.005)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var c := pouch.lerp(throat, smoothstep(0.375, 0.325, p.z - (0.05 if bright else 0.0) * Figure.up_of(u)))
				if bright:  # Chrome yellow under the chin, below the blue at the root of the bill.
					c = c.lerp(Color("d9ae48"), smoothstep(-0.25, -0.60, Figure.up_of(u)) * smoothstep(0.345, 0.285, p.z))
				return c.darkened(0.07 * maxf(0.0, sin(Figure.up_of(u) * 13.0)) * smoothstep(0.20, 0.27, p.z)), 9, 8)
	a.on("head")
	for s: float in [-1.0, 1.0]:  # Bare skin round the eye, like spectacles.
		m.ball(Vector3(0.0385 * s, 0.9755, 0.226), Vector3(0.0085, 0.0168, 0.0180), Color(k.ring), 7, 3)
	a.eyes(Vector3(0.0390, 0.9760, 0.2275), 0.0122, Color(k.eye), Vector3(0.90, 0.10, 0.40), 0.62)
	m.glow = -2.51
	# Folded wings: white at the shoulder, a white panel, and black all round it.
	a.joint("folded", Vector3(0, 0.45, 0.05), "body")
	for s: float in [-1.0, 1.0]:
		a.loft([Vector3(0.099 * s, 0.470, 0.120), Vector3(0.150 * s, 0.430, 0.000), Vector3(0.128 * s, 0.385, -0.170), Vector3(0.034 * s, 0.338, -0.370)],
				[Vector2(0.030, 0.040), Vector2(0.036, 0.106), Vector2(0.038, 0.080), Vector2(0.012, 0.018)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
					var fore := smoothstep(0.16, 0.10, v)
					var open := smoothstep(0.26, 0.36, low) * smoothstep(0.86, 0.74, low + 0.30 * smoothstep(0.35, 0.6, v)) * smoothstep(0.66, 0.54, v)
					var c := dark.lightened(0.07 * maxf(0.0, sin(low * 26.0)))
					return c.lerp(coat, maxf(fore, open * panel)), 9, 8)
	for s: float in [-1.0, 1.0]:
		Plumage.spread(a, s, Vector3(0.095, 0.480, 0.060), 0.86, 0.265, func(along: float, across: float, _p: Vector3) -> Color:
			var c := dark.lightened(0.06 * maxf(0.0, sin(across * 24.0)))
			return c.lerp(coat, panel * smoothstep(0.62, 0.50, across + 0.18 * along) * smoothstep(0.62, 0.52, along) * smoothstep(0.02, 0.10, along + across * 0.3)),
			0.55, 0.16, 0, 12, 4)
		Plumage.leg(a, s, Vector3(0.075, HIP, -0.020), Vector3(0.080, 0, 0.010), 0.0190, 0.125, Color(k.legs), 0.0, null, true)
		a.loft([Vector3(0.072 * s, 0.290, -0.024), Vector3(0.076 * s, 0.215, -0.030), Vector3(0.078 * s, 0.150, -0.030)], [0.056, 0.048, 0.022], coat, 6, 2)


## Bends the three neck joints and the head.
static func bow(a: Animal, neck: Vector3, head: float, k := 1.0) -> void:
	for i in 3:
		a.tilt("neck_%d" % (i + 1), Vector3(neck[i] * k, 0, 0))
	a.tilt("head", Vector3(head * k, 0, 0))


## Down on its belly with its legs folded under. `k` is how far down.
static func sit(a: Animal, k: float) -> void:
	a.slide("all", Vector3(0, -0.225 * k, 0))
	for leg: String in ["leg_l", "leg_r"]:
		a.swell(leg, Vector3(1, 1.0 - 0.225 / HIP * k, 1))


const SUNK := Vector3(-0.62, 0.10, 0.42)  ## The neck drawn back between the shoulders, chin up on top of it.


static func sink(a: Animal, k: float) -> void:
	bow(a, SUNK, 0.0, k)
	a.slide("neck_1", Vector3(0, -0.095, -0.030) * k)


static func act(a: Animal, what: String, t: float) -> void:
	if KINDS[a.kind].id == "young":
		a.swell("all", Vector3.ONE * 0.92)
	match what:
		"swim":  # Sitting high on the water, pushing along with both feet in turn.
			a.open_wings(0.0)
			a.slide("all", Vector3(0, -SINK + 0.007 * sin(a.clock * 1.4), 0))
			a.tilt("all", Vector3(0.012 * sin(a.clock * 1.1), 0, 0.012 * sin(a.clock * 0.9)))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3.ONE * 0.001)
			var push := sin(a.way * 11.0) * clampf(a.pace * 3.0, 0.0, 1.0)
			a.slide("all", Vector3(0, 0, 0.012 * push))
			sink(a, 0.45)
			a.tilt("head", Vector3(0.42 + 0.03 * push, 0, 0))
			a.glance("head", 0.35, 4.2, 0.05)
			a.watch("head", 0.35 * a.ease_)
		"habit":  # Points its bill at the sky, then draws its chin in and pulls the pouch down over its own throat.
			a.open_wings(0.0)
			var u := fposmod(t, 7.0)
			var sky := Animal.during(u, 0.4, 3.4, 0.9)
			var pull := Animal.during(u, 3.2, 6.3, 0.8)
			bow(a, Vector3(-0.06, -0.10, -0.10), -1.02, sky)
			a.tilt("jaw", Vector3(0.10 + 0.05 * sin(u * 5.0), 0, 0) * sky)
			a.swell("pouch", Vector3(1.0 + 0.5 * sky, 1.0 + 0.45 * sky + 0.10 * sin(u * 5.0) * sky, 1.0))
			bow(a, Vector3(-0.30, 0.10, 0.30), -0.18, pull)
			a.tilt("jaw", Vector3(0.62, 0, 0) * pull)
			a.swell("pouch", Vector3(1.0 + 1.1 * pull, 1.0 + 0.75 * pull, 1.0))
			a.tilt("head", Vector3(0.32 * (1.0 - maxf(sky, pull)), 0, 0.05 * sin(u * 3.0) * pull))
			a.breathe()
		"gentle":  # Settles down with a sigh, bill on its chest.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.9, 1.0)
			var sigh := Animal.during(t, 1.0, 2.6, 0.75)
			sit(a, k)
			sink(a, 0.60 * k)
			a.swell("body", Vector3(1.0 + 0.06 * sigh, 1.0 + 0.04 * sigh, 1.0 + 0.02 * sigh))
			a.tilt("head", Vector3(lerpf(0.32, 0.98, k) - 0.10 * sigh, 0.16 * k, 0))
			a.swell("pouch", Vector3(1.0 + 0.35 * sigh, 1.0 + 0.25 * sigh, 1.0))
			a.shut = t > 1.7 and t < 2.7
		"sleep":  # Down on its belly, its head turned right round and the bill laid along its back.
			a.open_wings(0.0)
			a.shut = true
			sit(a, 1.0)
			a.breathe("body", 0.018, 0.18)
			bow(a, Vector3(-0.80, -0.85, 0.25), -0.92)
			a.slide("neck_1", Vector3(0, -0.075, 0.000))
			a.tilt("head", Vector3(0, 2.92, 0))
		"fly":  # Head drawn back on its shoulders. A few slow beats and then a long glide.
			a.usual(what, t)
			a.tilt("body", Vector3(0.26, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-0.26, 0, 0))
			bow(a, Vector3(-1.10, 0.15, 0.75), 0.12)
			a.slide("neck_1", Vector3(0, -0.130, -0.030))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.30, 0, 0))
				a.slide(leg, Vector3(0, 0.020, -0.070))
		"go", "run":  # A slow roll from foot to foot, the bill held in.
			a.usual(what, t)
			sink(a, 0.25)
			a.tilt("head", Vector3(0.42, -0.06 * sin(a.way / float(a.about.stride) * TAU), 0))
		"wary":
			a.usual(what, t)
			bow(a, Vector3(-0.08, -0.06, 0.08), 0.22)
		_:  # Stands about with its bill down, and lets its neck sink when nothing is going on.
			a.usual(what, t)
			a.tilt("head", Vector3(0.34, 0, 0))
			var beat := a.clock / 9.0
			var low := lerpf(maxf(a.chance(floorf(beat) - 1.0), 0.0), maxf(a.chance(floorf(beat)), 0.0), smoothstep(0.0, 0.12, fposmod(beat, 1.0)))
			var k := minf(low * 1.6, 1.0) * smoothstep(1.5, 3.5, t)
			sink(a, 0.8 * k)
			a.tilt("head", Vector3(0.30 * k, 0, 0))

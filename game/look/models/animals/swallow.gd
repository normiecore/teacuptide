extends RefCounted
## Swallows and martins: long narrow wings with a small bird between them, and next to no legs.

const KINDS := [
	{"id": "welcome", "name": "Welcome", "cap": "3c4458", "mask": "343a4a", "face": "a0705a", "throat": "a4735c", "breast": "d8d0c6", "belly": "e4ddd2", "back": "3e485e", "rump": "3e485e", "wing": "3a3f4e", "tip": "2b2d3c", "tail": "30343f", "spots": "efe9dc", "tail_long": 1.0, "fork": 0.62},
	{"id": "fairy", "name": "Fairy martin", "cap": "9f7460", "mask": "94705e", "throat": "ebe4d8", "breast": "eee7db", "belly": "f1ebe0", "back": "464c5c", "rump": "eee6d6", "wing": "57504e", "tip": "403b3c", "tail": "4a4648", "tail_long": 0.52, "fork": 0.0, "streaks": "a89c90", "size": 0.90},
	{"id": "tree", "name": "Tree martin", "cap": "3a4052", "mask": "333845", "brow": "a0705a", "throat": "ddd3c4", "breast": "d9cdbc", "belly": "e2d8c8", "back": "3c4457", "rump": "cdbda8", "wing": "4c4846", "tip": "383436", "tail": "413e42", "tail_long": 0.58, "fork": 0.20, "size": 0.95},
	{"id": "white_backed", "name": "White-backed", "cap": "9a8c80", "mask": "332c30", "brow": "f2ede2", "throat": "f4efe4", "breast": "f3eee3", "belly": "2c2830", "back": "f3eee4", "rump": "2c2932", "wing": "322e36", "tip": "26232b", "tail": "2b2831", "tail_long": 0.94, "fork": 0.60, "eye": "7c7470"},
]
const ABOUT := {"size": 0.21, "coat": "feather", "speed": 3.4, "gait": "skip", "stride": 0.07, "leap": 0.012, "perch": true, "reach": 0.3,
		"flap": {"rate": 6.5, "high": 0.75, "low": 0.55, "glide": 0.5, "rhythm": 0.55}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each not in ["id", "name"]:
			c[each] = Color(k[each])
	var m := a.kit
	m.glow = SMOOTH
	var white: bool = k.id == "white_backed"
	# Small and sleek, sitting low.
	a.joint("body", Vector3(0, 0.0220, -0.008))
	a.loft([Vector3(0, 0.0230, -0.044), Vector3(0, 0.0340, -0.018), Vector3(0, 0.0540, 0.006), Vector3(0, 0.0780, 0.016)],
			[Vector2(0.0125, 0.0105), Vector2(0.0250, 0.0225), Vector2(0.0280, 0.0260), Vector2(0.0225, 0.0215)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var low: Color = c.belly.lerp(c.breast, smoothstep(0.52, 0.60, v) if white else smoothstep(0.35, 0.60, v))
				if k.id == "welcome":  # The rust runs down on to the breast.
					low = low.lerp(c.throat, smoothstep(0.76, 0.86, v))
				var top: Color = c.rump.lerp(c.back, smoothstep(0.26, 0.32, v) if white else smoothstep(0.38, 0.46, v))
				return low.lerp(top, smoothstep(0.06, 0.34, up)), 14, 10)
	a.joint("head", Vector3(0, 0.0760, 0.014), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.0720, 0.0860, p.y))
	m.glow = Figure.FACE
	# Flat on top and hardly any neck.
	a.loft([Vector3(0, 0.0720, 0.011), Vector3(0, 0.0880, 0.016), Vector3(0, 0.0970, 0.028), Vector3(0, 0.0950, 0.048)],
			[Vector2(0.0225, 0.0212), Vector3(0.0238, 0.0205, 0.0210), Vector3(0.0230, 0.0170, 0.0190), Vector3(0.0130, 0.0092, 0.0105)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.throat
				if c.has("streaks"):
					h = h.lerp(c.streaks, 0.55 * float(roundi(u * 16.0) % 2) * smoothstep(-0.2, -0.5, up))
				var line := lerpf(0.0880, 0.0925, smoothstep(0.030, 0.052, p.z))
				if white:  # A dark stripe from the bill through the eye and round the back, and a pale brow over it.
					var top: Color = c.brow.lerp(c.cap, smoothstep(0.1020, 0.1065, p.y))
					h = h.lerp(c.mask, smoothstep(line - 0.004, line, p.y))
					return h.lerp(top, smoothstep(0.0965, 0.0995, p.y))
				h = h.lerp(c.mask, smoothstep(line - 0.004, line + 0.001, p.y))
				if k.id == "fairy":
					return h.lerp(c.cap, smoothstep(0.0900, 0.0960, p.y)).lerp(c.cap, smoothstep(0.016, 0.006, p.z) * smoothstep(0.0760, 0.0840, p.y))
				h = h.lerp(c.cap, maxf(smoothstep(0.0940, 0.1000, p.y), smoothstep(0.018, 0.008, p.z)))
				# Rust on the forehead.
				return h.lerp(c.get("face", c.get("brow", c.cap)), smoothstep(0.0455, 0.0515, p.z) * smoothstep(-0.2, 0.2, up)), 22, 14)
	a.on("head")
	# A tiny bill in a very wide mouth.
	var bill := Color("29252c")
	a.loft([Vector3(0, 0.0955, 0.0530), Vector3(0, 0.0948, 0.0620), Vector3(0, 0.0930, 0.0690)], [Vector2(0.0085, 0.0030), Vector2(0.0046, 0.0024), Vector2(0.0008, 0.0009)], bill, 7, 4)
	a.joint("jaw", Vector3(0, 0.0925, 0.050), "head")
	a.loft([Vector3(0, 0.0928, 0.0530), Vector3(0, 0.0924, 0.0610), Vector3(0, 0.0920, 0.0670)], [Vector2(0.0078, 0.0020), Vector2(0.0042, 0.0016), Vector2(0.0008, 0.0007)], bill.lightened(0.05), 6, 4)
	m.glow = SMOOTH
	a.eyes(Vector3(0.0166, 0.0972, 0.0385), 0.0060, c.get("eye", Color("4a3632")), Vector3(0.84, 0.10, 0.50), 0.84)
	a.on("eyes")
	m.glow = Figure.FACE
	for s: float in [-1.0, 1.0]:  # A brighter glint, for an eye in a dark face.
		m.ball(Vector3(s * 0.0215, 0.1004, 0.0414), 0.0017, Figure.GLINT, 5, 3)
	m.glow = SMOOTH
	for s: float in [-1.0, 1.0]:
		# Folded, the wings reach the end of a martin's tail and past it.
		Plumage.folded(a, s, [Vector3(0.0225, 0.0730, 0.012), Vector3(0.0275, 0.0540, -0.010), Vector3(0.0190, 0.0330, -0.048), Vector3(0.0050, 0.0200, -0.106)],
				[Vector2(0.0048, 0.0080), Vector2(0.0058, 0.0165), Vector2(0.0050, 0.0100), Vector2(0.0016, 0.0022)],
				func(u: float, v: float, _p: Vector3) -> Color:
					return c.wing.lerp(c.back if not white else c.wing, 0.6 * smoothstep(0.40, 0.15, v)).lerp(c.tip, smoothstep(0.40, 0.75, v)).lightened(0.08 * smoothstep(0.35, 0.15, u) * smoothstep(0.3, 0.5, v)), 8, 9)
		_sickle(a, s, Vector3(0.017, 0.0660, 0.004), 0.150, 0.050, func(along: float, across: float, _p: Vector3) -> Color:
			return c.wing.lerp(c.back if not white else c.wing, 0.6 * smoothstep(0.5, 0.1, across) * smoothstep(0.7, 0.3, along)).lerp(c.tip, clampf(smoothstep(0.45, 0.9, along) + 0.5 * smoothstep(0.6, 1.0, across), 0.0, 1.0)))
		Plumage.leg(a, s, Vector3(0.0100, 0.0150, -0.006), Vector3(0.0115, 0, 0.000), 0.0021, 0.0105, Color("4a3c3c"), 0.0052, c.belly)
	# Two halves of a tail, each narrowing to its outer feather.
	m.glow = SMOOTH
	a.joint("tail", Vector3(0, 0.0250, -0.042), "body")
	var root := Vector3(0, 0.0260, -0.036)
	var tip := Vector3(0, 0.0080, -0.134) - root
	var long: float = k.tail_long
	var fork: float = k.fork
	a.sheet(12, 7, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var out := absf(x)
		var reach := long * (1.0 - fork * (1.0 - pow(out, 1.3)))
		var wide := lerpf(0.0075, 0.0125 + 0.0085 * long * fork, v)
		return root + tip * v * reach + Vector3(x * wide, 0.0012 * absf(sin(u * PI * 6.0)) * v + 0.004 * (1.0 - x * x) * (1.0 - v), 0), func(u: float, v: float, _p: Vector3) -> Color:
			var t: Color = c.rump.lerp(c.tail, smoothstep(0.10, 0.30, v)).darkened(0.10 * smoothstep(0.6, 0.1, absf(sin(u * PI * 6.0))))
			if c.has("spots"):  # A pale spot on each feather, seen when the tail is open.
				t = t.lerp(c.spots, 0.85 * float(roundi(v * 7.0) == 5) * smoothstep(0.80, 0.60, absf(u * 2.0 - 1.0)) * smoothstep(0.05, 0.2, absf(u * 2.0 - 1.0)))
			return t)


## A narrow wing curved back like a sickle, with a pointed end.
static func _sickle(a: Animal, s: float, root: Vector3, span: float, chord: float, color: Variant) -> void:
	var side := "l" if s < 0.0 else "r"
	var at := Vector3(root.x * s, root.y, root.z)
	a.joint("wing_" + side, at, "body")
	a.joint("tip_" + side, at + Vector3(s * span * 0.40, 0, 0), "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(0.30, 0.52, absf(p.x - at.x) / span))
	a.sheet(13, 4, func(u: float, v: float) -> Vector3:
		var wide := chord * lerpf(1.0, 0.30, smoothstep(0.10, 0.95, u)) * sqrt(maxf(1.0 - pow(u, 5.0), 0.0009))
		var front := chord * (0.40 + 0.38 * sin(clampf(u / 0.62, 0.0, 1.0) * PI * 0.72) - 1.45 * pow(maxf(u - 0.36, 0.0) / 0.64, 1.75))
		return at + Vector3(s * u * span, (0.10 * sin(u * PI) - 0.12 * v * v) * chord, front - v * wide), color)


## Small quick steps to one side or the other. `busy` is 0 to 1.
static func _shuffle(a: Animal, t: float, busy: float) -> void:
	var step := sin(t * 15.0)
	a.slide("all", Vector3(0, 0.0045 * absf(step) * busy, 0))
	a.tilt("all", Vector3(0, 0, 0.07 * step * busy))
	a.tilt("leg_l", Vector3(0, 0, 0.18 * maxf(step, 0.0) * busy))
	a.tilt("leg_r", Vector3(0, 0, -0.18 * maxf(-step, 0.0) * busy))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":  # Twitters away with a shiver of the wings, then shuffles along and says it again.
			a.open_wings(0.0)
			var u := fposmod(t, 6.0)
			var there := smoothstep(2.3, 2.9, u) - smoothstep(5.2, 5.8, u)
			var busy := maxf(Animal.during(u, 2.25, 2.95, 0.08), Animal.during(u, 5.15, 5.85, 0.08))
			a.slide("all", Vector3(-0.060 * there, 0, 0))
			_shuffle(a, t, busy)
			var song := maxf(Animal.during(u, 0.2, 2.1, 0.2), Animal.during(u, 3.2, 5.0, 0.2))
			var note := maxf(0.0, sin(t * 23.0)) * (0.55 + 0.45 * sin(t * 5.3))
			a.tilt("body", Vector3(-0.10 * song, 0, 0))
			a.tilt("head", Vector3((-0.20 - 0.05 * note) * song, 0.35 * a.chance(floorf(t / 1.1)) * song, 0))
			a.tilt("jaw", Vector3(0.62 * note * song, 0, 0))
			a.swell("body", Vector3.ONE * (1.0 + 0.045 * song + 0.015 * note * song))
			a.tilt("tail", Vector3(0.08 * note * song, 0, 0))
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, -0.10 * s * song * (0.7 + 0.3 * sin(t * 40.0)), 0))
			a.tilt("head", Vector3(0.10, 0.8, 0) * Animal.during(u, 2.2, 2.9, 0.15) - Vector3(0, 0.8, 0) * Animal.during(u, 5.1, 5.8, 0.15))
		"gentle":  # Leans right down and has a good look at you, first with one eye and then the other.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.tilt("body", Vector3(0.50 * k, 0, 0))
			a.slide("body", Vector3(0, -0.001, 0.0) * k)
			a.watch("head", 0.4 * k)
			var side := lerpf(-1.0, 1.0, smoothstep(1.75, 2.0, t))
			a.tilt("head", Vector3(-0.22 * k, 0.32 * side * k, 0.52 * side * k))
			a.tilt("tail", Vector3((0.10 + 0.07 * sin(t * 6.0)) * k, 0, 0))
			for s: float in [-1.0, 1.0]:  # The wing tips part a little to keep it steady.
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, -0.14 * s * k, 0))
		"fly":  # A flurry of beats, then a long banking glide on curved wings.
			a.usual(what, t)
			for leg: String in ["leg_l", "leg_r"]:  # Feet drawn up into the feathers.
				a.swell(leg, Vector3.ONE * 0.6)
				a.slide(leg, Vector3(0, 0.013, -0.006))
				a.tilt(leg, Vector3(0.35, 0, 0))
			a.tilt("body", Vector3(0.66, 0, 0.32 * sin(a.clock * 1.15)))
			a.tilt("head", Vector3(-0.52, 0, -0.16 * sin(a.clock * 1.15)))
			a.tilt("tail", Vector3(-0.32, 0, 0))
			for wing: String in ["wing_l", "wing_r"]:
				a.tilt(wing, Vector3(-0.60, 0, 0))
		"sleep":
			a.shut = true
			a.open_wings(0.0)
			a.breathe("body", 0.03, 0.25)
			a.swell("body", Vector3(1.10, 0.98, 1.08))
			a.slide("head", Vector3(0, -0.008, -0.002))
			a.tilt("head", Vector3(0.20, 0, 0.08))
		"go", "run":  # On the ground it can only shuffle.
			a.usual(what, t)
			_shuffle(a, t, clampf(a.pace * 2.0, 0.0, 0.5))
		"wary":
			a.usual(what, t)
		_:
			a.usual(what, t)
			# A shrug of the wings every so often.
			var n := floorf(a.clock / 3.1)
			var shrug := Animal.during(fposmod(a.clock / 3.1, 1.0), 0.0, 0.22, 0.05) * float(a.chance(n) > 0.0)
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, -0.13 * s * shrug, 0))
			a.tilt("tail", Vector3(0.12 * shrug, 0, 0))

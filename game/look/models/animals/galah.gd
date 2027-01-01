extends RefCounted
## A galah and its near relations: round-headed, short-billed small cockatoos with a crest that says what they think.

const KINDS := [
	{"id": "eastern", "name": "Galah", "front": "b86e80", "head": "bd7486", "cap": "e8c6c6", "back": "8b8f98", "wing": "8a8e98", "tips": "62656f", "vent": "b8b6ba", "tail": "7c808a", "lining": "b86e80", "bill": "ddd2bd", "legs": "74707a", "eye": "3a2622", "ring": "a4505c", "crest": "e8c6c6", "long": 0.050},
	{"id": "corella", "name": "Little corella", "front": "ece7da", "head": "eee9dc", "cap": "eee9dc", "back": "ece7da", "wing": "e9e4d6", "tips": "dcd6c4", "vent": "e8e3d4", "tail": "e4dec8", "lining": "e6d892", "bill": "cfc8ba", "legs": "77747a", "eye": "33241f", "ring": "7f9fb8", "crest": "eee9dc", "long": 0.052, "smudge": "dd8d88"},
	{"id": "western", "name": "Western galah", "front": "cb96a0", "head": "cd98a2", "cap": "d6a4ac", "back": "b3b5b9", "wing": "b4b6bb", "tips": "8b8d95", "vent": "cfcfcf", "tail": "a3a5ab", "lining": "cf8b98", "bill": "ddd2bd", "legs": "7f7b83", "eye": "8a4034", "ring": "dcd9d2", "crest": "d6a4ac", "long": 0.046},
	{"id": "major", "name": "Major Mitchell's", "front": "dda092", "head": "dc9c90", "cap": "ece2d8", "back": "ece6da", "wing": "ece6da", "tips": "e2d8ca", "vent": "ebe3d7", "tail": "e8dfd0", "lining": "d98a78", "bill": "ddd2bd", "legs": "77747a", "eye": "8a4034", "crest": "efe9de", "long": 0.092, "bands": true},
]
const ABOUT := {"size": 0.38, "coat": "feather", "speed": 0.55, "gait": "strut", "stride": 0.15, "bob": 0.010, "tucks": true, "perch": true, "hidden": ["branch"],
		"flap": {"rate": 4.2, "high": 0.70, "low": 0.55, "glide": 0.25, "rhythm": 0.4}}
const SMOOTH := -2.56  ## Kit glow for the feathers: just enough to keep the glaze's dark clay specks off so small a bird.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var m := a.kit
	m.glow = SMOOTH
	# Deep-chested and stocky, leaning forward, and short in the tail.
	a.joint("body", Vector3(0, 0.080, -0.010))
	a.loft([Vector3(0, 0.082, -0.112), Vector3(0, 0.112, -0.052), Vector3(0, 0.168, 0.010), Vector3(0, 0.232, 0.034)],
			[Vector2(0.036, 0.031), Vector2(0.068, 0.062), Vector2(0.081, 0.076), Vector2(0.062, 0.059)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var front: Color = c.vent.lerp(c.front, smoothstep(0.24, 0.40, v))
				return front.lerp(c.back.lerp(c.vent, smoothstep(0.35, 0.15, v)), smoothstep(0.15, 0.50, Figure.up_of(u))), 14, 9)
	# Neck and head in one piece, up from the shoulders and over to the face.
	a.joint("head", Vector3(0, 0.224, 0.026), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.215, 0.250, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.205, 0.006), Vector3(0, 0.248, 0.026), Vector3(0, 0.283, 0.056), Vector3(0, 0.287, 0.088)],
			[Vector2(0.056, 0.053), Vector3(0.0615, 0.058, 0.053), Vector3(0.0605, 0.057, 0.044), Vector3(0.042, 0.035, 0.034)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.head.lerp(c.cap, smoothstep(0.15, 0.45, up) * smoothstep(0.42, 0.56, v))
				if c.has("smudge"):
					h = h.lerp(c.smudge, 0.85 * smoothstep(0.80, 0.90, v) * smoothstep(0.75, 0.35, absf(up)))
				if k.has("bands"):
					h = h.lerp(Color("cf7f74"), 0.8 * smoothstep(0.84, 0.94, v) * smoothstep(0.0, 0.5, up))
				return h.lerp(c.back, smoothstep(0.24, 0.10, v) * smoothstep(0.25, 0.6, up)), 14, 10)
	a.on("head")
	# A short deep bill, well hooked.
	a.loft([Vector3(0, 0.291, 0.106), Vector3(0, 0.288, 0.126), Vector3(0, 0.272, 0.139), Vector3(0, 0.251, 0.134)],
			[Vector2(0.0215, 0.0175), Vector2(0.0185, 0.0150), Vector2(0.0115, 0.0105), Vector2(0.0022, 0.0030)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.bill.darkened(0.14 * smoothstep(0.5, 1.0, v)), 8, 6)
	a.loft([Vector3(0, 0.268, 0.098), Vector3(0, 0.261, 0.115), Vector3(0, 0.260, 0.125)], [Vector2(0.0170, 0.0125), Vector2(0.0130, 0.0085), Vector2(0.0055, 0.0030)], c.bill.darkened(0.16), 7, 3)
	if c.has("ring"):
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.0465, 0.2945, 0.073), Vector3(0.0085, 0.0180, 0.0180), c.ring, 8, 3)
	m.glow = SMOOTH
	a.eyes(Vector3(0.0488, 0.296, 0.075), 0.0120, c.eye, Vector3(0.88, 0.08, 0.42), 0.72)
	# The crest, drawn lying flat. Its front and back halves rise by different amounts, so it opens like a fan.
	m.glow = Figure.FACE
	for i in 5:
		if i == 0:
			a.joint("crest", Vector3(0, 0.312, 0.080), "head")
		elif i == 3:
			a.joint("crest_b", Vector3(0, 0.322, 0.050), "head")
		var t := i / 4.0
		var from := Vector3(0.007 * [0.0, 1.0, -1.0, 0.8, -0.8][i], lerpf(0.314, 0.327, sqrt(t)), lerpf(0.084, 0.044, t))
		var long: float = k.long * lerpf(1.0, 0.78, t)
		var out: float = [0.0, 1.0, -1.0, 0.8, -0.8][i]
		var lie := Basis(Vector3.RIGHT, -[0.0, 0.18, 0.36, 0.22, 0.42][i]) * long
		a.loft([from, from + lie * Vector3(0.06 * out, 0.10, -0.38), from + lie * Vector3(0.16 * out, 0.14, -0.74), from + lie * Vector3(0.32 * out, 0.40, -1.05)],
				[Vector2(0.011, 0.011), Vector2(0.0130, 0.0135), Vector2(0.0105, 0.0125), Vector2(0.0015, 0.0020)],
				func(_u: float, v: float, _p: Vector3) -> Color:
					if not k.has("bands"):
						return c.crest
					var b := v * 13.0
					var red := Color("c4473f")
					return red if b < 4.6 else (Color("dfb23f") if b < 6.6 else (red if b < 8.6 else c.crest)), 4, 9 if k.has("bands") else 4)
	m.glow = SMOOTH
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.060, 0.212, 0.026), Vector3(0.077, 0.160, -0.016), Vector3(0.050, 0.100, -0.096), Vector3(0.016, 0.068, -0.168)],
				[Vector2(0.015, 0.030), Vector2(0.017, 0.055), Vector2(0.015, 0.033), Vector2(0.005, 0.008)],
				func(u: float, v: float, _p: Vector3) -> Color: return c.wing.lerp(c.tips, maxf(smoothstep(0.60, 0.95, v), 0.75 * smoothstep(0.30, 0.02, u) * smoothstep(0.35, 0.55, v))), 7, 6)
		# Seen from above the wing is plain. The colour is in its lining.
		Plumage.spread(a, s, Vector3(0.052, 0.200, 0.008), 0.300, 0.150, func(along: float, across: float, _p: Vector3) -> Color:
			return c.wing.lerp(c.tips, maxf(smoothstep(0.65, 0.95, across), smoothstep(0.60, 0.90, along))), 0.35, 0.25, 0, 8, 3)
		Plumage.spread(a, s, Vector3(0.052, 0.195, 0.008), 0.300, 0.150, func(along: float, across: float, _p: Vector3) -> Color:
			return c.lining.lerp(c.wing, smoothstep(0.35, 0.65, across + along * 0.25)).lerp(c.tips, maxf(smoothstep(0.65, 0.95, across), smoothstep(0.60, 0.90, along))), 0.35, 0.25, 0, 7, 3)
		_leg(a, s, Vector3(0.034, 0.078, -0.012), 0.0085, 0.034, c.legs, 0.029, c.vent.lerp(c.front, 0.35))
	Plumage.tail(a, Vector3(0, 0.090, -0.108), Vector3(0, 0.052, -0.222), 0.052, 0.080, func(_x: float, y: float, _p: Vector3) -> Color:
		return c.vent.lerp(c.tail, smoothstep(0.1, 0.5, y)).lerp(c.tips, 0.7 * smoothstep(0.6, 1.0, y)), 0.45, 6, 5)
	# The dead branch it plays on. The feet are the middle of this drawing, so that it can stay upright while the bird is not.
	a.joint("branch", Vector3.ZERO, "all")
	m.tube([Vector3(0.125, -0.470, -0.250), Vector3(0.140, -0.250, -0.240), Vector3(0.125, -0.050, -0.130), Vector3(0.030, 0.006, 0.0), Vector3(-0.125, 0.016, 0.012)],
			[0.019, 0.016, 0.014, 0.0105, 0.006], Color("9a8d7c"), 6, 8)
	m.tube([Vector3(0.140, -0.220, -0.232), Vector3(0.200, -0.120, -0.260)], [0.010, 0.005], Color("9a8d7c"), 4, 1)


## Two toes in front and two behind, as every parrot has.
static func _leg(a: Animal, s: float, hip: Vector3, thick: float, toe: float, color: Color, thigh: float, feather: Color) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(hip.x * s * 1.05, thick * 0.8, 0.0)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	a.kit.tube([from, to], [thick * 1.2, thick], color, 5, 2)
	a.loft([from + Vector3(-0.15 * s * thigh, hip.y * 0.18, 0), from.lerp(to, 0.25), from.lerp(to, 0.58)], [Vector2(thigh * 0.95, thigh * 1.5), Vector2(thigh * 0.85, thigh * 1.15), Vector2(thigh * 0.45, thigh * 0.55)], feather, 7, 3)
	for each: Vector2 in [Vector2(-0.30, 1.0), Vector2(0.34, 0.9), Vector2(-0.42, -0.70), Vector2(0.38, -0.75)]:
		a.kit.tube([to, to + Vector3(each.x * toe, -thick * 0.25, each.y * toe)], [thick * 0.95, thick * 0.60], color, 4, 1)


## 0 is flat and 1 is right up.
static func _crest(a: Animal, k: float) -> void:
	a.tilt("crest", Vector3(1.28 * k, 0, 0))
	a.tilt("crest_b", Vector3(1.12 * k, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"habit":  # Hangs by its feet from a branch, swinging, and throws its wings open for the fun of it.
			var swing := 0.24 * sin(a.clock * 2.3) * smoothstep(0.2, 1.2, t)
			var beat := fposmod(t, 3.4)
			var open := Animal.during(beat, 0.7, 2.6, 0.22)
			a.tilt("all", Vector3(swing, 0, PI))
			a.slide("all", Vector3(0, 0.455, 0))
			a.tilt("branch", Vector3(swing, 0, -PI))
			a.show_part("branch")
			a.open_wings(open)
			var f := sin(a.clock * 13.0)
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.tilt("wing_" + side, Vector3(-0.35, 0, s * (0.30 + 0.24 * f)))
				a.tilt("tip_" + side, Vector3(0, 0, s * 0.16 * sin(a.clock * 13.0 - 1.1)))
			a.tilt("body", Vector3(-0.30 - 0.5 * swing, 0, 0))
			a.tilt("head", Vector3(-0.38, 0.5 * a.chance(floorf(a.clock * 0.8)), 0.40 * a.chance(floorf(a.clock * 0.8) + 0.5)))
			_crest(a, 0.15 + 0.85 * open)
		"gentle":  # Puts its head on one side, and its crest goes up and down while it thinks about you.
			a.open_wings(0.0)
			a.breathe()
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.watch("head", 0.7 * k)
			a.tilt("head", Vector3(0.06 * k, 0, 0.42 * k))
			_crest(a, Animal.during(t, 0.4, 1.5, 0.3) + 0.9 * Animal.during(t, 1.9, 3.5, 0.4))
		"go", "run":
			a.usual(what, t)
			a.tilt("all", Vector3(0, 0, 0.085 * sin(a.way / float(ABOUT.stride) * TAU)))  # The waddle.
		"fly":
			a.usual(what, t)
			a.tilt("body", Vector3(0.58, 0, 0))
			a.tilt("head", Vector3(-0.44, 0, 0))
			a.tilt("tail", Vector3(-0.25, 0, 0))
			a.swell("tail", Vector3(1.35, 1, 1))
			a.tilt("wing_l", Vector3(-0.58, 0, 0))
			a.tilt("wing_r", Vector3(-0.58, 0, 0))
		"wary":
			a.usual(what, t)
			_crest(a, 1.0)
		"sleep":
			a.usual(what, t)
		_:
			a.usual(what, t)
			var n := floorf(a.clock / 3.0)
			if a.chance(n + 0.3) > 0.45:  # Now and then something is worth raising it for.
				_crest(a, 0.8 * Animal.during(fposmod(a.clock, 3.0), 0.2, 1.7, 0.3))

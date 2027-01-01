extends RefCounted
## A Christmas beetle and four other beetles that shine: a broad brown-gold one, a jewel beetle, a ladybird and a golden stag.

## The body of each: `wide` and `high` of the wing cases, `long` from their shoulders to their tip, `front` how wide the
## shoulders are, `most` how far back they are widest, `square` how blunt the end is.
const KINDS := [
	{"id": "gold_green", "name": "King Christmas beetle", "case": "a8914a", "case_low": "6f9455", "shield": "7fa055", "shield_low": "b08a4c", "head": "a07a4a", "leg": "7a4634", "foot": "2b2a2e", "under": "57945a",
			"wide": 0.0330, "high": 0.0265, "long": 0.066, "front": 0.80, "most": 0.60, "square": 2.7},
	{"id": "brown_gold", "name": "Washerwoman beetle", "case": "b98350", "case_low": "9a6440", "shield": "8a4d3a", "shield_low": "77784a", "head": "93583c", "leg": "854a34", "foot": "2c2f2d", "under": "6a4038",
			"wide": 0.0320, "high": 0.0255, "long": 0.066, "front": 0.82, "most": 0.62, "square": 2.7},
	{"id": "jewel", "name": "Banded jewel beetle", "case": "d9963f", "case_low": "c9722f", "shield": "3f8068", "shield_low": "2f6a6c", "head": "3a7562", "leg": "2f6660", "foot": "28404a", "under": "3a7a64",
			"wide": 0.0225, "high": 0.0190, "long": 0.075, "front": 0.90, "most": 0.30, "square": 1.75},
	{"id": "ladybird", "name": "Common spotted ladybird", "whole": 0.58, "case": "cf7d48", "case_low": "c06c3c", "shield": "e6cfa4", "shield_low": "e6cfa4", "head": "e0c69a", "leg": "a56a3c", "foot": "6a4530", "under": "8a5636",
			"wide": 0.0390, "high": 0.0370, "long": 0.080, "front": 0.62, "most": 0.45, "square": 2.1},
	{"id": "stag", "name": "Golden stag beetle", "whole": 0.86, "case": "7d9c46", "case_low": "a8973f", "shield": "6f9a48", "shield_low": "b09a44", "head": "8f9a44", "leg": "4f7a5a", "foot": "2f3a34", "under": "4a7a50",
			"wide": 0.0245, "high": 0.0200, "long": 0.058, "front": 0.88, "most": 0.55, "square": 3.0},
]
const ABOUT := {"size": 0.11, "coat": "beetle", "speed": 0.10, "gait": "crawl", "stride": 0.036, "flap": {"rate": 15.0, "high": 0.85, "low": 0.35, "glide": 0.0}, "reach": 0.25}

const LOW := 0.0145  ## How high the edge of the wing cases is.
const BACK := -0.056  ## Where they end.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var m := a.kit
	m.stuff = "smooth"
	var wide: float = k.wide
	var high: float = k.high
	var long: float = k.long
	var root := BACK + long  # The shoulders.
	var under := Color(k.under)
	a.joint("body", Vector3(0, LOW, 0))
	a.joint("legs_a", Vector3(0, LOW, 0))
	a.joint("legs_b", Vector3(0, LOW, 0))
	a.on("body")
	# What the cases cover: soft and dark on top, shining below, with the tail tip just showing.
	var tip := 0.0035 if id != "ladybird" else -0.002
	a.loft([Vector3(0, LOW + 0.001, BACK + 0.010 - tip), Vector3(0, LOW + 0.002, root - long * 0.5), Vector3(0, LOW + 0.002, root + (0.004 if id != "ladybird" else -0.004))],
			[Vector3(wide * 0.50, high * 0.32, 0.006), Vector3(wide * 0.88, high * 0.70, 0.010), Vector3(wide * 0.80, high * 0.55, 0.008) * (1.0 if id != "ladybird" else 0.72)],
			func(u: float, _v: float, _p: Vector3) -> Color: return under.lerp(Color("4a3b34"), smoothstep(0.35, 0.8, Figure.up_of(u))), 8, 3)
	for s: float in [-1.0, 1.0]:
		_wing(a, k, s, root)
		_case(a, k, s, root)
	_front(a, k, root)
	_legs(a, k, root)


## A point on a wing case: `u` from the middle seam to the edge, `v` from the shoulder to the tip.
static func _on_case(k: Dictionary, s: float, u: float, v: float, proud := 0.0) -> Vector3:
	var most: float = k.most
	var w: float = lerpf(k.front, 1.0, sin(minf(v / most, 1.0) * PI * 0.5))
	if v > most:
		w *= pow(maxf(1.0 - pow((v - most) / (1.0 - most), k.square), 0.0), 0.5)
	var h: float = lerpf(0.80, 1.0, sin(minf(v / 0.40, 1.0) * PI * 0.5)) if k.id != "ladybird" else lerpf(0.52, 1.0, sin(minf(v / 0.45, 1.0) * PI * 0.5))
	if v > 0.40:
		h *= pow(maxf(1.0 - pow((v - 0.40) / 0.605, 2.5), 0.0), 0.5)
	var b := u * PI * 0.5
	var r := 1.0 + proud
	return Vector3(s * (0.0003 + pow(sin(b), 0.88) * float(k.wide) * w * r), LOW - 0.003 * sin(b) + cos(b) * float(k.high) * h * r + proud * 0.012, BACK + float(k.long) * (1.0 - v))


static func _case(a: Animal, k: Dictionary, s: float, root: float) -> void:
	var id: String = k.id
	var top := Color(k.case)
	var low := Color(k.case_low)
	var dark := Color("2b2a32")
	a.joint("case_l" if s < 0.0 else "case_r", Vector3(s * float(k.wide) * 0.35, LOW + float(k.high) * 0.75, root - 0.002), "body")
	var rows := 18 if id == "jewel" else 9
	a.sheet(5, rows, func(u: float, v: float) -> Vector3: return _on_case(k, s, u, pow(v, 0.85)), func(u: float, v: float, _p: Vector3) -> Color:
		var row := roundi(v * rows)
		var c := top.lerp(low, smoothstep(0.30, 1.0, u))
		if id == "jewel":  # Blue-green at the shoulders and in three bands, with a red edge.
			if row <= 1 or row in [6, 7, 11, 12, 16, 17, 18]:
				return Color("2f5f6a")
			return Color("d9a548").lerp(Color("bc5636"), smoothstep(0.45, 1.0, u))
		if u < 0.01:
			return c.darkened(0.38)
		if id == "ladybird":
			return c
		# Fine lines pricked along them, and a sheen that changes with the slope.
		return c.darkened(0.10 if roundi(u * 5.0) % 2 == 0 else 0.0).lerp(Color("c9a75c") if id != "stag" else Color("5f9a62"), 0.45 * smoothstep(0.5, 0.0, absf(u - 0.36) * 2.0) * smoothstep(0.75, 0.2, v)))
	if id == "ladybird":  # Nine spots on each, eighteen in all.
		for at: Vector3 in [Vector3(0.20, 0.13, 0.9), Vector3(0.62, 0.15, 1.0), Vector3(0.22, 0.36, 1.05), Vector3(0.55, 0.40, 1.15), Vector3(0.86, 0.37, 0.9), Vector3(0.21, 0.61, 1.05), Vector3(0.56, 0.64, 1.1), Vector3(0.86, 0.62, 0.85), Vector3(0.36, 0.83, 0.9)]:
			a.sheet(7, 1, func(u: float, v: float) -> Vector3:
				var b := u * TAU
				return _on_case(k, s, at.x + cos(b) * v * 0.088 * at.z, at.y + sin(b) * v * 0.068 * at.z, 0.035 - 0.022 * v), dark)


## The flying wing, drawn straight out. It is folded away under its case at rest.
static func _wing(a: Animal, k: Dictionary, s: float, root: float) -> void:
	var span: float = 0.096 if k.id != "ladybird" else 0.090
	var from := Vector3(s * float(k.wide) * 0.42, LOW + float(k.high) * 0.66, root - 0.008)
	a.joint("wing_l" if s < 0.0 else "wing_r", from, "body")
	a.sheet(6, 3, func(u: float, v: float) -> Vector3:
		var full := sqrt(maxf(1.0 - pow(u, 4.0), 0.004))
		var deep := 0.030 * lerpf(0.35, 1.0, smoothstep(0.0, 0.6, u)) * full
		return from + Vector3(s * span * u, 0.004 * sin(PI * u), -0.012 * u * u - 0.006 * (1.0 - full) - deep * v), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("8a6a4c") if v < 0.01 else Color("dccfb6").lerp(Color("b79e78"), 0.5 * u if v < 0.4 else 0.0))


static func _front(a: Animal, k: Dictionary, root: float) -> void:
	var id: String = k.id
	var m := a.kit
	var wide: float = k.wide * float(k.front)
	var high: float = k.high
	var top := Color(k.shield)
	var low := Color(k.shield_low)
	var head := Color(k.head)
	var dark := Color("2b2a32")
	var bug := id == "ladybird"
	# The neck shield: as wide as the cases behind, narrower in front.
	var deep := 0.019 if not bug else 0.013
	var face := root + deep
	var h0 := high * (0.80 if not bug else 0.50)
	a.loft([Vector3(0, LOW, root - 0.001), Vector3(0, LOW - 0.0005, root + deep * 0.5), Vector3(0, LOW - 0.001, face)],
			[Vector3(wide * 0.97, h0, 0.009), Vector3(wide * 0.93, h0 * 0.93, 0.009), Vector3(wide * 0.62, h0 * 0.66, 0.007)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				if up < (-0.15 if not bug else -0.6):
					return Color(k.under)
				if bug:  # Cream, with dark marks in the middle.
					return dark if up > 0.95 or (up > 0.40 and up < 0.60 and v > 0.2 and v < 0.5) else top
				return low.lerp(top, smoothstep(0.1, 0.75, up)).lerp(Color("d0b060"), 0.35 * smoothstep(0.35, 0.0, absf(up - 0.55)) if id != "jewel" else 0.0), 9 if not bug else 12, 4, Vector3.RIGHT, 0.35)
	if not bug:  # The small three-sided plate where the cases meet.
		a.sheet(2, 2, func(u: float, v: float) -> Vector3: return _on_case(k, 1.0 if u > 0.5 else -1.0, absf(u - 0.5) * 0.44 * (1.0 - v), 0.005 + 0.125 * v, 0.045), top.darkened(0.12))
	a.joint("head", Vector3(0, LOW + 0.004, face - 0.002), "body")
	m.glow = Figure.FACE
	var hw := wide * (0.56 if not bug else 0.50)
	var hl := 0.016 if not bug else 0.011
	var y := LOW + 0.0035
	# A square, turned-up lip on the leaf eaters.
	var lip := {"jewel": 0.50, "ladybird": 0.55, "stag": 0.60}.get(id, 0.74) as float
	a.loft([Vector3(0, y, face - 0.003), Vector3(0, y - 0.0005, face + hl * 0.45), Vector3(0, y - 0.002, face + hl * 0.85)],
			[Vector2(hw, 0.0100), Vector2(hw * 0.95, 0.0088), Vector2(hw * lip, 0.0045)],
			func(u: float, v: float, _p: Vector3) -> Color: return head.darkened(0.25 * smoothstep(0.86, 0.95, v) + 0.25 * smoothstep(-0.2, -0.7, Figure.up_of(u))) if not bug else (dark if v < 0.45 else head), 8, 4, Vector3.RIGHT, 0.5)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * hw * 0.88, y + 0.0032, face + hl * 0.38)
		m.ball(at, Vector3(0.0050, 0.0056, 0.0056), Color("2a2128"), 7, 5)
		m.ball(at + Vector3(s * 0.0022, 0.0031, 0.0034), 0.0014, Figure.GLINT, 4, 3)
	a.joint("feelers", Vector3(0, y - 0.002, face + hl * 0.6), "head")
	for s: float in [-1.0, 1.0]:
		var from := Vector3(s * hw * 0.62, y - 0.002, face + hl * 0.62)
		var fine := Color("6a4232") if id != "jewel" else Color("2f5a58")
		if id == "jewel":  # Plain saw-edged threads.
			m.tube([from, from + Vector3(s * 0.010, 0.004, 0.008), from + Vector3(s * 0.017, 0.002, 0.014)], [0.0010, 0.0013, 0.0007], fine, 4, 2)
			continue
		var knee := from + Vector3(s * 0.008, 0.003, 0.006)
		m.tube([from, knee], [0.0009, 0.0009], fine, 4, 1)
		m.ball(knee + Vector3(s * 0.0022, 0.0002, 0.0022), Vector3(0.0036, 0.0020, 0.0028) * (0.65 if bug else 1.0), fine.lightened(0.10), 5, 3)
	if id == "stag":  # Jaws held straight out in front and turned up, hairy along the inside.
		for s: float in [-1.0, 1.0]:
			m.tube([Vector3(s * hw * 0.45, y - 0.001, face + hl * 0.7), Vector3(s * hw * 0.60, y, face + hl + 0.007), Vector3(s * hw * 0.22, y + 0.005, face + hl + 0.015)], [0.0036, 0.0030, 0.0010], Color("8a9444"), 5, 4)
	m.glow = 0.0


static func _legs(a: Animal, k: Dictionary, root: float) -> void:
	var m := a.kit
	var leg := Color(k.leg)
	var foot := Color(k.foot)
	var wide: float = k.wide
	var bug: bool = k.id == "ladybird"
	var fat := 0.0032 if not bug else 0.0024
	var out := 0.016 if not bug else 0.009
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var j := i % 3
		a.on("legs_a" if (j == 1) == (s > 0.0) else "legs_b")  # Front and back of one side with the middle of the other.
		var z: float = [root + 0.007, root - 0.012, root - 0.026][j]
		var ahead: float = [0.013, -0.001, -0.017][j]
		var far := out + (0.003 if j == 2 else 0.0)
		m.tube([Vector3(s * wide * 0.45, 0.012, z), Vector3(s * (wide * 0.90 + far * 0.40), 0.0145, z + ahead * 0.35), Vector3(s * (wide + far * 0.80), 0.0030, z + ahead * 0.85), Vector3(s * (wide + far * 1.15), 0.0012, z + ahead * 1.50)],
				[fat, fat * 1.05, fat * 0.72, 0.0009], func(_u: float, v: float, _p: Vector3) -> Color: return leg if v < 0.62 else foot, 4, 4)


## The wing cases: 0 shut, 1 lifted and held out for flying.
static func _open(a: Animal, much: float) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("case_l" if s < 0.0 else "case_r", Vector3(0.50 * much, -s * 0.62 * much, s * 0.75 * much))


## Three feet down while three step.
static func _walk(a: Animal, k: float, much := 1.0) -> void:
	for set_ in 2:
		var b := fposmod(k + 0.5 * set_, 1.0)
		var on := b < 0.5
		var z := lerpf(0.009, -0.009, b * 2.0) if on else lerpf(-0.009, 0.009, smoothstep(0.0, 1.0, b * 2.0 - 1.0))
		a.slide("legs_a" if set_ == 0 else "legs_b", Vector3(0, 0.0 if on else 0.0045 * sin((b * 2.0 - 1.0) * PI), z) * much)
	a.tilt("body", Vector3(0, 0.035 * sin(k * TAU), 0.030 * sin(k * TAU)) * much)


static func _whirr(a: Animal, k: float) -> void:
	_open(a, k)
	a.open_wings(k)
	var b := sin(a.clock * TAU * 15.0)
	for s: float in [-1.0, 1.0]:
		a.tilt("wing_l" if s < 0.0 else "wing_r", Vector3(0, 0, s * (0.30 + 0.60 * b) * k))


## In the air the legs trail and are drawn up.
static func _tuck(a: Animal, k: float) -> void:
	for set_: String in ["legs_a", "legs_b"]:
		a.tilt(set_, Vector3(-0.16 * k, 0, 0))
		a.swell(set_, Vector3(1.0 - 0.12 * k, 1.0, 1.0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	var feel := func(much: float) -> void:
		a.tilt("feelers", Vector3(0.22 * a.chance(floorf(a.clock * 2.6)), 0.10 * a.chance(floorf(a.clock * 1.9) + 0.5), 0) * much)
	match what:
		"go", "run":
			a.open_wings(0.0)
			_walk(a, a.way / float(ABOUT.stride), clampf(a.pace * 30.0, 0.0, 1.0))
			feel.call(1.0)
		"fly":  # A heavy, willing flier, tail low, that never quite goes straight.
			_whirr(a, 1.0)
			_tuck(a, 1.0)
			a.tilt("all", Vector3(-0.38, 0.12 * sin(a.clock * 1.7), 0.16 * sin(a.clock * 2.3)))
			a.slide("all", Vector3(0.012 * sin(a.clock * 2.3), 0.010 * sin(a.clock * 3.1), 0))
		"habit":  # Walks into something twice, backs off, and opens its cases to think about flying.
			var beat := fposmod(t, 5.0)
			var bump := 0.0
			for i in 3:
				bump += smoothstep(0.25 + i * 0.7, 0.55 + i * 0.7, beat) * smoothstep(0.92 + i * 0.7, 0.62 + i * 0.7, beat)
			var up := Animal.during(beat, 2.6, 4.7, 0.45)
			_open(a, up)
			a.open_wings(smoothstep(0.35, 1.0, up))
			for s: float in [-1.0, 1.0]:
				a.tilt("wing_l" if s < 0.0 else "wing_r", Vector3(0, -s * 0.75 * (1.0 - 0.5 * up), s * (0.12 + 0.10 * sin(a.clock * 60.0) * up)))
			a.slide("body", Vector3(0, 0.0012 * up, 0.007 * bump))
			a.tilt("body", Vector3(-0.07 * bump - 0.05 * up, 0, 0))
			a.tilt("head", Vector3(0.18 * bump, 0, 0))
			feel.call(1.0)
		"gentle":  # Walks up to you, lifts off as far as your knee would be if you were smaller, and comes down again.
			var on := smoothstep(0.0, 1.1, t) * smoothstep(3.9, 3.0, t)
			var up := Animal.during(t, 1.3, 3.1, 0.55)
			var k := smoothstep(0.0, 0.35, up)
			_whirr(a, k)
			_tuck(a, up)
			_walk(a, t * 2.4, (1.0 - k) * Animal.during(t, 0.0, 3.9, 0.2))
			a.slide("all", Vector3(0, 0.085 * up, 0.045 * on))
			a.tilt("all", Vector3(-0.30 * up, 0, 0.10 * up * sin(t * 5.0)))
			a.watch("head", 0.4 * on, 0.3)
			feel.call(1.0 - k)
		"sleep":  # Down flat with its feet drawn in.
			a.open_wings(0.0)
			a.slide("body", Vector3(0, -0.0035, 0))
			a.tilt("head", Vector3(0.25, 0, 0))
			a.tilt("feelers", Vector3(0.5, 0, 0))
			for set_: String in ["legs_a", "legs_b"]:
				a.swell(set_, Vector3(0.86, 1.0, 0.90))
			a.breathe("body", 0.010, 0.22)
		"wary":
			a.open_wings(0.0)
			a.slide("body", Vector3(0, -0.0025, 0))
			a.tilt("feelers", Vector3(0.45, 0, 0))
		_:
			a.open_wings(0.0)
			a.breathe("body", 0.008, 0.5)
			a.glance("head", 0.18, 2.2, 0.10)
			a.watch("head", 0.3 * a.ease_, 0.35)
			feel.call(1.0)

extends RefCounted
## A lyrebird: a brown bird the shape of a slim hen, with strong feet and a train longer than itself. The male's train is two
## banded feathers with a silver veil between them, which it throws forward over its head to dance.

const KINDS := [
	{"id": "male", "name": "Superb, male", "back": "645950", "breast": "8b837a", "throat": "80624f", "wing": "705241", "head": "5d534c", "train": 0.60, "lyre": 0.60, "lyre_wide": 0.048, "lace": true,
		"top": "6d5c4e", "under": "e6e1d6", "band": "a4683c", "pale": "ddd0b8", "tip": "2e2827"},
	{"id": "female", "name": "Superb, female", "back": "76685b", "breast": "968778", "throat": "856a58", "wing": "785843", "head": "6a594d", "train": 0.42, "lyre": 0.42, "lyre_wide": 0.030, "lace": false,
		"top": "6a5344", "under": "8c7a6a", "band": "94603c", "pale": "a28b72", "tip": "4c3c33"},
	{"id": "alberts", "name": "Albert's", "back": "6e4634", "breast": "937560", "throat": "8e5c42", "wing": "704231", "head": "64534a", "train": 0.55, "lyre": 0.45, "lyre_wide": 0.040, "lace": true,
		"top": "3e3029", "under": "9a9692", "band": "4c4644", "pale": "585250", "tip": "332d2c"},
	{"id": "young", "name": "Young male", "back": "7f7060", "breast": "a59888", "throat": "9a7558", "wing": "7f624e", "head": "766658", "train": 0.36, "lyre": 0.0, "lyre_wide": 0.0, "lace": false,
		"top": "66503f", "under": "85705d", "band": "66503f", "pale": "66503f", "tip": "4c3b30"},
]
const ABOUT := {"size": 0.95, "coat": "feather", "speed": 0.75, "gait": "strut", "stride": 0.30, "bob": 0.028, "flap": {"rate": 4.6, "high": 0.7, "low": 0.6, "glide": 0.45}, "reach": 0.8}
const ROOT := Vector3(0, 0.236, -0.105)


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var m := a.kit
	var back := Color(k.back)
	var breast := Color(k.breast)
	var throat := Color(k.throat)
	var wing := Color(k.wing)
	var head := Color(k.head)
	a.joint("body", Vector3(0, 0.185, -0.010))
	a.loft([Vector3(0, 0.226, -0.150), Vector3(0, 0.212, -0.080), Vector3(0, 0.212, 0.010), Vector3(0, 0.248, 0.080)],
			[Vector2(0.030, 0.026), Vector2(0.064, 0.062), Vector2(0.074, 0.074), Vector2(0.050, 0.052)], func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return breast.lerp(back, smoothstep(-0.45, 0.25, up)).lerp(throat, 0.7 * smoothstep(0.80, 1.0, v) * smoothstep(0.2, -0.5, up)), 12, 5)
	a.joint("head", Vector3(0, 0.285, 0.095), "body")
	m.glow = Figure.FACE * 0.7
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.240, 0.310, p.y))
	a.loft([Vector3(0, 0.225, 0.050), Vector3(0, 0.290, 0.098), Vector3(0, 0.345, 0.110)], [0.050, Vector2(0.032, 0.034), Vector2(0.028, 0.030)], func(u: float, v: float, _p: Vector3) -> Color:
		return throat.lerp(head, smoothstep(-0.5, 0.2, Figure.up_of(u))).lerp(back, 0.4 * smoothstep(0.5, 0.0, v) * smoothstep(-0.2, 0.4, Figure.up_of(u))), 10, 4)
	a.on("head")
	m.glow = Figure.FACE
	# A small fine head with a low crest, and a sharp bill.
	a.loft([Vector3(0, 0.366, 0.066), Vector3(0, 0.366, 0.110), Vector3(0, 0.357, 0.150), Vector3(0, 0.354, 0.172)],
			[Vector2(0.016, 0.014), Vector3(0.036, 0.034, 0.033), Vector3(0.026, 0.023, 0.022), Vector3(0.014, 0.012, 0.012)], func(u: float, _v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return throat.lerp(head, smoothstep(-0.7, -0.1, up)).darkened(0.14 * smoothstep(0.5, 1.0, up)), 12, 6)
	a.loft([Vector3(0, 0.358, 0.160), Vector3(0, 0.355, 0.192), Vector3(0, 0.344, 0.224)], [Vector3(0.012, 0.011, 0.003), Vector3(0.008, 0.007, 0.002), Vector3(0.0025, 0.003, 0.001)], Color("2f2a2c"), 7, 3)
	a.joint("jaw", Vector3(0, 0.352, 0.152), "head")
	a.loft([Vector3(0, 0.3535, 0.158), Vector3(0, 0.3515, 0.188), Vector3(0, 0.3425, 0.218)], [Vector3(0.011, 0.002, 0.007), Vector3(0.007, 0.002, 0.005), Vector3(0.002, 0.001, 0.002)], Color("3b3436"), 6, 2)
	a.on("head")
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.0262, 0.370, 0.129), Vector3(0.0085, 0.0145, 0.0145), Color("8d97a2"), 8, 5)
	m.glow = 0.0
	a.eyes(Vector3(0.0285, 0.370, 0.130), 0.0112, Color("35241d"), Vector3(0.90, 0.10, 0.42), 0.7)
	# Short round wings, rustier than the back.
	var feathers := func(along: float, across: float) -> Color:
		return back.lerp(wing, smoothstep(0.05, 0.35, along)).darkened(0.13 * smoothstep(0.2, 0.9, sin(across * 22.0)))
	a.joint("folded", Vector3(0, 0.22, 0.0), "body")
	for s: float in [-1.0, 1.0]:
		var path := [Vector3(s * 0.060, 0.240, 0.055), Vector3(s * 0.073, 0.222, 0.000), Vector3(s * 0.058, 0.214, -0.075), Vector3(s * 0.030, 0.222, -0.140)]
		a.loft(path, [Vector2(0.012, 0.028), Vector2(0.015, 0.049), Vector2(0.014, 0.036), Vector2(0.005, 0.009)], func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, u * 2.0), 8, 5)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.050, 0.248, 0.020)
		a.joint("wing_l" if s < 0.0 else "wing_r", at, "body")
		a.sheet(8, 4, func(u: float, v: float) -> Vector3:
			var chord := 0.150 * sqrt(maxf(1.0 - pow(u, 4.0), 0.002))
			return at + Vector3(s * u * 0.255, 0.018 * sin(u * PI) - 0.016 * v * v, 0.060 + 0.012 * sin(u * PI) - 0.035 * u * u - v * chord), func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(u, v))
		Plumage.leg(a, s, Vector3(0.036, 0.185, -0.010), Vector3(0.042, 0, 0.005), 0.0092, 0.066, Color("4f4640"), 0.034, breast.lerp(back, 0.5))
	_train(a, k)


## The train, folded narrow behind. Joints tail_1 and tail_2 stretch sideways to open the veil. The two outer feathers have
## joints of their own, so that they swing apart without growing fat.
static func _train(a: Animal, k: Dictionary) -> void:
	var long: float = k.train
	var top := Color(k.top)
	var under := Color(k.under)
	var end := Vector3(0, -0.035, -long)
	var m := a.kit
	var bow := func(t: float) -> float: return -0.030 * sin(t * PI) * long
	a.bend("tail", [ROOT, ROOT + end * 0.45, ROOT + end], "body")
	var many := 9 if k.lace else 6
	for i in many:
		var x := (i / (many - 1.0)) * 2.0 - 1.0
		var reach := (1.0 - 0.16 * x * x - 0.05 * (i % 2)) * (0.93 if k.lace else 1.0)
		# Flat and closed, so that it is brown above and silver beneath, which is the side that shows in the dance.
		m.surf(4, 6, func(u: float, v: float) -> Vector3:
			var w := (0.0042 if k.lace else 0.0110) * (0.75 + 0.5 * v) * sqrt(maxf(1.0 - pow(v, 8.0), 0.01))
			var side := x * lerpf(0.009, 0.036 if k.lace else 0.030, pow(v, 0.8)) + 0.0030 * sin(v * 9.0 + i * 1.7) * v * float(k.lace) + sin(u * TAU) * w
			return ROOT + end * v * reach + Vector3(side, bow.call(v) + 0.004 + 0.016 * (1.0 - x * x) + 0.0015 * (i % 2) - 0.0030 * cos(u * TAU), 0),
			func(u: float, v: float, _p: Vector3) -> Color:
				return under.darkened(0.12 * (1.0 - v)).lerp(top.lerp(under, 0.30 * float(k.lace) * smoothstep(0.3, 0.9, v)), smoothstep(-0.2, 0.6, Figure.up_of(u))), true)
	if k.lace:  # The two long middle feathers, thin as wire, or broad ribbons in Albert's.
		var ribbon := 0.0015 if k.id == "male" else 0.0032
		for s: float in [-1.0, 1.0]:
			a.sheet(1, 8, func(u: float, v: float) -> Vector3: return ROOT + end * v * 1.06 + Vector3(s * (0.004 + 0.012 * v + 0.020 * v * v * v) + (u - 0.5) * 2.0 * ribbon, bow.call(v) + 0.026, 0), under if k.id == "male" else top)
	if k.lyre <= 0.0:
		return
	var pale := Color(k.pale)
	var band := Color(k.band)
	var tip := Color(k.tip)
	var far := Vector3(0, -0.045, -float(k.lyre))
	var rows := 18
	for s: float in [-1.0, 1.0]:
		var from := ROOT + Vector3(s * 0.012, 0.0, 0)
		a.bend("lyre_l" if s < 0.0 else "lyre_r", [from, from + far * 0.5, from + far], "body")
		m.surf(4, rows, func(u: float, v: float) -> Vector3:
			var wide := float(k.lyre_wide) * (0.45 + 0.55 * smoothstep(0.0, 0.3, v) + 0.25 * smoothstep(0.75, 0.93, v)) * sqrt(maxf(1.0 - pow(v, 14.0), 0.01))
			# The curve of a lyre: out, in a little, then out again into a curl.
			var curve := 0.030 * sin(minf(v, 0.8) / 0.8 * PI * 0.75) + 0.075 * pow(maxf(v - 0.62, 0.0) / 0.38, 2.0)
			var over := 0.5 + 0.5 * sin(u * TAU)
			return from + far * (v - 0.05 * pow(maxf(v - 0.7, 0.0) / 0.3, 2.0) * over) + Vector3(s * (curve + (over - 0.35) * wide), bow.call(v) + 0.010 - 0.0035 * cos(u * TAU) - (over - 0.2) * wide * 0.75, 0),
			func(u: float, v: float, _p: Vector3) -> Color:
				var bar := float(roundi(v * rows) % 2) * (0.80 - 0.60 * sin(u * TAU)) * smoothstep(0.08, 0.2, v)
				return pale.lerp(band, clampf(bar, 0.0, 1.0)).lerp(tip, smoothstep(0.84, 0.90, v)), true)


## The train at any moment: `over` 0 lies behind and 1 is thrown forward over the head, `open` spreads the veil.
static func _throw(a: Animal, over: float, open: float, shake := 0.0) -> void:
	var quiver := shake * sin(a.clock * 47.0)
	var full: bool = KINDS[a.kind].lace  # A short plain tail would come down on its head, so it is held higher.
	var up := (2.15 if full else 1.95) * over
	var fold := (1.20 if full else 0.55) * over
	a.tilt("tail_1", Vector3(up + 0.02 * quiver, 0, 0))
	a.tilt("tail_2", Vector3(fold + 0.05 * quiver, 0, 0))
	a.swell("tail_1", Vector3(1.0 + (6.5 if KINDS[a.kind].lace else 3.6) * open, 1.0, 1.0))
	for side: String in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		a.tilt("lyre_%s_1" % side, Vector3(up + 0.10 * over, s * 0.60 * open * (2.0 * over - 1.0), 0) + Vector3(0.018 * quiver * s, 0, 0))
		a.tilt("lyre_%s_2" % side, Vector3(fold + 0.03 * quiver, 0, 0))


## Sinks on its legs by this much, with its feet where they are.
static func _sink(a: Animal, by: float) -> void:
	a.slide("body", Vector3(0, -by, 0))
	for leg: String in ["leg_l", "leg_r"]:
		a.slide(leg, Vector3(0, -by, 0))
		a.swell(leg, Vector3(1.0, 1.0 - by / 0.185, 1.0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"habit":  # Throws its train over its head like a veil, and turns under it, quivering and singing.
			a.open_wings(0.0)
			var k := smoothstep(0.1, 1.3, t)
			var open := smoothstep(0.6, 1.7, t)
			var on := smoothstep(1.4, 1.8, t)
			_throw(a, k, open, on * smoothstep(-0.2, 0.3, sin(t * 1.9)))
			_sink(a, 0.022 * k)
			a.tilt("all", Vector3(0, on * 0.85 * sin((t - 1.4) * 0.75), 0))
			var step := maxf(0.0, sin(t * 5.2)) * on
			var other := maxf(0.0, -sin(t * 5.2)) * on
			a.slide("leg_l", Vector3(0, 0.022 * step, 0))
			a.slide("leg_r", Vector3(0, 0.022 * other, 0))
			a.tilt("body", Vector3(-0.10 * k, 0, 0.05 * on * sin(t * 5.2)))
			a.tilt("head", Vector3(0.02, 0.25 * on * sin(t * 1.3), 0))
			a.tilt("jaw", Vector3((0.10 + 0.22 * absf(sin(t * 9.0))) * on, 0, 0))
			a.breathe("folded", 0.02 * on, 6.0)
		"gentle":  # Stops, looks, and does two steps of the dance: left, right, with the train half raised.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			var dance := Animal.during(t, 0.9, 3.4, 0.6)
			_throw(a, 0.42 * dance, 0.75 * dance, Animal.during(t, 1.3, 2.9, 0.3))
			var one := Animal.arc(clampf((t - 1.4) / 0.45, 0.0, 1.0))
			var two := Animal.arc(clampf((t - 2.1) / 0.45, 0.0, 1.0))
			var side := smoothstep(1.4, 1.85, t) * smoothstep(2.55, 2.1, t)
			a.slide("all", Vector3(-0.055 * side, 0.030 * (one + two), 0))
			a.tilt("all", Vector3(0, 0, 0.10 * (one - two)))
			a.tilt("leg_l", Vector3(0, 0, -0.30 * one))
			a.tilt("leg_r", Vector3(0, 0, 0.30 * two))
			a.watch("head", 0.8 * k)
			a.tilt("head", Vector3(0, 0, 0.16 * k * (1.0 - dance)))
		"sleep":
			a.open_wings(0.0)
			a.shut = true
			_sink(a, 0.095)
			a.breathe("body", 0.02, 0.22)
			a.tilt("tail_1", Vector3(0.14, 0, 0))
			a.tilt("lyre_l_1", Vector3(0.14, 0, 0))
			a.tilt("lyre_r_1", Vector3(0.14, 0, 0))
			a.slide("head", Vector3(0, -0.052, -0.030))
			a.tilt("head", Vector3(0.22, 0.25, 0))
		"fly":
			a.usual("fly", t)
			a.ripple("tail", 0.05, 0.9, 0.9, true)
		"rest":  # Stands and looks. Now and then it rakes the leaves with one foot and looks to see what it has found.
			a.open_wings(0.0)
			a.breathe()
			var c := fposmod(a.clock, 7.0)
			var rake := Animal.during(c, 4.0, 5.6, 0.3)
			var foot := "leg_l" if a.chance(floorf(a.clock / 7.0)) > 0.0 else "leg_r"
			var pull := fposmod(c * 2.6, 1.0)
			a.tilt(foot, Vector3(lerpf(-0.45, 0.55, smoothstep(0.0, 0.55, pull)) if pull < 0.55 else lerpf(0.55, -0.45, (pull - 0.55) / 0.45), 0, 0) * rake)
			a.slide(foot, Vector3(0, 0.014, 0) * rake)
			var look := Animal.during(c, 4.1, 6.6, 0.4)
			a.tilt("body", Vector3(0.16 * look, 0, 0))
			a.tilt("head", Vector3(0.55 * look, 0, 0))
			if look < 0.01:
				a.glance("head", 0.7, 2.2)
				a.watch("head", 0.6 * a.ease_)
		_:
			a.usual(what, t)

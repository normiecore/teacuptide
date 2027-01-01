extends RefCounted
## A black swan: the longest neck of any swan, a sealing-wax bill, and a back all crimped plumes. The white in its wings only
## shows in the air. It is mostly afloat: "swim", "habit" and "gentle" have the water line at y = 0. The rest stand on land.

const KINDS := [
	{"id": "black", "name": "Black", "coat": "322e37", "edge": "7f7a86", "belly": "3a3640", "bill": "a64440", "band": "f0dcd2", "eye": "e0563c", "foot": "34313a", "wing": "f4efe4", "tip": "f4efe4"},
	{"id": "display", "name": "Ruffled", "coat": "322e37", "edge": "8c8692", "belly": "3a3640", "bill": "ac4640", "band": "f0dcd2", "eye": "e0563c", "foot": "34313a", "wing": "f4efe4", "tip": "f4efe4"},
	{"id": "young", "name": "Young", "coat": "6b6765", "edge": "aba49d", "belly": "928d88", "bill": "5f5557", "band": "a8968c", "eye": "5a4030", "foot": "4a464a", "wing": "e6ddd0", "tip": "4a433f"},
	{"id": "silver", "name": "Silver", "coat": "b9b6b8", "edge": "e6e1dc", "belly": "d2cecb", "bill": "b05c56", "band": "f4e6de", "eye": "c04a38", "foot": "77737a", "wing": "f8f3ea", "tip": "f8f3ea"},
]
const ABOUT := {"size": 1.05, "speed": 0.55, "gait": "strut", "stride": 0.26, "flap": {"rate": 2.1, "high": 0.55, "low": 0.42, "glide": 0.0}, "floats": true, "reach": 0.9}
const SINK := 0.245  ## How far it sits down when afloat.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var coat := Color(k.coat)
	var edge := Color(k.edge)
	var belly := Color(k.belly)
	var red := Color(k.bill)
	var band := Color(k.band)
	var foot := Color(k.foot)
	var white := Color(k.wing)
	var tip := Color(k.tip)
	var proud: bool = k.id == "display"
	var m := a.kit
	var calm := -2.51 if k.id == "silver" else 0.0  # Without the clay specks, which look like dirt on a pale bird.
	m.glow = calm
	# A long boat of a body, deep in the breast.
	a.joint("body", Vector3(0, 0.30, 0))
	a.loft([Vector3(0, 0.375, -0.300), Vector3(0, 0.345, -0.180), Vector3(0, 0.325, 0.000), Vector3(0, 0.345, 0.150), Vector3(0, 0.375, 0.215)],
			[Vector2(0.040, 0.026), Vector3(0.108, 0.075, 0.095), Vector3(0.150, 0.110, 0.135), Vector3(0.132, 0.105, 0.125), Vector3(0.088, 0.078, 0.088)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				return belly.lerp(coat, smoothstep(-0.8, 0.1, up)).lerp(edge, 0.30 * smoothstep(0.3, 0.9, sin(v * 44.0 + sin(u * TAU * 7.0) * 1.3)) * smoothstep(-0.7, 0.0, up)), 14, 9)
	# The neck, wide where it leaves the breast.
	var neck := [Vector3(0, 0.400, 0.215), Vector3(0, 0.540, 0.272), Vector3(0, 0.700, 0.250), Vector3(0, 0.850, 0.212), Vector3(0, 0.965, 0.225)]
	a.bend("neck", neck, "body")
	a.loft([Vector3(0, 0.345, 0.150)] + neck + [Vector3(0, 0.990, 0.262)], [0.090, 0.082, 0.050, 0.039, 0.035, 0.034, 0.030],
			func(u: float, v: float, _p: Vector3) -> Color: return coat.lerp(edge, 0.16 * smoothstep(0.2, 0.9, sin(v * 50.0 + sin(u * TAU * 4.0))) * smoothstep(0.7, 0.2, v)), 9, 15)
	# A small smooth head running straight into the bill, with red skin back to the eye.
	a.joint("head", Vector3(0, 0.970, 0.225), "neck_4")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.984, 0.212), Vector3(0, 0.991, 0.255), Vector3(0, 0.977, 0.305)],
			[Vector2(0.034, 0.034), Vector3(0.0385, 0.040, 0.036), Vector3(0.024, 0.024, 0.021)],
			func(u: float, _v: float, p: Vector3) -> Color:
				return coat.lerp(red, smoothstep(0.283, 0.293, p.z - 0.018 * smoothstep(0.15, 0.6, absf(Figure.up_of(u) - 0.05)))), 12, 7)
	a.loft([Vector3(0, 0.977, 0.292), Vector3(0, 0.961, 0.334), Vector3(0, 0.947, 0.372), Vector3(0, 0.942, 0.400)],
			[Vector3(0.0240, 0.026, 0.020), Vector3(0.0205, 0.018, 0.014), Vector3(0.0215, 0.012, 0.011), Vector3(0.0130, 0.0065, 0.008)],
			func(_u: float, _v: float, p: Vector3) -> Color:
				return red.lerp(band, smoothstep(0.367, 0.373, p.z) * smoothstep(0.391, 0.386, p.z)).lerp(band, 0.6 * smoothstep(0.401, 0.406, p.z)), 8, 12)
	m.glow = calm
	a.on("head")
	a.eyes(Vector3(0.0282, 0.999, 0.268), 0.0118, Color(k.eye), Vector3(0.90, 0.12, 0.36), 0.58)
	# Folded wings, with two rows of crimped plumes that curl over the back. In display the whole wing stands up.
	a.joint("folded", Vector3(0, 0.34, -0.02), "body")
	var at := [Vector3(0.095, 0.415, 0.160), Vector3(0.140, 0.395, 0.030), Vector3(0.108, 0.405, -0.160), Vector3(0.030, 0.415, -0.350)]
	var big := [Vector2(0.030, 0.050), Vector2(0.034, 0.092), Vector2(0.034, 0.066), Vector2(0.014, 0.018)]
	if proud:
		at = [Vector3(0.095, 0.425, 0.150), Vector3(0.158, 0.440, 0.030), Vector3(0.146, 0.485, -0.150), Vector3(0.075, 0.510, -0.300)]
		big = [Vector2(0.034, 0.055), Vector2(0.036, 0.120), Vector2(0.032, 0.112), Vector2(0.016, 0.050)]
	for s: float in [-1.0, 1.0]:
		var here := at.map(func(p: Vector3) -> Vector3: return Vector3(p.x * s, p.y, p.z))
		a.loft(here, big, func(u: float, v: float, _p: Vector3) -> Color:
			return coat.lerp(edge, 0.55 * smoothstep(0.35, 0.95, sin(v * 38.0 + absf(sin(u * TAU * 2.0)) * 2.4)) * smoothstep(1.0, 0.85, v)), 8, 9)
		for row in 2:
			var tall := (0.105 if proud else 0.050) * (1.0 - 0.25 * row)
			a.sheet(18, 2, func(u: float, v: float) -> Vector3:
				var w := lerpf(0.10 + 0.12 * row, 0.97 - 0.05 * row, u) * 3.0
				var i := mini(int(w), 2)
				var p: Vector3 = (at[i] as Vector3).lerp(at[i + 1], w - i)
				var h: float = lerpf(big[i].y, big[i + 1].y, w - i)
				var crimp := sin(u * 14.0 * PI * 0.5 + row * 1.6)
				var end := sin(clampf(u, 0.02, 0.98) * PI)
				return Vector3((p.x + 0.006 - row * 0.022 + (0.016 * crimp - (0.020 if proud else 0.062) * v) * v * end) * s, p.y + h * (0.72 + 0.06 * row) + tall * sin(v * 1.9) * (0.75 + 0.25 * crimp) * sqrt(end), p.z - 0.055 * v),
				func(u: float, v: float, _p: Vector3) -> Color: return coat.lerp(edge, 0.85 * smoothstep(0.45, 1.0, v) * (0.75 + 0.25 * sin(u * 14.0 * PI * 0.5 + row * 1.6))))
	for s: float in [-1.0, 1.0]:
		Plumage.spread(a, s, Vector3(0.085, 0.405, 0.075), 0.74, 0.27, func(along: float, across: float, _p: Vector3) -> Color:
			var c := coat.lerp(edge, 0.25 * smoothstep(0.2, 0.9, sin(across * 26.0)))
			c = c.lerp(white, maxf(smoothstep(0.50, 0.58, along), smoothstep(0.42, 0.56, across) * smoothstep(0.20, 0.27, along)))
			return c.lerp(tip, smoothstep(0.84, 0.92, along)), 0.45, 0.28, 0, 12, 4)
		Plumage.leg(a, s, Vector3(0.062, 0.235, -0.030), Vector3(0.064, 0, 0.005), 0.0125, 0.085, foot, 0.040, belly, true)
	a.joint("tail", Vector3(0, 0.378, -0.280), "body")
	a.loft([Vector3(0, 0.378, -0.270), Vector3(0, 0.380, -0.350), Vector3(0, 0.374, -0.400)], [Vector2(0.050, 0.022), Vector2(0.056, 0.015), Vector2(0.034, 0.008)], coat, 8, 3)


## Sits it on the water with its feet out of sight. `k` turns up the S in the neck.
static func afloat(a: Animal, k := 1.0) -> void:
	a.open_wings(0.0)
	a.slide("all", Vector3(0, -SINK + 0.006 * sin(a.clock * 1.5), 0))
	a.tilt("all", Vector3(0.010 * sin(a.clock * 1.1), 0, 0.012 * sin(a.clock * 0.9)))
	for leg: String in ["leg_l", "leg_r"]:
		a.swell(leg, Vector3.ONE * 0.001)
	bow(a, Vector4(-0.42, -0.05, 0.30, 0.42) * k, -0.25 * k)


## Bends the four neck joints one by one, and the head.
static func bow(a: Animal, neck: Vector4, head: float) -> void:
	for i in 4:
		a.tilt("neck_%d" % (i + 1), Vector3(neck[i], 0, 0))
	a.tilt("head", Vector3(head, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	if KINDS[a.kind].id == "young":
		a.swell("all", Vector3.ONE * 0.88)
	match what:
		"swim":  # Each stroke of the feet sends it on a little.
			afloat(a)
			var push := sin(a.way * 14.0) * clampf(a.pace * 3.0, 0.0, 1.0)
			a.slide("all", Vector3(0, 0, 0.012 * push))
			a.tilt("neck_1", Vector3(-0.04 * push, 0, 0))
			a.tilt("head", Vector3(0.04 * push, 0, 0))
			a.glance("head", 0.45, 3.4, 0.08)
			a.watch("head", 0.5 * a.ease_)
		"habit":  # Reaches right down for weed, tail in the air, and comes up to breathe.
			var k := Animal.during(fposmod(t, 6.5), 0.4, 5.4, 0.9)
			afloat(a, 1.0 - k)
			a.tilt("body", Vector3(0.42 * k, 0, 0))
			a.slide("body", Vector3(0, 0.015, 0) * k)
			var tug := 0.07 * sin(t * 5.0) * k
			bow(a, Vector4(0.95 + tug, 0.75, 0.40 - tug, 0.20 + tug) * k, 0.15 * k)
			a.tilt("tail", Vector3(0.25 * k + 0.10 * sin(t * 6.0) * k, 0, 0))
		"gentle":  # Glides up and dips its head, three times over, as two swans do when they meet.
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			afloat(a, 1.0 - 0.4 * k)
			a.slide("all", Vector3(0, 0, 0.16 * k))
			var dip := maxf(0.0, sin(t * TAU * 0.85)) * k
			bow(a, Vector4(0.10, 0.20, 0.30, 0.45) * dip, 0.30 * dip)
			a.watch("neck_1", 0.5 * k, 0.6)
		"sleep":  # Sitting, with its neck laid round along its back.
			a.open_wings(0.0)
			a.shut = true
			a.slide("all", Vector3(0, -0.185, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.swell(leg, Vector3.ONE * 0.001)
			if KINDS[a.kind].id == "display":
				a.swell("folded", Vector3(1.0, 0.72, 1.0))
			a.breathe("body", 0.02, 0.2)
			a.tilt("neck_1", Vector3(-1.10, 0.15, 0))
			a.tilt("neck_2", Vector3(-0.35, 0.95, 0))
			a.tilt("neck_3", Vector3(0.10, 1.00, 0))
			a.tilt("neck_4", Vector3(0.45, 0.95, 0))
			a.tilt("head", Vector3(-0.75, 0, 0))
		"fly":
			a.usual(what, t)
			bow(a, Vector4(1.05, 0.42, -0.10, -0.30), -0.85)
		"go", "run":
			a.usual(what, t)
			var side := sin(a.way / float(a.about.stride) * TAU)
			a.tilt("all", Vector3(0, 0.05 * side, 0.05 * side))
			a.tilt("neck_1", Vector3(0.05 * cos(side * 2.0), 0, -0.05 * side))
		"wary":
			a.usual(what, t)
			bow(a, Vector4(-0.12, 0.14, 0.12, -0.10), 0.05)
		_:
			a.usual(what, t)
			var low := smoothstep(-0.2, 0.3, a.chance(floorf(a.clock / 7.0))) * Animal.during(fposmod(a.clock, 7.0), 0.0, 7.0, 1.0)
			bow(a, Vector4(-0.35, -0.05, 0.32, 0.35) * low, -0.25 * low)

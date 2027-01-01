extends RefCounted
## A kookaburra: a stocky big-headed kingfisher with a great heavy bill, seldom far from a branch.

const KINDS := [
	{"id": "laughing", "name": "Laughing", "head": "f0e6d2", "belly": "f4ecdc", "back": "5f4636", "rump": "8fb4bf", "mask": "35251d", "wing": "6b5040", "spots": "8fc3d6", "tail": "94583a", "eye": "4a2f22"},
	{"id": "blue_winged", "name": "Blue-winged", "head": "ece0ca", "belly": "efdfc2", "back": "6e5644", "mask": "cdbb9f", "wing": "3f93c0", "spots": "63b7dc", "tail": "2f6ea6", "eye": "f1ead2", "rump": "63b7dc", "streak": "8a715a", "bill": 1.14, "size": 0.94},
	{"id": "pale", "name": "Pale", "head": "fbf5e8", "belly": "fdf8ee", "back": "ddd3c3", "mask": "cfbfac", "wing": "ded4c5", "spots": "dce6e6", "tail": "e3d2bd", "eye": "4a2f22"},
]
const ABOUT := {"size": 0.42, "coat": "feather", "speed": 3.6, "gait": "skip", "stride": 0.22, "flap": {"rate": 4.2, "high": 0.7, "low": 0.55, "glide": 0.35}, "perch": true}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var head := Color(k.head)
	var mask := Color(k.mask)
	var wing := Color(k.wing)
	var spots := Color(k.spots)
	var rust := Color(k.tail)
	var rump := Color(k.get("rump", k.back))
	var streak := Color(k.get("streak", k.head))
	var deep: float = k.get("bill", 1.0)
	var m := a.kit
	# Upright and thick-set, leaning a little forward.
	a.joint("body", Vector3(0, 0.090, 0))
	a.loft([Vector3(0, 0.075, -0.075), Vector3(0, 0.125, -0.020), Vector3(0, 0.195, 0.025), Vector3(0, 0.260, 0.035)],
			[Vector2(0.050, 0.045), Vector2(0.088, 0.082), Vector2(0.090, 0.084), Vector2(0.066, 0.064)],
			func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(back.lerp(rump, smoothstep(0.42, 0.26, v)), smoothstep(0.05, 0.35, Figure.up_of(u)) * smoothstep(0.98, 0.80, v)).darkened(0.05 * maxf(0.0, sin(v * 40.0)) * (1.0 - absf(Figure.up_of(u)))), 14, 9)
	# The head is a third of the bird, and flat on top.
	a.joint("head", Vector3(0, 0.245, 0.030), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.300, -0.040), Vector3(0, 0.310, 0.025), Vector3(0, 0.298, 0.085)],
			[Vector2(0.060, 0.056), Vector3(0.080, 0.062, 0.068), Vector2(0.046, 0.040)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := head.lerp(back, 0.75 * smoothstep(0.72, 0.95, up + 0.10 * sin(p.z * 160.0)) * smoothstep(0.95, 0.75, v))
				return c.lerp(mask, smoothstep(0.48, 0.26, absf(up - 0.20 + v * 0.06) + 0.16 * v) * smoothstep(0.02, 0.04, absf(p.x))).lerp(streak, (0.75 if k.has("streak") else 0.0) * float(roundi(u * 20.0) % 2) * smoothstep(-0.35, 0.05, up) * smoothstep(0.05, 0.2, v) * smoothstep(0.98, 0.85, v)), 20, 10)
	# Bill: black above and bone below, as long as the head.
	a.loft([Vector3(0, 0.304, 0.095), Vector3(0, 0.300, 0.150), Vector3(0, 0.292, 0.212)], [Vector3(0.036, 0.022 * deep, 0.006), Vector3(0.026, 0.016 * deep, 0.004), Vector3(0.006, 0.006, 0.003)], Color("3a3230"), 8, 5)
	a.joint("jaw", Vector3(0, 0.292, 0.080), "head")
	a.loft([Vector3(0, 0.294, 0.092), Vector3(0, 0.290, 0.145), Vector3(0, 0.287, 0.200)], [Vector3(0.034, 0.004, 0.018 * deep), Vector3(0.024, 0.003, 0.014 * deep), Vector3(0.006, 0.002, 0.005)], Color("d9c3a0"), 8, 5)
	m.glow = 0.0
	a.on("head")
	a.eyes(Vector3(0.063, 0.320, 0.052), 0.0165, Color(k.eye), Vector3(0.86, 0.10, 0.45), 0.72)
	# Wings, brown with a splash of pale blue at the shoulder.
	var feathers := func(along: float, across: float) -> Color:
		var c := wing.lerp(back, smoothstep(0.45, 0.75, along))
		return c.lerp(spots, 0.9 * smoothstep(0.35, 0.75, sin(along * 46.0) * sin(across * 17.0 + 1.0)) * smoothstep(0.05, 0.15, along) * smoothstep(0.55, 0.40, along)).darkened(0.10 * smoothstep(0.0, 0.9, sin(across * 24.0)))
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.076, 0.232, 0.030), Vector3(0.090, 0.170, -0.020), Vector3(0.060, 0.100, -0.095), Vector3(0.030, 0.060, -0.150)],
				[Vector2(0.016, 0.036), Vector2(0.020, 0.062), Vector2(0.016, 0.042), Vector2(0.006, 0.012)], func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v * 0.8, u * 2.0))
		Plumage.spread(a, s, Vector3(0.060, 0.215, 0.010), 0.33, 0.185, func(along: float, across: float, _p: Vector3) -> Color:
			return feathers.call(along, across).lerp(Color("f4ecdc"), 0.75 * smoothstep(0.62, 0.66, along) * smoothstep(0.80, 0.76, along) * smoothstep(0.25, 0.4, across)), 0.25, 0.15)
		Plumage.leg(a, s, Vector3(0.036, 0.085, -0.010), Vector3(0.040, 0, 0.005), 0.0085, 0.045, Color("8d8064"), 0.026, belly)
	# Tail: rusty, with dark bars and a white tip. A male blue-winged has a plain blue one.
	Plumage.tail(a, Vector3(0, 0.090, -0.075), Vector3(0, 0.025, -0.225), 0.055, 0.080, func(_x: float, y: float, _p: Vector3) -> Color:
		return rust.lerp(Color("2f2520"), (0.0 if k.id == "blue_winged" else 0.4 if k.id == "pale" else 0.85) * float(roundi(y * 13.0) % 3 == 1)).lerp(Color("fbf5e8"), smoothstep(0.86, 0.92, y)), 0.35, 6, 13)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	match what:
		"habit":  # Throws its head back and laughs.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.3, 3.8, 0.5)
			var ha := 0.5 + 0.5 * sin(t * 30.0)
			a.tilt("body", Vector3(-0.22 * k, 0, 0))
			a.tilt("head", Vector3(-0.75 * k + 0.05 * ha * k, 0, 0))
			a.tilt("jaw", Vector3((0.30 + 0.22 * ha) * k, 0, 0))
			a.tilt("tail", Vector3(0.55 * k, 0, 0))
			a.breathe("body", 0.035 * k, 4.7)
		"gentle":  # Puffs right up and tips its head at you, bill nearly on its chest.
			a.open_wings(0.0)
			var k := Animal.during(t, 0.0, 3.6, 0.6)
			a.swell("body", Vector3(1.0 + 0.13 * k, 1.0 + 0.03 * k, 1.0 + 0.13 * k))
			a.watch("head", 0.7 * k)
			a.tilt("head", Vector3(0.10 * k, 0, 0.42 * k * signf(sin(t * 1.7)) * smoothstep(0.0, 0.4, absf(sin(t * 1.7)))))
		_:
			a.usual(what, t)

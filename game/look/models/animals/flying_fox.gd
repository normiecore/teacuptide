extends RefCounted
## Flying foxes, the big fruit bats. At rest one hangs by its toes below y = 0, which is the branch it holds, head down, facing
## +z. To fly it turns over and lies along the air, and then y = 0 is the middle of it.

## "ring" is fur round the eyes, "legs" is fur down to the toes, "scale" is how big it is beside the others.
const KINDS := [
	{"id": "grey_headed", "name": "Grey-headed", "back": "726d6a", "belly": "8d8780", "collar": "a47a58", "head": "aaa59e", "face": "938d87", "wing": "554c4f", "bone": "8b7b79", "ear": "4b4244", "ring": "", "legs": "857d76", "scale": 1.0},
	{"id": "black", "name": "Black", "back": "332e33", "belly": "413b3f", "collar": "5a423b", "head": "363136", "face": "39343a", "wing": "383338", "bone": "5c5358", "ear": "2c282d", "ring": "", "legs": "", "scale": 1.0},
	{"id": "little_red", "name": "Little red", "back": "7e5647", "belly": "8a6555", "collar": "947260", "head": "857a72", "face": "7d736b", "wing": "6c5953", "bone": "8a736a", "ear": "57463f", "ring": "", "legs": "", "scale": 0.84},
	{"id": "spectacled", "name": "Spectacled", "back": "423a3a", "belly": "4b4240", "collar": "b3a07e", "head": "453d3c", "face": "6b594b", "wing": "473e40", "bone": "705f5d", "ear": "332d2f", "ring": "d0bd9a", "legs": "", "scale": 0.96},
]
const ABOUT := {"size": 0.38, "coat": "fur", "speed": 1.9, "gait": "skip", "stride": 0.12, "hidden": ["fruit"], "reach": 0.6, "perch": true, "hangs": true,
	"face": {"yaw": 0.62, "top": 0.10, "slant": 0.06, "flip": true}}

const BIG := 1.10
const SPAN := 0.455  ## From the shoulder to the end of a wing.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var collar := Color(k.collar)
	var head := Color(k.head)
	var skin := Color(k.wing)
	var bone := Color(k.bone)
	var bare: bool = k.legs == ""
	var m := a.kit
	m.stuff = "skin"
	# A furry pear with a ruff at the neck. The grey-headed one's collar goes all the way round. The others wear a mantle behind.
	a.joint("body", Vector3(0, -0.055, 0))
	a.loft([Vector3(0, -0.060, -0.006), Vector3(0, -0.115, 0.000), Vector3(0, -0.180, 0.000), Vector3(0, -0.235, 0.002), Vector3(0, -0.280, 0.002)],
			[Vector2(0.026, 0.024), Vector2(0.040, 0.037), Vector2(0.052, 0.047), Vector2(0.058, 0.054), Vector2(0.044, 0.045)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var behind := smoothstep(0.35, -0.35, Figure.up_of(u))
				var c := belly.lerp(back, behind).darkened(0.05 * sin(p.y * 90.0 + u * 25.0))
				var ruff := smoothstep(-0.196, -0.222, p.y) * smoothstep(-0.296, -0.282, p.y)
				return c.lerp(collar, ruff * (1.0 if k.id == "grey_headed" else 0.25 + 0.75 * behind)), 12, 10)
	for s: float in [-1.0, 1.0]:
		a.joint("leg_l" if s < 0.0 else "leg_r", Vector3(0.022 * s, -0.070, 0.0), "body")
		m.tube([Vector3(0.022 * s, -0.076, 0.0), Vector3(0.036 * s, -0.044, 0.006), Vector3(0.026 * s, -0.012, 0.0)],
				[0.013, 0.0085, 0.0062] if bare else [0.016, 0.013, 0.0105], skin.lightened(0.05) if bare else Color(k.legs), 6, 3)
		for j in 3:
			var x := 0.026 * s + (j - 1.0) * 0.0092
			m.tube([Vector3(0.026 * s, -0.013, 0.0), Vector3(x, 0.0015, 0.0100), Vector3(x, 0.0055, -0.0050)], [0.0050, 0.0042, 0.0020], bone, 3, 2)
	# What it is eating, held in the foot that isn't holding on. Only there while it eats.
	a.joint("fruit", Vector3(0.026, 0.018, 0.0), "leg_r")
	m.ball(Vector3(0.026, 0.018, 0.0), Vector3(0.0165, 0.0190, 0.0165), Color("8a5548"), 7, 5)
	a.on("body")
	# The bit of skin between the legs, tucked up behind.
	a.sheet(4, 2, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return Vector3(x * lerpf(0.016, 0.022, v), lerpf(-0.085, -0.058 - 0.010 * (1.0 - x * x), v), -0.012 + 0.008 * v - 0.006 * (1.0 - x * x)), skin)
	_head(a, k, head, collar, skin)
	for s: float in [-1.0, 1.0]:
		_wings(a, s, skin, bone, back)


static func _head(a: Animal, k: Dictionary, fur: Color, collar: Color, skin: Color) -> void:
	var m := a.kit
	var face := Color(k.face)
	var dark := Color("3a3033")
	a.joint("head", Vector3(0, -0.272, 0.0), "body")
	m.glow = Figure.FACE
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3(0, -0.272, 0.0) * (1.0 - BIG))  # All of the head, a size up.
	# A fox's head. It is upside down, so "up" round this loft is its chin, and the crown is towards the ground.
	a.loft([Vector3(0, -0.300, -0.030), Vector3(0, -0.307, 0.002), Vector3(0, -0.304, 0.040), Vector3(0, -0.299, 0.074), Vector3(0, -0.298, 0.102)],
			[Vector2(0.036, 0.034), Vector3(0.0480, 0.038, 0.043), Vector3(0.0355, 0.0265, 0.0330), Vector3(0.0200, 0.0135, 0.0195), Vector3(0.0135, 0.0085, 0.0125)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var c := fur.lerp(collar, 0.55 * smoothstep(0.22, 0.02, v) if k.id != "black" else 0.0)
				c = c.lerp(face, smoothstep(0.45, 0.70, v))
				return c.lerp(dark, 0.65 * smoothstep(0.86, 0.96, v)).darkened(0.10 * smoothstep(0.2, 0.9, Figure.up_of(u))), 13, 7)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.0058 * s, -0.3000, 0.1125), Vector3(0.0066, 0.0066, 0.0058), Figure.DARK, 5, 3)
	# Chin, for yawning and chewing, with a pink mouth and a tongue behind it.
	m.ball(Vector3(0, -0.2915, 0.076), Vector3(0.0135, 0.0050, 0.0250), Color("a8635c"), 7, 3)
	a.joint("jaw", m.xf * Vector3(0, -0.284, 0.040), "head")
	a.loft([Vector3(0, -0.2850, 0.036), Vector3(0, -0.2850, 0.070), Vector3(0, -0.2885, 0.098)], [Vector3(0.0225, 0.0110, 0.0035), Vector3(0.0155, 0.0075, 0.0025), Vector3(0.0090, 0.0050, 0.0020)],
			func(_u: float, v: float, _p: Vector3) -> Color: return face.lerp(dark, 0.35 * smoothstep(0.5, 1.0, v)), 8, 2)
	a.loft([Vector3(0, -0.2885, 0.056), Vector3(0, -0.2895, 0.078), Vector3(0, -0.2905, 0.092)], [Vector2(0.0085, 0.0022), Vector2(0.0085, 0.0022), Vector2(0.0050, 0.0014)], Color("cf8480"), 4, 2)
	a.on("head")
	var look := Vector3(0.0315, -0.3130, 0.0470)
	var out := Vector3(0.74, -0.06, 0.62)
	if k.ring != "":
		for s: float in [-1.0, 1.0]:
			var o := Vector3(out.x * s, out.y, out.z).normalized()
			m.ball(Vector3(look.x * s, look.y, look.z) - o * 0.0045, Vector3(0.0165, 0.0215, 0.0200), Color(k.ring), 9, 5)
	Face.eyes(a, Vector3(0.0295, -0.3135, 0.0485), 0.0178, {"lid": fur.lerp(Color(k.ring), 0.4) if k.ring != "" else fur.lightened(0.08), "iris": Color("7d4f30"), "yaw": ABOUT.face.yaw, "flip": true})
	# Small plain ears, set wide.
	var shell := Color(k.ear)
	for s: float in [-1.0, 1.0]:
		var root := Vector3(0.0315 * s, -0.326, 0.000)
		a.joint("ear_l" if s < 0.0 else "ear_r", m.xf * root, "head")
		var to := Vector3(0.42 * s, -0.90, 0.0)
		a.loft([root, root + to * 0.024 + Vector3(0, 0, 0.002), root + to * 0.044, root + to * 0.054], [Vector2(0.0125, 0.0090), Vector3(0.0145, 0.0022, 0.0080), Vector3(0.0085, 0.0016, 0.0045), Vector2(0.0030, 0.0018)],
				func(u: float, v: float, _p: Vector3) -> Color: return shell.lerp(shell.lightened(0.22), smoothstep(0.3, 0.8, Figure.up_of(u)) * smoothstep(1.0, 0.7, v)), 7, 3)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


## One wing twice over: folded round the body on folded_l or folded_r, and spread on wing_l and tip_l or their twins.
static func _wings(a: Animal, s: float, skin: Color, bone: Color, back: Color) -> void:
	var m := a.kit
	var side := "l" if s < 0.0 else "r"
	var shoulder := Vector3(0.045 * s, -0.222, -0.006)
	a.joint("folded_" + side, Vector3(0.058 * s, -0.222, -0.020), "body")
	var over := 0.0045 if s > 0.0 else 0.0  # One closes over the other.
	var cloak := func(u: float, v: float) -> Vector3:
		var y := lerpf(-0.252, -0.040, v)
		var r := 0.0735 * pow(sin(PI * lerpf(0.36, 0.945, v)), 0.78) + over
		var first := lerpf(0.42, -0.16, smoothstep(0.0, 0.42, v)) + 0.10 * smoothstep(0.75, 1.0, v)  # Open at the neck.
		var turn := lerpf(first, 2.60, u)
		r *= 1.0 + 0.075 * absf(cos(u * PI * 3.0)) * sin(v * PI) - 0.16 * smoothstep(0.7, 1.0, u)
		return Vector3(sin(turn) * r * 1.06 * s, y - 0.010 * smoothstep(0.35, 0.0, u) * (1.0 - v), cos(turn) * r)
	a.sheet(12, 6, cloak, func(u: float, v: float, _p: Vector3) -> Color:
		return skin.lerp(bone, 0.85 * smoothstep(0.60, 0.98, absf(cos(u * PI * 3.0)))).lerp(back, 0.45 * smoothstep(0.75, 1.0, u)).darkened(0.12 * v))
	# The arm along the front edge, with the thumb and its claw at the bottom.
	var edge := [cloak.call(0.06, 0.02), cloak.call(0.0, 0.33), cloak.call(0.0, 0.68), cloak.call(0.02, 0.98)]
	m.tube(edge, [0.0090, 0.0072, 0.0052, 0.0030], bone, 4, 5)
	var wrist_in: Vector3 = edge[0]
	m.tube([wrist_in, wrist_in + Vector3(0.002 * s, -0.012, 0.007), wrist_in + Vector3(-0.004 * s, -0.021, 0.007)], [0.0050, 0.0038, 0.0014], bone.lightened(0.12), 3, 2)
	# Spread: arm out to the wrist, fingers fanning from there, and the edge scalloped between their ends.
	a.joint("wing_" + side, shoulder, "body")
	var wrist := Vector3(0.205 * s, -0.274, -0.006)
	a.joint("tip_" + side, wrist, "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(0.155, 0.260, absf(p.x)))
	var place := func(u: float, v: float) -> Vector3:
		var x := u * SPAN
		var bend := 0.160
		var lead := lerpf(-0.232, -0.276, sin(clampf(x / bend, 0.0, 1.0) * PI * 0.5)) if x < bend else lerpf(-0.276, -0.165, pow((x - bend) / (SPAN - bend), 1.9))
		var scallop := sin(fposmod(u * 4.0, 1.0) * PI) * 0.024
		var trail := lerpf(-0.070, -0.048, smoothstep(0.0, 0.25, u)) - 0.115 * pow(maxf(u - 0.25, 0.0) / 0.75, 2.0) - scallop
		return Vector3((x + 0.030 + 0.015 * (1.0 - v) * (1.0 - u) - 0.030 * u) * s, lerpf(lead, maxf(trail, lead + 0.003), v), -0.006 + 0.028 * v * v * sin(u * PI) - 0.012 * sin(u * PI))
	a.sheet(16, 4, place, func(u: float, v: float, _p: Vector3) -> Color:
		return skin.lerp(back, 0.6 * smoothstep(0.16, 0.0, u)).lerp(bone, 0.22 * v))
	m.tube([shoulder, Vector3(0.115 * s, -0.246, -0.014), wrist], [0.0145, 0.0095, 0.0072], bone, 5, 3)
	m.tube([wrist, place.call(0.72, 0.02), place.call(0.995, 0.3)], [0.0068, 0.0046, 0.0020], bone, 3, 4)
	for to: float in [0.25, 0.50, 0.75]:
		var end: Vector3 = place.call(to, 0.97)
		m.tube([wrist, place.call(lerpf(0.36, to, 0.55), 0.5) + Vector3(0, 0, -0.002), end], [0.0056, 0.0040, 0.0018], bone, 3, 2)
	m.tube([wrist, wrist + Vector3(0.003 * s, -0.020, 0.008)], [0.0046, 0.0016], bone.lightened(0.12), 4, 1)


## Folded wings, or one of them partly open: 0 to 1 for the wings on the -x and +x side.
static func _open(a: Animal, left: float, right: float) -> void:
	for side: String in ["l", "r"]:
		var k := left if side == "l" else right
		a.swell("folded_" + side, Vector3.ONE * maxf(1.0 - smoothstep(0.0, 0.7, k), 0.001))
		a.swell("wing_" + side, Vector3.ONE * maxf(smoothstep(0.15, 0.85, k), 0.001))


## Folded wings held apart in front like a coat, 0 to 1.
static func _part(a: Animal, k: float) -> void:
	a.tilt("folded_l", Vector3(0, -0.62 * k, 0))
	a.tilt("folded_r", Vector3(0, 0.62 * k, 0))


static func _sway(a: Animal, much := 1.0) -> void:
	a.tilt("all", Vector3(0.018 * sin(a.clock * 0.8), 0, 0.028 * sin(a.clock * 1.1)) * much)


static func _ears(a: Animal) -> void:  # They are never quite still, and never both together.
	for s: float in [-1.0, 1.0]:
		var n := a.clock * 1.3 + s * 0.27
		var from := a.chance(floorf(n) + s * 40.0)
		var to := a.chance(floorf(n) + 1.0 + s * 40.0)
		a.tilt("ear_l" if s < 0.0 else "ear_r", Vector3(0, 0.40 * lerpf(from, to, smoothstep(0.75, 1.0, n - floorf(n))), 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].scale))
	match what:
		"fly", "run":  # Slow and deep, like rowing: a strong pull down, and the wing drawn in a little on the way up.
			_open(a, 1.0, 1.0)
			var c := a.clock * TAU * 1.9
			var beat := sin(c)
			var lag := sin(c - 0.9)
			var bank := 0.10 * sin(a.clock * 0.7)
			a.tilt("all", Vector3(PI * 0.5 + 0.06 - 0.25 * clampf(a.climb, -1.0, 1.0), PI, bank))
			a.slide("all", Vector3(0, -0.020 * beat, -0.17))
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.tilt("wing_" + side, Vector3(0, s * (0.10 + 0.55 * beat), 0))
				a.tilt("tip_" + side, Vector3(0, s * (0.05 + 0.42 * lag), 0.16 * s * maxf(0.0, cos(c))))
			a.tilt("head", Vector3(1.28 + 0.04 * beat, 0.10 * sin(a.clock * 0.9), 0))
			a.slide("head", Vector3(0, -0.012, 0.030))
		"habit":  # Eats a fruit held in one foot, then shakes out one wing and fans itself with it.
			var beat := fposmod(t, 12.5)
			var eat := Animal.during(beat, 0.1, 6.2, 0.7)
			var k := Animal.during(beat, 6.3, 12.3, 1.1)
			_open(a, 0.0, k)
			_sway(a)
			a.breathe("body", 0.02, 0.5)
			_part(a, 0.95 * eat)
			a.tilt("leg_r", Vector3(2.62, 0, 0) * eat)
			a.slide("leg_r", Vector3(-0.022, 0, 0.040) * eat)
			a.swell("leg_r", Vector3.ONE * lerpf(1.0, 1.30, eat))
			var bite := maxf(0.0, sin(t * 2.3))  # A bite, then a long think.
			a.tilt("head", Vector3(-0.82 - 0.12 * bite, 0, 0.10 * sin(t * 1.1)) * eat)
			a.tilt("jaw", Vector3((-0.10 - 0.16 * absf(sin(t * 7.0))) * eat, 0, 0))
			if eat > 0.02:
				a.show_part("fruit", eat)
			a.tilt("wing_r", Vector3(0, -1.45 * (1.0 - k) - 0.45 - 0.34 * sin(t * 5.0) * k, 0))
			a.tilt("tip_r", Vector3(0, -1.35 * (1.0 - k) - 0.30 - 0.30 * sin(t * 5.0 - 0.9) * k, 0))
			a.tilt("head", Vector3(-0.05, -0.30, 0) * k)
		"gentle":  # Opens its coat enough to look at you, and yawns.
			_open(a, 0.0, 0.0)
			a.breathe("body", 0.02, 0.35)
			var k := Animal.during(t, 0.0, 3.9, 0.7)
			var yawn := Animal.during(t, 1.3, 2.9, 0.5)
			_part(a, k)
			a.watch("head", 0.55 * k * (1.0 - 0.5 * yawn))
			a.tilt("head", Vector3(0.30 * yawn, 0, 0.18 * Animal.during(t, 0.4, 1.5, 0.4)))
			a.tilt("jaw", Vector3(-0.66 * yawn, 0, 0))
			a.lids = 0.9 * yawn
			a.tilt("ear_r", Vector3(0.10, 0.45, 0) * k)
			a.tilt("ear_l", Vector3(0.10, -0.45, 0) * k)
		"go":  # Along the branch, hanging, one foot and then the other.
			_open(a, 0.0, 0.0)
			var k := a.way / ABOUT.stride * TAU
			a.tilt("all", Vector3(0.03 * sin(k * 2.0), 0, 0.10 * sin(k)))
			a.tilt("body", Vector3(0, 0.12 * sin(k), 0))
			a.tilt("leg_l", Vector3(0.22 * maxf(0.0, sin(k)), 0, 0))
			a.tilt("leg_r", Vector3(0.22 * maxf(0.0, -sin(k)), 0, 0))
			a.tilt("head", Vector3(0, 0, -0.08 * sin(k)))
		"sleep":  # Done up to the chin.
			_open(a, 0.0, 0.0)
			a.shut = true
			a.breathe("body", 0.022, 0.16)
			for side: String in ["folded_l", "folded_r"]:
				a.slide(side, Vector3(0, -0.018, 0.004))
			a.tilt("head", Vector3(0.34, 0, 0.06))
			_sway(a, 0.4)
		"wary":
			_open(a, 0.0, 0.0)
			a.watch("head", 0.9)
		_:
			_open(a, 0.0, 0.0)
			_sway(a)
			a.breathe("body", 0.02, 0.3)
			a.glance("head", 0.65, 2.9, 0.14)
			a.watch("head", 0.6 * a.ease_)
			_ears(a)

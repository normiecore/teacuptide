extends RefCounted
## Small cave bats. At rest one hangs by its toes below y = 0, which is the ledge it holds, head down, facing +z. To fly it
## turns over and lies along the air, and then y = 0 is the middle of it.

## "gap" is how far open the wings are in front when folded: a horseshoe bat closes them like a cloak, a bent-winged bat only
## lays them along its sides. "whole" is its size: a ghost bat is twice as long as the others.
const KINDS := [
	{"id": "bent_winged", "name": "Bent-winged", "back": "78675e", "belly": "a08d80", "wing": "675a56", "bone": "87766e", "face": "83706a", "ear": "6f5f58", "inner": "a68d82", "nose": "a08379", "leaf": "", "gap": 0.75, "ears": [0.0150, 0.0098, 0.40], "eye": 0.0036, "whole": 0.88},
	{"id": "horseshoe", "name": "Eastern horseshoe", "back": "8d847d", "belly": "b0a69c", "wing": "7d7371", "bone": "9b908b", "face": "a3988e", "ear": "857a74", "inner": "b79c90", "nose": "c39a8c", "leaf": "horseshoe", "gap": 0.0, "ears": [0.023, 0.0110, 0.42], "eye": 0.0036, "whole": 0.88},
	{"id": "leaf_nosed", "name": "Orange leaf-nosed", "back": "bd9168", "belly": "d8b78f", "wing": "81695c", "bone": "a88b72", "face": "cba57b", "ear": "a57c5a", "inner": "c79f80", "nose": "a87f6c", "leaf": "round", "gap": 0.45, "ears": [0.017, 0.0095, 0.60], "eye": 0.0038, "whole": 0.86},
	{"id": "ghost", "name": "Ghost bat", "back": "b9b4af", "belly": "ece7de", "wing": "a89588", "bone": "c8b5a7", "face": "ddd7cd", "ear": "c2b0a4", "inner": "d9bfb1", "nose": "cfae9f", "leaf": "tall", "gap": 0.22, "ears": [0.048, 0.0165, 0.12], "eye": 0.0054, "whole": 1.45},
]
const ABOUT := {"size": 0.18, "coat": "fur", "speed": 2.6, "gait": "skip", "stride": 0.05, "hidden": ["tongue"], "reach": 0.35, "perch": true, "hangs": true}

const BIG := 1.24


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var skin := Color(k.wing)
	var bone := Color(k.bone)
	var face := Color(k.face)
	var nose := Color(k.nose)
	var m := a.kit
	# A furry pear, narrow at the hips above and broad at the shoulders below.
	a.joint("body", Vector3(0, -0.026, 0))
	a.loft([Vector3(0, -0.030, -0.004), Vector3(0, -0.062, 0.000), Vector3(0, -0.100, 0.000), Vector3(0, -0.128, 0.002)],
			[Vector2(0.015, 0.013), Vector2(0.024, 0.021), Vector2(0.030, 0.026), Vector2(0.022, 0.020)],
			func(u: float, _v: float, p: Vector3) -> Color:
				return belly.lerp(back, smoothstep(0.35, -0.35, Figure.up_of(u))).darkened(0.03 * sin(p.y * 190.0 + u * 25.0)), 10, 6)
	# Short legs, and toes that hook over the ledge.
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(0.010 * s, -0.036, 0.0), Vector3(0.016 * s, -0.020, 0.002), Vector3(0.012 * s, -0.006, 0.0)], [0.0045, 0.0032, 0.0026], bone, 5, 3)
		for j in 3:
			var x := 0.012 * s + (j - 1) * 0.0040
			m.tube([Vector3(0.012 * s, -0.007, 0.0), Vector3(x, 0.0005, 0.0045), Vector3(x, 0.0025, -0.0025)], [0.0018, 0.0015, 0.0009], bone, 3, 2)
	# The bit of skin between the legs, tucked up behind.
	a.sheet(4, 3, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return Vector3(x * lerpf(0.010, 0.015, v), lerpf(-0.042, -0.012 - 0.008 * (1.0 - x * x), v), -0.006 + 0.004 * v - 0.003 * (1.0 - x * x)), skin)
	_head(a, k, back, belly, face, nose)
	for s: float in [-1.0, 1.0]:
		_wings(a, s, float(k.gap), skin, bone, back)


static func _head(a: Animal, k: Dictionary, back: Color, belly: Color, face: Color, nose: Color) -> void:
	var m := a.kit
	var leaf: String = k.leaf
	var domed: bool = leaf == ""
	a.joint("head", Vector3(0, -0.128, 0.000), "body")
	m.glow = Figure.FACE
	m.xf = Transform3D(Basis.from_scale(Vector3.ONE * BIG), Vector3(0, -0.129, 0.0) * (1.0 - BIG))  # All of the head, a size up.
	# Upside down, so "up" round this loft is its chin. The crown is towards the ground.
	a.loft([Vector3(0, -0.146, -0.010), Vector3(0, -0.148, 0.002), Vector3(0, -0.144, 0.015), Vector3(0, -0.141, 0.0235)],
			[Vector2(0.017, 0.017), Vector3(0.0235, 0.019, 0.0255 if domed else 0.0215), Vector3(0.0160, 0.013, 0.0155), Vector3(0.0085, 0.0070, 0.0075)],
			func(u: float, v: float, _p: Vector3) -> Color: return face.lerp(back, 0.8 * smoothstep(0.55, 0.15, v)).lerp(belly, 0.7 * smoothstep(0.1, 0.8, Figure.up_of(u)) * smoothstep(0.75, 0.5, v)).lerp(nose, 0.75 * smoothstep(0.84, 0.97, v)), 13, 6)
	# Nose. Two of them wear a leaf of skin round it, for aiming their calls.
	var tip := Vector3(0, -0.1415, 0.0300)
	if domed:
		for s: float in [-1.0, 1.0]:
			m.ball(tip + Vector3(0.0032 * s, -0.0004, -0.0008), Vector3(0.0034, 0.0028, 0.0022), nose, 6, 4)
	else:
		var wide: float = {"horseshoe": 0.0092, "round": 0.0086, "tall": 0.0068}[leaf]
		var high: float = {"horseshoe": 0.0080, "round": 0.0060, "tall": 0.0062}[leaf]
		# The shoe: a thick rim, open towards the forehead, on a flat plate.
		m.ball(tip + Vector3(0, 0, -0.0012), Vector3(wide * 0.9, high * 0.9, 0.0020), nose.lightened(0.02), 10, 4)
		var rim := []
		for i in 7:
			var turn := lerpf(-2.25, 2.25, i / 6.0)
			rim.append(tip + Vector3(sin(turn) * wide, cos(turn) * high, 0.0002))
		m.tube(rim, [0.0016, 0.0022, 0.0022, 0.0022, 0.0022, 0.0022, 0.0016], nose.lightened(0.10), 4, 9)
		match leaf:
			"horseshoe":  # A ridge in the middle and a point above it.
				m.ball(tip + Vector3(0, -0.0005, 0.0016), Vector3(0.0020, 0.0046, 0.0026), nose.lightened(0.16), 6, 4)
				a.loft([tip + Vector3(0, -0.0070, -0.0015), tip + Vector3(0, -0.0125, -0.0010), tip + Vector3(0, -0.0205, -0.0035)], [Vector2(0.0072, 0.0014), Vector2(0.0052, 0.0014), Vector2(0.0009, 0.0008)], nose.lightened(0.05), 7, 5)
			"round":  # Two small nostrils in a flat plate, and a low broad fan with a scalloped edge above.
				a.loft([tip + Vector3(0, -0.0055, -0.0012), tip + Vector3(0, -0.0095, -0.0010)], [Vector2(0.0084, 0.0015), Vector2(0.0078, 0.0014)], nose.lightened(0.05), 9, 2)
				for s: float in [-1.0, 1.0]:
					m.ball(tip + Vector3(0.0026 * s, 0.0012, 0.0008), Vector3(0.0011, 0.0016, 0.0008), nose.darkened(0.55), 5, 2)
				for i in 4:
					m.ball(tip + Vector3((i - 1.5) * 0.0042, -0.0118 + 0.0012 * absf(i - 1.5), -0.0010), Vector3(0.0030, 0.0030, 0.0014), nose.lightened(0.10), 6, 3)
			"tall":  # One long plain leaf.
				a.loft([tip + Vector3(0, -0.0010, 0.0008), tip + Vector3(0, -0.0100, -0.0002), tip + Vector3(0, -0.0205, -0.0030)], [Vector2(0.0050, 0.0016), Vector2(0.0064, 0.0016), Vector2(0.0016, 0.0009)], nose.lightened(0.08), 8, 5)
	# Chin, for yawning, and a small pink mouth behind it.
	m.ball(Vector3(0, -0.1355, 0.0205), Vector3(0.0066, 0.0030, 0.0072), Color("b56f68"), 8, 4)
	a.joint("jaw", m.xf * Vector3(0, -0.1360, 0.0120), "head")
	a.loft([Vector3(0, -0.1345, 0.0110), Vector3(0, -0.1345, 0.0190), Vector3(0, -0.1355, 0.0260)], [Vector3(0.0105, 0.0040, 0.0018), Vector3(0.0088, 0.0034, 0.0014), Vector3(0.0046, 0.0024, 0.0010)], belly.lerp(face, 0.45), 8, 3)
	a.joint("tongue", m.xf * Vector3(0, -0.1360, 0.0200), "jaw")
	a.loft([Vector3(0, -0.1365, 0.0190), Vector3(0, -0.1366, 0.0275), Vector3(0, -0.1362, 0.0345)], [Vector2(0.0032, 0.0010), Vector2(0.0034, 0.0010), Vector2(0.0020, 0.0008)], Color("d98a86"), 5, 2)
	a.on("head")
	var size: float = k.eye
	var look := Vector3(0.0138, -0.1500, 0.0150) if leaf != "tall" else Vector3(0.0136, -0.1490, 0.0160)
	a.joint("eyes", m.xf * Vector3(0, look.y, look.z), "head")
	a.eyes(look, size * 1.15, null, Vector3(0.62, -0.05, 0.78))
	# Ears: long, medium, short. The ghost bat's are joined for half their length.
	var ears: Array = k.ears
	var long: float = ears[0]
	var broad: float = ears[1]
	var lean: float = ears[2]
	var shell := Color(k.ear)
	var inner := Color(k.inner)
	var paint := func(u: float, v: float, _p: Vector3) -> Color: return shell.lerp(inner, smoothstep(0.35, 0.75, Figure.up_of(u)) * smoothstep(1.0, 0.85, v))
	for s: float in [-1.0, 1.0]:
		var root := Vector3((0.0125 if leaf != "tall" else 0.0110) * s, -0.158, 0.002)
		a.joint("ear_l" if s < 0.0 else "ear_r", m.xf * root, "head")
		var to := Vector3(sin(lean) * s, -cos(lean), 0.0)
		var pointed := 0.18 if leaf in ["horseshoe", "round"] else 0.34
		a.loft([root, root + to * long * 0.45 + Vector3(0, 0, 0.0015), root + to * long * 0.82 + Vector3(0, 0, 0.001), root + to * long * 1.02 + Vector3(0.002 * s, 0, -0.001)],
				[Vector2(broad * 0.70, 0.0052), Vector3(broad, 0.0014, 0.0050), Vector3(broad * 0.68, 0.0010, 0.0032), Vector2(broad * pointed, 0.0012)], paint, 8, 5)
	a.on("head")
	if leaf == "tall":
		a.loft([Vector3(0, -0.158, 0.003), Vector3(0, -0.172, 0.0035), Vector3(0, -0.181, 0.002)], [Vector2(0.0100, 0.0036), Vector2(0.0100, 0.0022), Vector2(0.0070, 0.0014)], paint, 9, 4)
	m.glow = 0.0
	m.xf = Transform3D.IDENTITY


## One wing twice over: folded round the body on folded_l or folded_r, and spread on wing_l and tip_l or their twins.
static func _wings(a: Animal, s: float, gap: float, skin: Color, bone: Color, back: Color) -> void:
	var m := a.kit
	var side := "l" if s < 0.0 else "r"
	var shoulder := Vector3(0.022 * s, -0.116, -0.004)
	a.joint("folded_" + side, shoulder, "body")
	var over := 0.0012 if s > 0.0 else 0.0  # One closes over the other.
	var first := gap - (0.10 if gap < 0.1 else 0.0)
	var cloak := func(u: float, v: float) -> Vector3:
		var y := lerpf(-0.130, -0.020, v)
		var r := 0.0350 * pow(sin(PI * lerpf(0.17, 0.97, v)), 0.60) * (1.0 - 0.18 * smoothstep(0.75, 1.0, v)) + over
		var turn := lerpf(first + 0.10 * sin(v * PI), 2.55, u)
		r *= 1.0 + 0.045 * absf(cos(u * PI * 3.0)) * sin(v * PI) - 0.24 * smoothstep(0.7, 1.0, u)
		return Vector3(sin(turn) * r * 1.06 * s, y, cos(turn) * r)
	a.sheet(12, 7, cloak, func(u: float, v: float, _p: Vector3) -> Color:
		return skin.lerp(bone, 0.75 * smoothstep(0.55, 0.95, absf(cos(u * PI * 3.0)))).darkened(0.10 * v))
	# The arm along the front edge, with the thumb at the bottom.
	var edge := [cloak.call(0.02, 0.02), cloak.call(0.0, 0.35), cloak.call(0.0, 0.7), cloak.call(0.02, 0.98)]
	m.tube(edge, [0.0042, 0.0034, 0.0026, 0.0016], bone, 4, 5)
	m.tube([edge[0], (edge[0] as Vector3) + Vector3(0.001 * s, -0.004, 0.005)], [0.0022, 0.0009], bone.lightened(0.15), 4, 1)
	# Spread: arm out to the wrist, fingers fanning from there, and the edge scalloped between their ends.
	var span := 0.192
	a.joint("wing_" + side, shoulder, "body")
	var wrist := Vector3(0.086 * s, -0.134, -0.004)
	a.joint("tip_" + side, wrist, "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(0.066, 0.108, absf(p.x)))
	var place := func(u: float, v: float) -> Vector3:
		var x := u * span
		var lead := -0.114 - 0.020 * sin(clampf(x / 0.086, 0.0, 1.0) * PI * 0.5) if x < 0.086 else lerpf(-0.134, -0.092, pow((x - 0.086) / (span - 0.086), 1.8))
		var f := u * 3.0
		var scallop := sin(fposmod(f, 1.0) * PI) * 0.013
		var trail := lerpf(-0.036, -0.030, smoothstep(0.0, 0.33, u)) - 0.060 * pow(maxf(u - 0.30, 0.0) / 0.70, 2.2) - scallop
		var y := lerpf(lead, maxf(trail, lead + 0.0015), v)
		return Vector3((x + 0.018 * (1.0 - u)) * s, y, -0.004 + 0.012 * v * v * sin(u * PI) - 0.004 * sin(u * PI))
	a.sheet(15, 4, place, func(u: float, v: float, _p: Vector3) -> Color:
		return skin.lerp(back, 0.55 * smoothstep(0.20, 0.0, u)).lerp(bone, 0.16 * v))
	m.tube([shoulder, Vector3(0.050 * s, -0.121, -0.007), wrist], [0.0046, 0.0036, 0.0030], bone, 4, 3)
	m.tube([wrist, place.call(0.72, 0.02), place.call(0.995, 0.3)], [0.0028, 0.0020, 0.0009], bone, 4, 3)
	for to: float in [0.3333, 0.6667]:
		var end: Vector3 = place.call(to, 0.97)
		m.tube([wrist, wrist.lerp(end, 0.5) + Vector3(0.004 * s, 0, -0.001), end], [0.0024, 0.0017, 0.0008], bone, 3, 3)
	m.tube([wrist, wrist + Vector3(0.001 * s, -0.008, 0.003)], [0.0020, 0.0008], bone.lightened(0.15), 4, 1)


## Folded wings, or one of them partly open: 0 to 1 for the bat's wings on the -x and +x side.
static func _open(a: Animal, left: float, right: float) -> void:
	for side: String in ["l", "r"]:
		var k := left if side == "l" else right
		a.swell("folded_" + side, Vector3.ONE * maxf(1.0 - smoothstep(0.0, 0.7, k), 0.001))
		a.swell("wing_" + side, Vector3.ONE * maxf(smoothstep(0.15, 0.85, k), 0.001))


static func _sway(a: Animal, much := 1.0) -> void:
	a.tilt("all", Vector3(0.020 * sin(a.clock * 0.9), 0, 0.030 * sin(a.clock * 1.27)) * much)


static func _ears(a: Animal, much := 1.0) -> void:  # They are never quite still, and never both together.
	for s: float in [-1.0, 1.0]:
		var n := a.clock * 1.6 + s * 0.27
		var from := a.chance(floorf(n) + s * 40.0)
		var to := a.chance(floorf(n) + 1.0 + s * 40.0)
		a.tilt("ear_l" if s < 0.0 else "ear_r", Vector3(0, 0.45 * lerpf(from, to, smoothstep(0.75, 1.0, n - floorf(n))) * much, 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].whole))
	match what:
		"fly", "run":  # Quick and uneven: a few beats, a tilt, a change of mind.
			_open(a, 1.0, 1.0)
			var c := a.clock
			var beat := sin(c * TAU * 6.5)
			var lag := sin(c * TAU * 6.5 - 1.0)
			var turn := a.chance(floorf(c * 1.7))
			var next := a.chance(floorf(c * 1.7) + 1.0)
			var lean := lerpf(turn, next, smoothstep(0.5, 1.0, fposmod(c * 1.7, 1.0)))
			a.tilt("all", Vector3(PI * 0.5 + 0.16 - 0.3 * clampf(a.climb, -1.0, 1.0), PI + 0.20 * lean, 0))
			a.slide("all", Vector3(0.030 * lean, 0.028 * sin(c * 5.3) + 0.018 * sin(c * 8.9) - 0.006 * beat, -0.085))
			for s: float in [-1.0, 1.0]:
				var side := "l" if s < 0.0 else "r"
				a.tilt("wing_" + side, Vector3(0, s * (0.12 + 0.62 * beat + 0.18 * lean * s), 0))
				a.tilt("tip_" + side, Vector3(0, s * (0.08 + 0.50 * lag), 0))
			a.tilt("head", Vector3(1.18, 0, 0))
			a.slide("head", Vector3(0, -0.006, 0.010))
		"habit":  # Opens one wing, licks it clean from arm to tip, and wraps itself up again.
			var beat := fposmod(t, 8.0)
			var k := smoothstep(0.3, 1.5, beat) * smoothstep(7.6, 6.4, beat)
			_open(a, 0.0, k)
			_sway(a)
			a.breathe("body", 0.02, 0.5)
			a.tilt("wing_r", Vector3(0, -1.5 * (1.0 - k) - 0.28 - 0.10 * sin(t * 1.1), 0.12 * sin(t * 0.9)))
			a.tilt("tip_r", Vector3(0, -1.5 * (1.0 - k) - 0.25 - 0.20 * sin(t * 1.1 + 0.6), 0))
			var lick := Animal.during(beat, 1.7, 6.3, 0.4)
			var go := sin(t * 9.0)
			a.tilt("head", Vector3(0.10 + 0.10 * go, 0.80 + 0.22 * sin(t * 1.3), -0.22) * lick)
			a.tilt("jaw", Vector3(-0.22 * lick, 0, 0))
			if lick > 0.3:
				a.show_part("tongue", smoothstep(-0.7, 0.3, go) * lick)
		"gentle":  # Opens its eyes, yawns, and turns an ear to you.
			_open(a, 0.0, 0.0)
			a.breathe("body", 0.02, 0.35)
			var k := Animal.during(t, 0.0, 3.9, 0.5)
			var yawn := Animal.during(t, 0.7, 2.1, 0.5)
			a.swell("eyes", Vector3(1, lerpf(1.0, 0.12, maxf(Animal.during(t, 0.0, 0.7, 0.3), yawn * 0.9)), 1))
			a.watch("head", 0.6 * k)
			a.tilt("head", Vector3(0.42 * yawn, 0, 0.16 * Animal.during(t, 2.1, 3.9, 0.4)))
			a.tilt("jaw", Vector3(-0.72 * yawn, 0, 0))
			if yawn > 0.05:
				a.show_part("tongue", 0.6 * yawn)
			var ear := Animal.during(t, 2.1, 3.8, 0.3)
			a.tilt("ear_r", Vector3(0.18, 0.55, 0) * ear)
			a.tilt("ear_l", Vector3(0, 0.12, 0) * ear)
		"go":  # Shuffles along the ledge, hanging, one foot and then the other.
			_open(a, 0.0, 0.0)
			var k := a.way / ABOUT.stride * TAU
			a.tilt("all", Vector3(0.05 * sin(k * 2.0), 0, 0.13 * sin(k)))
			a.tilt("body", Vector3(0, 0.12 * sin(k), 0))
			a.tilt("head", Vector3(0, 0, -0.10 * sin(k)))
		"sleep":
			_open(a, 0.0, 0.0)
			a.shut = true
			a.breathe("body", 0.022, 0.16)
			a.tilt("head", Vector3(0.28, 0, 0))
			_sway(a, 0.4)
		"wary":
			_open(a, 0.0, 0.0)
			a.watch("head", 0.9)
		_:
			_open(a, 0.0, 0.0)
			_sway(a)
			a.breathe("body", 0.02, 0.3)
			a.glance("head", 0.6, 2.8, 0.14)
			a.watch("head", 0.6 * a.ease_)
			_ears(a)

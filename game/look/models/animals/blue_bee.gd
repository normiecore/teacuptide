extends RefCounted
## A blue-banded bee and three other native bees: round, furry, quick, with a big-eyed face and smoky wings laid back at rest.

const KINDS := [
	{"id": "banded", "name": "Blue-banded bee", "fur": "a98456", "fur_low": "cdbb98", "tail": "2b262d", "band": "74a3bb", "head": "9d7f58", "face": "e2d3a4", "eye": "75876a", "eye_low": "9fab8a",
			"leg": "bfa57c", "wing": "b9b3a8", "vein": "5e5048", "fat": 1.0, "blunt": 0.5},
	{"id": "teddy", "name": "Teddy bear bee", "fur": "9c7449", "fur_low": "b59468", "tail": "86623f", "band": "ab875a", "head": "98734a", "face": "dcc190", "eye": "6b5a3c", "eye_low": "8d7c55",
			"leg": "a08259", "wing": "b8ab98", "vein": "5e4a3a", "fat": 1.10, "blunt": 0.72},
	{"id": "cuckoo", "name": "Neon cuckoo bee", "fur": "2a262e", "fur_low": "33303a", "tail": "26232b", "band": "4f8db4", "head": "2c2932", "face": "7fb2cf", "eye": "3b3038", "eye_low": "57464e",
			"leg": "2c2830", "wing": "6a5a5e", "vein": "3a2f38", "fat": 0.96, "blunt": 0.22},
	{"id": "carpenter", "name": "Great carpenter bee", "whole": 1.22, "fur": "c4a950", "fur_low": "ccb56c", "tail": "26242b", "band": "26242b", "head": "2b282f", "face": "37333a", "eye": "4a3a38", "eye_low": "66524c",
			"leg": "2a262c", "wing": "6b5866", "vein": "3a2c3c", "fat": 1.14, "blunt": 0.85},
]
const ABOUT := {"size": 0.12, "coat": "fur", "speed": 1.3, "gait": "walk", "only_flies": true, "hidden": ["flower", "stem"], "reach": 0.35}

const UP := 0.034
const FUR := -1.9  ## Set kit.glow to this for fur, which has no shine.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var fat: float = k.fat
	var fur := Color(k.fur)
	var fur_low := Color(k.fur_low)
	var tail := Color(k.tail)
	var band := Color(k.band)
	var m := a.kit
	# It hinges at its jaws, so that it can hang from them.
	a.joint("body", Vector3(0, UP - 0.008, 0.054))
	m.glow = FUR
	m.ball(Vector3(0, UP + 0.001, 0.012), Vector3(0.0245, 0.0235, 0.0240) * fat, func(_u: float, _v: float, p: Vector3) -> Color:
		var up := (p.y - UP) / (0.0235 * fat)
		var c := fur_low.lerp(fur, smoothstep(-0.5, 0.25, up))
		return c.darkened(0.13 * sin(p.x * 900.0) * sin(p.z * 700.0 + p.y * 500.0) + 0.07 * smoothstep(0.4, 1.0, up)), 13, 9, 0.022 if id != "cuckoo" else 0.0)
	# The tail end: rings of two rows each. The black kinds shine, the furry one doesn't.
	a.joint("tail", Vector3(0, UP, -0.008), "body")
	m.glow = 0.0 if id != "teddy" else FUR
	var blunt: float = k.blunt
	var rows := 24
	a.loft([Vector3(0, UP, -0.004), Vector3(0, UP + 0.001, -0.022), Vector3(0, UP - 0.002, -0.040), Vector3(0, UP - 0.007, -0.0555)],
			[Vector2(0.0165, 0.0165) * fat, Vector2(0.0235, 0.0215) * fat, Vector2(0.0215, 0.0190) * fat, Vector2.ONE * lerpf(0.0060, 0.0125, blunt) * fat], func(u: float, v: float, _p: Vector3) -> Color:
				var j := roundi(v * rows)
				var up := Figure.up_of(u)
				var on := j % 4 in [2, 3] and j > 4 and j < 23
				if id == "cuckoo":  # Its bands are broken along the back, so that they are pairs of spots.
					on = on and up < 0.75 and up > -0.5
				if id == "teddy" and j > 21:
					return tail.darkened(0.35)
				return (band if on else tail).darkened(0.25 * smoothstep(-0.4, -0.9, up) if on else 0.0), 9, rows - 4, Vector3.RIGHT, 0.7)
	_head(a, k)
	for s: float in [-1.0, 1.0]:
		_wings(a, k, s)
	_legs(a, k)
	if id == "cuckoo":
		m.glow = FUR
		a.on("body")
		for at: Vector3 in [Vector3(0.0, 0.93, 0.36), Vector3(0.52, 0.76, 0.38), Vector3(0.62, 0.74, -0.25), Vector3(0.34, 0.86, -0.38), Vector3(0.93, 0.20, 0.30), Vector3(0.90, 0.10, -0.42)]:
			for s: float in ([-1.0, 1.0] if at.x > 0.0 else [1.0]):
				var d := Vector3(at.x * s, at.y, at.z).normalized()
				m.ball(Vector3(0, UP + 0.001, 0.012) + d * (Vector3(0.0245, 0.0235, 0.0240) * fat - Vector3.ONE * 0.0050), 0.0063, band, 6, 4)
		m.glow = 0.0
	_flower(a)


static func _head(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var head := Color(k.head)
	var face := Color(k.face)
	var eye := Color(k.eye)
	var eye_low := Color(k.eye_low)
	a.joint("head", Vector3(0, UP, 0.032), "body")
	m.glow = FUR if k.id != "carpenter" else Figure.FACE
	var mid := Vector3(0, UP - 0.002, 0.0410)
	m.ball(mid, Vector3(0.0170, 0.0165, 0.0120), func(_u: float, _v: float, p: Vector3) -> Color:
		var low := smoothstep(0.004, -0.001, p.y - mid.y) * smoothstep(0.003, 0.007, p.z - mid.z) * smoothstep(0.0125, 0.0085, absf(p.x))
		return head.lerp(face, low), 12, 8)
	m.glow = Figure.FACE
	# The nose shield, and two small jaws under it.
	m.ball(mid + Vector3(0, -0.0065, 0.0095), Vector3(0.0068, 0.0058, 0.0040), face, 8, 5)
	for s: float in [-1.0, 1.0]:
		m.ball(mid + Vector3(s * 0.0030, -0.0128, 0.0085), Vector3(0.0030, 0.0036, 0.0032), Color("4a3630"), 5, 3)
		var at := mid + Vector3(s * 0.0118, 0.0016, 0.0036)
		m.ball(at, Vector3(0.0064, 0.0108, 0.0086), func(_u: float, _v: float, p: Vector3) -> Color:
			return eye_low.lerp(eye, smoothstep(-0.007, 0.002, p.y - at.y)), 9, 7)
		m.ball(at + Vector3(s * 0.0040, 0.0048, 0.0052), 0.0017, Figure.GLINT, 5, 3)
	a.joint("feelers", mid + Vector3(0, 0.005, 0.011), "head")
	for s: float in [-1.0, 1.0]:  # Bent at the elbow.
		m.tube([mid + Vector3(s * 0.0035, 0.0045, 0.0100), mid + Vector3(s * 0.0060, 0.0190, 0.0130), mid + Vector3(s * 0.0175, 0.0165, 0.0235)], [0.0011, 0.0011, 0.0013], Color("302a2e"), 4, 4)
	m.glow = 0.0


## The two wings of a side, drawn straight out. At rest they are turned back along the tail.
static func _wings(a: Animal, k: Dictionary, s: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var clear := Color(k.wing)
	var vein := Color(k.vein)
	var root := Vector3(s * 0.0125, UP + 0.0185 * float(k.fat), 0.014)
	a.joint("wing_" + side, root, "body")
	for hind: bool in [false, true]:
		if hind:
			a.joint("tip_" + side, root + Vector3(0, -0.001, -0.006), "wing_" + side)
		var span := 0.044 if hind else 0.064
		var wide := 0.0150 if hind else 0.0200
		var from := root + (Vector3(0, -0.0012, -0.0075) if hind else Vector3.ZERO)
		a.sheet(7, 4, func(u: float, v: float) -> Vector3:
			var deep := wide * lerpf(0.30, 1.0, smoothstep(0.0, 0.65, u)) * sqrt(maxf(1.0 - pow(u, 5.0), 0.01))
			var front := 0.0015 - 0.40 * wide * (1.0 - sqrt(maxf(1.0 - pow(u, 5.0), 0.01)))
			return from + Vector3(s * span * u, 0.0030 * sin(PI * u), front - deep * v), func(u: float, v: float, _p: Vector3) -> Color:
				if v < 0.01:
					return vein
				return clear.lerp(vein, 0.65 if absf(v - 0.5) < 0.01 and u < 0.8 else (0.45 if absf(u - 4.0 / 7.0) < 0.01 else 0.0)))


static func _legs(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var leg := Color(k.leg)
	var foot := Color("352c2c")
	a.joint("legs", Vector3(0, UP - 0.014, 0.014), "body")
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var z := 0.026 - 0.012 * j
			var out := 0.021 + 0.004 * j
			var r := 0.0024 + 0.0006 * j
			m.tube([Vector3(s * 0.010, UP - 0.015, z), Vector3(s * out, UP * 0.52, z + 0.007 - 0.008 * j), Vector3(s * (out + 0.002), 0.0016, z + 0.012 - 0.014 * j)], [r, r * 1.05, 0.0013],
					func(_u: float, v: float, _p: Vector3) -> Color: return leg.lerp(foot, smoothstep(0.55, 0.85, v)), 5, 3)
			if k.id == "cuckoo":
				m.ball(Vector3(s * (out + 0.0012), UP * 0.50, z + 0.007 - 0.008 * j), 0.0032, Color(k.band), 5, 3)


## What it works at and what it sleeps on. Each is out of sight until it is wanted.
static func _flower(a: Animal) -> void:
	var m := a.kit
	var green := Color("7c9150")
	a.joint("flower", Vector3(0, 0, 0.066), "all")
	var top := Vector3(0, 0.034, 0.057)
	m.tube([Vector3(0, 0.0, 0.072), Vector3(0, 0.020, 0.070), top], [0.0018, 0.0016, 0.0022], green, 5, 4)
	for i in 5:
		var way := i * TAU / 5.0
		a.sheet(2, 3, func(u: float, v: float) -> Vector3:
			var w := (u - 0.5) * 0.019 * sin(PI * lerpf(0.10, 0.93, v))
			var out := 0.003 + 0.021 * v
			return top + Vector3(sin(way) * out + cos(way) * w, 0.001 - 0.006 * v * v + 0.0025 * sin(PI * u), cos(way) * out - sin(way) * w), func(_u: float, v: float, _p: Vector3) -> Color: return Color("cdbfd6").lerp(Color("8f78b4"), v))
	m.ball(top + Vector3(0, 0.0035, 0), Vector3(0.0038, 0.0055, 0.0038), Color("d8ab3a"), 7, 5)
	a.joint("stem", Vector3(0, 0, 0.0585), "all")
	m.tube([Vector3(0.002, 0, 0.0585), Vector3(0, 0.075, 0.0585), Vector3(-0.004, 0.170, 0.0560)], [0.0019, 0.0016, 0.0012], Color("9a9a5a"), 5, 5)
	for i in 3:
		m.ball(Vector3(-0.0035 + (0.0024 if i % 2 == 0 else -0.0024), 0.146 + i * 0.008, 0.0565), Vector3(0.0024, 0.0060, 0.0024), Color("b9a46c"), 5, 4)


## Wings: `out` is 0 laid back and 1 straight out, `up` lifts them.
static func _hold(a: Animal, out: float, up := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("wing_l" if s < 0.0 else "wing_r", Vector3(0, s * lerpf(1.18, 0.06, out), s * lerpf(0.05, up, out)))
		a.tilt("tip_l" if s < 0.0 else "tip_r", Vector3(0, s * lerpf(0.16, 0.0, out), 0))


## A blur: small beats, much faster than anyone can follow.
static func _whirr(a: Animal, k := 1.0) -> void:
	_hold(a, k, 0.16 + 0.46 * sin(a.clock * TAU * 23.0))
	a.tilt("legs", Vector3(0.35 * k, 0, 0))
	a.swell("legs", Vector3(1.0, lerpf(1.0, 0.72, k), 1.0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	if KINDS[a.kind].id == "carpenter" and what in ["gentle", "sleep"]:
		_sit(a, what, t)
		return
	var feel := func(much: float) -> void:
		a.tilt("feelers", Vector3(0.16 * a.chance(floorf(a.clock * 3.0)), 0.12 * a.chance(floorf(a.clock * 2.3) + 0.5), 0) * much)
	match what:
		"fly", "go", "run":  # Hovers with its tongue nearly on something, and is then somewhere else.
			_whirr(a)
			var beat := a.clock / 1.05
			var n := floorf(beat)
			var from := Vector3(a.chance(n) * 0.055, a.chance(n + 0.3) * 0.03, a.chance(n + 0.6) * 0.05)
			var to := Vector3(a.chance(n + 1.0) * 0.055, a.chance(n + 1.3) * 0.03, a.chance(n + 1.6) * 0.05)
			var dart := smoothstep(0.0, 0.16, beat - n)
			a.slide("all", from.lerp(to, dart) + Vector3(0, 0.003 * sin(a.clock * 11.0), 0))
			var hard := sin(PI * dart)
			a.tilt("all", Vector3(0.28 * hard, 0.7 * lerpf(a.chance(n + 0.4), a.chance(n + 1.4), dart), clampf((from.x - to.x) * 6.0, -0.5, 0.5) * hard))
			a.tilt("body", Vector3(-0.10, 0, 0))
			a.tilt("tail", Vector3(-0.16, 0, 0))
		"habit":  # Takes hold of a flower, puts its head down and shakes the pollen out of it.
			var on := smoothstep(0.0, 0.5, t)
			a.show_part("flower", on)
			var beat := fposmod(t - 0.7, 1.9)
			var buzz := Animal.during(beat, 0.0, 1.15, 0.08) * smoothstep(0.6, 0.7, t)
			var shake := sin(a.clock * TAU * 21.0) * buzz
			_hold(a, 0.10 * buzz, 0.0)
			a.slide("body", Vector3(0.0011 * shake, 0.021 * on, -0.001))
			a.tilt("body", Vector3(0.34 * on + 0.012 * shake, 0, 0.035 * shake))
			a.tilt("head", Vector3(0.26 * on + 0.05 * shake, 0, 0))
			a.tilt("tail", Vector3(-0.30 * on - 0.10 * buzz, 0, 0))
			a.tilt("legs", Vector3(-0.62 * on, 0, 0))
			a.swell("legs", Vector3(1.0 - 0.2 * on, 1.0 - 0.28 * on, 1.0))
			a.tilt("flower", Vector3(0.03 * shake, 0.10 * sin(t * 0.9), 0.05 * shake))
			feel.call(1.0 - buzz)
		"gentle":  # Takes a stem in its jaws, lets go with its feet and dozes, as the males do at dusk.
			var k := Animal.during(t, 0.0, 3.8, 0.7)
			_doze(a, k, smoothstep(1.0, 1.9, t) * smoothstep(3.7, 3.1, t))
			if k < 0.9:
				_whirr(a, smoothstep(0.02, 0.25, k) * smoothstep(0.98, 0.7, k))
			else:
				_hold(a, 0.0)
		"sleep":
			_hold(a, 0.0)
			_doze(a, 1.0, 1.0)
		"wary":
			_hold(a, 0.22, 0.12)
			a.tilt("feelers", Vector3(-0.30, 0, 0))
			a.watch("head", 0.5, 0.5)
		_:  # Wipes its face, stops, and wipes it again.
			_hold(a, 0.0)
			a.breathe("tail", 0.022, 1.1)
			var wipe := Animal.during(fposmod(a.clock, 3.4), 0.6, 1.9, 0.2)
			a.tilt("head", Vector3(0.20 * wipe + 0.05 * wipe * sin(a.clock * 16.0), 0.20 * a.chance(floorf(a.clock * 0.6)) * (1.0 - wipe), 0.10 * wipe * sin(a.clock * 8.0)))
			feel.call(1.0)


## The carpenter bee never hangs from a stem. She sits, looks at you, and wipes her face. Asleep she only breathes.
static func _sit(a: Animal, what: String, t: float) -> void:
	_hold(a, 0.0)
	a.breathe("tail", 0.026, 0.5 if what == "sleep" else 1.1)
	if what == "sleep":
		a.tilt("head", Vector3(0.22, 0, 0))
		a.tilt("feelers", Vector3(0.40, 0, 0))
		return
	var wipe := Animal.during(t, 1.5, 3.6, 0.3)
	var look := Animal.during(t, 0.0, 1.5, 0.4)
	a.tilt("head", Vector3(-0.16 * look + 0.22 * wipe + 0.05 * wipe * sin(a.clock * 16.0), 0, 0.22 * look + 0.10 * wipe * sin(a.clock * 8.0)))
	a.tilt("feelers", Vector3(-0.20 * look + 0.25 * wipe, 0, 0))


## Hanging from a stem by its jaws with its feet drawn in. `deep` lets it sag.
static func _doze(a: Animal, k: float, deep: float) -> void:
	a.show_part("stem", k)
	a.slide("body", Vector3(0, 0.062 * k, 0))
	a.tilt("body", Vector3(-0.42 * k - 0.10 * deep, 0, 0))
	a.tilt("tail", Vector3(-0.20 * deep, 0, 0))
	a.tilt("legs", Vector3(-0.35 * k, 0, 0))
	a.swell("legs", Vector3(1.0 - 0.15 * k, 1.0 - 0.45 * k, 1.0))
	a.tilt("feelers", Vector3(0.50 * deep, 0, 0))
	a.tilt("all", Vector3(0, 0, 0.030 * k * sin(a.clock * 1.4)))
	a.breathe("tail", 0.028 * deep, 0.45)

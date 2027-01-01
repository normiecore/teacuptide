extends RefCounted
## A cuttlefish: a broad flat shield with a frill all round it, a big W-eyed head, and eight arms held together in front.

const KINDS := [
	{"id": "giant", "name": "Giant", "base": "dcc7a4", "mark": "694836", "arm": "a88c74", "fin": "e4d8c2", "eye": "e2c98e", "lid": "7c6252"},
	{"id": "mourning", "name": "Mourning", "whole": 0.74, "base": "d8c19a", "mark": "927450", "arm": "dcc8a6", "fin": "ede2cb", "eye": "d9c08a", "lid": "c2a67c", "wide": 0.92},
	{"id": "reaper", "name": "Reaper", "whole": 0.72, "base": "7c403a", "mark": "4f2a30", "arm": "84504a", "fin": "bb8f82", "eye": "e2a04a", "lid": "bf8a55", "wide": 0.98, "long": 0.94},
	{"id": "flamboyant", "name": "Flamboyant", "whole": 0.60, "base": "4a3038", "mark": "f0e8d8", "arm": "86587a", "fin": "cfb060", "eye": "e6cf9a", "lid": "5a3844", "wide": 1.16, "long": 0.80},
]
const ABOUT := {"size": 0.45, "coat": "wet_skin", "speed": 0.42, "gait": "swim", "swims": true, "reach": 0.4}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var base := Color(k.base)
	var mark := Color(k.mark)
	var arm := Color(k.arm)
	var wide: float = k.get("wide", 1.0)
	var long: float = k.get("long", 1.0)
	var m := a.kit
	# The pattern over the back, from the tail to the head. `on` moves the giant's stripes along, for the second coat.
	var skin := func(p: Vector3, up: float, on: float) -> Color:
		var x := absf(p.x)
		var under := smoothstep(-0.10, -0.55, up)
		var c := base
		match k.id:
			"giant":  # Zebra bars that run in from the sides, bent and broken along the middle of the back.
				var bar := sin((p.z + 0.35 * x + 0.006 * sin(p.x * 55.0)) * 128.0 + on)
				c = base.lerp(mark, smoothstep(-0.25, 0.45, bar) * lerpf(0.70, 1.0, smoothstep(0.012, 0.035, x)))
			"mourning":
				var n := sin(p.x * 83.0 + sin(p.z * 57.0 + on) * 1.6) * sin(p.z * 71.0 + 0.7)
				c = base.lerp(mark, smoothstep(-0.1, 0.6, n) * 0.85).lerp(Color("f2e8d2"), smoothstep(0.25, 0.75, -n) * 0.75)
			"reaper":
				var n := sin(p.x * 90.0 + 1.3 * sin(p.z * 50.0)) * sin(p.z * 66.0 + on)
				c = base.lerp(mark, smoothstep(0.0, 0.7, n) * 0.8).lerp(Color("d9b8a4"), smoothstep(0.35, 0.8, -n) * 0.75)
			"flamboyant":  # Dark, with white patches across it and yellow along the edge.
				var n := sin(p.z * 74.0 + 1.0 + on + 1.2 * sin(x * 60.0))
				c = base.lerp(mark, smoothstep(0.35, 0.75, n) * smoothstep(0.062, 0.045, x))
				c = c.lerp(Color("cba850"), smoothstep(0.050, 0.074, x) * 0.9)
		return c.lerp(Color(k.fin), 0.75 * under)
	# Fatter in front, rounded off behind.
	a.joint("body", Vector3(0, 0, -0.03))
	var spine := [Vector3(0, -0.004, -0.196 * long), Vector3(0, 0, -0.140 * long), Vector3(0, 0.002, -0.070 * long), Vector3(0, 0.002, 0.0), Vector3(0, 0.0, 0.050)]
	var girth := [Vector3(0.026 * wide, 0.014, 0.014), Vector3(0.063 * wide, 0.034, 0.028), Vector3(0.080 * wide, 0.047, 0.036), Vector3(0.079 * wide, 0.048, 0.038), Vector3(0.063 * wide, 0.038, 0.033)]
	var rows := 20 if k.id == "giant" else 12
	a.loft(spine, girth, func(u: float, _v: float, p: Vector3) -> Color: return skin.call(p, Figure.up_of(u), 0.0), 14, rows, Vector3.RIGHT, 0.55)
	if k.id == "reaper":  # Two dark spots near the tail.
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.026, 0.0325, -0.110), Vector3(0.0115, 0.0055, 0.0125), Color("241a22"), 8, 4)
	if k.id == "flamboyant" or k.id == "giant":  # Flaps of skin that it can raise.
		for s: float in [-1.0, 1.0]:
			for spot: Array in ([[0.030, 0.037, -0.115], [0.036, 0.045, -0.060], [0.034, 0.046, 0.0]] if k.id == "flamboyant" else [[0.034, 0.041, -0.030]]):
				m.tube([Vector3(s * spot[0], spot[1] - 0.006, spot[2]), Vector3(s * (spot[0] + 0.006), spot[1] + 0.014, spot[2] - 0.007)], [0.0085, 0.002], Color(k.fin), 5, 2)
	# A second coat with its marks moved along. It lies under the first and rises through it, so that the stripes seem to run.
	a.joint("pulse", Vector3(0, -0.006, -0.07), "body")
	a.sheet(8, 17 if k.id == "giant" else 9, func(u: float, v: float) -> Vector3:
		var t := lerpf(0.5, 4.0, v)
		var i := mini(int(t), 3)
		var g: Vector3 = (girth[i] as Vector3).cubic_interpolate(girth[i + 1], girth[maxi(i - 1, 0)], girth[mini(i + 2, 4)], t - i)
		var c: Vector3 = (spine[i] as Vector3).lerp(spine[i + 1], t - i)
		var w := lerpf(-1.58, 1.58, u)
		return c + Vector3(sin(w) * (g.x + 0.0020), cos(w) * (g.y + 0.0030), 0), func(u: float, _v: float, p: Vector3) -> Color: return skin.call(p, cos(lerpf(-1.58, 1.58, u)), PI))
	# The frill, on three joints a side, so that waves can run down it.
	for s: float in [-1.0, 1.0]:
		var side := "fin_l_" if s < 0 else "fin_r_"
		var at := [0.015, -0.070 * long, -0.155 * long]
		var out := [0.074 * wide, 0.079 * wide, 0.055 * wide]
		for i in 3:
			a.joint(side + str(i + 1), Vector3(s * out[i], -0.004, at[i]), "body")
		a._from_here(func(p: Vector3) -> PackedVector2Array:
			for i in 2:
				if p.z > at[i + 1] or i == 1:
					var f := clampf((at[i] - p.z) / (at[i] - at[i + 1]), 0.0, 1.0)
					return PackedVector2Array([Vector2(a.names[side + str(i + 1)], 1.0 - f), Vector2(a.names[side + str(i + 2)], f)])
			return PackedVector2Array())
		a.sheet(2, 15, func(u: float, v: float) -> Vector3:
			var way := lerpf(0.0, PI * 0.93, v)  # From beside the head, round to the tail.
			var t := lerpf(4.0, 0.0, v)
			var i := mini(int(t), 3)
			var g: Vector3 = (girth[i] as Vector3).cubic_interpolate(girth[i + 1], girth[maxi(i - 1, 0)], girth[mini(i + 2, 4)], t - i)
			var c: Vector3 = (spine[i] as Vector3).lerp(spine[i + 1], t - i)
			var broad := 0.030 * minf(1.0, 3.5 * sin(PI * clampf(v * 0.93 + 0.03, 0.0, 1.0))) * u
			var back := smoothstep(0.75, 1.0, v)
			return c + Vector3(s * (g.x * 0.93 * (1.0 - 0.45 * back) + broad * (1.0 - 0.6 * back)), -0.005 + u * (0.006 * sin(v * 26.0) - 0.002), -broad * back - 0.012 * back + 0.004 * cos(way)),
			func(u: float, v: float, _p: Vector3) -> Color: return base.lerp(Color(k.fin), 0.35 + 0.65 * u).lerp(mark if k.id == "giant" else Color(k.fin), 0.5 * smoothstep(0.2, 0.7, sin(v * 44.0)) * (1.0 - u)))
	# Head: as wide as the front of the shield, with the eyes standing out at the sides.
	a.joint("head", Vector3(0, 0, 0.055), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, -0.001, 0.045), Vector3(0, 0.0, 0.088), Vector3(0, -0.004, 0.125)], [Vector2(0.044, 0.031), Vector2(0.049, 0.036), Vector2(0.034, 0.029)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var c: Color = skin.call(p, Figure.up_of(u), 0.0)
				return c.lerp(arm, 0.4 + 0.5 * smoothstep(0.09, 0.13, p.z)), 12, 5, Vector3.RIGHT, 0.6)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.042, 0.010, 0.090), Vector3(0.020, 0.024, 0.027), Color(k.lid), 8, 5)
		for j in 2:
			m.tube([Vector3(s * 0.040, 0.029, 0.082 + j * 0.013), Vector3(s * 0.046, 0.044, 0.076 + j * 0.013)], [0.0055, 0.0015], Color(k.lid), 4, 1)
	a.joint("eyes", Vector3(0, 0.011, 0.090), "head")
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.looking_at(-Vector3(0.86 * s, 0.10, 0.55).normalized()), Vector3(s * 0.048, 0.011, 0.093))
		var r := 0.0185
		m.ball(Vector3.ZERO, r, Color(k.eye), 9, 6)
		var w := []  # The pupil: a W that stays level.
		for at: Vector2 in [Vector2(-0.0125, 0.0050), Vector2(-0.0075, -0.0052), Vector2(0, 0.0018), Vector2(0.0075, -0.0052), Vector2(0.0125, 0.0050)]:
			w.append(Vector3(at.x, at.y, sqrt(r * r - at.length_squared()) - 0.0004))
		m.tube(w, [0.0022, 0.0034, 0.0027, 0.0034, 0.0022], Figure.DARK, 4, 8)
		m.ball(Vector3(-0.004 * s, 0.0085, 0.0158), Vector3.ONE * 0.0028, Figure.GLINT, 4, 3)
		m.xf = Transform3D.IDENTITY
	# Eight arms. The top two are the ones it lifts.
	m.glow = 0.0
	a.joint("arms", Vector3(0, -0.006, 0.118), "head")
	var roots := [Vector3(0.027, 0.003, 0.118), Vector3(0.029, -0.013, 0.116), Vector3(0.012, -0.022, 0.114)]
	var ends := [Vector3(0.025, -0.012, 0.220), Vector3(0.021, -0.027, 0.212), Vector3(0.007, -0.032, 0.222)]
	var tint := func(u: float, v: float, _p: Vector3) -> Color:
		var c := arm.lerp(Color(k.fin), 0.6 * smoothstep(0.2, 0.9, -Figure.up_of(u)))
		if k.id == "giant":
			return c.lerp(mark, 0.75 * smoothstep(0.0, 0.7, Figure.up_of(u)))
		return c.lerp(Color("b8443c") if k.id == "flamboyant" else mark, 0.6 * smoothstep(0.55, 1.0, v))
	for s: float in [-1.0, 1.0]:
		var flip := Vector3(s, 1, 1)
		for i in 3:
			var one: Vector3 = roots[i] * flip
			var two: Vector3 = ends[i] * flip
			a.on("arms")
			a.loft([one, one.lerp(two, 0.5) + Vector3(s * 0.005, 0.003, 0), two], [Vector2(0.0135, 0.0115), Vector2(0.0110, 0.0100), Vector2(0.0030, 0.0035)], tint, 6, 5)
		a.bend("arm_l" if s < 0 else "arm_r", [Vector3(s * 0.012, 0.012, 0.112), Vector3(s * 0.013, 0.008, 0.168), Vector3(s * 0.009, -0.012, 0.236)], "head")
		a.loft([Vector3(s * 0.012, 0.012, 0.110), Vector3(s * 0.013, 0.010, 0.150), Vector3(s * 0.011, -0.002, 0.196), Vector3(s * 0.009, -0.012, 0.236)],
				[Vector2(0.0140, 0.0130), Vector2(0.0125, 0.0110), Vector2(0.0085, 0.0075), Vector2(0.0025, 0.0030)], tint, 6, 8)


## Waves running back along the frill.
static func _frill(a: Animal, much: float, rate: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			a.tilt(("fin_l_" if s < 0 else "fin_r_") + str(i + 1), Vector3(0, 0, s * (0.08 + much * sin(a.clock * TAU * rate - i * 1.7 + (0.5 if s > 0 else 0.0)))))


## How far the second coat shows: 0 is hidden and 1 is over the first.
static func _coat(a: Animal, k: float) -> void:
	a.swell("pulse", Vector3(lerpf(0.93, 1.0, k), lerpf(0.84, 1.0, k), 1.0))


## Lifts one of the top two arms, with its end curving forward again.
static func _lift(a: Animal, s: float, k: float, wave: float) -> void:
	var called := "arm_l" if s < 0 else "arm_r"
	a.tilt(called + "_1", Vector3(-0.88 * k + wave * 0.5, s * 0.24 * k, 0))
	a.tilt(called + "_2", Vector3(0.52 * k + wave, s * 0.10 * k, 0))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"swim", "go", "run", "fly":
			var hard := clampf(a.pace / float(ABOUT.speed), 0.0, 1.5)
			_coat(a, 0.0)
			_frill(a, 0.26 + 0.10 * hard, 0.75 + 0.55 * hard)
			a.slide("all", Vector3(0, 0.006 * sin(a.clock * 1.5), 0))
			a.tilt("all", Vector3(0.03 * sin(a.clock * 1.1) - clampf(a.climb, -0.4, 0.4) * 0.6, 0, 0.03 * sin(a.clock * 0.9)))
			a.tilt("head", Vector3(0.03 * sin(a.clock * 1.5 + 1.0), 0, 0))
			for part: String in ["arms", "arm_l_1", "arm_r_1"]:
				a.tilt(part, Vector3(0.05 + 0.05 * sin(a.clock * 1.5 - 0.8), 0, 0))
		"habit":  # Hangs in the water with its arms up while its stripes run.
			var k := smoothstep(0.0, 0.9, t)
			var beat := a.clock * 3.6
			_frill(a, 0.24, 0.9)
			_coat(a, k * smoothstep(-0.22, 0.22, sin(beat)))
			a.breathe("body", 0.02, 0.5)
			a.slide("all", Vector3(0, 0.008 * sin(a.clock * 1.3), 0))
			a.tilt("all", Vector3(-0.10 * k, 0.10 * sin(a.clock * 0.6) * k, 0.05 * sin(a.clock * 0.8)))
			a.tilt("arms", Vector3(0.16 * k, 0, 0))
			for s: float in [-1.0, 1.0]:
				_lift(a, s, 1.25 * k, 0.07 * sin(a.clock * 1.7 + s))
		"gentle":  # Drifts nearer and lifts two arms.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_coat(a, 0.0)
			_frill(a, 0.20, 0.8)
			a.slide("all", Vector3(0, 0.012 * k, 0.050 * k))
			a.tilt("all", Vector3(-0.08 * k, 0, 0.12 * k * sin(t * 1.6)))
			a.watch("head", 0.4 * k, 0.4)
			for s: float in [-1.0, 1.0]:
				_lift(a, s, k, 0.16 * k * sin(t * 3.0 + s * 0.8))
		"sleep":  # Settles low, paler and quite still.
			a.shut = true
			_coat(a, 0.0)
			_frill(a, 0.05, 0.25)
			a.breathe("body", 0.02, 0.2)
			a.slide("all", Vector3(0, -0.015, 0))
			for part: String in ["arms", "arm_l_1", "arm_r_1"]:
				a.tilt(part, Vector3(0.22, 0, 0))
		"wary":  # Backs off a little and stares.
			_coat(a, 0.0)
			_frill(a, 0.30, 1.4)
			a.slide("all", Vector3(0, 0, -0.030))
			a.watch("head", 0.5, 0.5)
		_:  # Hovers.
			_coat(a, 0.0)
			_frill(a, 0.22, 0.7)
			a.slide("all", Vector3(0, 0.010 * sin(a.clock * 1.2), 0))
			a.tilt("all", Vector3(0.03 * sin(a.clock * 0.9), 0, 0.03 * sin(a.clock * 0.7)))
			a.glance("head", 0.16, 3.0, 0.05)
			a.watch("head", 0.4 * a.ease_, 0.4)
			a.tilt("arms", Vector3(0.05 * sin(a.clock * 1.1), 0, 0))

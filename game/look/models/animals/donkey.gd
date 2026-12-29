extends RefCounted
## A donkey: grey, pale round the eyes and nose and under the belly, long ears edged in brown, a short stiff mane, a dark line
## down the back with another over the shoulders, and a thin tail with a tuft. He goes from door to door of a morning.

const KINDS := [{"id": "grey", "name": "Grey", "back": "aba39c", "belly": "f3eadb", "face": "b8aea4", "pale": "fbf4e8", "dark": "574a42", "hoof": "3f3833"}]
const ABOUT := {"size": 0.95, "coat": "fur", "speed": 0.8, "stride": 0.80, "gait": "walk", "reach": 0.9,
	"face": {"yaw": 0.80, "top": 0.16, "slant": 0.10, "smile": 0.03}, "acts": ["munch", "lean"]}
const HEAD := Vector3(0, 1.10, 0.47)  ## It is drawn a little larger than life from here.
const INNER := Color("d9b9a6")
const LEGS := ["leg_fl", "leg_fr", "leg_bl", "leg_br"]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var back := Color(k.back)
	var belly := Color(k.belly)
	var face := Color(k.face)
	var pale := Color(k.pale)
	var dark := Color(k.dark)
	var m := a.kit
	a.joint("body", Vector3(0, 0.66, -0.10))
	a.joint("neck", Vector3(0, 0.76, 0.26), "body")
	a.joint("head", Vector3(0, 1.05, 0.46), "neck")
	a.share("body", "neck", func(p: Vector3) -> float: return smoothstep(0.24, 0.40, p.z))
	# The barrel, a little hollow in the back.
	a.loft([Vector3(0, 0.67, -0.46), Vector3(0, 0.67, -0.32), Vector3(0, 0.63, -0.08), Vector3(0, 0.64, 0.14), Vector3(0, 0.70, 0.30), Vector3(0, 0.76, 0.38)],
			[Vector2(0.105, 0.12), Vector2(0.175, 0.185), Vector3(0.212, 0.180, 0.225), Vector2(0.190, 0.205), Vector2(0.135, 0.175), Vector2(0.095, 0.13)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := belly.lerp(back, smoothstep(-0.62, -0.18, up))
				var line := smoothstep(0.985, 0.998, up)  # Down the back,
				line = maxf(line, smoothstep(0.040, 0.018, absf(p.z - 0.17)) * smoothstep(0.25, 0.5, up))  # and over the shoulders.
				return c.lerp(dark, 0.80 * line), 14, 13)
	# Neck, carried low, with the mane standing along it.
	a.share("neck", "head", func(p: Vector3) -> float: return smoothstep(0.98, 1.08, p.y))
	a.loft([Vector3(0, 0.74, 0.24), Vector3(0, 0.88, 0.36), Vector3(0, 1.02, 0.45), Vector3(0, 1.10, 0.50)],
			[Vector2(0.112, 0.165), Vector2(0.094, 0.135), Vector2(0.082, 0.110), Vector2(0.070, 0.082)],
			func(u: float, _v: float, _p: Vector3) -> Color: return pale.lerp(back, smoothstep(-0.80, -0.20, Figure.up_of(u))), 11, 6)
	a.loft([Vector3(0, 0.86, 0.185), Vector3(0, 1.00, 0.300), Vector3(0, 1.130, 0.390), Vector3(0, 1.205, 0.470)],
			[Vector2(0.012, 0.030), Vector2(0.018, 0.050), Vector2(0.018, 0.052), Vector2(0.016, 0.034)], dark, 5, 5)
	# Head: long, with a big soft pale nose.
	a.on("head")
	m.glow = Figure.FACE
	m.xf = Transform3D(Basis.IDENTITY.scaled(Vector3(1.24, 1.18, 1.16)), HEAD * (Vector3.ONE - Vector3(1.24, 1.18, 1.16)))
	a.loft([Vector3(0, 1.125, 0.465), Vector3(0, 1.110, 0.565), Vector3(0, 1.030, 0.680), Vector3(0, 0.960, 0.765), Vector3(0, 0.930, 0.800)],
			[Vector2(0.078, 0.080), Vector3(0.098, 0.082, 0.100), Vector3(0.072, 0.062, 0.076), Vector3(0.068, 0.058, 0.062), Vector3(0.056, 0.044, 0.046)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var c := pale.lerp(face, smoothstep(-0.7, -0.2, up)).lerp(pale, smoothstep(0.60, 0.72, v))
				return c.lerp(pale, smoothstep(0.066, 0.036, Vector2(p.y - 1.098, p.z - 0.590).length()) * smoothstep(0.03, 0.06, absf(p.x))), 12, 10)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.030, 0.952, 0.836), Vector3(0.013, 0.016, 0.009), Color("7a665e"), 7, 4)
	Face.mouth(a, Vector3(0, 0.900, 0.822), [Vector3(0.022, 0.894, 0.816), Vector3(0.044, 0.900, 0.796), Vector3(0.060, 0.914, 0.766)], 0.0062, Color("6b564c"), Vector3(0.026, 0.016, 0.015))
	m.ball(Vector3(0, 1.205, 0.520), Vector3(0.042, 0.040, 0.050), dark, 8, 5, 0.06)  # A tuft between the ears.
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * 0.052, 1.180, 0.455)
		var out := Vector3(s * 0.34, 0.93, -0.10).normalized()
		var across := Vector3(1, -s * 0.36, 0).normalized()
		a.joint("ear_l" if s < 0 else "ear_r", m.xf * base, "head")
		a.loft([base, base + out * 0.12, base + out * 0.215, base + out * 0.285], [Vector2(0.028, 0.024), Vector2(0.050, 0.020), Vector2(0.038, 0.014), Vector2(0.010, 0.007)],
				func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(dark, smoothstep(0.70, 0.95, v)), 8, 5, across)
		a.sheet(3, 5, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			return base + out * lerpf(0.03, 0.250, v) + across * x * 0.034 * sin(PI * lerpf(0.22, 0.90, v)) + Vector3(0, 0, 0.0235 - 0.007 * x * x - 0.009 * v), INNER)
	m.glow = 0.0
	a.on("head")
	Face.eyes(a, Vector3(0.076, 1.116, 0.596), 0.039, {"lid": Color(k.pale).darkened(0.10), "iris": Color("5d3c26"), "yaw": ABOUT.face.yaw})
	# What he is eating.
	m.tube([Vector3(0.036, 0.905, 0.790), Vector3(0.090, 0.892, 0.835), Vector3(0.135, 0.885, 0.870)], [0.016, 0.019, 0.008], Color("ee8a3c"), 7, 4)
	m.xf = Transform3D.IDENTITY
	for leg: String in LEGS:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var x := 0.090 if front else 0.100
		var z := 0.225 if front else -0.360
		var knee := Vector3(s * x, 0.300, z + (0.012 if front else -0.050))
		a.joint(leg, Vector3(s * x, 0.560, z), "body")
		a.loft([Vector3(s * (x - 0.012), 0.640, z), Vector3(s * x, 0.460, z + 0.004), knee], [Vector2(0.062, 0.090) if front else Vector2(0.082, 0.135), Vector2(0.046, 0.058) if front else Vector2(0.056, 0.080), Vector2(0.034, 0.040)],
				func(_u: float, v: float, _p: Vector3) -> Color: return back.lerp(pale, 0.30 * smoothstep(0.5, 1.0, v)), 8, 4)
		a.joint("shin_" + leg, knee, leg)
		a.loft([knee + Vector3(0, 0.02, 0), Vector3(s * x, 0.150, z - (0.0 if front else 0.018)), Vector3(s * x, 0.062, z + 0.012)], [Vector2(0.034, 0.039), Vector2(0.024, 0.028), Vector2(0.034, 0.038)],
				func(_u: float, _v: float, p: Vector3) -> Color: return pale.lerp(back, 0.25).lerp(dark, 0.35 * smoothstep(0.012, 0.004, absf(p.y - 0.225))), 7, 4)
		m.tube([Vector3(s * x, 0.064, z + 0.014), Vector3(s * x, 0.004, z + 0.026)], [0.036, 0.047], Color(k.hoof), 8, 1)
	var tail := [Vector3(0, 0.760, -0.530), Vector3(0, 0.640, -0.590), Vector3(0, 0.480, -0.590), Vector3(0, 0.330, -0.570)]
	a.bend("tail", [tail[0], tail[2], tail[3]], "body")
	a.loft(tail, [0.026, 0.017, 0.016, 0.014], back, 5, 6)
	a.loft([Vector3(0, 0.390, -0.578), Vector3(0, 0.300, -0.568), Vector3(0, 0.215, -0.560)], [0.015, 0.036, 0.007], dark, 6, 4)


## Ears that turn one at a time, and a tail that swishes now and then.
static func _idle(a: Animal, much := 1.0) -> void:
	for i in 2:
		var beat := a.clock / (1.7 + 0.6 * i)
		var n := floorf(beat)
		var to := lerpf(a.chance(n + i * 40.0), a.chance(n + 1.0 + i * 40.0), smoothstep(0.0, 0.16, beat - n))
		a.tilt("ear_l" if i == 0 else "ear_r", Vector3(0.10 * to, 0.70 * to * much, 0))
	var swish := Animal.during(fposmod(a.clock, 7.0), 0.5, 2.3, 0.4)
	a.ripple("tail", 0.30 * swish, 1.1, 0.6)


## Head down to the step, by a share.
static func _down(a: Animal, k: float) -> void:
	a.tilt("neck", Vector3(1.05 * k, 0, 0))
	a.tilt("head", Vector3(-0.45 * k, 0, 0))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"rest", "munch":  # Down for a bite, then up to chew it with a look at nothing much.
			a.breathe("body", 0.012, 0.28)
			var k := fposmod(a.clock if what == "rest" else t + 1.0, 11.0)
			var low := Animal.during(k, 0.6, 5.2, 0.9)
			_down(a, low)
			var chew := sin(a.clock * TAU * 1.5)
			a.tilt("head", Vector3(0.030 * chew, 0.020 * chew, 0.045 * chew))
			if low < 0.05:
				a.glance("neck", 0.22, 4.0, 0.03)
				a.watch("head", 0.5 * a.ease_, 0.7)
			_idle(a)
		"gentle":  # Puts his nose out to be spoken to.
			var k := Animal.during(t, 0.0, 3.6, 0.7)
			a.breathe("body", 0.012, 0.28)
			a.tilt("neck", Vector3(0.45 * k, 0, 0))
			a.tilt("head", Vector3(-0.40 * k, 0, 0.05 * sin(t * 2.4) * k))
			a.watch("head", 0.5, 0.7)
			_idle(a, 1.0 - 0.7 * k)
		"lean":  # Against whatever is there.
			var k := Animal.during(t, 0.0, 5.0, 0.8)
			a.breathe("body", 0.012, 0.28)
			a.tilt("body", Vector3(0, 0, (0.10 + 0.03 * sin(t * 5.0)) * k))
			a.tilt("head", Vector3(0.12 * k, 0, 0))
			_idle(a, 0.5)
		"sleep":  # On his feet, with his head hanging and his ears out sideways.
			a.shut = true
			a.breathe("body", 0.016, 0.2)
			a.tilt("neck", Vector3(0.42, 0, 0))
			a.tilt("head", Vector3(0.14, 0, 0))
			a.tilt("ear_l", Vector3(0, 0, 0.75))
			a.tilt("ear_r", Vector3(0, 0, -0.75))
			a.tilt("leg_bl", Vector3(-0.10, 0, 0))
		_:
			a.usual(what, t)
			_idle(a, 0.4)

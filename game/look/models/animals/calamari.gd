extends RefCounted
## A squid: a long mantle with a wing down each side, large clever eyes, and its arms held out in front like a bunch of
## flowers. As long as the fish of look/fish_kit.gd, so that whoever shows one can treat it as one of them.

const KINDS := [{"id": "calamari", "name": "Southern calamari", "base": "e3a27c", "mark": "a8553f", "low": "f7e6d4", "fin": "f3cdb0", "eye": "d8e0c0"}]
const ABOUT := {"size": 0.22, "coat": "wet_skin", "speed": 0.4, "gait": "swim", "swims": true, "reach": 0.4}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var base := Color(k.base)
	var mark := Color(k.mark)
	var low := Color(k.low)
	var fin := Color(k.fin)
	var m := a.kit
	a.joint("body", Vector3(0, 0, 0.0))
	a.loft([Vector3(0, 0, -0.100), Vector3(0, 0, -0.070), Vector3(0, 0, -0.030), Vector3(0, 0, 0.012), Vector3(0, 0, 0.036)],
			[Vector2(0.003, 0.003), Vector2(0.0125, 0.0115), Vector2(0.0205, 0.0190), Vector2(0.0225, 0.0205), Vector2(0.0195, 0.0180)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var band := smoothstep(0.35, 0.8, sin(p.z * 210.0 + 0.8 * sin(p.x * 160.0)))
				return base.lerp(mark, band * 0.65 * smoothstep(-0.1, 0.5, up)).lerp(low, smoothstep(0.0, -0.7, up)), 14, 16, Vector3.RIGHT, 0.3)
	for s: float in [-1.0, 1.0]:  # Widest half way along, and as long as all of it.
		a.joint("fin_l" if s < 0.0 else "fin_r", Vector3(s * 0.017, 0.002, -0.034), "body")
		a.sheet(3, 14, func(u: float, v: float) -> Vector3:
			var z := lerpf(0.030, -0.098, v)
			var foot := 0.0205 * sqrt(maxf(0.0, sin(PI * clampf(0.12 + v * 0.86, 0.0, 1.0)))) * 0.99
			var broad := 0.034 * pow(sin(PI * clampf(v, 0.02, 0.98)), 0.8)
			return Vector3(s * (foot + broad * u), 0.003 + 0.002 * sin(v * 22.0) * u, z - 0.004 * u),
			func(u: float, _v: float, _p: Vector3) -> Color: return base.lerp(fin, 0.35 + 0.65 * u))
	a.joint("head", Vector3(0, 0, 0.036), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0, 0.030), Vector3(0, 0, 0.050), Vector3(0, -0.001, 0.064)], [Vector2(0.0145, 0.0130), Vector2(0.0165, 0.0140), Vector2(0.0110, 0.0100)],
			func(u: float, _v: float, _p: Vector3) -> Color: return base.lerp(low, smoothstep(0.1, -0.7, Figure.up_of(u))), 12, 5, Vector3.RIGHT, 0.4)
	a.joint("eyes", Vector3(0, 0.002, 0.050), "head")
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.looking_at(-Vector3(0.92 * s, 0.12, 0.35).normalized()), Vector3(s * 0.0145, 0.002, 0.050))
		m.ball(Vector3.ZERO, Vector3(0.0092, 0.0092, 0.0060), Color(k.eye), 9, 5)
		m.ball(Vector3(0, 0, 0.0030), Vector3(0.0062, 0.0058, 0.0044), Figure.DARK, 8, 4)
		m.ball(Vector3(-0.0020 * s, 0.0030, 0.0066), Vector3.ONE * 0.0014, Figure.GLINT, 4, 3)
		m.xf = Transform3D.IDENTITY
	m.glow = 0.0
	a.joint("arms", Vector3(0, -0.001, 0.062), "head")
	var tint := func(u: float, v: float, _p: Vector3) -> Color: return base.lerp(low, smoothstep(0.2, -0.6, Figure.up_of(u))).lerp(mark, 0.5 * smoothstep(0.6, 1.0, v))
	for i in 8:
		var way := TAU * (i + 0.5) / 8.0
		var out := Vector3(cos(way), sin(way) * 0.8, 0)
		var root := Vector3(0, -0.001, 0.060) + out * 0.0072
		var long := 0.030 + 0.006 * (0.5 - 0.5 * sin(way))
		a.loft([root, root + out * 0.003 + Vector3(0, 0, long * 0.55), root + out * 0.0005 + Vector3(0, -0.002, long)], [Vector2(0.0036, 0.0034), Vector2(0.0028, 0.0026), Vector2(0.0008, 0.0008)], tint, 5, 5)
	for s: float in [-1.0, 1.0]:  # And two longer ones, with a paddle at the end.
		m.tube([Vector3(s * 0.004, -0.002, 0.062), Vector3(s * 0.007, -0.005, 0.090), Vector3(s * 0.005, -0.008, 0.106)], [0.0018, 0.0015, 0.0030], fin, 5, 7)


static func _wing(a: Animal, much: float, rate: float) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0.10 * sin(a.clock * TAU * rate + 1.2), 0, s * much * sin(a.clock * TAU * rate)))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "swim":
			_wing(a, 0.34, 0.9)
			a.tilt("arms", Vector3(0.05 * sin(a.clock * 1.8), 0, 0))
			a.breathe("body", 0.03, 0.9)
		"run":
			_wing(a, 0.18, 2.4)
			a.breathe("body", 0.07, 2.4)
		"held":  # Its arms go everywhere, politely.
			_wing(a, 0.26, 1.3)
			a.breathe("body", 0.04, 1.1)
			a.tilt("arms", Vector3(0.22 * sin(a.clock * 2.6), 0.22 * sin(a.clock * 1.9), 0))
		"habit":  # Backs away, stops, and comes back to see what it was.
			var k := Animal.during(t, 0.0, 4.6, 1.0)
			_wing(a, 0.34, 1.2)
			a.slide("all", Vector3(0, 0.02 * k, -0.10 * k))
			a.tilt("arms", Vector3(-0.35 * k, 0, 0))
		"gentle":
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_wing(a, 0.24, 0.8)
			a.slide("all", Vector3(0, 0.015 * k, 0.03 * k))
			a.tilt("arms", Vector3(-0.4 * k + 0.12 * k * sin(t * 4.0), 0, 0))
		"sleep":
			a.shut = true
			_wing(a, 0.06, 0.25)
		_:
			_wing(a, 0.26, 0.7)
			a.slide("all", Vector3(0, 0.004 * sin(a.clock * 1.2), 0))
			a.glance("head", 0.16, 2.6, 0.06)

extends RefCounted
## A dumpling squid: a round body with two small ears of fins, eyes nearly as large as the rest, and a bunch of short arms.
## Green, with brown freckles. As long as the fish of look/fish_kit.gd.

const KINDS := [{"id": "dumpling_squid", "name": "Dumpling squid", "base": "a8b878", "mark": "6a4630", "low": "e6ecc0", "fin": "d4deac", "eye": "e8dca0"}]
const ABOUT := {"size": 0.22, "coat": "wet_skin", "speed": 0.4, "gait": "swim", "swims": true, "reach": 0.4}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var base := Color(k.base)
	var mark := Color(k.mark)
	var low := Color(k.low)
	var fin := Color(k.fin)
	var m := a.kit
	a.joint("body", Vector3(0, 0, -0.03))
	var skin := func(u: float, _v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var freckle := smoothstep(0.55, 0.8, sin(p.z * 330.0 + 1.3 * sin(p.x * 260.0)) * sin(p.x * 300.0 + p.y * 210.0 + 0.7))
		return base.lerp(mark, freckle * 0.85 * smoothstep(-0.4, 0.2, up)).lerp(low, smoothstep(0.0, -0.8, up))
	a.loft([Vector3(0, 0, -0.086), Vector3(0, 0, -0.072), Vector3(0, 0, -0.040), Vector3(0, 0, -0.008), Vector3(0, 0, 0.010)],
			[Vector2(0.006, 0.006), Vector2(0.0300, 0.0270), Vector2(0.0430, 0.0385), Vector2(0.0390, 0.0350), Vector2(0.0300, 0.0270)], skin, 20, 18, Vector3.RIGHT, 0.4)
	for s: float in [-1.0, 1.0]:
		a.joint("fin_l" if s < 0.0 else "fin_r", Vector3(s * 0.036, 0.004, -0.044), "body")
		a.sheet(4, 9, func(u: float, v: float) -> Vector3:
			var way := lerpf(-0.95, 0.95, v)
			var broad := 0.032 * sqrt(maxf(0.0, cos(way * 1.5)))
			return Vector3(s * (0.036 + broad * u), 0.004 + 0.004 * u * sin(v * 9.0), -0.044 - way * 0.024),
			func(u: float, _v: float, _p: Vector3) -> Color: return base.lerp(fin, 0.3 + 0.7 * u))
	a.joint("head", Vector3(0, 0, 0.010), "body")
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0, 0.004), Vector3(0, 0, 0.028), Vector3(0, -0.002, 0.050)], [Vector2(0.0290, 0.0260), Vector2(0.0340, 0.0280), Vector2(0.0200, 0.0180)], skin, 18, 8, Vector3.RIGHT, 0.4)
	a.joint("eyes", Vector3(0, 0.006, 0.028), "head")
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.looking_at(-Vector3(0.82 * s, 0.26, 0.5).normalized()), Vector3(s * 0.0270, 0.010, 0.030))
		m.ball(Vector3.ZERO, Vector3(0.0150, 0.0150, 0.0100), Color(k.eye), 11, 6)
		m.ball(Vector3(0, 0, 0.0050), Vector3(0.0105, 0.0098, 0.0070), Figure.DARK, 10, 5)
		m.ball(Vector3(-0.0034 * s, 0.0048, 0.0110), Vector3.ONE * 0.0023, Figure.GLINT, 5, 4)
		m.xf = Transform3D.IDENTITY
	m.glow = 0.0
	a.joint("arms", Vector3(0, -0.002, 0.048), "head")
	var tint := func(u: float, v: float, _p: Vector3) -> Color: return base.lerp(low, smoothstep(0.2, -0.6, Figure.up_of(u))).lerp(fin, 0.5 * v)
	for i in 8:
		var way := TAU * (i + 0.5) / 8.0
		var out := Vector3(cos(way), sin(way) * 0.8, 0)
		var root := Vector3(0, -0.002, 0.045) + out * 0.0125
		a.loft([root, root + out * 0.010 + Vector3(0, 0, 0.022), root + out * 0.004 + Vector3(0, -0.003, 0.042)], [Vector2(0.0068, 0.0062), Vector2(0.0050, 0.0046), Vector2(0.0014, 0.0014)], tint, 6, 6)


static func _wing(a: Animal, much: float, rate: float) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("fin_l" if s < 0.0 else "fin_r", Vector3(0, 0, s * much * sin(a.clock * TAU * rate)))


static func act(a: Animal, what: String, t: float) -> void:
	match what:
		"go", "swim":
			_wing(a, 0.6, 2.2)
			a.breathe("body", 0.03, 1.0)
		"run":
			_wing(a, 0.4, 4.0)
			a.breathe("body", 0.07, 2.6)
		"held":
			_wing(a, 0.5, 2.6)
			a.breathe("body", 0.04, 1.2)
			a.tilt("arms", Vector3(0.18 * sin(a.clock * 2.4), 0.18 * sin(a.clock * 1.7), 0))
		"habit":  # Down into its coat, and out again.
			var k := Animal.during(t, 0.0, 4.6, 1.0)
			_wing(a, 0.6, 2.0 + 2.0 * k)
			a.slide("all", Vector3(0, -0.05 * k, 0))
			a.swell("body", Vector3(1.0 + 0.06 * k, 1.0 - 0.14 * k, 1.0 + 0.04 * k))
		"gentle":
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_wing(a, 0.5, 1.6)
			a.slide("all", Vector3(0, 0.015 * k, 0.03 * k))
			a.tilt("arms", Vector3(-0.35 * k, 0, 0))
		"sleep":
			a.shut = true
			_wing(a, 0.06, 0.3)
		_:
			_wing(a, 0.5, 1.6)
			a.slide("all", Vector3(0, 0.004 * sin(a.clock * 1.4), 0))
			a.glance("head", 0.18, 2.4, 0.06)

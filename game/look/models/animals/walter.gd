extends RefCounted
## Walter: a stout old crab, dark as a brown teapot, with barnacles on him, a chip out of one claw, white tufts for eyebrows and
## a striped towel round his shoulders. The parts a crab is made of are here as well, for others that are built the same way.

const KINDS := [{"id": "walter", "name": "Walter"}]
const ABOUT := {"size": 0.42, "speed": 0.16, "stride": 0.16, "gait": "walk", "reach": 0.4, "shadow": true, "acts": ["soak", "sit", "wave_off", "listen", "show"],
	"face": {"yaw": 0.30, "top": -0.34, "low": 0.06, "slant": 0.10, "smile": 0.02, "nod": 0.03}}

const SHELL := Color("52342c")
const DARK := Color("2b1f1e")
const WARM := Color("6e5145")
const PALE := Color("b39a80")
const CHALK := Color("e6dccb")
const TOWEL := Color("f7f1e4")
const BLUE := Color("3f6fae")
const MID := Vector3(0, 0.150, -0.015)  ## The middle of his body, and how far it reaches.
const WIDE := Vector3(0.172, 0.108, 0.130)
const HEAD := Vector3(0, 0.166, 0.060)
const FACE := Vector3(0.130, 0.084, 0.098)
const LEGS := ["l1", "l2", "l3", "r1", "r2", "r3"]


static func build(a: Animal, _kind: int) -> void:
	var m := a.kit
	m.stuff = "smooth"
	a.joint("body", Vector3(0, 0.10, -0.02))
	m.ball(MID, WIDE, func(_u: float, _v: float, p: Vector3) -> Color:
		var up := (p.y - MID.y) / WIDE.y
		var c := PALE.darkened(0.12).lerp(SHELL, smoothstep(-0.75, -0.25, up)).lerp(WARM, 0.35 * smoothstep(0.2, 1.0, up))
		return c.lerp(DARK, 0.45 * smoothstep(0.55, 0.95, sin(p.x * 47.0 + 1.0) * sin(p.z * 53.0))), 16, 10)
	for at: Vector3 in [Vector3(0.12, 0.98, -0.16), Vector3(0.36, 0.90, -0.10), Vector3(-0.30, 0.94, -0.24)]:
		_barnacle(m, on_ball(MID, WIDE, at), (at / WIDE).normalized(), 0.021 if at.x > 0.3 else 0.016)
	_towel(a)
	a.joint("head", Vector3(0, 0.150, 0.030), "body")
	m.stuff = "smooth"
	m.glow = Figure.FACE
	m.ball(HEAD, FACE, func(_u: float, _v: float, p: Vector3) -> Color:
		var up := (p.y - HEAD.y) / FACE.y
		return PALE.lerp(SHELL.lerp(WARM, 0.55), smoothstep(-0.9, -0.35, up)).lerp(WARM, 0.5 * smoothstep(0.2, 0.9, up)), 16, 9)
	for s: float in [-1.0, 1.0]:  # Cheeks.
		m.ball(on_ball(HEAD, FACE, Vector3(s * 0.62, -0.10, 0.78)) - Vector3(s * 0.006, 0, 0.0055), Vector3(0.022, 0.014, 0.009), Color("8f5a4c"), 7, 4)
	stalks(a, [Vector3(0.050, 0.225, 0.075), Vector3(0.056, 0.268, 0.082), Vector3(0.060, 0.302, 0.086)], [0.027, 0.021, 0.026], WARM)
	Face.eyes(a, Vector3(0.060, 0.324, 0.090), 0.0420, {"lid": SHELL.lerp(WARM, 0.35), "iris": Color("7a5a34"), "yaw": ABOUT.face.yaw, "pupil": 0.66})
	for s: float in [-1.0, 1.0]:  # Brows like two bits of wool. They go up and down with the lids.
		a.on("lid_l" if s < 0.0 else "lid_r")
		m.stuff = "smooth"
		var path := []
		for i in 6:
			var x := (i - 2.5) * 0.0145
			path.append(Vector3(s * (0.066 + x), 0.3745 - x * x * 9.0 + 0.0025 * (i % 2), 0.107 - x * x * 14.0 - 0.10 * x))
		m.tube(path, [0.0060, 0.0125, 0.0112, 0.0140, 0.0118, 0.0070], func(_u: float, v: float, _p: Vector3) -> Color: return CHALK.darkened(0.05 * absf(sin(v * 16.0))), 6, 7)
		for i in [0, 2]:  # Ends that won't lie flat.
			var root: Vector3 = path[i + 2]
			m.tube([root, root + Vector3(s * (0.008 + 0.004 * i), 0.011 - 0.003 * i, 0.007), root + Vector3(s * (0.019 + 0.006 * i), 0.015 - 0.007 * i, 0.007)], [0.0095, 0.0068, 0.0018], CHALK, 4, 2)
	a.on("head")
	m.stuff = "smooth"
	var line := func(x: float, y: float) -> Vector3: return on_front(HEAD, FACE, x, y, 0.0015)
	Face.mouth(a, line.call(0.0, 0.1470), [line.call(0.020, 0.1440), line.call(0.042, 0.1465), line.call(0.060, 0.1540)], 0.0056, Color("241010"), Vector3(0.020, 0.013, 0.010))
	for s: float in [-1.0, 1.0]:  # Short, thick feelers, one a good deal shorter than it was.
		var long := 1.0 if s < 0.0 else 0.55
		m.tube([Vector3(s * 0.088, 0.200, 0.115), Vector3(s * 0.112, 0.220, 0.150), Vector3(s * lerpf(0.112, 0.150, long), 0.220 + 0.006 * long, 0.150 + 0.030 * long)], [0.0105, 0.0085, 0.0055 if long > 0.9 else 0.0075], WARM, 6, 3)
	m.glow = 0.0
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var k := i % 3
		leg(a, LEGS[i], Vector3(s * 0.115, 0.115, 0.030 - 0.055 * k), Vector3(s * (0.205 + 0.012 * (k % 2)), 0.128, 0.048 - 0.075 * k), Vector3(s * (0.245 + 0.010 * (k % 2)), 0.007, 0.062 - 0.095 * k), [0.030, 0.026, 0.021, 0.008], SHELL, DARK, PALE)
	for s: float in [-1.0, 1.0]:
		var big := 1.0 if s < 0.0 else 1.28
		var wrist := Vector3(s * 0.196, 0.098, 0.150)
		arm(a, s, Vector3(s * 0.126, 0.120, 0.075), Vector3(s * 0.192, 0.112, 0.092), wrist, 0.030, SHELL, WARM)
		claw(a, s, wrist, Vector3(-s * 0.42, -0.06, 0.90), 0.118 * big, 0.044 * big, SHELL.lerp(WARM, 0.5), PALE, 0.62)
		var side := "l" if s < 0.0 else "r"
		a.on("claw_" + side)
		if s > 0.0:  # The chip, worn smooth, with the pale clay showing, and one more barnacle.
			m.ball(wrist + Vector3(0.028, 0.040, 0.062), Vector3(0.017, 0.012, 0.015), CHALK.lerp(PALE, 0.4), 6, 4)
			_barnacle(m, wrist + Vector3(-0.004, 0.046, 0.040), Vector3(0.1, 1, 0).normalized(), 0.0115)
	m.stuff = ""


## A white towel with a blue stripe near each edge, lying round the back and over both shoulders.
static func _towel(a: Animal) -> void:
	var m := a.kit
	m.stuff = "cloth"
	m.surf(10, 14, func(u: float, v: float) -> Vector3:
		var turn := lerpf(-2.35, 2.35, v)
		var end := smoothstep(0.0, 0.06, v) * smoothstep(1.0, 0.94, v)
		var across := cos(u * TAU)
		var fold := 0.004 * sin(turn * 9.0 + across * 2.0)
		var high := lerpf(0.46, 0.62, smoothstep(0.8, 1.9, absf(turn))) + across * (0.40 - 0.05 * absf(turn))
		var out := 0.006 + fold + (0.013 * sin(u * TAU) + 0.004) * maxf(end, 0.35)
		var way := Vector3(sin(turn) * cos(high), sin(high), -cos(turn) * cos(high))
		return MID + way * (WIDE + Vector3.ONE * out),
		func(u: float, v: float, _p: Vector3) -> Color:
			var across := absf(cos(u * TAU))
			var c := TOWEL.lerp(BLUE, smoothstep(0.32, 0.75, across) * smoothstep(0.99, 0.90, across))
			return c.darkened(0.05 * absf(sin(v * 37.0))), true)
	m.stuff = "smooth"


static func _barnacle(m: MeshKit, at: Vector3, up: Vector3, r: float) -> void:
	m.tube([at - up * r * 0.5, at + up * r * 0.45, at + up * r * 0.85], [r, r * 0.80, r * 0.48], func(_u: float, v: float, _p: Vector3) -> Color: return CHALK.darkened(0.16 * (1.0 - v)), 7, 2)
	m.ball(at + up * r * 0.80, Vector3.ONE * r * 0.36, Color("9a8878"), 5, 3)


# --- Parts of a crab ----------------------------------------------------------------------------------------------


## Where a line from the middle of a ball in this direction (before the ball is squashed) comes out.
static func on_ball(mid: Vector3, r: Vector3, way: Vector3) -> Vector3:
	return mid + way.normalized() * r


## The front of a ball at this place across and up, and a little proud of it.
static func on_front(mid: Vector3, r: Vector3, x: float, y: float, out := 0.0) -> Vector3:
	return Vector3(x, y, mid.z + r.z * sqrt(maxf(0.0, 1.0 - pow((x - mid.x) / r.x, 2.0) - pow((y - mid.y) / r.y, 2.0))) + out)


static func stalks(a: Animal, path: Array, sizes: Array, color: Color) -> void:
	for s: float in [-1.0, 1.0]:
		a.kit.tube(path.map(func(p: Vector3) -> Vector3: return Vector3(p.x * s, p.y, p.z)), sizes, color, 8, 3)


## Hinged at the hip on joint leg_<called>: out to the knee, and down to a point on the ground.
static func leg(a: Animal, called: String, hip: Vector3, knee: Vector3, foot: Vector3, thick: Array, color: Color, dark: Color, tip: Color) -> void:
	a.joint("leg_" + called, hip, "all")
	a.kit.tube([hip, hip.lerp(knee, 0.6) + Vector3(0, 0.006, 0), knee], [thick[0], thick[0] * 0.95, thick[1] * 1.04], color, 6, 2)
	a.kit.tube([knee, knee.lerp(foot, 0.45) + (knee - hip) * Vector3(0.16, 0, 0.16), foot], [thick[1] * 1.04, thick[2], thick[3]], func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(dark, 0.3 * v).lerp(tip, smoothstep(0.55, 0.90, v)), 6, 3)


static func arm(a: Animal, s: float, shoulder: Vector3, elbow: Vector3, wrist: Vector3, thick: float, color: Color, light: Color) -> void:
	a.joint("arm_l" if s < 0.0 else "arm_r", shoulder, "body")
	a.kit.tube([shoulder, elbow, wrist], [thick, thick * 1.05, thick * 0.82], color.lerp(light, 0.25), 7, 3)


## A palm with its fixed finger, and the finger that moves on joint thumb_<side>. `way` is where it points, `fat` how deep the
## palm is, and `palm` how much of the length it takes.
static func claw(a: Animal, s: float, wrist: Vector3, way: Vector3, long: float, fat: float, color: Color, tip: Color, palm: float) -> void:
	var side := "l" if s < 0.0 else "r"
	var z := way.normalized()
	var x := Vector3.UP.cross(z).normalized() * s  # Away from the middle.
	var y := Vector3.UP
	var at := func(along: float, out: float, up := 0.0) -> Vector3: return wrist + z * long * along + x * fat * out + y * fat * up
	var paint := func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, smoothstep(0.50, 0.85, v))
	a.joint("claw_" + side, wrist, "arm_" + side)
	a.loft([at.call(0.0, 0.0), at.call(palm * 0.55, 0.10), at.call(palm, 0.22), at.call(lerpf(palm, 1.0, 0.55), 0.52), at.call(1.0, 0.16)],
			[Vector2(fat * 0.52, fat * 0.52), Vector2(fat * 0.98, fat * 0.86), Vector2(fat * 0.70, fat * 0.70), Vector2(fat * 0.34, fat * 0.36), Vector2(fat * 0.09, fat * 0.10)], paint, 8, 6)
	a.joint("thumb_" + side, at.call(palm * 0.86, -0.42), "claw_" + side)
	a.loft([at.call(palm * 0.80, -0.34), at.call(lerpf(palm, 1.0, 0.35), -0.62), at.call(0.97, -0.10)],
			[Vector2(fat * 0.34, fat * 0.42), Vector2(fat * 0.30, fat * 0.34), Vector2(fat * 0.08, fat * 0.09)], func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, smoothstep(0.15, 0.6, v)), 7, 3)


## Its feet going by turns, three down at a time.
static func steps(a: Animal, stride: float, swing: float, lift: float) -> void:
	var much := clampf(a.pace * 12.0, 0.0, 1.0)
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var k := fposmod(a.way / stride + 0.5 * ((i + (1 if i >= 3 else 0)) % 2), 1.0)
		var down := k < 0.6
		var ahead := lerpf(1.0, -1.0, k / 0.6) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (k - 0.6) / 0.4))
		var up := 0.0 if down else sin((k - 0.6) / 0.4 * PI)
		a.tilt("leg_" + LEGS[i], Vector3(0, -s * swing * ahead * much, s * lift * up * much))


## A claw: up is positive, `out` is away from the face, `open` is the thumb.
static func hand(a: Animal, s: float, up: float, out := 0.0, wrist := 0.0, open := 0.0) -> void:
	var side := "l" if s < 0.0 else "r"
	a.tilt("arm_" + side, Vector3(-up, s * out, 0))
	a.tilt("claw_" + side, Vector3(-wrist, 0, 0))
	a.tilt("thumb_" + side, Vector3(0, -s * open, 0))


## Down on its belly, `by` metres, the feet staying on the ground and going out to the side.
static func squat(a: Animal, by: float) -> void:
	a.slide("body", Vector3(0, -by, 0))
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		a.slide("leg_" + LEGS[i], Vector3(s * by * 0.25, -by * 0.10, 0))


# --- What he does -------------------------------------------------------------------------------------------------


static func act(a: Animal, what: String, t: float) -> void:
	var slow := sin(a.clock * 0.9)
	match what:
		"go", "run":  # One foot at a time, and he feels each of them.
			var k := a.way / ABOUT.stride * TAU
			steps(a, ABOUT.stride, 0.26, 0.20)
			a.slide("body", Vector3(0.006 * sin(k), 0.006 * absf(cos(k)), 0))
			a.tilt("body", Vector3(0.05, 0.04 * sin(k), 0.06 * sin(k)))
			a.tilt("head", Vector3(-0.03, 0, -0.04 * sin(k)))
			hand(a, -1.0, 0.10 + 0.04 * sin(k), 0.1)
			hand(a, 1.0, 0.05 - 0.04 * sin(k), 0.1)
		"soak":  # In warm water: lids nearly down, and once in a while a very long breath.
			squat(a, 0.040)
			var sigh := Animal.during(fposmod(t, 9.0), 1.0, 5.2, 1.4)
			a.breathe("body", 0.016, 0.16)
			a.lids = 0.70 + 0.16 * sigh
			a.tilt("body", Vector3(-0.12 - 0.03 * sigh, 0, 0.012 * slow))
			a.tilt("head", Vector3(-0.08 - 0.05 * sigh, 0, 0.05 * slow))
			for s: float in [-1.0, 1.0]:
				hand(a, s, 0.16 + 0.03 * sin(a.clock * 1.1 + s), 0.55, 0.05, 0.10)
		"sit":
			squat(a, 0.040)
			a.breathe("body", 0.014, 0.22)
			a.glance("head", 0.35, 4.2, 0.05)
			a.watch("head", 0.5)
			hand(a, -1.0, -0.02, 0.05)
			hand(a, 1.0, 0.02 + 0.05 * maxf(0.0, sin(a.clock * 5.0)) * Animal.during(fposmod(a.clock, 7.0), 1.0, 3.2, 0.3), 0.0)
		"show":  # Something small in each claw, held low and close together in front of him, where he can look at it.
			squat(a, 0.030)
			a.breathe("body", 0.012, 0.22)
			a.watch("head", 0.5)
			hand(a, -1.0, 0.14 + 0.02 * slow, -0.42, 0.06, 0.18)
			hand(a, 1.0, 0.14 - 0.02 * slow, -0.42, 0.06, 0.18)
		"wave_off":  # Two flaps of the big claw, and he looks somewhere else.
			a.breathe("body", 0.014, 0.25)
			var k := Animal.during(fposmod(t, 4.4), 0.1, 3.2, 0.45)
			var flap := sin(t * 7.5) * Animal.during(fposmod(t, 4.4), 0.5, 2.3, 0.2)
			hand(a, 1.0, 0.62 * k, 0.28 * k + 0.26 * flap, 0.30 * k + 0.34 * flap, 0.35 * k)
			hand(a, -1.0, 0.04)
			a.tilt("head", Vector3(-0.06 * k, -0.42 * k, 0.05 * k))
			a.tilt("body", Vector3(-0.05 * k, -0.08 * k, 0))
			a.lids = 0.35 * k
		"listen":  # Quite still, with his head on one side.
			squat(a, 0.020)
			a.breathe("body", 0.008, 0.18)
			var k := smoothstep(0.0, 1.4, t)
			a.watch("head", 0.35)
			a.tilt("head", Vector3(-0.07 * k, 0.10 * k, 0.20 * k + 0.012 * slow))
			a.tilt("body", Vector3(0.06 * k, 0, 0.03 * k))
			hand(a, -1.0, 0.10 * k, 0.12 * k)
			hand(a, 1.0, 0.06)
		"gentle":
			a.breathe("body", 0.02, 0.25)
			var k := Animal.during(t, 0.0, 3.7, 0.8)
			a.watch("head", 0.6 * k)
			a.tilt("head", Vector3(-0.05, 0, -0.14) * k)
			hand(a, -1.0, 0.45 * k, 0.12 * k, 0.12 * k, 0.25 * k * maxf(0.0, sin(t * 6.0)))
		"sleep":
			a.shut = true
			squat(a, 0.042)
			a.breathe("body", 0.030, 0.18)
			a.tilt("head", Vector3(0.20 + 0.02 * slow, 0, 0.10))
			hand(a, -1.0, -0.04)
			hand(a, 1.0, -0.04)
		"wary":  # Goes nowhere. He only stops what he was doing.
			squat(a, 0.018)
			a.tilt("body", Vector3(-0.05, 0, 0))
			a.watch("head", 0.8)
			hand(a, -1.0, 0.12, -0.10)
			hand(a, 1.0, 0.16, -0.10)
		_:
			squat(a, 0.022)
			a.breathe("body", 0.016, 0.24)
			a.glance("head", 0.45, 3.8, 0.06)
			a.watch("head", 0.6 * a.ease_)
			hand(a, -1.0, 0.03 * slow)
			hand(a, 1.0, -0.03 * slow, 0.0, 0.0, 0.12 * maxf(0.0, a.chance(floorf(a.clock * 0.6))))

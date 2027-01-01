extends RefCounted
## Dragons: long legs, a deep angular head held high, a tail twice as long as the rest, and either a crest of spines from the
## nape to the tail or, on one of them, a frill.

const KINDS := [
	{"id": "eastern", "name": "Eastern water dragon", "back": "958a78", "mark": "453d39", "light": "bcb19b", "belly": "916657", "throat": "e3dac6", "head": "a59b88", "leg": "6e655a", "eye": "a57f48", "crest": 1.0, "face": 1.14},
	{"id": "gippsland", "name": "Gippsland water dragon", "back": "6b6e5c", "mark": "3a3c38", "light": "85876f", "belly": "3a3f3b", "throat": "d3b872", "head": "767a66", "leg": "474842", "eye": "a57f48", "crest": 1.0, "face": 1.14},
	{"id": "young", "name": "Green young one", "back": "8e8a70", "mark": "4f4b3e", "light": "d2ccae", "belly": "dcd6bb", "throat": "e4dfc6", "head": "9c977d", "leg": "827d67", "eye": "a57f48", "crest": 0.62, "whole": 0.60, "face": 1.32},
	{"id": "frilled", "name": "Frill-necked lizard", "back": "8f7a66", "mark": "54463d", "light": "b7a48b", "belly": "d8ccb2", "throat": "d5c8ae", "head": "9d8872", "leg": "7f6c5a", "eye": "9a7038", "crest": 0.0, "face": 1.24, "frill": "b8806a"},
]
const ABOUT := {"size": 0.72, "coat": "scale", "speed": 0.40, "stride": 0.20, "gait": "crawl", "hidden": ["frill"], "reach": 0.4, "perch": true,
	"face": {"yaw": 0.80, "top": -0.10, "slant": -0.10}}
const OFF := Vector3(0.266, 0, 2.70)  ## Where the glaze has no big specks. See _clean().
const HIP := 0.040
const SHOULDER := 0.146
## From the nose back: z, height of the middle, half the width, and how far it reaches up and down from there.
const SHAPE := [
	[0.2600, 0.1235, 0.0010, 0.0008, 0.0008], [0.2585, 0.1235, 0.0078, 0.0058, 0.0056], [0.2500, 0.1240, 0.0126, 0.0092, 0.0084],
	[0.2360, 0.1255, 0.0172, 0.0142, 0.0116], [0.2180, 0.1265, 0.0230, 0.0190, 0.0172], [0.2010, 0.1235, 0.0258, 0.0186, 0.0212],
	[0.1870, 0.1165, 0.0206, 0.0178, 0.0194], [0.1700, 0.1050, 0.0196, 0.0196, 0.0210], [0.1460, 0.0905, 0.0264, 0.0254, 0.0272],
	[0.1100, 0.0800, 0.0325, 0.0300, 0.0360], [0.0700, 0.0705, 0.0310, 0.0280, 0.0340], [0.0400, 0.0630, 0.0236, 0.0236, 0.0250],
	[0.0100, 0.0550, 0.0166, 0.0212, 0.0196], [-0.0600, 0.0400, 0.0122, 0.0176, 0.0162], [-0.1600, 0.0240, 0.0084, 0.0132, 0.0124],
	[-0.2800, 0.0120, 0.0054, 0.0088, 0.0084], [-0.4000, 0.0060, 0.0028, 0.0044, 0.0044], [-0.4550, 0.0040, 0.0012, 0.0018, 0.0018], [-0.4600, 0.0038, 0.0004, 0.0004, 0.0004]]
const ROWS := [1, 1, 1, 2, 2, 2, 2, 3, 4, 4, 2, 2, 4, 6, 5, 3, 1, 1]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var shape: Array = SHAPE
	var big: float = k.get("face", 1.0)
	if big != 1.0:  # A bigger head for its size.
		shape = SHAPE.map(func(f: Array) -> Array:
			var w := lerpf(1.0, big, smoothstep(0.180, 0.200, f[0]))
			return [f[0], f[1], f[2] * w, f[3] * w, f[4] * w])
	var frilled: bool = k.has("frill")
	var m := a.kit
	a.joint("body", Vector3(0, 0.062, HIP))
	a.joint("chest", Vector3(0, 0.080, 0.105), "body")
	a.joint("neck", Vector3(0, 0.098, 0.166), "chest")
	a.joint("head", Vector3(0, 0.118, 0.196), "neck")
	var tail_at := [0.014, -0.070, -0.180, -0.290]
	for i in 4:
		a.joint("tail_%d" % (i + 1), Vector3(0, _five(shape, tail_at[i])[1], tail_at[i]), "body" if i == 0 else "tail_%d" % i)
	_along_joints(a, [["head", 0.196, 0.012], ["neck", 0.166, 0.018], ["chest", 0.105, 0.035], ["body"], ["tail_1", 0.014, 0.018], ["tail_2", -0.070, 0.035], ["tail_3", -0.180, 0.045], ["tail_4", -0.290, 0.050]])
	_clean(a, OFF, func() -> void:
		_skin(a, shape, ROWS, 14, func(u: float, _v: float, p: Vector3) -> Color: return _mark(k, p.z, Figure.up_of(u), u), 0.196)
		_crest(a, shape, k))
	# Face.
	a.on("head")
	m.glow = Figure.FACE
	_mouth(a, shape, 0.205, 0.222, 0.232, 0.0009, Color("352c2b"))
	var dark := Color("3a3230")
	for s: float in [-1.0, 1.0]:
		m.ball(_on(shape, 0.2530, 0.5 - s * 0.17), Vector3(0.0012, 0.0012, 0.0018), Figure.DARK, 5, 3)
		m.ball(_on(shape, 0.2015, 0.5 - s * 0.225, -0.0006), Vector3(0.0014, 0.0048, 0.0040), Color(k.mark).darkened(0.1), 6, 4)
		if k.id == "eastern":  # The dark stripe from the eye over the ear and down the neck.
			_clean(a, OFF, func() -> void:
				a.kit.tube([_on(shape, 0.2220, 0.5 - s * 0.195, -0.0030), _on(shape, 0.2100, 0.5 - s * 0.205, -0.0030), _on(shape, 0.1970, 0.5 - s * 0.205, -0.0030), _on(shape, 0.1800, 0.5 - s * 0.200, -0.0040)],
						[0.0044, 0.0056, 0.0066, 0.0064], dark, 6, 9))
		# A brow that gives it its look.
		m.tube([_on(shape, 0.2400, 0.5 - s * 0.130, -0.0014), _on(shape, 0.2300, 0.5 - s * 0.125, 0.0006), _on(shape, 0.2170, 0.5 - s * 0.140, -0.0020)], [0.0016, 0.0030, 0.0018], Color(k.head).darkened(0.08), 5, 4)
	Face.eyes(a, _on(shape, 0.2285, 0.345, -0.0060), 0.0118, {"lid": Color(k.head), "iris": Color(k.eye), "yaw": ABOUT.face.yaw, "pupil": 0.55})
	m.glow = 0.0
	if frilled:
		_frill(a, shape, k)
	# Legs out at the side, long ones, with long fine toes behind.
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := SHOULDER if front else HIP
		var hip := Vector3(s * 0.016, 0.082 if front else 0.060, z)
		var knee := Vector3(s * (0.047 if front else 0.054), 0.056 if front else 0.062, z + (-0.018 if front else 0.032))
		var ankle := Vector3(s * (0.053 if front else 0.060), 0.0185 if front else 0.0170, z + (0.000 if front else -0.014))
		var foot := Vector3(s * (0.057 if front else 0.066), 0.0058, z + (0.012 if front else 0.010))
		var toes := []
		for i in 5:
			var turn := (i - 2) * 0.34 + (0.22 if front else 0.45)
			var d := Vector3(s * sin(turn), 0, cos(turn))
			var long: float = [0.017, 0.023, 0.026, 0.024, 0.016][i] if front else [0.018, 0.026, 0.034, 0.041, 0.024][i]
			toes.append([foot + d * 0.003, foot + d * long + Vector3(0, -0.0052, 0), 0.0027, 0.70])
		var c := Color(k.leg)
		var bar := Color(k.light) if k.id != "gippsland" else Color(k.mark)
		var skin := func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(bar, 0.60 * smoothstep(0.2, 0.8, sin(v * 25.0 + 0.5)))
		_leg(a, leg, "chest" if front else "body", [hip, knee, ankle, foot],
				[0.0130, 0.0100, 0.0062, Vector2(0.0066, 0.0046)] if front else [0.0190, 0.0138, 0.0074, Vector2(0.0068, 0.0046)], skin, toes, Color("2f292a"))


## `up` is 1 along the back, 0 at the sides and -1 along the belly.
static func _mark(k: Dictionary, z: float, up: float, u: float) -> Color:
	var mark := Color(k.mark)
	var on_head := smoothstep(0.186, 0.200, z)
	var c := Color(k.back).lerp(Color(k.head), on_head)
	var under := smoothstep(-0.12, -0.48, up)
	var body := (1.0 - on_head) * smoothstep(0.018, 0.045, z)
	var bands := sin((z - 0.150) * TAU / 0.029)
	var rings := smoothstep(0.0, 0.5, sin(z * TAU / 0.052 + 1.0)) * smoothstep(0.045, 0.010, z)
	match k.id:
		"eastern":  # Grey-brown, dark bands across the back and tail. Red below, and a pale throat.
			c = c.lerp(mark, 0.78 * smoothstep(0.0, 0.55, bands) * body * smoothstep(-0.2, 0.1, up)).lerp(mark, 0.80 * rings)
			c = c.lerp(Color(k.light), 0.45 * smoothstep(-0.3, -0.9, bands) * body)
			c = c.lerp(Color(k.belly), under * smoothstep(0.180, 0.166, z) * smoothstep(0.000, 0.045, z))
			return c.lerp(Color(k.throat), under * smoothstep(0.170, 0.182, z))
		"gippsland":  # Dark green-grey, hardly banded, with a yellow throat streaked orange and blue.
			c = c.lerp(mark, 0.45 * smoothstep(0.1, 0.7, bands) * body).lerp(mark, 0.70 * rings).lerp(Color(k.belly), 0.45 * smoothstep(0.5, -0.1, up) * body)
			c = c.lerp(Color(k.belly), under * smoothstep(0.172, 0.160, z) * smoothstep(0.000, 0.045, z))
			var streak := absf(sin(u * TAU * 2.0))
			var throat := Color(k.throat).lerp(Color("c08462"), smoothstep(0.176, 0.196, z) * smoothstep(0.226, 0.206, z)).lerp(Color("5f8391"), 0.9 * smoothstep(0.45, 0.9, streak) * smoothstep(0.240, 0.222, z))
			return c.lerp(throat, smoothstep(0.10, -0.22, up) * smoothstep(0.158, 0.172, z))
		"young":  # Olive green, with pale bands edged dark.
			c = c.lerp(mark, 0.75 * smoothstep(-0.1, 0.5, bands) * body * smoothstep(-0.35, 0.0, up)).lerp(Color(k.light), 0.85 * smoothstep(-0.45, -0.85, bands) * body * smoothstep(-0.35, 0.0, up))
			c = c.lerp(mark, 0.75 * rings)
			c = c.lerp(mark, 0.55 * on_head * smoothstep(0.35, 0.10, absf(up - 0.05)) * smoothstep(0.224, 0.214, z))
			return c.lerp(Color(k.belly), under * smoothstep(-0.02, 0.05, z))
		_:  # Bark-coloured, with a few broad darker clouds, and a banded tail.
			c = c.lerp(mark, 0.50 * smoothstep(0.1, 0.9, sin((z - 0.150) * TAU / 0.044) + 0.35 * sin(u * 31.0)) * body)
			c = c.lerp(Color(k.light), 0.45 * smoothstep(0.35, 0.05, absf(up - 0.35)) * body)
			c = c.lerp(mark, 0.62 * rings).lerp(mark, 0.6 * smoothstep(-0.36, -0.42, z))
			c = c.lerp(Color(k.throat), 0.75 * on_head * smoothstep(0.05, -0.25, up))
			return c.lerp(Color(k.belly), under * smoothstep(-0.02, 0.05, z))


## Spines from the nape down the back and on to the tail, tall at first. They bend with the skin under them.
static func _crest(a: Animal, shape: Array, k: Dictionary) -> void:
	var tall: float = k.crest
	if tall <= 0.0:
		return
	var n := 38
	for i in n:
		var f := i / (n - 1.0)
		var z := lerpf(0.201, -0.190, pow(f, 1.12))
		var high := (0.0165 * smoothstep(-0.06, 0.05, f) * smoothstep(0.46, 0.10, f) + lerpf(0.0085, 0.0040, f)) * tall
		var at := _on(shape, z, 0.5, -0.0030)
		var lean := 0.85 if z > 0.17 else 0.55
		_fin(a, at, at + Vector3(0, 1.0, -lean).normalized() * (high + 0.003), 0.0066 * lerpf(1.0, 0.8, f), Color(k.back).lerp(Color(k.mark), 0.35), Color(k.light))


## One spine, thin from the front and broad from the side.
static func _fin(a: Animal, from: Vector3, to: Vector3, wide: float, color: Color, tip: Color) -> void:
	a.kit.surf(4, 1, func(u: float, v: float) -> Vector3:
		return from.lerp(to, v) + Vector3(0.0022 * sin(u * TAU), 0, wide * cos(u * TAU)) * (1.0 - v), func(_u: float, v: float, _p: Vector3) -> Color: return color.lerp(tip, v), true)


## The frill twice over: a pleated cape along the neck and shoulders, and spread out like a plate behind the face.
static func _frill(a: Animal, shape: Array, k: Dictionary) -> void:
	var plain := Color(k.back)
	var rust := Color(k.frill)
	var mark := Color(k.mark)
	var root := Vector3(0, 0.1165, 0.190)
	a.joint("cape", root, "neck")
	_clean(a, OFF, func() -> void:
		a.sheet(24, 4, func(u: float, v: float) -> Vector3:
			var turn := lerpf(0.80, TAU - 0.80, u)  # Open along the nape.
			var pleat := 1.0 + 0.12 * v * cos(u * TAU * 6.0)
			var low := 0.5 - 0.5 * cos(turn)  # 1 under the chin.
			var r := lerpf(0.0215, 0.0385, sqrt(v)) * pleat * lerpf(1.0, 0.94, low) * lerpf(0.90, 1.0, sin(PI * clampf(u * 6.0, 0.0, 0.5)) * sin(PI * clampf((1.0 - u) * 6.0, 0.0, 0.5)))
			var back := lerpf(0.040, 0.074, 0.5 - 0.5 * cos(u * TAU * 2.0)) * lerpf(1.0, 0.55, low * low) * v
			return Vector3(sin(turn) * r * 1.12, 0.1180 + cos(turn) * r * 1.02 - back * lerpf(0.62, 0.35, low), 0.1965 - back), func(u: float, v: float, _p: Vector3) -> Color:
				return plain.lerp(rust, 0.30).lerp(Color(k.light), 0.80 * smoothstep(-0.2, 0.8, cos(u * TAU * 6.0))).lerp(mark, 0.85 * smoothstep(0.6, 1.0, v)).lerp(rust, 0.35 * smoothstep(0.35, 0.0, v))))
	a.joint("frill", root, "neck")
	m_glow(a, true)
	a.sheet(28, 3, func(u: float, v: float) -> Vector3:
		var turn := TAU * u
		var low := 0.5 - 0.5 * cos(turn)
		var edge := 1.0 + 0.035 * v * cos(u * TAU * 14.0)
		var r := lerpf(0.0190, lerpf(0.082, 0.106, sin(turn) * sin(turn)) + 0.010 * low, v) * edge
		return Vector3(sin(turn) * r, 0.1180 + cos(turn) * r, 0.1940 - 0.012 * v + 0.010 * v * v + 0.004 * cos(u * TAU * 7.0) * v), func(u: float, v: float, _p: Vector3) -> Color:
			var c := rust.lerp(Color("c2a37a"), smoothstep(0.35, 0.80, v)).lerp(Color("6b4c42"), 0.40 * smoothstep(0.5, 1.0, sin(u * 47.0 + v * 9.0)) * smoothstep(0.2, 0.5, v))
			return c.lerp(Color("4b3a34"), 0.75 * smoothstep(0.72, 1.0, v) * 0.8))
	m_glow(a, false)
	a.on("head")


static func m_glow(a: Animal, on_: bool) -> void:
	a.kit.glow = Figure.FACE if on_ else 0.0


static func act(a: Animal, what: String, t: float) -> void:
	var k: Dictionary = KINDS[a.kind]
	var whole: float = k.get("whole", 1.0)
	var stride := float(ABOUT.stride) * whole
	a.swell("all", Vector3.ONE * whole)
	if a.has("frill"):
		a.swell("cape", Vector3.ONE)
	match what:
		"go":
			_crawl(a, a.way / stride, clampf(a.pace * 6.0, 0.0, 1.0), 0.13, 0.52, 0.34)
			a.tilt("neck", Vector3(-0.06, 0, 0))
		"run":  # Up on its hind legs, with its arms held back.
			_run(a, a.way / (stride * 1.5), clampf(a.pace * 4.0, 0.0, 1.0))
		"habit":
			_lie(a, 1.0)
			a.breathe("chest", 0.012, 0.5)
			if a.has("frill"):  # Puts its frill up, holds it, thinks better of it and folds it away.
				var up := Animal.during(fposmod(t, 6.5), 0.5, 5.0, 0.45)
				_push(a, 0.0, up)
				_open(a, up)
				a.tilt("neck", Vector3(-0.10 * up, 0, 0))
				a.tilt("head", Vector3(0.06 * up, 0.16 * up * sin(t * 1.3), 0))
				return
			var s := fposmod(t, 7.0)  # Nods hard, a few times, then waves one arm slowly round.
			var bob := Animal.during(s, 0.3, 2.4, 0.25) * sin(s * TAU * 1.9)
			a.tilt("neck", Vector3(-0.06 + 0.13 * bob, 0, 0))
			a.tilt("head", Vector3(0.10 * bob, 0, 0))
			_push(a, 0.12 * maxf(bob, 0.0), 0.0)
			_wave(a, Animal.during(s, 2.8, 6.4, 0.5), (s - 2.8) * 2.9)
		"gentle":  # One slow push-up at you, and stays.
			_lie(a, 1.0 - 0.7 * Animal.during(t, 0.0, 3.8, 0.6))
			var down := Animal.during(t, 0.3, 1.7, 0.65)
			var up := Animal.during(t, 1.3, 3.7, 0.75)
			_push(a, 0.62 * down, up)
			a.tilt("neck", Vector3(-0.12 * up + 0.08 * down, 0, 0))
			a.tilt("head", Vector3(0.10 * up, 0, 0.10 * up))
			a.watch("head", 0.45 * up, 0.8)
			a.lids = Animal.during(t, 2.4, 2.9, 0.22)
		"sleep":
			a.shut = true
			_lie(a, 1.8)
			_push(a, 1.0, 0.0)
			a.tilt("neck", Vector3(0.50, 0.10, 0))
			a.tilt("head", Vector3(-0.46, 0.12, 0))
			a.breathe("chest", 0.018, 0.2)
		_:
			_lie(a, 1.0)
			a.breathe("chest", 0.012, 0.4)
			var wary := what == "wary"
			if wary:
				_push(a, 0.0, 0.5)
				a.tilt("neck", Vector3(-0.12, 0, 0))
			a.glance("head", 0.08 if wary else 0.60, 3.2, 0.10)
			a.watch("head", 0.8 if wary else 0.5 * a.ease_, 0.9)


static func _lie(a: Animal, much: float) -> void:
	a.tilt("chest", Vector3(0, 0.10 * much, 0))
	a.tilt("neck", Vector3(0, 0.10 * much, 0))
	for i in 4:
		a.tilt("tail_%d" % (i + 1), Vector3(0, [0.12, 0.26, 0.14, -0.40][i] * much, 0))


## Lets itself down on its belly by `down`, or lifts its front by `up`. The feet stay where they are.
static func _push(a: Animal, down: float, up: float) -> void:
	var low := 0.026 * down
	var lift := 0.16 * up
	a.slide("body", Vector3(0, -low, 0))
	a.tilt("body", Vector3(-lift, 0, 0))
	var high := 0.108 * sin(lift)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("leg_f" + side, Vector3(lift, 0, 0))
		a.tilt("leg_b" + side, Vector3(lift, s * 0.25 * down, 0))
		a.swell("leg_f" + side, Vector3(1.0 + 0.15 * down, (0.083 - low + high) / 0.083, 1.0))
		a.swell("leg_b" + side, Vector3(1.0 + 0.15 * down, (0.061 - low) / 0.061, 1.0))
	a.tilt("neck", Vector3(lift * 0.4, 0, 0))
	a.tilt("tail_1", Vector3(lift + 0.17 * down, 0, 0))
	a.tilt("tail_2", Vector3(-0.09 * down, 0, 0))
	a.tilt("tail_3", Vector3(-0.08 * down, 0, 0))


static func _wave(a: Animal, k: float, turn: float) -> void:
	a.tilt("leg_fr", Vector3(-0.35 * sin(turn), -0.35 - 0.35 * cos(turn), 1.62 + 0.28 * sin(turn)) * k)
	a.tilt("body", Vector3(0, 0, 0.05 * k))
	a.tilt("head", Vector3(0, 0, -0.05 * k))


static func _open(a: Animal, k: float) -> void:
	if k > 0.02:
		a.show_part("frill", k)
		a.swell("cape", Vector3.ONE * maxf(1.0 - 1.4 * k, 0.001))


static func _run(a: Animal, k: float, much: float) -> void:
	var lean := 0.80 * much
	var step := sin(k * TAU)
	a.slide("body", Vector3(0, (0.018 + 0.006 * absf(step)) * much, 0))
	a.tilt("body", Vector3(-lean, 0.10 * step * much, 0))
	for leg: String in ["leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var at := fposmod(k + (0.0 if s < 0.0 else 0.5), 1.0)
		var down := at < 0.5
		var reach := lerpf(1.0, -1.0, at / 0.5) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.5) / 0.5))
		var up := 0.0 if down else sin((at - 0.5) / 0.5 * PI)
		a.tilt(leg, Vector3(lean - 0.55 * reach * much, -s * 0.25 * much, s * 0.45 * up * much))
		a.swell(leg, Vector3(0.85, lerpf(1.0, 1.30, much), 1.0))
	for s: float in [-1.0, 1.0]:
		a.tilt("leg_fl" if s < 0.0 else "leg_fr", Vector3(0.65 + 0.12 * step * s, s * 0.20, -s * 0.50) * much)
	a.tilt("neck", Vector3(0.40 * much, 0, 0))
	a.tilt("head", Vector3(0.36 * much, -0.08 * step * much, 0))
	a.tilt("tail_1", Vector3(lean * 1.22, 0, 0))
	for i in range(1, 5):
		a.tilt("tail_%d" % i, Vector3(-0.05 * much, 0.16 * much * cos(k * TAU - i * 0.95), 0))




# --- The skin: one surface from nose to tail tip. SHAPE has a row for each place along it: z, height of its middle, half its
# width, and how far it reaches up and down from there. --------------------------------------------------------------


## Draws a part whole.
static func _clean(_a: Animal, _off: Vector3, draw: Callable) -> void:
	draw.call()


static func _five(shape: Array, z: float) -> Array:
	var i := 0
	while i < shape.size() - 2 and z < shape[i + 1][0]:
		i += 1
	var k := clampf((shape[i][0] - z) / (shape[i][0] - shape[i + 1][0]), 0.0, 1.0)
	var out := [z]
	for n in range(1, 5):
		var b: float = shape[i][n]
		var c: float = shape[i + 1][n]
		var before: float = shape[maxi(i - 1, 0)][n]
		var after: float = shape[mini(i + 2, shape.size() - 1)][n]
		out.append(cubic_interpolate(b, c, before, after, k) if n == 1 else maxf(cubic_interpolate(b, c, before, after, k), minf(b, c)))
	return out


## A point on the skin: `u` is 0 along the belly, 0.25 and 0.75 at the sides and 0.5 along the back.
static func _on(shape: Array, z: float, u: float, proud := 0.0) -> Vector3:
	var f := _five(shape, z)
	var up := Figure.up_of(u)
	return Vector3(sin(u * TAU) * (f[2] + proud), f[1] + up * ((f[3] if up > 0.0 else f[4]) + proud), z)


## `each` is how many rows there are between one place and the next. The face is lit up from `face_z` forwards.
static func _skin(a: Animal, shape: Array, each: Array, nu: int, color: Callable, face_z: float) -> void:
	var rows := [shape[0][0]]
	for i in shape.size() - 1:
		for j in int(each[i]):
			rows.append(lerpf(shape[i][0], shape[i + 1][0], (j + 1.0) / each[i]))
	var first := a.kit.points.size()
	a.kit.surf(nu, rows.size() - 1, func(u: float, v: float) -> Vector3: return _on(shape, rows[roundi(v * (rows.size() - 1))], u), color, true)
	for i in range(first, a.kit.points.size()):
		a.kit.extras[i].y = lerpf(-2.02, Figure.FACE, smoothstep(face_z - 0.02, face_z, a.kit.points[i].z - a.kit.xf.origin.z))  # Between 0 and -2 means other things to the glaze.


## What is drawn next bends softly along these joints, named from the front: [name, z where it begins, and how soft that is].
## The one called body is in the middle, so joints before it begin at their back end and those behind it at their front.
static func _along_joints(a: Animal, row: Array) -> void:
	var ids := row.map(func(r: Array) -> int: return a.names[r[0]])
	var ends := row.filter(func(r: Array) -> bool: return r[0] != "body")
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		for i in ends.size():
			var k := smoothstep(ends[i][1] + ends[i][2], ends[i][1] - ends[i][2], p.z)
			if k < 1.0:
				return PackedVector2Array([Vector2(ids[i], 1.0 - k), Vector2(ids[i + 1], k)])
		return PackedVector2Array([Vector2(ids[-1], 1.0)]))


## A leg that comes out sideways: hip, knee, ankle and the ball of the foot, then toes that end in claws.
static func _leg(a: Animal, called: String, from: String, path: Array, thick: Array, skin: Variant, toes: Array, claw: Color) -> void:
	a.joint(called, path[0], from)
	_clean(a, OFF, func() -> void:
		a.loft(path, thick, skin, 6, 5, Vector3.BACK, 0.8)
		for toe: Array in toes:  # [root, tip, thickness, where the claw begins]
			_spike(a, toe[0], toe[1], toe[2], skin if skin is Color else skin.call(0.5, 1.0, path[-1]), claw, toe[3]))


static func _spike(a: Animal, from: Vector3, to: Vector3, thick: float, color: Color, tip: Color, claw := 0.65) -> void:
	var d := (to - from).normalized()
	var s := d.cross(Vector3.UP).normalized()
	var n := s.cross(d)
	a.kit.surf(3, 2, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 2.0)
		var t: float = [0.0, claw, 1.0][i]
		var r: float = thick * [1.0, 0.72, 0.0][i]
		return from.lerp(to, t) + Vector3(0, thick * 0.8 * sin(t * PI), 0) + (s * cos(u * TAU) + n * sin(u * TAU)) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return color if v < 0.25 else (color.lerp(tip, 0.45) if v < 0.75 else tip), true)


## The line of the mouth, from one corner round the nose to the other, lying on the skin. `rise` lifts the corners.
static func _mouth(a: Animal, shape: Array, corner: float, u_side: float, u_back: float, thick: float, color: Color) -> void:
	var path := []
	for i in 11:
		var x := i / 5.0 - 1.0
		var z := lerpf(corner, shape[0][0] - 0.0006, sqrt(1.0 - x * x))
		var u := lerpf(u_side, u_back, absf(x) * absf(x))
		path.append(_on(shape, z, u if x > 0.0 else 1.0 - u, thick * 0.1))
	a.kit.tube(path, path.map(func(_p: Vector3) -> float: return thick), color, 3, 16)


## Feet that swing round level with the ground, corner to corner, while the body winds between them. `k` counts strides.
static func _crawl(a: Animal, k: float, much: float, wind: float, reach_: float, lift: float) -> void:
	for leg: String in Animal.TROT:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var at := fposmod(k + float(Animal.TROT[leg]), 1.0)
		var down := at < 0.6
		var reach := lerpf(1.0, -1.0, at / 0.6) if down else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (at - 0.6) / 0.4))
		var up := 0.0 if down else sin((at - 0.6) / 0.4 * PI)
		a.tilt(leg, Vector3(0, -s * reach_ * reach * much, s * lift * up * much))
	var c := cos(k * TAU) * wind * much
	a.tilt("body", Vector3(0, c, 0))
	a.tilt("chest", Vector3(0, -2.0 * c, 0))
	a.tilt("neck", Vector3(0, 0.5 * c, 0))
	a.tilt("head", Vector3(0, 0.8 * c, 0))
	for i in range(1, 5):
		a.tilt("tail_%d" % i, Vector3(0, -1.3 * wind * much * cos(k * TAU - i * 0.95), 0))

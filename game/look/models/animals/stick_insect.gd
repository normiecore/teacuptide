extends RefCounted
## Stick and leaf insects: a goliath with wings lined in red, a plain brown twig, two spiny leaf insects with their tails
## curled over their backs, and a leaf-green one as broad as a gum leaf.

const KINDS := [
	{"id": "goliath", "name": "Goliath stick insect", "whole": 1.15, "shape": "long", "skin": "83a054", "low": "a3b06a", "band": "cbbd6c", "head": "cdbd6e", "stripe": "68894a", "leg": "a9ad66", "ring": "72904e",
			"wing": "769a50", "line": "e6e2cc", "lining": "b0423a", "wide": 0.0165, "wing_long": 0.088},
	{"id": "twig", "name": "Margined-winged stick insect", "shape": "twig", "skin": "84705d", "low": "77644f", "band": "5c4d42", "head": "937e68", "stripe": "5f5044", "leg": "7c6955", "ring": "594b40",
			"wing": "75624f", "line": "b5a184", "lining": "4a4048", "wide": 0.0082, "wing_long": 0.034},
	{"id": "spiny", "name": "Spiny leaf insect", "shape": "spiny", "skin": "a08a6c", "low": "b5a184", "band": "786551", "head": "a89274", "stripe": "786551", "leg": "937e64", "ring": "705e4c"},
	{"id": "leaf", "name": "Children's stick insect", "whole": 0.84, "shape": "leaf", "skin": "9dbb62", "low": "b4c67c", "band": "cbc873", "head": "a9c26d", "stripe": "8aac57", "leg": "a5bf6c", "ring": "8dac58",
			"wing": "95b85a", "line": "cfcf80", "lining": "5b5c94", "wide": 0.0270, "wing_long": 0.074},
	{"id": "lichen", "name": "Lichen spiny leaf insect", "shape": "spiny", "skin": "b9c3aa", "low": "ccd2bc", "band": "566150", "head": "c0c9b0", "stripe": "566150", "leg": "aab59c", "ring": "586352"},
]
const ABOUT := {"size": 0.34, "coat": "smooth", "speed": 0.07, "gait": "crawl", "stride": 0.050, "perch": true, "reach": 0.25}

const LEGS := ["leg_fl", "leg_ml", "leg_bl", "leg_fr", "leg_mr", "leg_br"]


## How high it carries its body.
static func _high(shape: String) -> float:
	return 0.056 if shape == "spiny" else 0.050


## One leg at rest: hip, knee, foot. `j` is 0 for the front pair, 1 and 2 for the ones behind.
static func _leg(shape: String, j: int, s: float) -> Array:
	var h := _high(shape)
	var hip: Vector3 = [Vector3(0.0010, h, 0.070), Vector3(0.0005, h, 0.026), Vector3(0.0010, h, 0.000)][j]
	var knee: Vector3 = [Vector3(0.034, h + 0.024, 0.116), Vector3(0.052, h + 0.028, 0.030), Vector3(0.050, h + 0.028, -0.050)][j]
	var foot: Vector3 = [Vector3(0.056, 0.0036, 0.158), Vector3(0.088, 0.0036, 0.018), Vector3(0.080, 0.0036, -0.104)][j]
	if shape == "spiny":
		knee = Vector3(knee.x + 0.004, knee.y - 0.002, knee.z)
		foot = Vector3(foot.x, foot.y, lerpf(foot.z, hip.z, 0.12))
	elif shape == "twig":
		knee.x *= 0.88
		foot.x *= 0.92
	return [hip * Vector3(s, 1, 1), knee * Vector3(s, 1, 1), foot * Vector3(s, 1, 1)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var shape: String = k.shape
	var h := _high(shape)
	a.kit.stuff = "smooth"
	a.joint("body", Vector3(0, h, 0.030))
	a.joint("tail", Vector3(0, h, -0.012), "body")
	a.share("body", "tail", func(p: Vector3) -> float: return smoothstep(0.012, -0.050, p.z))
	_body(a, k, h)
	if k.has("wing"):
		_wings(a, k, h)
	_head(a, k, h)
	_legs(a, k)


static func _body(a: Animal, k: Dictionary, h: float) -> void:
	var shape: String = k.shape
	var skin := Color(k.skin)
	var low := Color(k.low)
	var band := Color(k.band)
	var path := []
	var sizes := []
	match shape:
		"long":
			path = [Vector3(0, h, 0.086), Vector3(0, h, 0.040), Vector3(0, h, 0.000), Vector3(0, h, -0.050), Vector3(0, h, -0.105), Vector3(0, h - 0.001, -0.150), Vector3(0, h - 0.001, -0.166)]
			sizes = [0.0070, 0.0078, 0.0115, 0.0125, 0.0108, 0.0070, 0.0042]
		"twig":
			path = [Vector3(0, h, 0.086), Vector3(0, h, 0.040), Vector3(0, h, 0.000), Vector3(0, h, -0.050), Vector3(0, h, -0.105), Vector3(0, h + 0.001, -0.152), Vector3(0, h + 0.002, -0.168)]
			sizes = [0.0056, 0.0056, 0.0068, 0.0064, 0.0058, 0.0050, 0.0036]
		"leaf":
			path = [Vector3(0, h, 0.086), Vector3(0, h, 0.040), Vector3(0, h, 0.000), Vector3(0, h, -0.045), Vector3(0, h, -0.090), Vector3(0, h, -0.130), Vector3(0, h, -0.150)]
			sizes = [Vector2(0.0072, 0.0068), Vector2(0.0085, 0.0075), Vector2(0.0140, 0.0100), Vector2(0.0190, 0.0105), Vector2(0.0165, 0.0090), Vector2(0.0085, 0.0060), Vector2(0.0040, 0.0035)]
		_:  # Broad, with the tail curled up over the back.
			path = [Vector3(0, h + 0.008, 0.095), Vector3(0, h + 0.003, 0.080), Vector3(0, h, 0.040), Vector3(0, h, 0.000), Vector3(0, h, -0.045), Vector3(0, h + 0.010, -0.088), Vector3(0, h + 0.042, -0.108), Vector3(0, h + 0.066, -0.090), Vector3(0, h + 0.068, -0.068)]
			sizes = [Vector2(0.0060, 0.0060), Vector2(0.0085, 0.0080), Vector2(0.0110, 0.0095), Vector2(0.0160, 0.0125), Vector2(0.0315, 0.0165), Vector2(0.0300, 0.0150), Vector2(0.0165, 0.0095), Vector2(0.0090, 0.0060), Vector2(0.0040, 0.0035)]
	path.reverse()  # From the tail forward, so that up is up.
	sizes.reverse()
	var rows := 13
	a.loft(path, sizes, func(u: float, v: float, p: Vector3) -> Color:
		var up := Figure.up_of(u)
		var i := roundi(v * (rows + 4.0))
		var c := low.lerp(skin, smoothstep(-0.4, 0.3, up))
		match shape:
			"long":  # Yellow bands across the front half, then the joints of the tail.
				if p.z > 0.0:
					return band if i % 3 == 0 else c
				return c.lerp(band, 0.55) if i % 3 == 0 else c
			"leaf":  # A pale line down the middle, like the vein of a leaf.
				return band if up > 0.85 else (c.lerp(low, 0.7) if i % 3 == 0 else c)
			"twig":
				return band if i % 4 == 1 else (c.lightened(0.10) if i % 4 == 3 else c)
		var spot := sin(u * 19.0 + v * 7.0) * sin(v * 31.0 + u * 5.0)
		c = c.lerp(band, smoothstep(0.15, 0.55, spot) * (0.85 if k.id == "lichen" else 0.45))
		return c.lerp(band, 0.45) if i % 2 == 0 and p.z < 0.0 else c, 8, rows)
	if shape != "spiny":
		return
	# Soft thorns: a row down each flank, and a double row along the back.
	for s: float in [-1.0, 1.0]:
		for at: Array in [[Vector3(0.024, h + 0.002, -0.022), Vector3(0.014, 0.003, 0.0)], [Vector3(0.028, h + 0.003, -0.044), Vector3(0.015, 0.003, -0.003)], [Vector3(0.028, h + 0.007, -0.068), Vector3(0.015, 0.004, -0.006)],
				[Vector3(0.025, h + 0.018, -0.092), Vector3(0.013, 0.001, -0.009)], [Vector3(0.016, h + 0.042, -0.108), Vector3(0.011, 0.003, -0.007)],
				[Vector3(0.008, h + 0.008, 0.038), Vector3(0.004, 0.010, 0.0)], [Vector3(0.007, h + 0.010, 0.004), Vector3(0.004, 0.012, -0.002)], [Vector3(0.009, h + 0.014, -0.030), Vector3(0.004, 0.012, -0.003)]]:
			_thorn(a, at[0] * Vector3(s, 1, 1), at[1] * Vector3(s, 1, 1), 0.0048 if at[1].x > 0.008 else 0.0030, band if k.id == "lichen" else skin.lightened(0.06))


static func _thorn(a: Animal, from: Vector3, way: Vector3, wide: float, color: Color) -> void:
	a.kit.tube([from - way * 0.35, from + way], [wide, 0.0006], color, 4, 1)


## Small wings folded along the back. Lifted, they show another colour underneath.
static func _wings(a: Animal, k: Dictionary, h: float) -> void:
	var wide: float = k.wide
	var long: float = k.wing_long
	var leaf: bool = k.shape == "leaf"
	var tall := 0.0155 if not leaf else 0.0135
	if k.shape == "twig":
		tall = 0.0078
	# `lie` 1 is the lining: just inside the other, and showing a little beyond its edge.
	var at := func(s: float, u: float, v: float, lie: float) -> Vector3:
		var full := pow(sin(PI * clampf(0.10 + 0.88 * v, 0.0, 1.0)), 0.55 if not leaf else 0.75)
		var b := u * PI * (0.46 if not leaf else 0.40) * (1.0 + 0.16 * lie)
		return Vector3(s * (0.0004 + sin(b) * (wide - 0.0016 * lie) * full), h + 0.0015 + cos(b) * (tall - 0.0018 * lie) * lerpf(0.86, 1.0, full), 0.006 - long * v * (1.0 + 0.03 * lie))
	for s: float in [-1.0, 1.0]:
		a.joint("vane_l" if s < 0.0 else "vane_r", Vector3(s * 0.003, h + tall * 0.9, 0.002), "body")
		a.sheet(4, 7, func(u: float, v: float) -> Vector3: return at.call(s, u, v, 0.0), func(u: float, v: float, _p: Vector3) -> Color:
			var c := Color(k.wing)
			if roundi(u * 4.0) == (2 if not leaf else 0):
				return c.lerp(Color(k.line), 0.85 if k.id == "goliath" else 0.6)
			return c.darkened(0.10) if roundi(v * 7.0) % 2 == 0 and leaf else c)
		a.sheet(4, 7, func(u: float, v: float) -> Vector3: return at.call(s, u, v, 1.0), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color(k.lining) if not leaf else Color(k.lining).lerp(Color("c9cfa0"), smoothstep(0.25, 0.7, v)))


static func _head(a: Animal, k: Dictionary, h: float) -> void:
	var shape: String = k.shape
	var m := a.kit
	var skin := Color(k.head)
	var stripe := Color(k.stripe)
	a.joint("head", Vector3(0, h + 0.001, 0.086), "body")
	m.glow = Figure.FACE
	var eye := Vector3(0.0092, h + 0.0052, 0.1050)
	var brow := Vector3(0.0050, h + 0.0070, 0.1100)
	if shape == "spiny":  # A tall pointed head with a crown of thorns.
		a.loft([Vector3(0, h - 0.006, 0.106), Vector3(0, h + 0.004, 0.101), Vector3(0, h + 0.016, 0.094), Vector3(0, h + 0.030, 0.086)],
				[Vector2(0.0075, 0.0070), Vector2(0.0115, 0.0100), Vector2(0.0105, 0.0095), Vector2(0.0045, 0.0045)], func(_u: float, v: float, _p: Vector3) -> Color: return skin.lerp(stripe, 0.5 * smoothstep(0.75, 1.0, v) + 0.35 * smoothstep(0.15, 0.0, v)), 8, 6)
		for s: float in [-1.0, 1.0]:
			_thorn(a, Vector3(s * 0.004, h + 0.029, 0.087), Vector3(s * 0.005, 0.009, -0.001), 0.0026, skin)
			_thorn(a, Vector3(s * 0.007, h + 0.020, 0.090), Vector3(s * 0.008, 0.005, -0.001), 0.0026, skin)
		eye = Vector3(0.0106, h + 0.0090, 0.1010)
		brow = Vector3(0.0045, h + 0.0100, 0.1080)
	else:
		var slim := 0.84 if shape == "twig" else 1.0
		a.loft([Vector3(0, h + 0.001, 0.084), Vector3(0, h + 0.003, 0.097), Vector3(0, h + 0.001, 0.112), Vector3(0, h - 0.003, 0.120)],
				[Vector2(0.0074, 0.0070) * slim, Vector2(0.0096, 0.0088) * slim, Vector2(0.0085, 0.0078) * slim, Vector2(0.0052, 0.0050) * slim], func(u: float, v: float, _p: Vector3) -> Color:
					var i := roundi(u * 10.0)
					return stripe if i in [3, 5, 7] and v < 0.62 else (skin if v < 0.86 else skin.lerp(stripe, 0.45)), 10, 6)
		eye.x *= slim
	a.joint("eyes", Vector3(0, eye.y, eye.z), "head")
	for s: float in [-1.0, 1.0]:
		var p := eye * Vector3(s, 1, 1)
		m.ball(p, Vector3(0.0040, 0.0046, 0.0046), Color("2b2228"), 7, 4)
		m.ball(p + Vector3(s * 0.0021, 0.0022, 0.0027), 0.0012, Figure.GLINT, 4, 2)
	a.joint("feelers", brow, "head")
	var reach := 0.058 if shape == "twig" else 0.030
	for s: float in [-1.0, 1.0]:
		var from := brow * Vector3(s, 1, 1) - Vector3(0, 0.001, 0.002)
		m.tube([from, from + Vector3(s * 0.10, 0.42, 0.72) * reach * 0.5, from + Vector3(s * 0.32, 0.50, 0.95) * reach], [0.0014, 0.0010, 0.0006], stripe, 3, 2)
	m.glow = 0.0


static func _legs(a: Animal, k: Dictionary) -> void:
	var m := a.kit
	var shape: String = k.shape
	var leg := Color(k.leg)
	var ring := Color(k.ring)
	var fat := {"long": 0.0034, "twig": 0.0026, "leaf": 0.0032}.get(shape, 0.0036) as float
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var j := i % 3
		var at := _leg(shape, j, s)
		var hip: Vector3 = at[0]
		var knee: Vector3 = at[1]
		var foot: Vector3 = at[2]
		a.joint(LEGS[i], hip, "all")
		# The hip goes with the body and the knee with the foot, so that it can sway without moving its feet.
		a.share("body", LEGS[i], func(p: Vector3) -> float: return clampf((p - hip).dot(knee - hip) / (knee - hip).length_squared(), 0.0, 1.0))
		m.tube([hip, knee], [fat, fat * 0.92], func(_u: float, v: float, _p: Vector3) -> Color: return ring if roundi(v * 4.0) == 3 else leg, 4, 2)
		if shape == "spiny":
			_lobe(a, hip.lerp(knee, 0.30), knee, Vector3(0, 0.011, 0), leg, ring)
		if j == 0:
			a.joint("shin_l" if s < 0.0 else "shin_r", knee, LEGS[i])
		else:
			a.on(LEGS[i])
		var out := Vector3(foot.x - knee.x, 0, foot.z - knee.z).normalized()
		m.tube([knee, foot + Vector3(0, 0.0012, 0), foot + out * 0.009 - Vector3(0, 0.0010, 0)], [fat * 0.86, fat * 0.58, fat * 0.42], func(_u: float, v: float, _p: Vector3) -> Color: return ring if roundi(v * 6.0) in [2, 5, 6] else leg, 4, 4)
		if shape == "spiny":
			_lobe(a, knee.lerp(foot, 0.06), knee.lerp(foot, 0.66), out * 0.010, leg, ring)


## A leafy flap along a leg.
static func _lobe(a: Animal, from: Vector3, to: Vector3, out: Vector3, leg: Color, ring: Color) -> void:
	a.sheet(3, 1, func(u: float, v: float) -> Vector3: return from.lerp(to, u) + out * v * ([0.35, 1.0, 0.8, 0.2][roundi(u * 3.0)] as float), func(_u: float, v: float, _p: Vector3) -> Color: return leg.lerp(ring, 0.5 * v))


# --- Moving -------------------------------------------------------------------------------------------------------


## Rocks the whole of it over its feet, which stay where they are. x and z are how far, in metres.
static func _sway(a: Animal, x: float, z: float, y := 0.0) -> void:
	a.slide("body", Vector3(x, y - (absf(x) + absf(z)) * 0.10, z))
	a.tilt("body", Vector3(0, -x * 1.6, -x * 5.0))
	a.tilt("tail", Vector3(0, x * 3.0, 0))


## Wind: a few gentle pushes, then nearly nothing.
static func _wind(a: Animal, much: float) -> void:
	var n := floorf(a.clock / 3.6)
	var gust := lerpf(absf(a.chance(n)), absf(a.chance(n + 1.0)), smoothstep(0.0, 1.0, a.clock / 3.6 - n))
	_sway(a, much * 0.013 * (0.25 + 0.75 * gust) * sin(a.clock * 3.0), much * 0.004 * sin(a.clock * 2.1 + 1.0))


## Points a front leg: which way the thigh goes and which way the shin, by `k` from where they stand at rest.
static func _point(a: Animal, s: float, thigh: Vector3, shin: Vector3, k: float) -> void:
	var at := _leg(KINDS[a.kind].shape, 0, s)
	var one := Quaternion.IDENTITY.slerp(Quaternion((at[1] - at[0]).normalized(), thigh.normalized()), k)
	var two := Quaternion.IDENTITY.slerp(Quaternion((at[2] - at[1]).normalized(), shin.normalized()), k)
	a.tilt("leg_fl" if s < 0.0 else "leg_fr", Basis(one).get_euler())
	a.tilt("shin_l" if s < 0.0 else "shin_r", Basis(one.inverse() * two).get_euler())


## Three feet stand while the other three reach on.
static func _walk(a: Animal, k: float, much: float, front := 1.0) -> void:
	var half := float(ABOUT.stride) * 0.31
	for i in 6:
		var b := fposmod(k + (0.5 if (i % 3 + i / 3) % 2 == 0 else 0.0) - 0.05 * (i % 3), 1.0)
		var on := b < 0.62
		var z := lerpf(half, -half, b / 0.62) if on else lerpf(-half, half, smoothstep(0.0, 1.0, (b - 0.62) / 0.38))
		var up := 0.0 if on else sin((b - 0.62) / 0.38 * PI)
		a.slide(LEGS[i], Vector3(0, 0.013 * up, z) * much * (front if i % 3 == 0 else 1.0))


static func _feel(a: Animal, much := 1.0) -> void:
	a.tilt("feelers", Vector3(0.20 * sin(a.clock * 1.9) + 0.12 * a.chance(floorf(a.clock * 1.4)), 0.16 * sin(a.clock * 1.3), 0) * much)


static func _lift_wings(a: Animal, k: float) -> void:
	for s: float in [-1.0, 1.0]:
		a.tilt("vane_l" if s < 0.0 else "vane_r", Vector3(0.20, -s * 0.55, s * 0.95) * k)


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	var spiny: bool = KINDS[a.kind].shape == "spiny"
	match what:
		"go", "run":  # Rocks forward, back a little, and forward again, as a twig would if it had somewhere to be.
			var k := a.way / float(ABOUT.stride)
			var much := clampf(a.pace * 40.0, 0.0, 1.0)
			_walk(a, k, much)
			_sway(a, 0.007 * sin(k * TAU) * much, 0.006 * sin(k * TAU * 2.0) * much)
			a.tilt("head", Vector3(0.05 * sin(k * TAU * 2.0), 0.06 * sin(k * TAU), 0))
			_feel(a, 1.5)
		"habit":  # Front legs out in line with its body, and rocking. There is no insect here.
			var k := smoothstep(0.0, 1.1, t)
			var low := -0.010 * k
			for s: float in [-1.0, 1.0]:
				_point(a, s, Vector3(s * 0.44, -0.02, 1.0), Vector3(-s * 0.16, 0.04, 1.0), k)
				a.slide("leg_fl" if s < 0.0 else "leg_fr", Vector3(0.011 * sin(t * 2.6) * k, low, 0))
			_sway(a, 0.013 * sin(t * 2.6) * k, 0.003 * sin(t * 1.7) * k, low)
			a.tilt("feelers", Vector3(0.45 * k, 0, 0))
			if spiny:
				a.tilt("tail", Vector3(0.10 * sin(t * 2.6 - 0.6) * k, 0, 0))
		"gentle":  # One foot comes out and taps you. Then the other. Then it has decided to come aboard.
			var first := Animal.during(t, 0.2, 3.7, 0.6)
			var second := Animal.during(t, 1.5, 3.7, 0.6)
			var on := Animal.during(t, 1.6, 3.8, 0.9)
			var tap := 0.10 * sin(t * 9.0) * Animal.during(t, 0.8, 1.7, 0.2)
			_point(a, 1.0, Vector3(0.42, 0.55, 1.0), Vector3(0.05, 0.12 - tap * 2.0, 1.0), first)
			_point(a, -1.0, Vector3(-0.42, 0.50, 1.0), Vector3(-0.05, 0.05, 1.0), second)
			_walk(a, t * 0.9, Animal.during(t, 1.6, 3.9, 0.3), 0.0)
			a.slide("all", Vector3(0, 0, 0.034 * on))
			for leg: String in ["leg_fl", "leg_fr"]:
				a.slide(leg, Vector3(0, 0.010, 0.006) * on)
			_sway(a, 0.004 * sin(t * 3.0) * first, 0.006 * on, 0.010 * on)
			a.tilt("body", Vector3(-0.12 * on, 0, 0))
			a.tilt("head", Vector3(-0.12 * first, 0.10 * first, 0.10 * first))
			_feel(a, 1.0 + first)
		"sleep":  # Settled down on its feet, feelers laid forward.
			a.shut = true
			a.slide("body", Vector3(0, -0.012, 0))
			a.tilt("head", Vector3(0.12, 0, 0))
			a.tilt("feelers", Vector3(0.55, 0, 0))
			a.breathe("body", 0.012, 0.2)
		"wary":  # Quite still, with its wings up to show what is under them. The spiny ones lift their tails instead.
			_lift_wings(a, 1.0)
			a.tilt("tail", Vector3(0.22 if spiny else 0.10, 0, 0))
			a.slide("body", Vector3(0, -0.004, 0))
		_:
			_wind(a, 1.0)
			a.glance("head", 0.22, 3.4, 0.08)
			a.watch("head", 0.4 * a.ease_, 0.4)
			_feel(a)

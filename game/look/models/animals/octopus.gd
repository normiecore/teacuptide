extends RefCounted
## An octopus: a soft bag of a body slumped behind two raised eyes, on eight arms joined by a web, sitting on the bottom.

const KINDS := [
	{"id": "sydney", "name": "Common Sydney", "skin": "80573f", "patch": "46302c", "pale": "bd9c80", "edge": "c4623a", "eye": "f1ead8"},
	{"id": "sand", "name": "Southern sand", "whole": 0.78, "skin": "d9b592", "patch": "93402f", "pale": "ecdcc2", "edge": "e6c4a0", "eye": "d8b27c", "long": 1.10, "thin": 0.80, "slim": 0.84},
	{"id": "keeled", "name": "Southern keeled", "whole": 0.80, "skin": "bd9164", "patch": "805636", "pale": "ead2a6", "edge": "e4c596", "eye": "e2b562", "long": 0.86, "thin": 1.06, "slim": 1.06},
	{"id": "dark", "name": "Dark red", "whole": 0.80, "skin": "8a4238", "patch": "6e342f", "pale": "f3ece0", "edge": "a8533c", "eye": "e3c9a0", "long": 1.10, "thin": 0.84, "slim": 0.90},
	{"id": "mimic", "name": "Mimic", "whole": 0.84, "skin": "4f3328", "patch": "3a2620", "pale": "f0e6d2", "edge": "f0e6d2", "eye": "eadfc4", "long": 1.12, "thin": 0.78, "slim": 0.78},
]
const ABOUT := {"size": 0.55, "coat": "wet_skin", "speed": 0.22, "gait": "crawl", "stride": 0.30, "hidden": ["shell"], "reach": 0.6}
const EIGHTH := TAU / 8.0
## Each arm's joint, by its place round the mouth, starting just right of the face. The front four bend twice.
const ARMS := ["r1", "r2", "r3", "back", "back", "l3", "l2", "l1"]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var skin := Color(k.skin)
	var patch := Color(k.patch)
	var pale := Color(k.pale)
	var edge := Color(k.edge)
	var long: float = k.get("long", 1.0)
	var thin: float = k.get("thin", 1.0)
	var slim: float = k.get("slim", 1.0)
	var m := a.kit
	# Mottles that run on from one part to the next, for the skin of the head, web and body.
	var mottle := func(p: Vector3) -> Color:
		var n := sin(p.x * 71.0 + sin(p.z * 46.0) * 1.4) * sin(p.z * 63.0 + 1.0) + 0.6 * sin(p.y * 88.0 + p.x * 40.0)
		match k.id:
			"sand":
				return skin.lerp(pale, 0.5 + 0.35 * n).lerp(patch, 0.8 * smoothstep(0.024, 0.034, absf(p.x)) * smoothstep(0.060, 0.085, p.y))
			"dark":
				return skin.lerp(patch, clampf(0.5 + 0.5 * n, 0.0, 1.0))
			"mimic":
				return skin
		return skin.lerp(patch, smoothstep(0.1, 0.9, n) * 0.9).lerp(pale, smoothstep(0.1, 0.8, -n) * 0.75)
	a.joint("body", Vector3(0, 0.050, 0.0))
	# The web: a skirt from the head down to the arms, drawn in between them.
	for i in 8:
		_arm_joints(a, i, _path(i, long, thin))
	a._from_here(func(p: Vector3) -> PackedVector2Array:
		var at := fposmod(atan2(p.x, p.z - 0.010) / EIGHTH - 0.5, 8.0)
		var one := int(at) % 8
		var much := 0.62 * smoothstep(0.055, 0.115, Vector2(p.x, p.z - 0.010).length())
		return PackedVector2Array([Vector2(a.names["body"], 1.0 - much), Vector2(a.names[ARMS[one] + "_1"], much * (1.0 - fposmod(at, 1.0))), Vector2(a.names[ARMS[(one + 1) % 8] + "_1"], much * fposmod(at, 1.0))]))
	m.surf(16, 5, func(u: float, v: float) -> Vector3:
		var way := u * TAU
		var arm := 0.5 - 0.5 * cos(way * 8.0)
		var r := lerpf(0.040, 0.098 + 0.030 * arm, pow(v, 1.4))
		return Vector3(sin(way) * r, lerpf(0.116, 0.010 + 0.014 * arm, pow(v, 0.75)), cos(way) * r + 0.010), func(u: float, v: float, p: Vector3) -> Color:
			var c: Color = mottle.call(p)
			if k.id == "mimic":
				return c.lerp(pale, 0.9 * smoothstep(0.60, 0.80, v) * (0.5 - 0.5 * cos(u * TAU * 8.0)))
			return c.lerp(edge, 0.6 * smoothstep(0.75, 1.0, v)), true)
	# The head: hardly more than a rise for the eyes to sit on.
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.086, 0.026), Vector3(0, 0.122, 0.018), Vector3(0, 0.142, -0.022)], [Vector2(0.040, 0.034), Vector2(0.045, 0.036), Vector2(0.040, 0.030)],
			func(_u: float, _v: float, p: Vector3) -> Color:
				var c: Color = mottle.call(p)
				if k.id == "keeled" or k.id == "mimic":  # A white bar from eye to eye.
					c = c.lerp(pale, smoothstep(0.016, 0.006, absf(p.z - 0.040)) * smoothstep(0.06, 0.08, p.y))
				return c, 12, 4)
	var tall := 0.012 if k.id == "mimic" else 0.0
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.037, 0.146 + tall, 0.016), Vector3(0.025, 0.027 + tall, 0.027), mottle.call(Vector3(s * 0.037, 0.150, 0.016)) if k.id != "sand" else skin, 8, 5)
		if k.id in ["sydney", "keeled", "mimic"]:  # A little horn of skin over each eye.
			a.loft([Vector3(s * 0.038, 0.164 + tall * 2.0, 0.008), Vector3(s * 0.046, 0.186 + tall * 2.2, 0.002)], [0.0075, 0.002], skin.lerp(patch, 0.3), 5, 2, Vector3.RIGHT)
	# Eyes: a pale ball with a dark bar across it that stays level.
	a.joint("eyes", Vector3(0, 0.150 + tall, 0.02), "body")
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.046, 0.151 + tall, 0.026)
		var out := Vector3(0.72 * s, 0.14, 0.70).normalized()
		m.xf = Transform3D(Basis.looking_at(-out), at)
		m.ball(Vector3.ZERO, Vector3(0.0185, 0.0170, 0.0185), Color(k.eye), 9, 5)
		m.ball(Vector3(0, 0, 0.0142), Vector3(0.0125, 0.0050, 0.0062), Figure.DARK, 8, 4)
		m.ball(Vector3(-0.004, 0.0085, 0.0158), Vector3.ONE * 0.0028, Figure.GLINT, 4, 3)
		m.xf = Transform3D.IDENTITY
	m.glow = 0.0
	a.on("body")
	# The spout it breathes and jets through, peeping out at the side.
	a.loft([Vector3(0.030, 0.108, -0.020), Vector3(0.060, 0.108, -0.004), Vector3(0.076, 0.112, 0.010)], [0.018, 0.014, 0.011], edge.lerp(skin, 0.35), 7, 3, Vector3.UP)
	# The body: a bag that slumps behind.
	a.joint("mantle", Vector3(0, 0.125, -0.020), "body")
	var bag := [Vector3(0, 0.118, -0.010), Vector3(0, 0.142, -0.060), Vector3(0, 0.146, -0.120), Vector3(0, 0.122, -0.178 - 0.02 * (1.0 - slim) * 5.0)]
	a.loft(bag, [Vector2(0.044, 0.036), Vector2(0.068 * slim, 0.060 * slim), Vector2(0.082 * slim, 0.070 * slim), Vector2(0.046 * slim, 0.040 * slim)],
			func(u: float, v: float, p: Vector3) -> Color:
				var c: Color = mottle.call(p)
				var up := Figure.up_of(u)
				if k.id == "mimic":  # White lines round a brown bag.
					return c.lerp(pale, smoothstep(0.15, 0.65, sin(v * 25.0 - 0.6)) * smoothstep(-0.9, -0.5, up))
				if k.id == "sand":  # A long red stripe down each side.
					c = skin.lerp(pale, 0.6).lerp(patch, 0.95 * smoothstep(0.42, 0.10, absf(up - 0.05)) * smoothstep(1.0, 0.8, v))
				return c.lerp(pale if k.id != "dark" else edge, 0.45 * smoothstep(-0.3, -0.9, up)), 12 if k.id == "mimic" else 16, 10 if k.id == "mimic" else 8)
	if k.id == "keeled":  # Two white spots on its back.
		for s: float in [-1.0, 1.0]:
			var way := 0.44 * s
			m.xf = Transform3D(Basis.looking_at(-Vector3(sin(way) / 0.087, cos(way) / 0.074, 0).normalized(), Vector3.BACK), Vector3(sin(way) * 0.0865, 0.1455 + cos(way) * 0.0735, -0.100))
			m.ball(Vector3.ZERO, Vector3(0.0165, 0.0190, 0.0032), Color("f6eedb"), 8, 3)
			m.xf = Transform3D.IDENTITY
	if k.id == "keeled":  # The keel, a fold of skin that runs right round.
		m.tube([Vector3(-0.060, 0.128, -0.050), Vector3(-0.086, 0.132, -0.110), Vector3(-0.056, 0.120, -0.182), Vector3(0, 0.116, -0.206), Vector3(0.056, 0.120, -0.182), Vector3(0.086, 0.132, -0.110), Vector3(0.060, 0.128, -0.050)],
				[0.004, 0.0075, 0.008, 0.008, 0.008, 0.0075, 0.004], pale, 4, 12)
	var spots := []
	if k.id == "dark":
		spots = [[0.024, -0.040, 0.0105], [0.050, -0.066, 0.0110], [0.019, -0.078, 0.0105], [0.055, -0.108, 0.0115], [0.024, -0.118, 0.0120]]
	for spot: Array in spots:  # Pale spots on the bag's upper side.
		for s: float in [-1.0, 1.0]:
			var x: float = spot[0]
			var z: float = spot[1]
			var t := clampf((-z - 0.010) / 0.168, 0.0, 1.0)
			var wide: float = lerpf(0.050, 0.084, smoothstep(0.0, 0.6, t)) * slim if t < 0.65 else lerpf(0.082, 0.050, (t - 0.65) / 0.35) * slim
			var mid: float = lerpf(0.120, 0.146, smoothstep(0.0, 0.5, t)) if t < 0.7 else lerpf(0.146, 0.124, (t - 0.7) / 0.3)
			var y := mid + wide * 0.86 * sqrt(maxf(0.0, 1.0 - pow(x / wide, 2.0))) + 0.0045
			m.ball(Vector3(s * x, y, z), Vector3(spot[2], spot[2] * 0.42, spot[2]), pale, 5, 2)
	# Eight arms, thick at the root and curling at the tip, each one lying its own way.
	for i in 8:
		var nth := i if i < 4 else 7 - i  # Counted back from the face.
		var path := _path(i, long, thin)
		var steps := path.size()
		var sizes := []
		for j in steps:
			sizes.append(lerpf(0.0245, 0.0048, pow(float(j) / (steps - 1), 0.80)) * thin)
		_arm_joints(a, i, path)
		a.loft(path, sizes, func(u: float, v: float, p: Vector3) -> Color:
			var under := -sin(u * TAU)
			var c: Color = mottle.call(p) if k.id != "sand" else skin.lerp(pale, 0.4 + 0.4 * sin(v * 23.0 + i))
			match k.id:
				"mimic":
					return c.lerp(pale, maxf(smoothstep(-0.05, 0.5, sin(v * 38.0 + i * 0.4)), smoothstep(0.5, 0.9, under)))
				"dark":
					c = c.lerp(pale, 0.7 * (1.0 if roundi(v * 11.0) % 3 == 1 else 0.0) * smoothstep(0.1, -0.5, under))
				"sand":
					return c.lerp(patch, 0.85 * smoothstep(0.4, -0.3, under) * smoothstep(0.80, 0.35, v) * (1.0 if nth in [1, 2] else 0.0))
			return c.lerp(edge, smoothstep(-0.25, 0.35, under) * 0.95).lerp(edge, 0.55 * smoothstep(0.55, 1.0, v)), 6, 11 if k.id in ["mimic", "dark"] else 9, Vector3.UP, 0.6)
	# Half an old shell, to go under.
	a.joint("shell", Vector3(0, 0.150, 0.060), "body")
	a.sheet(14, 4, func(u: float, v: float) -> Vector3:
		var fan := (u - 0.5) * PI * 1.24
		var r := 0.185 * pow(v, 0.85) * (1.0 + 0.030 * cos(u * TAU * 7.0) * v) * (1.0 - 0.06 * absf(u - 0.5) * 2.0)
		return Vector3(sin(fan) * r, 0.262 - 0.066 * pow(absf(v - 0.36) / 0.64, 2.0) - 0.030 * pow(sin(fan) * v, 2.0) + 0.004 * cos(u * TAU * 7.0) * v, -0.105 + cos(fan) * r), func(u: float, v: float, _p: Vector3) -> Color:
			return Color("d9b79a").lerp(Color("a8705c"), 0.75 * smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(v * 26.0)) * v).lerp(Color("f1e4cf"), 0.5 * (0.5 + 0.5 * cos(u * TAU * 7.0))))


## Where an arm lies at rest, from under the web to its tip.
static func _path(i: int, long: float, thin: float) -> Array:
	var way := (i + 0.5) * EIGHTH
	var nth := i if i < 4 else 7 - i
	var length: float = [0.265, 0.305, 0.300, 0.250][nth] * long
	var bend: float = [0.55, -0.50, 0.62, -0.55][nth] * (1.0 if i < 4 else -1.0) * (1.0 if i != 5 else 0.8)
	var path := []
	var at := Vector3(sin(way) * 0.050, 0.034, cos(way) * 0.050 + 0.010)
	for j in 7:
		path.append(at)
		var f := j / 6.0
		var go := way - bend * 0.55 + bend * (2.0 * f + 3.0 * f * f * f)
		at += Vector3(sin(go), 0, cos(go)) * length / 6.0 * (1.12 - 0.3 * f)
		at.y = maxf(0.0225 * thin * (1.0 - 0.78 * f), 0.0055) + (0.020 * f * f if nth != 3 else 0.0)
	return path


static func _arm_joints(a: Animal, i: int, path: Array) -> void:
	if ARMS[i] == "back":
		a.bend("back", [Vector3(0, 0.03, -0.045), Vector3(0, 0.02, -0.25)], "body")
	else:
		a.bend(ARMS[i], [path[0], path[3], path[6]] if i in [0, 1, 6, 7] else [path[0], path[6]], "body")


## Swings an arm from its root: `lift` raises it, whichever way it points, and `turn` takes it round towards +x.
static func _swing(a: Animal, i: int, lift: float, turn := 0.0) -> void:
	var way := (i + 0.5) * EIGHTH if ARMS[i] != "back" else PI
	a.tilt(ARMS[i] + "_1", (Basis(Vector3.UP, turn) * Basis(Vector3(cos(way), 0, -sin(way)), -lift)).get_euler())


## Raises or sinks the head while the arms stay on the ground.
static func _rise(a: Animal, by: float) -> void:
	a.slide("body", Vector3(0, by, 0))
	for i: int in [0, 1, 2, 3, 5, 6, 7]:
		a.slide(ARMS[i] + "_1", Vector3(0, -by, 0))


## The outer half of one of the front four arms.
static func _tip(a: Animal, i: int, lift: float, turn := 0.0) -> void:
	var way := (i + 0.5) * EIGHTH
	a.tilt(ARMS[i] + "_2", (Basis(Vector3.UP, turn) * Basis(Vector3(cos(way), 0, -sin(way)), -lift)).get_euler())


## Tips that are never quite still.
static func _fidget(a: Animal, much := 1.0) -> void:
	for i: int in [0, 1, 6, 7]:
		_tip(a, i, 0.05 + 0.05 * sin(a.clock * 0.9 + i * 2.1), 0.22 * much * sin(a.clock * 0.7 + i * 1.7))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"go", "run":  # Flows along: arms reach out ahead in turn, take hold, and the body is drawn after them.
			var much := clampf(a.pace * 9.0, 0.0, 1.0)
			var k := a.way / float(ABOUT.stride)
			a.slide("body", Vector3(0, 0.012 + 0.006 * sin(k * TAU * 2.0), 0.010 * sin(k * TAU)) * much)
			a.tilt("body", Vector3(0.05, 0.05 * sin(k * TAU), 0.03 * sin(k * TAU)) * much)
			a.tilt("mantle", Vector3(0.10 + 0.06 * sin(k * TAU * 2.0 - 1.0), -0.10 * sin(k * TAU - 0.8), 0) * much)
			for i: int in [0, 1, 2, 3, 5, 6, 7]:
				var nth := i if i < 4 else 7 - i
				var step_ := fposmod(k + nth * 0.27 + (0.5 if i > 3 else 0.0), 1.0)
				var held := step_ < 0.6
				var ahead := lerpf(1.0, -1.0, step_ / 0.6) if held else lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (step_ - 0.6) / 0.4))
				var up := 0.0 if held else sin((step_ - 0.6) / 0.4 * PI)
				var side := 1.0 if i < 4 else -1.0
				_swing(a, i, 0.24 * up * much, (-side if ARMS[i] != "back" else 1.0) * ahead * (0.24 if nth > 0 else 0.10) * much)
				a.slide(ARMS[i] + "_1", Vector3(0, -0.006, 0.040 * ahead) * much)
				if nth < 2:
					_tip(a, i, 0.30 * up * much, side * 0.45 * (up - 0.3 * ahead) * much)
		"swim", "fly":  # Bag first, with the arms drawn out behind. A push, and a glide.
			var beat := fposmod(a.clock * 0.55, 1.0)
			var push := smoothstep(0.0, 0.12, beat) * smoothstep(0.75, 0.12, beat)
			a.slide("all", Vector3(0, 0.10 + 0.012 * sin(a.clock * 1.4), 0.03 * push))
			a.tilt("body", Vector3(-1.25, PI, 0))
			a.tilt("mantle", Vector3(0.95, 0, 0))
			a.swell("mantle", Vector3(1.05 - 0.13 * push, 1.05 - 0.13 * push, 1.0 + 0.06 * push))
			for i: int in [0, 1, 2, 3, 5, 6, 7]:
				_swing(a, i, -1.36 + 0.36 * (1.0 - push) + 0.03 * sin(a.clock * 1.9 + i))
				if i in [0, 1, 6, 7]:
					_tip(a, i, 0.10 - 0.25 * (1.0 - push), 0.0)
		"habit":  # Pulls half a shell over itself like a lid, and looks out from under it.
			var k := smoothstep(0.2, 1.5, t)
			var peep := smoothstep(0.0, 0.2, sin(a.clock * 0.9))
			a.show_part("shell", smoothstep(0.0, 0.35, t))
			_rise(a, -0.026 * k + 0.010 * peep * k)
			a.slide("shell", Vector3(0, -0.12 + 0.110 * k + 0.014 * peep * k, 0.16 * (1.0 - k) - 0.012 * k))
			a.tilt("shell", Vector3(0.5 * (1.0 - k) + 0.02 * k - 0.24 * peep * k, 0, 0.03 * sin(a.clock * 0.8)))
			a.tilt("mantle", Vector3(-0.16 * k, 0, 0))
			a.breathe("mantle", 0.03, 0.4)
			for i: int in [1, 6]:
				var side := 1.0 if i < 4 else -1.0
				_swing(a, i, 0.95 * k, -side * 0.10 * k)
				_tip(a, i, 0.85 * k, -side * 0.5 * k)
			for i: int in [0, 7]:
				_tip(a, i, 0.0, (0.5 if i == 0 else -0.5) * k)
			for i: int in [2, 5]:
				_swing(a, i, 0.0, (-0.25 if i == 2 else 0.25) * k)
		"gentle":  # One arm comes out along the ground, lifts, and curls its tip.
			var k := Animal.during(t, 0.0, 3.6, 0.9)
			var curl := smoothstep(1.2, 2.0, t) * smoothstep(3.4, 2.7, t)
			a.breathe("mantle", 0.03, 0.4)
			a.slide("body", Vector3(0, 0.010, 0.014) * k)
			a.tilt("body", Vector3(0.05 * k, 0, 0))
			_swing(a, 0, 0.30 * k, -0.20 * k)
			a.slide("r1_1", Vector3(0, 0, 0.055 * k))
			_tip(a, 0, 0.45 * k + 0.55 * curl, -0.35 * k + 0.9 * curl * sin(t * 2.2))
			_tip(a, 7, 0.05, -0.2 * k)
		"sleep":  # Sunk down small, and pale now and then in its dreams.
			a.shut = true
			a.breathe("mantle", 0.035, 0.2)
			_rise(a, -0.020)
			a.tilt("mantle", Vector3(-0.20, 0, 0))
			for i: int in [0, 1, 2, 5, 6, 7]:
				_swing(a, i, 0.0, (0.12 if i < 4 else -0.12) * (i if i < 4 else 7 - i))
		"wary":  # Draws itself up tall.
			_rise(a, 0.016)
			a.tilt("mantle", Vector3(0.22, 0, 0))
			a.breathe("mantle", 0.03, 0.8)
		_:
			a.breathe("mantle", 0.035, 0.36)
			a.tilt("body", Vector3(0, 0.16 * a.chance(floorf(a.clock / 3.1)) * smoothstep(0.0, 0.2, fposmod(a.clock / 3.1, 1.0)) * smoothstep(1.0, 0.8, fposmod(a.clock / 3.1, 1.0)), 0))
			a.tilt("mantle", Vector3(0.03 * sin(a.clock * 0.8), 0.05 * sin(a.clock * 0.5), 0))
			_fidget(a)

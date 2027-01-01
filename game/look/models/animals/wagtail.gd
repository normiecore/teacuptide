extends RefCounted
## Willie wagtails and fantails: small flycatchers that can't keep their long fan of a tail still.

const KINDS := [
	{"id": "willie", "name": "Willie wagtail", "back": "2b272f", "head": "27232b", "throat": "27232b", "breast": "27232b", "belly": "f1ebdf", "brow": "f4efe4", "wing": "3a332f", "edge": "4a423c", "tail": "29252d", "tip": "29252d"},
	{"id": "grey", "name": "Grey fantail", "back": "777a7e", "head": "686b70", "throat": "f0eadd", "breast": "63666b", "belly": "dccbaa", "brow": "f2ecdf", "wing": "66686b", "edge": "d8d4ca", "tail": "63666b", "tip": "f2ede2", "small": true, "size": 0.80},
	{"id": "young", "name": "Young wagtail", "back": "514a47", "head": "45403f", "throat": "4a4442", "breast": "4a4442", "belly": "ebe2d1", "brow": "c9b08e", "wing": "574c44", "edge": "98836f", "tail": "3b3636", "tip": "3b3636"},
	{"id": "rufous", "name": "Rufous fantail", "back": "8a7565", "head": "84725f", "throat": "f2ecdf", "breast": "f0e8da", "belly": "dfc4a0", "brow": "8f6753", "wing": "6f5d50", "edge": "9a7a60", "rump": "986450", "tail": "4a413f", "root": "986450", "tip": "f0e8da", "scales": "2c272b", "small": true, "size": 0.80},
]
const ABOUT := {"size": 0.22, "coat": "feather", "speed": 1.0, "gait": "skip", "stride": 0.12, "leap": 0.028, "tucks": true, "perch": true, "hidden": ["fly"], "reach": 0.3,
		"flap": {"rate": 6.0, "high": 0.8, "low": 0.55, "glide": 0.25, "rhythm": 0.7}}

const SMOOTH := -2.56  ## Kit glow for feathers: it keeps the glaze's clay specks off so small a bird.
const FEATHERS := 9


const WING := [Vector3(0.0210, 0.0950, 0.022), Vector3(0.0265, 0.0790, -0.006), Vector3(0.0200, 0.0660, -0.036), Vector3(0.0110, 0.0595, -0.066)]
const WIDE := [Vector2(0.0050, 0.0080), Vector2(0.0058, 0.0165), Vector2(0.0050, 0.0105), Vector2(0.0020, 0.0028)]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var m := a.kit
	var small: bool = k.get("small", false)
	m.glow = SMOOTH
	# Slim and level, chest out.
	a.joint("body", Vector3(0, 0.055, -0.004))
	a.loft([Vector3(0, 0.071, -0.050), Vector3(0, 0.070, -0.022), Vector3(0, 0.079, 0.008), Vector3(0, 0.099, 0.026)],
			[Vector2(0.0125, 0.0110), Vector2(0.0265, 0.0245), Vector2(0.0295, 0.0290), Vector2(0.0220, 0.0215)],
			func(u: float, v: float, _p: Vector3) -> Color:
				var up := Figure.up_of(u)
				# The black of a wagtail comes down to a neat edge across the breast. A fantail has a band there and a pale throat above.
				var low: Color = c.belly.lerp(c.breast, smoothstep(0.62, 0.70, v))
				if k.id == "grey":
					low = c.belly.lerp(c.breast, smoothstep(0.60, 0.68, v)).lerp(c.throat, smoothstep(0.80, 0.88, v))
				elif c.has("scales"):
					var row := roundi(v * 16.0)
					low = c.belly.lerp(c.breast, smoothstep(0.45, 0.60, v))
					low = low.lerp(c.scales, 0.9 * float(row % 2 == 0 and (roundi(u * 16.0) + row / 2) % 2 == 0) * smoothstep(0.46, 0.56, v) * smoothstep(0.84, 0.80, v)).lerp(c.scales, 0.9 * float(row == 14))
				var top: Color = c.back.lerp(c.get("rump", c.back), smoothstep(0.50, 0.30, v))
				return low.lerp(top, smoothstep(-0.02, 0.30, up)), 16, 10)
	a.joint("head", Vector3(0, 0.098, 0.024), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.094, 0.108, p.y))
	m.glow = Figure.FACE
	a.loft([Vector3(0, 0.094, 0.020), Vector3(0, 0.111, 0.028), Vector3(0, 0.122, 0.037), Vector3(0, 0.120, 0.056)],
			[Vector2(0.0220, 0.0210), Vector3(0.0228, 0.0215, 0.0205), Vector3(0.0225, 0.0195, 0.0185), Vector3(0.0125, 0.0105, 0.0100)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var h: Color = c.throat.lerp(c.head, smoothstep(-0.50, -0.22, up) if small else 1.0)
				if c.has("rump"):  # A rusty forehead.
					h = h.lerp(c.brow, smoothstep(0.044, 0.054, p.z) * smoothstep(0.0, 0.3, up))
				return h, 16, 10)
	a.on("head")
	# Whiskers aside, a flycatcher's bill: short, and broad where it starts.
	a.loft([Vector3(0, 0.1205, 0.062), Vector3(0, 0.1200, 0.073), Vector3(0, 0.1185, 0.0835)], [Vector2(0.0066, 0.0034), Vector2(0.0040, 0.0024), Vector2(0.0009, 0.0009)], Color("2b272c"), 7, 4)
	a.joint("jaw", Vector3(0, 0.1175, 0.061), "head")
	a.loft([Vector3(0, 0.1178, 0.062), Vector3(0, 0.1174, 0.071), Vector3(0, 0.1172, 0.080)], [Vector2(0.0060, 0.0022), Vector2(0.0036, 0.0016), Vector2(0.0009, 0.0008)], Color("37313a"), 6, 3)
	# The brow is laid on, so that it stays a clean line. It swells when the bird means it.
	a.joint("brow", Vector3(0, 0.127, 0.050), "head")
	for s: float in [-1.0, 1.0]:
		var thin := 0.0030 if small else 0.0025
		a.loft([Vector3(s * 0.0100, 0.1258, 0.0625), Vector3(s * 0.0150, 0.1312, 0.0520), Vector3(s * 0.0190, 0.1290, 0.0370)], [Vector2(0.0018, thin * 0.6), Vector2(0.0024, thin), Vector2(0.0018, thin * 0.6)], c.brow, 6, 6)
		if k.id == "willie" or k.id == "young":  # A thin white moustache.
			a.loft([Vector3(s * 0.0098, 0.1155, 0.0600), Vector3(s * 0.0165, 0.1115, 0.0500)], [Vector2(0.0014, 0.0016), Vector2(0.0014, 0.0009)], c.brow, 5, 2)
		elif k.id == "rufous":  # A white arc under the eye.
			a.loft([Vector3(s * 0.0165, 0.1168, 0.0530), Vector3(s * 0.0208, 0.1155, 0.0450), Vector3(s * 0.0218, 0.1180, 0.0390)], [Vector2(0.0012, 0.0008), Vector2(0.0014, 0.0012), Vector2(0.0012, 0.0008)], c.throat, 5, 3)
		elif k.id == "grey":  # And a short white mark behind the eye.
			a.loft([Vector3(s * 0.0205, 0.1205, 0.0410), Vector3(s * 0.0222, 0.1160, 0.0330)], [Vector2(0.0014, 0.0022), Vector2(0.0014, 0.0014)], c.brow, 5, 2)
	a.on("head")
	m.glow = SMOOTH
	a.eyes(Vector3(0.0163, 0.1230, 0.0500), 0.0060 if small else 0.0056, Color("33262a"), Vector3(0.84, 0.12, 0.50), 0.70)
	# What it catches.
	a.joint("fly", Vector3(0, 0.120, 0.055), "all")
	m.ball(Vector3(0, 0.150, 0.110), Vector3(0.0026, 0.0024, 0.0042), Color("3a3336"), 6, 4)
	for s: float in [-1.0, 1.0]:
		a.sheet(2, 2, func(u: float, v: float) -> Vector3: return Vector3(s * (0.001 + 0.0075 * v), 0.1520 + 0.0025 * v, 0.1090 + (u - 0.5) * 0.0055 * (0.4 + v) - 0.002 * v), Color("cfd4d2"))
	for s: float in [-1.0, 1.0]:
		var feathers := func(along: float, across: float) -> Color:
			var w: Color = c.back.lerp(c.wing, smoothstep(0.25, 0.50, along))
			w = w.darkened(0.20 * smoothstep(0.7, 1.0, along))
			var bar := (smoothstep(0.08, 0.04, absf(along - 0.43)) + smoothstep(0.08, 0.04, absf(along - 0.643))) * (0.0 if k.id == "willie" or k.id == "rufous" else (0.8 if small else 0.5))
			return w.lerp(c.edge, clampf(maxf(bar * smoothstep(0.55, 0.35, across), smoothstep(0.13, 0.04, across) * smoothstep(0.5, 0.7, along)), 0.0, 1.0))
		Plumage.folded(a, s, WING, WIDE,
				func(u: float, v: float, _p: Vector3) -> Color: return feathers.call(v, u), 7, 7)
		if k.id == "grey" or k.id == "young":  # Two thin pale bars across the wing, where the small feathers end.
			for b: float in [0.95, 1.45]:
				_bar(a, s, b, c.edge)
		Plumage.spread(a, s, Vector3(0.018, 0.088, 0.008), 0.110, 0.056, func(along: float, across: float, _p: Vector3) -> Color:
			return feathers.call(maxf(along * 0.9, across * 0.75), 1.0 - across), 0.35, 0.18, 0, 9, 4)
		Plumage.leg(a, s, Vector3(0.0125, 0.058, -0.006), Vector3(0.0145, 0, 0.004), 0.0024, 0.015, Color("332d30"), 0.0088, c.belly)
	# The tail: half open as it rests. Drawn a little deep, so that it still fans when it is swept wide by its joint.
	m.glow = SMOOTH
	a.joint("tail", Vector3(0, 0.074, -0.052), "body")
	var root := Vector3(0, 0.0735, -0.044)
	var long := 0.132 if small else 0.116  # Half of the whole bird, and a fantail's is the longer for its size.
	a.sheet(FEATHERS * 2, 5, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var turned := x * 0.36
		var ridge := absf(sin(u * FEATHERS * PI))
		var r := long * v * (1.0 - 0.10 * x * x - 0.035 * (1.0 - ridge) * v)
		return root + Vector3(sin(turned) * r + x * 0.006, 0.36 * r + 0.0018 * ridge * v - 0.004 * x * x * v, -cos(turned) * r), func(u: float, v: float, _p: Vector3) -> Color:
			var x := absf(u * 2.0 - 1.0)
			var gap := 0.22 * smoothstep(0.6, 0.0, absf(sin(u * FEATHERS * PI)))
			var t: Color = c.tail.darkened(gap)
			if c.has("root"):
				t = c.root.darkened(gap).lerp(t, smoothstep(0.48, 0.66, v))
			t = t.lerp(c.tip, smoothstep(0.84, 0.94, v))
			if k.id == "grey":  # The outermost feathers are white all along.
				t = t.lerp(c.tip, 0.9 * smoothstep(0.80, 0.90, x) * smoothstep(0.12, 0.3, v))
			return t)


## A pale line across the folded wing, `at` points along it.
static func _bar(a: Animal, s: float, at: float, color: Color) -> void:
	var i := int(at)
	var middle: Vector3 = (WING[i] as Vector3).lerp(WING[i + 1], at - i)
	var wide: Vector2 = (WIDE[i] as Vector2).lerp(WIDE[i + 1], at - i)
	var on: Vector3 = ((WING[i + 1] as Vector3) - (WING[i] as Vector3)).normalized()
	var up := Vector3(0, -on.z, on.y).normalized()
	var path := []
	for h: float in [-0.80, -0.30, 0.25, 0.70]:
		var p := middle + up * h * wide.y + on * 0.004 * (1.0 - h * h) + Vector3(wide.x * sqrt(1.0 - h * h) + 0.0004, 0, 0)
		path.append(Vector3(p.x * s, p.y, p.z))
	a.loft(path, [Vector2(0.0008, 0.0011), Vector2(0.0010, 0.0016), Vector2(0.0010, 0.0016), Vector2(0.0008, 0.0010)], color, 4, 3)


## The tail, opened by `wide` (1 as drawn) and swung to one side.
static func _fan(a: Animal, wide: float, swing := 0.0, lift := 0.0) -> void:
	a.swell("tail", Vector3(wide, 1.0, 1.0))
	a.tilt("tail", Vector3(lift, swing, 0))


## Side, wait, other side: -1 to 1, with a short quick swing between.
static func _swish(clock: float, every: float) -> float:
	var beat := clock / every
	var way := lerpf(1.0, -1.0, smoothstep(0.0, 0.42, fposmod(beat, 1.0)))
	return way if fposmod(beat, 2.0) < 1.0 else -way


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("size", 1.0)))  # How big this kind is beside the others.
	if KINDS[a.kind].has("small"):  # Fantails are shorter in the leg: they live in the leaves, not on the ground.
		a.slide("body", Vector3(0, -0.0165, 0))
		for leg: String in ["leg_l", "leg_r"]:
			a.slide(leg, Vector3(0, -0.0165, 0))
			a.swell(leg, Vector3(1.0, 0.715, 1.0))
	match what:
		"habit":  # Fans its tail and twists left and right with it, to make something fly up. Then something does.
			a.open_wings(0.0)
			var round_ := fposmod(t, 4.0)
			var dance := Animal.during(round_, 0.1, 2.5, 0.25)
			var side := _swish(t, 0.42)
			a.tilt("all", Vector3(0, 0.42 * side * dance, 0))
			a.tilt("body", Vector3(0.06 * dance, 0.12 * side * dance, 0.10 * side * dance))
			a.tilt("head", Vector3(0, -0.40 * side * dance, 0))
			_fan(a, 1.0 + 1.15 * dance, 0.34 * side * dance, 0.22 * dance)
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_l" if s < 0.0 else "folded_r", Vector3(0, -0.16 * s * dance, 0.10 * s * dance))
			var up := Animal.during(round_, 2.75, 3.35, 0.22)
			var there := Vector3(0.012 * sin(t * 13.0), 0.022 * sin(t * 9.0) - 0.004, 0.012 * sin(t * 7.0) + 0.012)
			if round_ > 1.9 and round_ < 3.05:
				a.show_part("fly")
			a.slide("fly", there * (1.0 - up))
			a.tilt("fly", Vector3(0, sin(t * 6.0), 0))
			a.tilt("head", Vector3(-0.35 * Animal.during(round_, 2.1, 2.9, 0.2), 0, 0))
			a.slide("all", Vector3(0, 0.030 * up, 0.024 * up))
			a.tilt("body", Vector3(-0.42 * up, 0, 0))
			a.tilt("jaw", Vector3(0.65 * Animal.during(round_, 2.70, 3.06, 0.10), 0, 0))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.45 * up, 0, 0))
		"gentle":  # Two hops up to you, brow showing, and a good long wag.
			a.open_wings(0.0)
			var near := smoothstep(0.0, 0.55, t) * smoothstep(4.0, 3.5, t)
			var hops := maxf(Animal.during(t, 0.0, 0.56, 0.05), Animal.during(t, 3.45, 4.0, 0.05))
			var up := absf(sin(t * PI / 0.275)) * hops
			a.slide("all", Vector3(0, 0.024 * up, 0.075 * near))
			for leg: String in ["leg_l", "leg_r"]:
				a.tilt(leg, Vector3(0.5 * up, 0, 0))
			var wag := Animal.during(t, 0.7, 3.4, 0.3)
			var side := _swish(t, 0.30)
			a.watch("head", 0.6 * wag)
			a.swell("brow", Vector3(1.0 + 0.05 * wag, 1.0 + 0.45 * wag, 1.0 + 0.05 * wag))
			a.tilt("body", Vector3(-0.12 * wag, -0.14 * side * wag, 0))
			a.tilt("head", Vector3(0.06 * wag, 0.14 * side * wag, 0.16 * wag * sin(t * 1.9)))
			_fan(a, 1.0 + 0.55 * wag, 0.55 * side * wag, 0.10 * wag)
		"fly":  # Turns on its open tail.
			a.usual(what, t)
			a.tilt("body", Vector3(0.20, 0, 0))
			a.tilt("head", Vector3(-0.15, 0, 0))
			a.tilt("wing_l", Vector3(-0.15, 0, 0))
			a.tilt("wing_r", Vector3(-0.15, 0, 0))
			_fan(a, 1.5, 0.22 * sin(a.clock * 3.1), -0.15)
		"sleep":
			a.usual(what, t)
			a.slide("body", Vector3(0, -0.008, 0))
			a.swell("body", Vector3(1.08, 1.0, 1.05))
			_fan(a, 0.55, 0.0, -0.30)
		"go", "run":
			a.usual(what, t)
			_fan(a, 0.75, 0.16 * _swish(a.clock, 0.5), 0.12)
		"wary":
			a.usual(what, t)
			_fan(a, 0.6)
		_:  # It turns, and the tail goes the other way, and then it turns back.
			a.usual(what, t)
			var n := floorf(a.clock / 1.7)
			var busy := float(a.chance(n) > -0.35)
			var on := Animal.during(fposmod(a.clock / 1.7, 1.0), 0.0, 0.75, 0.12) * busy
			var side := _swish(a.clock, 0.34)
			a.tilt("body", Vector3(0, -0.10 * side * on, 0))
			_fan(a, 0.85 + (0.75 if KINDS[a.kind].get("small", false) else 0.40) * on, 0.36 * side * on, 0.10 * on)

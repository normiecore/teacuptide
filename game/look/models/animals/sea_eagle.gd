extends RefCounted
## The big fishing birds: a white-bellied sea eagle, grown and young, an osprey, and a brahminy kite. They perch upright, and
## soar on broad wings with the end feathers spread like fingers. The underside of the wings is what is mostly seen.

const KINDS := [
	{"id": "grown", "name": "Sea eagle", "head": "f2ede2", "front": "f2ede2", "back": "62646a", "wing": "6c6e73", "flight": "353338", "lining": "f0ebdf", "tail": "f2ede2", "root": "3d3c40", "bill": "84888b", "cere": "a7abb0", "hook": "3c3e47", "eye": "553a2a", "legs": "d8ceb4", "big": 1.0},
	{"id": "young", "name": "Young sea eagle", "head": "c8b698", "front": "87705c", "back": "5c4b40", "wing": "6b584b", "flight": "382d2a", "lining": "857060", "tail": "e2d5bd", "root": "e2d5bd", "bill": "6d6a6c", "cere": "9d9994", "hook": "3b383d", "eye": "4b3324", "legs": "cfc3a6", "big": 0.98},
	{"id": "osprey", "name": "Osprey", "head": "f2ede2", "front": "f2ede2", "back": "57453a", "wing": "5f4c40", "flight": "4a3d37", "lining": "eee6d6", "tail": "cbbca4", "root": "cbbca4", "bill": "34323a", "cere": "8f979c", "hook": "2a282f", "eye": "cfae52", "legs": "c3c8c4", "big": 0.80},
	{"id": "brahminy", "name": "Brahminy kite", "head": "f4efe4", "front": "f4efe4", "back": "755247", "wing": "7d5a4c", "flight": "755247", "lining": "704d42", "tail": "a07a5e", "root": "845a45", "bill": "bfbfae", "cere": "cbc28e", "hook": "83898a", "eye": "4b2c1f", "legs": "c4ad6c", "big": 0.68},
]
const ABOUT := {"size": 0.60, "coat": "feather", "speed": 1.9, "gait": "strut", "stride": 0.22, "flap": {"rate": 1.15, "high": 0.50, "low": 0.34, "glide": 0.84, "rhythm": 0.10}, "perch": true, "reach": 0.95}
const PLAIN := -2.51  ## Kit glow without the clay specks, which look like dirt on a white front.
const UNDER := -2.80  ## For the underside of the wings, which is always in shade and always what is seen.
const FOOT := 0.050  ## The drawing stands this far up, and act() sets it down.
const LEVEL := 1.06  ## From upright on a perch to level in the air.


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var c := {}
	for each: String in k:
		if k[each] is String and each != "id" and each != "name":
			c[each] = Color(k[each])
	var young: bool = k.id == "young"
	var osprey: bool = k.id == "osprey"
	var kite: bool = k.id == "brahminy"
	var slim := 0.88 if osprey or kite else 1.0
	var m := a.kit
	m.glow = PLAIN
	a.joint("body", Vector3(0, 0.200, -0.045))
	a.joint("head", Vector3(0, 0.468, 0.036), "body")
	a.share("body", "head", func(p: Vector3) -> float: return smoothstep(0.425, 0.510, p.y))
	# Deep in the chest, and white from the chin to the thighs in most of them.
	a.loft([Vector3(0, 0.180, -0.118), Vector3(0, 0.232, -0.066), Vector3(0, 0.322, -0.012), Vector3(0, 0.415, 0.024), Vector3(0, 0.485, 0.034), Vector3(0, 0.532, 0.030)],
			[Vector2(0.046, 0.038), Vector2(0.092 * slim, 0.080), Vector2(0.112 * slim, 0.096), Vector2(0.102 * slim, 0.086), Vector2(0.074, 0.068), Vector2(0.058, 0.052)],
			func(u: float, v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				m.glow = lerpf(UNDER, PLAIN, smoothstep(-0.6, 0.1, up))
				var f: Color = c.front
				var i := roundi(u * 14.0)
				var j := roundi(v * 18.0)
				var spot := float(i % 2) * float(j % 2)
				if young:  # Streaked and mottled, pale on the breast and dark below.
					f = f.lerp(c.head, 0.95 * spot * smoothstep(0.12, 0.3, v)).lerp(c.head, smoothstep(0.66, 0.90, v))
				if osprey:  # A freckled necklace.
					f = f.lerp(c.back, 0.75 * spot * smoothstep(0.365, 0.385, p.y) * smoothstep(0.455, 0.435, p.y))
				if kite:  # The white stops at the belly.
					f = f.lerp(c.back, smoothstep(0.300, 0.262, p.y))
				var top := 0.505 if young else (0.455 if not osprey else 0.520)
				var line := -0.05 if kite else 0.12
				return f.lerp(c.back, smoothstep(line - 0.12, line + 0.12, up) * smoothstep(top + 0.018, top - 0.018, p.y)), 14, 12)
	a.on("head")
	m.glow = Figure.FACE
	# A flat crown and a strong brow.
	a.loft([_h(0.534, 0.018), _h(0.548, 0.050), _h(0.549, 0.086), _h(0.538, 0.122)],
			[Vector2(0.054, 0.052), Vector3(0.0670, 0.054, 0.062), Vector3(0.0600, 0.049, 0.053), Vector3(0.0310, 0.028, 0.030)],
			func(u: float, _v: float, p: Vector3) -> Color:
				var up := Figure.up_of(u)
				var f: Color = c.head
				if young:
					f = f.lerp(c.back, 0.40 * smoothstep(0.35, 0.8, up) * smoothstep(0.11, 0.07, p.z)).lerp(c.back, 0.42 * smoothstep(0.45, 0.2, absf(up - 0.05)) * smoothstep(0.075, 0.055, p.z))
				if osprey:  # The dark line through the eye, that runs down the side of the neck, and a smudge on the crown.
					f = f.lerp(Color("46382f"), smoothstep(0.46, 0.30, absf(up - 0.34 - 3.2 * minf(p.z - 0.095, 0.0))) * smoothstep(0.134, 0.122, p.z))
				return f, 14, 9)
	if osprey:  # The mask: a broad dark band from the bill through the eye and down to the nape.
		for s: float in [-1.0, 1.0]:
			var line := [Vector3(0.0360, 0.5540, 0.1260), Vector3(0.0560, 0.5640, 0.1030), Vector3(0.0665, 0.5610, 0.0750), Vector3(0.0690, 0.5500, 0.0450), Vector3(0.0570, 0.5300, 0.0120)]
			a.sheet(1, 4, func(u: float, v: float) -> Vector3:
				var i := roundi(v * 4.0)
				var high: float = [0.0035, 0.0110, 0.0130, 0.0150, 0.0130][i]
				return Vector3(line[i].x * s, line[i].y + (u * 2.0 - 1.0) * high, line[i].z), Color("46382f"))
	if osprey:  # A short ragged crest at the nape.
		a.loft([_h(0.582, 0.045), _h(0.578, 0.010), _h(0.560, -0.028)], [Vector2(0.026, 0.010), Vector2(0.024, 0.014), Vector2(0.006, 0.006)],
				func(_u: float, v: float, _p: Vector3) -> Color: return Color(c.head).lerp(c.back, 0.75 * smoothstep(0.35, 0.9, v)), 7, 3)
	var b := 0.84 if kite else (0.88 if osprey else 1.0)
	a.loft([_h(0.543, 0.116), _h(0.545, 0.140), _h(0.535, 0.163), _h(0.507, 0.171)],
			[Vector3(0.0215, 0.0225, 0.014) * b * 1.13, Vector3(0.0175, 0.0200, 0.013) * b * 1.13, Vector3(0.0120, 0.0145, 0.012) * b * 1.13, Vector3(0.0022, 0.0030, 0.003)],
			func(_u: float, v: float, _p: Vector3) -> Color: return c.cere.lerp(c.bill, smoothstep(0.20, 0.34, v)).lerp(c.hook, smoothstep(0.55, 0.85, v)), 9, 8)
	a.loft([_h(0.529, 0.108), _h(0.523, 0.132), _h(0.520, 0.150)], [Vector2(0.0195, 0.0100) * b * 1.13, Vector2(0.0145, 0.0075) * b * 1.13, Vector2(0.0060, 0.0035)], c.bill.lerp(c.hook, 0.25), 7, 3)
	a.eyes(Vector3(0.0490, 0.5680, 0.0960), 0.0138 if not kite else 0.0150, c.eye, Vector3(0.80, 0.04, 0.60), 0.60 if osprey else 0.70)
	a.on("head")
	m.glow = PLAIN
	for s: float in [-1.0, 1.0]:
		Plumage.folded(a, s, [Vector3(0.070 * slim, 0.438, 0.006), Vector3(0.096 * slim, 0.345, -0.040), Vector3(0.062 * slim, 0.205, -0.118), Vector3(0.012, 0.086, -0.196)],
				[Vector2(0.034, 0.042), Vector2(0.040, 0.086), Vector2(0.044, 0.056), Vector2(0.010, 0.012)],
				func(u: float, v: float, _p: Vector3) -> Color:
					var f: Color = c.wing.lightened(0.07 * float(roundi(v * 11.0) % 2))
					if young or osprey:
						f = f.lerp(c.head, (0.80 if young else 0.22) * float(roundi(v * 11.0) % 2) * float(roundi(u * 7.0) % 2) * smoothstep(0.72, 0.60, v))
					return f.lerp(c.flight if not kite else Color("3a2925"), smoothstep(0.62, 0.74, v)), 7, 7)
		# Broad for an eagle, longer and narrower for an osprey.
		var deep := 1.0 if not osprey else 0.80
		var out := [[0.0, 0.105, -0.205], [0.22, 0.125, -0.230], [0.44, 0.150, -0.218], [0.62, 0.135, -0.190], [0.76, 0.100, -0.140], [0.82, 0.050, -0.085]]
		if osprey:
			out = [[0.0, 0.085, -0.150], [0.20, 0.110, -0.165], [0.46, 0.170, -0.120], [0.62, 0.140, -0.105], [0.76, 0.085, -0.090], [0.82, 0.040, -0.060]]
		if kite:
			out = [[0.0, 0.090, -0.190], [0.22, 0.115, -0.205], [0.46, 0.155, -0.180], [0.62, 0.130, -0.165], [0.76, 0.080, -0.130], [0.82, 0.030, -0.085]]
		var paint := func(along: float, across: float, top: bool) -> Color:
			var line := 0.50 if not osprey else 0.46
			var flight := smoothstep(line - 0.02, line + 0.02, across)
			if top:
				var f: Color = c.wing.lerp(c.flight, flight * (0.85 if not kite else 0.25))
				if young:
					f = f.lerp(c.head, 0.40 * (1.0 - flight) * float(roundi(along * 24.0) % 2))
				return f.lerp(c.flight if not kite else Color("3a2925"), smoothstep(0.62, 0.74, along))
			var low: Color = c.lining
			if young:
				low = low.lerp(c.front.lightened(0.2), 0.5 * float(roundi(along * 24.0) % 2)).lerp(c.flight, flight)
				return low.lerp(c.tail, smoothstep(0.50, 0.58, along) * smoothstep(0.80, 0.72, along) * smoothstep(0.24, 0.40, across))
			if osprey:  # A dark wrist, and bars across the feathers.
				low = low.lerp(Color("b5a48e"), flight * (0.35 + 0.65 * float(roundi(along * 24.0) % 2)))
				low = low.lerp(c.flight, 0.75 * smoothstep(0.92, 1.0, across) * smoothstep(0.7, 0.5, along))
				return low.lerp(c.flight, smoothstep(0.37, 0.42, along) * smoothstep(0.56, 0.50, along) * smoothstep(0.50, 0.40, across))
			if kite:
				return low.lerp(Color("b98458"), flight * 0.8).lerp(Color("cf9f70"), 0.7 * smoothstep(0.50, 0.60, along) * smoothstep(0.80, 0.72, along) * smoothstep(0.2, 0.4, across))
			return low.lerp(c.flight, maxf(flight, smoothstep(0.66, 0.74, along) * smoothstep(0.1, 0.3, across)))
		var at := Vector3(0.058 * slim, 0.424, -0.022)
		wing(a, s, at, 0.70, out, paint, 0.40, [0.0, 0.10, 0.20, 0.32, 0.42, 0.50, 0.58, 0.66, 0.76, 0.82], [0.0, 0.10, 0.42, 0.55, 1.0], 0.075)
		var ends: Color = Color("2f2a30") if not kite else Color("33272a")
		var n := 5 if osprey or kite else 6
		for i in n:  # The fingers.
			var w := i / float(n - 1)
			var from := Vector3(0.70 * lerpf(0.74, 0.66, w), 0.004 - 0.003 * i, lerpf(0.080, -0.125, w) * deep)
			var turned := lerpf(0.02, 0.86, w) + (0.16 if osprey else 0.0)
			var long: float = 0.70 * [0.225, 0.262, 0.262, 0.238, 0.205, 0.180][i] * (0.96 if osprey else 1.0)
			var d := Vector3(cos(turned), 0.10, -sin(turned))
			var across := Vector3(sin(turned), 0, cos(turned)) * (0.0225 if not osprey else 0.0185)
			a.sheet(2, 3, func(u: float, v: float) -> Vector3:
				var x := u * 2.0 - 1.0
				var p := from + d * long * v + Vector3(0, 0.02 * v * v - 0.003 * x * x, 0) + across * x * (1.0 - 0.80 * pow(v, 3.5))
				return Vector3(at.x + p.x, at.y + p.y, at.z + p.z) * Vector3(s, 1, 1),
				func(_u: float, v: float, _p: Vector3) -> Color:
					if osprey:
						return Color(c.lining).lerp(c.flight, 0.35).lerp(ends, 0.85 * maxf(float(roundi(v * 3.0) % 2), smoothstep(0.6, 0.8, v)))
					return (Color("8a5f49") if kite else ends).lerp(ends, smoothstep(0.10, 0.40, v)))
		_leg(a, s, Vector3(0.050 * slim, 0.190, -0.030), c, kite, osprey)
	a.on("body")
	# Fanned for the air. act() draws it in on a perch.
	var wedge := 1.15 if not osprey and not kite else (0.55 if kite else 0.15)
	Plumage.tail(a, Vector3(0, 0.205, -0.105), Vector3(0, 0.074 if not osprey else 0.064, -0.202), 0.075, 0.230 if not osprey else 0.165, func(_x: float, y: float, _p: Vector3) -> Color:
		if osprey:
			return Color(c.tail).lerp(c.back, 0.75 * float(roundi(y * 8.0) % 2))
		if young:
			return Color(c.tail).lerp(c.back, 0.75 * smoothstep(0.70, 0.90, y))
		if kite:
			return Color(c.root).lerp(Color("e8d3b4"), smoothstep(0.84, 1.0, y))
		return Color(c.root).lerp(c.tail, smoothstep(0.48, 0.58, y)), wedge, 6, 8)


## Places on the head, which is a little larger than life.
static func _h(y: float, z: float) -> Vector3:
	return Vector3(0, 0.532 + (y - 0.532) * 1.13, 0.034 + (z - 0.034) * 1.13)


## A wing with a top and an underside, on joints wing_l and tip_l or their twins. `out` is its outline in rows of [how far along,
## front edge, back edge], and `rows` and `cuts` are where the points go along it and from front to back: two close together
## make a crisp edge between colours. The colour gets (along, across, top). Also used by the gannet and the albatross.
static func wing(a: Animal, s: float, root: Vector3, span: float, out: Array, color: Callable, elbow: float, rows: Array, cuts: Array, thick := 0.08) -> void:
	var side := "l" if s < 0.0 else "r"
	var at := Vector3(root.x * s, root.y, root.z)
	a.joint("wing_" + side, at, "body")
	a.joint("tip_" + side, at + Vector3(s * span * elbow, 0, 0), "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(elbow - 0.09, elbow + 0.09, absf(p.x - at.x) / span))
	var n := cuts.size() - 1
	var edge := func(x: float) -> Vector2:
		var i := 0
		while i < out.size() - 2 and x > out[i + 1][0]:
			i += 1
		var p: Array = out[i]
		var q: Array = out[i + 1]
		var o: Array = out[i - 1] if i > 0 else [p[0] * 2.0 - q[0], p[1] * 2.0 - q[1], p[2] * 2.0 - q[2]]
		var r: Array = out[i + 2] if i + 2 < out.size() else [q[0] * 2.0 - p[0], q[1] * 2.0 - p[1], q[2] * 2.0 - p[2]]
		var w := inverse_lerp(p[0], q[0], x)
		var f := func(c: int) -> float: return cubic_interpolate_in_time(p[c], q[c], o[c], r[c], w, q[0] - p[0], o[0] - p[0], r[0] - p[0])
		return Vector2(f.call(1), f.call(2))
	var was := a.kit.glow
	# Round the section: 0 at the back edge, over the top to the front, and back underneath.
	a.kit.surf(n * 2, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n * 2.0)
		var across: float = cuts[n - i] if i <= n else cuts[i - n]
		var x: float = rows[roundi(v * (rows.size() - 1))]
		var e: Vector2 = edge.call(x)
		var chord := e.x - e.y
		var fat := chord * thick * 1.9 * sqrt(across) * (1.0 - across) * (1.0 if i <= n else -0.45)
		return at + Vector3(s * x * span, fat - 0.07 * chord * across * across + 0.010 * sin(x * PI) * span, e.x - chord * across),
		func(u: float, v: float, _p: Vector3) -> Color:
			var i := roundi(u * n * 2.0)
			a.kit.glow = was if i <= n else UNDER  # The underside stays readable, seen from below.
			return color.call(rows[roundi(v * (rows.size() - 1))], cuts[n - i] if i <= n else cuts[i - n], i < n))
	a.kit.glow = was


## Feathered to the knee and bare below it, with big feet.
static func _leg(a: Animal, s: float, hip: Vector3, c: Dictionary, kite: bool, osprey: bool) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(0.058 * s, FOOT + 0.012, -0.006)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	a.kit.tube([from + Vector3(0, -0.06, 0), to], [0.0135, 0.0125], c.legs, 6, 1)
	a.loft([from + Vector3(0, 0.035, 0.004), from + Vector3(0, -0.035, 0.012), from + Vector3(0, -0.092 if not osprey else -0.076, 0.010)], [Vector2(0.036, 0.042), Vector2(0.042, 0.048), Vector2(0.021, 0.022)], c.back if kite else c.front, 7, 3)
	for each: Vector2 in [Vector2(-0.55, 0.85), Vector2(0.0, 1.0), Vector2(0.55, 0.85), Vector2(0.0, -0.72)]:
		var toe := Vector3(each.x * 0.058, -0.003, each.y * 0.058)
		a.kit.tube([to, to + toe * 0.72 + Vector3(0, 0.002, 0), to + toe + Vector3(0, -0.007, 0)], [0.0125, 0.0095, 0.0030], func(_u: float, v: float, _p: Vector3) -> Color: return c.legs.lerp(Color("3a363c"), smoothstep(0.6, 0.9, v)), 4, 2)


## From upright to level, with the wings kept flat, the head up and the feet away under the tail. `fan` opens the tail.
static func _level(a: Animal, fan := 1.0, look := Vector2.ZERO) -> void:
	a.tilt("body", Vector3(LEVEL, 0, 0))
	face(a, LEVEL, look.y, 0.08 + look.x)
	for wing_: String in ["wing_l", "wing_r"]:
		a.tilt(wing_, Vector3(-LEVEL, 0, 0))
	a.swell("tail", Vector3(fan, 1, 1))
	for leg: String in ["leg_l", "leg_r"]:
		a.swell(leg, Vector3(0.72, 0.72, 0.72))
		a.tilt(leg, Vector3(0.42, 0, 0))
		a.slide(leg, Vector3(0, 0.030, 0.0))


## How it holds its wings when it isn't beating them: a shallow V for an eagle, bowed for an osprey, nearly flat for a kite.
static func _hold(a: Animal, glide: float) -> void:
	var id: String = KINDS[a.kind].id
	var up := 0.12 if id in ["grown", "young"] else (0.10 if id == "osprey" else 0.02)
	var end := 0.05 if id in ["grown", "young"] else (-0.30 if id == "osprey" else -0.10)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var stir := 0.02 * sin(a.clock * 1.3 + s)  # Feeling the air.
		a.tilt("wing_" + side, Vector3(0, 0, s * (up * glide + stir)))
		a.tilt("tip_" + side, Vector3(0, 0, s * (end * glide + stir)))


static func _soar(a: Animal, look := Vector2.ZERO) -> void:
	a.flap(1.0, 0.5, 0.3, 1.0)
	for leg: String in ["leg_l", "leg_r"]:
		a.tilt(leg, Vector3(1.25, 0, 0))
	_level(a, 1.0, look)
	_hold(a, 1.0)


static func act(a: Animal, what: String, t: float) -> void:
	var big := float(KINDS[a.kind].big) * 1.07
	a.swell("all", Vector3.ONE * big)
	a.slide("all", Vector3(0, -FOOT * big, 0))
	var aloft := a.pace > 0.35  # The same act is asked of it on the wing and on a perch.
	match what:
		"soar":  # The habit on the wing, whatever its pace: for pictures.
			_circle(a, t)
		"habit":
			if aloft:
				_circle(a, t)
				return
			# On a perch: leans out, wings half lifted, and studies the water below it.
			var k := smoothstep(0.0, 0.8, t)
			_perched(a)
			a.breathe()
			a.tilt("body", Vector3(0.30 * k, 0, 0))
			a.tilt("head", Vector3(0.10 * k, 0, 0))
			a.glance("head", 0.75 * k, 1.9, 0.16)
			a.tilt("tail", Vector3(-0.20 * k, 0, 0.05 * sin(t * 2.0) * k))
			for s: float in [-1.0, 1.0]:
				a.tilt("folded_" + ("l" if s < 0.0 else "r"), Vector3(0.10, 0, s * 0.16) * k)
		"gentle":
			if aloft:  # Tips its wings one way and then the other, and looks down at you.
				var k := Animal.during(t, 0.0, 3.6, 0.6)
				_soar(a, Vector2(0.30, 0.6 * towards(a)) * k)
				a.tilt("all", Vector3(0, 0, 0.42 * sin(t * TAU / 1.8) * k))
				a.tilt("tail", Vector3(0, 0.12 * sin(t * TAU / 1.8 - 0.6) * k, 0))
				return
			# On a perch: shakes out every feather, settles, and looks at you with its head on one side.
			_perched(a)
			var puff := Animal.during(t, 0.1, 1.7, 0.4)
			a.swell("body", Vector3(1.0 + 0.10 * puff, 1.0 + 0.01 * puff, 1.0 + 0.10 * puff))
			a.tilt("body", Vector3(0, 0.05 * sin(t * 26.0) * puff, 0))
			var see := Animal.during(t, 1.4, 3.8, 0.5)
			a.watch("head", 0.8 * see)
			a.tilt("head", Vector3(0, 0, 0.30 * see))
		"fly":
			a.usual(what, t)
			_level(a, 0.85, about(a, 0.40, 2.8, 0.12))
			var beat := fposmod(a.clock * 0.10 + float(hash(a.id) % 7) * 0.1, 1.0)
			_hold(a, Animal.during(beat, 0.0, 0.84, 0.06))
		"sleep":
			_perched(a)
			a.usual(what, t)
			a.tilt("head", Vector3(-0.10, 0, 0))
		_:
			_perched(a)
			a.usual(what, t)


## Points the head by the horizon, when what it hangs from is pitched forward by `lean`.
static func face(a: Animal, lean: float, yaw: float, pitch: float) -> void:
	a.tilt("head", (Basis(Vector3.RIGHT, -lean) * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).get_euler())


## Looks one way, waits, then another, like Animal.glance: a nod and a turn, for face().
static func about(a: Animal, much: float, every: float, nod: float) -> Vector2:
	var beat := a.clock / every
	var n := floorf(beat)
	return Vector2(a.chance(n) * nod, a.chance(n + 0.5) * much).lerp(Vector2(a.chance(n + 1.0) * nod, a.chance(n + 1.5) * much), smoothstep(0.0, 0.14, beat - n))


## The turn towards whatever it is looking at.
static func towards(a: Animal, most := 1.1) -> float:
	return 0.0 if a.near == Vector3.INF else clampf(atan2(a.near.x, a.near.z), -most, most)


static func _perched(a: Animal) -> void:
	a.open_wings(0.0)
	a.swell("tail", Vector3(0.52, 1, 1))


## Round and round in no hurry, leaning into it, with its head down and its tail doing the steering.
static func _circle(a: Animal, t: float) -> void:
	var k := smoothstep(0.0, 1.2, t)
	_soar(a, (Vector2(0.55, 0) + about(a, 0.50, 2.3, 0.14)) * k)
	a.tilt("all", Vector3(0, 0, (0.30 + 0.05 * sin(t * 0.8)) * k))
	a.tilt("tail", Vector3(0, 0.26 * sin(t * 1.5) * k, 0))

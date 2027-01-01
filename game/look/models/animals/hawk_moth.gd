extends RefCounted
## Moths of the night garden: three hawk moths, all chest and speed, and two great slow silk moths. The wings always show. Each is
## one sheet, drawn like a fan: lines run from the root out to the edge, and rings run across them where the colours change.

## "half" is half its width. "silk" moths have broad wings, feathery feelers and no tongue at all.
const KINDS := [
	{"id": "convolvulus", "name": "Convolvulus hawk moth", "half": 0.086, "silk": false, "chest": "77736f", "tail": "86827d", "belly": "bab4aa", "head": "807c78", "feeler": "a39d94", "eye": "3a2c2c"},
	{"id": "vine", "name": "Vine hawk moth", "half": 0.076, "silk": false, "chest": "86795a", "tail": "86795a", "belly": "b9a98c", "head": "8f895c", "feeler": "ebe0d4", "eye": "3b322c"},
	{"id": "bee", "whole": 0.74, "name": "Bee hawk moth", "half": 0.064, "silk": false, "chest": "7c8159", "tail": "b9a062", "belly": "d3c08a", "head": "80855c", "feeler": "38333a", "eye": "3a2c2c"},
	{"id": "gum", "name": "Emperor gum moth", "half": 0.086, "silk": true, "chest": "a08a78", "tail": "b5a08e", "belly": "c2b09e", "head": "9b8473", "feeler": "8a6a55", "eye": "352a2a"},
	{"id": "hercules", "name": "Hercules moth", "whole": 1.28, "half": 0.102, "silk": true, "chest": "77594a", "tail": "95806c", "belly": "aa9680", "head": "735546", "feeler": "6b5041", "eye": "2e2526"},
]
const ABOUT := {"size": 0.18, "coat": "fur", "speed": 1.1, "gait": "walk", "only_flies": true, "hidden": ["tongue"], "reach": 0.3}

const DARK := Color("38313a")
const WHITE := Color("ece5d8")
const PINK := Color("bb7c89")
const OLIVE := Color("85815f")
const MATT := -1.9  ## Set kit.glow to this for wings and fur. With a full shine the sky in them hides the pattern.

## Wing outlines in half-spans, (out, forward): from the front corner round to the back one. "root" is where front and back start.
const SHAPES := {
	"convolvulus": {"fore": [Vector2(1.0, 0.20), Vector2(0.87, 0.03), Vector2(0.69, -0.13), Vector2(0.48, -0.24), Vector2(0.10, -0.17)],
			"hind": [Vector2(0.52, -0.06), Vector2(0.57, -0.20), Vector2(0.45, -0.37), Vector2(0.27, -0.42), Vector2(0.08, -0.32)], "bow": 0.10},
	"vine": {"fore": [Vector2(1.0, 0.18), Vector2(0.88, 0.00), Vector2(0.69, -0.15), Vector2(0.47, -0.25), Vector2(0.10, -0.17)],
			"hind": [Vector2(0.52, -0.06), Vector2(0.57, -0.20), Vector2(0.44, -0.37), Vector2(0.27, -0.42), Vector2(0.08, -0.32)], "bow": 0.10},
	"bee": {"fore": [Vector2(1.0, 0.12), Vector2(0.90, -0.03), Vector2(0.70, -0.12), Vector2(0.48, -0.20), Vector2(0.10, -0.14)],
			"hind": [Vector2(0.45, -0.07), Vector2(0.48, -0.19), Vector2(0.37, -0.31), Vector2(0.24, -0.34), Vector2(0.08, -0.25)], "bow": 0.08},
	"gum": {"fore": [Vector2(1.0, 0.40), Vector2(0.94, 0.16), Vector2(0.83, -0.08), Vector2(0.64, -0.22), Vector2(0.08, -0.20)],
			"hind": [Vector2(0.62, -0.06), Vector2(0.72, -0.30), Vector2(0.60, -0.56), Vector2(0.36, -0.68), Vector2(0.06, -0.46)], "bow": 0.13},
	"hercules": {"fore": [Vector2(1.0, 0.40), Vector2(0.91, 0.20), Vector2(0.80, 0.00), Vector2(0.62, -0.16), Vector2(0.08, -0.18)],
			"hind": [Vector2(0.60, -0.06), Vector2(0.64, -0.30), Vector2(0.55, -0.56), Vector2(0.30, -0.56), Vector2(0.06, -0.40)], "bow": 0.13},
}
## Where the rings are, from root to edge, on the front wing and on the back one.
const RINGS := {
	"convolvulus": [[0.0, 0.26, 0.40, 0.46, 0.62, 0.68, 0.84, 0.90, 1.0], [0.0, 0.30, 0.40, 0.56, 0.64, 0.84, 1.0]],
	"vine": [[0.0, 0.30, 0.52, 0.58, 0.64, 0.80, 0.85, 1.0], [0.0, 0.34, 0.48, 0.60, 0.92, 1.0]],
	"bee": [[0.0, 0.16, 0.24, 0.60, 0.78, 0.86, 1.0], [0.0, 0.22, 0.32, 0.86, 0.93, 1.0]],
	"gum": [[0.0, 0.20, 0.26, 0.31, 0.70, 0.76, 0.81, 0.93, 1.0], [0.0, 0.25, 0.68, 0.74, 0.79, 0.92, 1.0]],
	"hercules": [[0.0, 0.26, 0.31, 0.36, 0.72, 0.76, 0.81, 0.92, 1.0], [0.0, 0.22, 0.27, 0.32, 0.72, 0.77, 0.82, 1.0]],
}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var h: float = k.half
	var silk: bool = k.silk
	var y := 0.21 * h
	var m := a.kit
	m.stuff = "skin"
	a.joint("body", Vector3(0, y, 0))
	for s: float in [-1.0, 1.0]:
		_wing(a, s, id, h, y + (0.045 if silk else 0.050) * h)
	m.glow = MATT
	a.joint("tail", Vector3(0, y, -0.06 * h), "body")
	a.share("body", "tail", func(p: Vector3) -> float: return smoothstep(0.02 * h, -0.20 * h, p.z))
	# Chest and abdomen in one piece. A hawk moth is nearly all chest and tapers like a dart. A silk moth is a small bolster.
	var path := [Vector3(0, y - 0.03 * h, -0.70 * h), Vector3(0, y - 0.015 * h, -0.46 * h), Vector3(0, y, -0.20 * h), Vector3(0, y + 0.012 * h, 0.06 * h), Vector3(0, y + 0.005 * h, 0.24 * h)]
	var sizes := [0.022 * h, 0.082 * h, 0.108 * h, 0.128 * h, 0.082 * h]
	if silk:
		path = [Vector3(0, y - 0.02 * h, -0.42 * h), Vector3(0, y - 0.01 * h, -0.28 * h), Vector3(0, y, -0.12 * h), Vector3(0, y + 0.01 * h, 0.06 * h), Vector3(0, y, 0.19 * h)]
		sizes = [0.050 * h, 0.088 * h, 0.085 * h, 0.112 * h, 0.080 * h]
	elif id == "bee":
		path[0] = Vector3(0, y - 0.02 * h, -0.62 * h)
		sizes = [0.070 * h, 0.128 * h, 0.128 * h, 0.142 * h, 0.095 * h]
	a.loft(path, sizes, _coat.bind(k), 10, 17 if id == "convolvulus" else 11)
	if id == "bee":  # A black brush for a tail, which opens as it steers.
		a.on("tail")
		a.sheet(6, 1, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			return Vector3(x * lerpf(0.055, 0.150, v), 0.19 + 0.02 * (1.0 - x * x), -0.62 - v * (0.17 - 0.05 * x * x)) * h, DARK)
	_head(a, k, h, y, silk)
	a.joint("legs", Vector3(0, y - 0.05 * h, 0.06 * h), "body")
	var shin := Color("d8cfc2") if id == "vine" else Color(k.chest).darkened(0.30)
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var z := (0.17 - 0.09 * j) * h
			var out := (0.20 + 0.03 * j) * h
			m.tube([Vector3(s * 0.05 * h, y - 0.05 * h, z), Vector3(s * out * 0.8, y * 0.62, z + (0.09 - 0.10 * j) * h), Vector3(s * out, 0.0007, z + (0.17 - 0.18 * j) * h)],
					[0.019 * h, 0.014 * h, 0.008 * h], shin, 3, 2)


static func _head(a: Animal, k: Dictionary, h: float, y: float, silk: bool) -> void:
	var m := a.kit
	var z := (0.24 if silk else 0.30) * h
	a.joint("head", Vector3(0, y, z - 0.04 * h), "body")
	m.glow = Figure.FACE
	var fur := Color(k.head)
	m.ball(Vector3(0, y - 0.004 * h, z + 0.03 * h), Vector3(0.078, 0.076, 0.082) * h, func(_u: float, v: float, _p: Vector3) -> Color: return fur.lerp(Color(k.belly), smoothstep(0.55, 0.8, v)), 8, 5)
	var size := 0.036 if silk else 0.046
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * 0.062, 0.21 + 0.004, z / h + 0.052) * h
		m.ball(e, size * h, Color(k.eye), 7, 4)
		m.ball(e + Vector3(s * 0.55, 0.62, 0.55) * size * h, size * 0.27 * h, Figure.GLINT, 4, 2)
	a.joint("feelers", Vector3(0, y + 0.05 * h, z + 0.05 * h), "head")
	var root := Vector3(0.035, 0.265, z / h + 0.045) * h
	for s: float in [-1.0, 1.0]:
		var at := Vector3(root.x * s, root.y, root.z)
		if silk:  # Feathers, for catching a scent a long way off.
			var long := 0.30 * h
			var to := Vector3(0.72 * s, 0.28, 0.64).normalized()
			var side := to.cross(Vector3.UP).normalized()
			a.sheet(2, 7, func(u: float, v: float) -> Vector3:
				var x := u * 2.0 - 1.0
				var w := 0.066 * h * sin(PI * lerpf(0.10, 0.96, v)) * (1.0 if roundi(v * 7.0) % 2 == 0 else 0.72)
				return at + to * long * (v + 0.10 * absf(x)) + side * x * w + Vector3(0, 0.05 * h * sin(v * PI) - 0.020 * h * absf(x), 0), Color(k.feeler))
		else:
			m.tube([at, at + Vector3(s * 0.16, 0.10, 0.15) * h, at + Vector3(s * 0.34, 0.13, 0.22) * h, at + Vector3(s * 0.40, 0.12, 0.21) * h], [0.010 * h, 0.014 * h, 0.017 * h, 0.004 * h], Color(k.feeler), 3, 4)
	m.glow = 0.0
	if not silk:  # Longer than its body, and rolled up like a watch spring when it isn't needed.
		var from := Vector3(0, y - 0.045 * h, z + 0.085 * h)
		a.joint("tongue", from, "head")
		m.tube([from, from + Vector3(0, -0.01, 0.20) * h, from + Vector3(0, -0.11, 0.46) * h, from + Vector3(0, -0.36, 0.66) * h], [0.011 * h, 0.010 * h, 0.009 * h, 0.007 * h], Color("6a4c42"), 4, 6)
	else:
		a.joint("tongue", Vector3(0, y, z), "head")


## One side's wings: the front one on wing_l or wing_r and the back one on tip_l or tip_r.
static func _wing(a: Animal, s: float, id: String, h: float, y: float) -> void:
	var shape: Dictionary = SHAPES[id]
	var side := "l" if s < 0.0 else "r"
	var m := a.kit
	m.glow = MATT
	a.joint("wing_" + side, Vector3(s * 0.07 * h, y, 0.09 * h), "body")
	a.joint("tip_" + side, Vector3(s * 0.07 * h, y, -0.02 * h), "wing_" + side)
	for hind: bool in [true, false]:
		a.on(("tip_" if hind else "wing_") + side)
		var rings: Array = RINGS[id][1 if hind else 0]
		var edge: Array = shape["hind" if hind else "fore"]
		var root := Vector2(0.03, -0.04 if hind else 0.13)
		var lines := 8 if hind else 10
		var low := 0.020 * h if hind else 0.0
		var place := func(across: float, r: float) -> Vector3:
			var to := _edge(edge, across)
			var p := root + (to - root) * r
			p.y += float(shape.bow) * sin(PI * r) * pow(1.0 - across, 4.0) * (0.3 if hind else 1.0)
			return Vector3(s * p.x * h, y - low + 0.035 * h * sin(PI * minf(r, 1.0) * 0.8) - 0.020 * h * r * r, p.y * h)
		a.sheet(lines, rings.size() - 1, func(u: float, v: float) -> Vector3: return place.call(u, rings[roundi(v * (rings.size() - 1))]),
				func(u: float, v: float, _p: Vector3) -> Color: return _paint(id, hind, roundi(v * (rings.size() - 1)), roundi(u * lines), lines))
		match id:
			"gum":  # An eye on every wing. Those on the back pair are blue inside black.
				var c: Vector3 = place.call(0.42 if hind else 0.30, 0.50 if hind else 0.52)
				var big := 0.094 if hind else 0.072
				var coats: Array = [DARK, Color("c08a50"), Color("6f86a8")] if hind else [Color("7e4a3e"), Color("b98a50"), Color("cc9aa0")]
				for i in (3 if hind else 2):
					m.ball(c + Vector3(0, 0.0035 * h * i, 0), Vector3(1, 0.10, 1) * big * (1.0 - 0.27 * i) * h, coats[i], 9, 2)
				m.ball(c + Vector3(0, 0.012 * h, 0), Vector3(0.017, 0.008, 0.017) * h, WHITE, 5, 2)
			"hercules":  # A clear three-cornered window in every wing, with a dark frame.
				var c: Vector3 = place.call(0.42 if hind else 0.32, 0.53 if hind else 0.54)
				var way := Vector3(c.x - s * 0.04 * h, 0, c.z - (root.y + 0.04) * h).normalized()
				for i in 2:
					var big := (0.120 if hind else 0.135) * (1.0 - 0.36 * i) * h
					a.sheet(3, 2, func(u: float, v: float) -> Vector3:
						var across := (u * 2.0 - 1.0) * v
						return c + Vector3(0, (0.012 + 0.007 * i) * h, 0) + way * big * (v * 1.5 - 0.95) + way.cross(Vector3.UP) * across * big * 0.80,
						Color("5a3b2c") if i == 0 else Color("dcdcd2"))
	if id == "hercules":  # A long tail on each back wing.
		a.on("tip_" + side)
		a.sheet(4, 7, func(u: float, v: float) -> Vector3:
			var c := Vector2(0.43, -0.50).lerp(Vector2(0.52, -1.20), v) + Vector2(-0.03 * sin(v * PI), 0)
			var w := lerpf(0.130, 0.040, smoothstep(0.0, 0.42, v)) + 0.030 * sin(PI * smoothstep(0.5, 1.0, v)) - 0.030 * smoothstep(0.90, 1.0, v)
			var x := u * 2.0 - 1.0
			return Vector3(s * (c.x + x * w) * h, y - 0.030 * h + 0.012 * h * (1.0 - x * x), c.y * h),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("7a604d").lerp(Color("543d32"), 0.7 * smoothstep(0.45, 0.8, v)).lerp(Color("a8927a"), 0.5 * smoothstep(0.8, 0.0, absf(u * 2.0 - 1.0)) * smoothstep(0.7, 0.3, v)))
	m.glow = 0.0


static func _edge(list: Array, across: float) -> Vector2:
	var x := across * (list.size() - 1)
	var i := mini(int(x), list.size() - 2)
	var p: Vector2 = list[i]
	var q: Vector2 = list[i + 1]
	return p.cubic_interpolate(q, list[i - 1] if i > 0 else p * 2.0 - q, list[i + 2] if i + 2 < list.size() else q * 2.0 - p, x - i)


## The colour of a wing where ring j meets line i, which is 0 along the front of the wing.
static func _paint(id: String, hind: bool, j: int, i: int, lines: int) -> Color:
	var across := i / float(lines)
	match id:
		"convolvulus":  # Bark: grey, with dark dashes along it and crooked bands across.
			var grey := Color("8f8a84")
			if hind:
				return grey.lightened(0.10).lerp(DARK, 0.62) if j in [2, 4] else grey.lightened(0.12)
			var c := grey.lerp(Color("aaa49b"), 0.8 if j in [3, 6] else 0.0)
			if j in [2, 5]:
				c = c.lerp(DARK, 0.55 if i % 2 == 0 else 0.25)
			if i in [3, 5] and j in [3, 4, 5, 6]:
				c = c.lerp(DARK, 0.70)
			return c.darkened(0.25) if j == 8 and i % 2 == 0 else c
		"vine":
			if hind:
				return DARK.lerp(PINK, 0.15) if j <= 2 else (WHITE.lerp(PINK, 0.5) if j == 5 else PINK)
			if i == 0 or j >= 6 or j == 3:
				return OLIVE.lerp(WHITE, 0.75)
			return OLIVE.darkened(0.10) if j == 5 else OLIVE
		"bee":  # Clear as a window, with the dark veins and the dark tip that hold it.
			var glass := Color("cdd3cc")
			if j <= 1:
				return Color("8a8f55") if j == 0 else Color("6b5a44")
			if i == 0 or j == (5 if hind else 6) or (not hind and j >= 5 and i < 6):
				return Color("5a4238")
			return glass.darkened(0.30) if i % 2 == 0 else glass
		"gum":
			var fawn := Color("b19c88")
			if hind:
				return Color("c2a99a") if j < 3 else (Color("7f6257") if j == 3 else (Color("d8cab8") if j == 4 else fawn))
			if i == 0:
				return Color("9a8f8a")
			return Color("7f6257") if j in [2, 6] else (Color("d8cab8") if j in [3, 5] else (fawn.darkened(0.06) if j < 2 else fawn))
		"hercules":
			var brown := Color("7f654e")
			if hind:
				return WHITE.darkened(0.05) if j in [2, 5] else (Color("5c4335") if j in [1, 6] else (Color("917860") if j == 7 else brown))
			if i == 0:
				return Color("a08a72")
			return WHITE.darkened(0.05) if j in [2, 5] else (Color("5c4335") if j in [1, 6] else (Color("917860") if j >= 7 else brown))
	return DARK


## The colour of the chest and abdomen. v is 0 at the tip of the tail and 1 behind the head.
static func _coat(u: float, v: float, _p: Vector3, k: Dictionary) -> Color:
	var up := Figure.up_of(u)
	var c := Color(k.tail).lerp(Color(k.chest), smoothstep(0.54, 0.62, v)).lerp(Color(k.belly), smoothstep(-0.2, -0.75, up))
	var row := roundi(v * (23.0 if k.id == "convolvulus" else 17.0))
	var tail := v < 0.56
	match String(k.id):
		"convolvulus":  # Pink and black bars down both sides, and a grey line between them.
			if tail and row > 1:
				if up < 0.90 and up > -0.5:
					c = Color("c08d92") if row % 3 != 0 else DARK
			elif not tail and up > 0.2:
				c = c.lerp(DARK, 0.45 * smoothstep(0.75, 0.55, absf(up)))
		"vine":
			if up > 0.95:
				c = OLIVE.lerp(WHITE, 0.55) if tail else OLIVE.lerp(WHITE, 0.25)
			elif up < 0.45 and up > -0.6:
				c = PINK
		"bee":
			if row in [7, 8]:
				c = DARK
			elif row in [5, 6] and up > 0.5:
				c = c.lerp(Color("8a5a3a"), 0.7)
			elif row <= 2:
				c = DARK
		"hercules":
			if tail:
				c = c.darkened(0.14 * (row % 2))
			elif row == 11:
				c = WHITE.darkened(0.08)
		"gum":
			if tail:
				c = c.darkened(0.12 * (row % 2))
			elif row == 15 or row == 14:
				c = Color("d8c3b2")
	return c


## How the wings are held. `up` lifts them, 0 is flat and 1.4 is shut over its back. `back` folds a hawk moth's along its body, 0 to 1.
static func _hold(a: Animal, up: float, back := 0.0, late := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("wing_" + side, Vector3(0, s * 1.04 * back, s * up))
		a.tilt("tip_" + side, Vector3(0, -s * 0.42 * back, s * late))


static func _silk(a: Animal) -> bool:
	return KINDS[a.kind].silk


## At rest: hawk moths fold themselves into an arrowhead, silk moths lie open.
static func _settled(a: Animal, open := 0.0) -> void:
	if _silk(a):
		_hold(a, 0.06 + open)
	else:
		_hold(a, -0.16 + open, 1.0)
	a.tilt("feelers", Vector3(0.10 if _silk(a) else 0.25, 0, 0))


## In the air. Hawk moths hover, wings too quick to see. Silk moths row about like slow kites.
static func _air(a: Animal, k := 1.0) -> void:
	var c := a.clock
	var silk := _silk(a)
	var turns := c * (3.4 if silk else 13.7) * TAU
	var up := (0.26 + 0.78 * sin(turns)) if silk else (0.18 + 0.80 * sin(turns))
	var back := 0.0 if silk else 0.10 + 0.10 * cos(turns)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("wing_" + side, Vector3(0, s * back, s * up) * k)
		a.tilt("tip_" + side, Vector3(0, 0, s * (0.16 if silk else 0.12) * cos(turns)) * k)
	a.tilt("body", Vector3(-0.20 if silk else -0.30, 0, 0.05 * sin(c * 2.3)) * k)
	if silk:
		a.slide("all", Vector3(0.010 * sin(c * 2.1), -0.010 * sin(turns - 0.5) + 0.010 * sin(c * 3.1), 0) * k)
	else:
		a.slide("all", Vector3(0.007 * sin(c * 1.9), 0.004 * sin(c * 4.7), 0) * k)
	a.tilt("legs", Vector3(0.30 * k, 0, 0))
	a.swell("legs", Vector3.ONE * lerpf(1.0, 0.55, k))


static func act(a: Animal, what: String, t: float) -> void:
	a.swell("all", Vector3.ONE * float(KINDS[a.kind].get("whole", 1.0)))  # How big it is beside the other kinds.
	match what:
		"fly", "go", "run":
			_air(a)
			a.tilt("tail", Vector3(0.10, 0.06 * sin(a.clock * 2.2), 0))
		"habit":
			if _silk(a):  # Nothing to eat with, so it shows its wings: slowly up, and slowly down again.
				var k := 0.5 - 0.5 * cos(t * TAU / 4.0)
				_hold(a, lerpf(0.04, 0.95, smoothstep(0.15, 0.85, k)), 0.0, -0.10 * sin(t * TAU / 4.0))
				a.tilt("feelers", Vector3(0.12 * sin(t * 1.7), 0, 0))
			else:  # Hangs in the air before a flower, tongue out, backs off a little and goes to the next.
				_air(a)
				a.slide("all", Vector3(0, 0.45 * float(KINDS[a.kind].half), 0) * smoothstep(0.0, 0.5, t))
				var step := t / 2.4
				var n := floorf(step)
				var f := step - n
				var side := lerpf(a.chance(n), a.chance(n + 1.0), smoothstep(0.78, 1.0, f))
				var away := smoothstep(0.70, 0.82, f) * smoothstep(1.0, 0.92, f)
				a.slide("all", Vector3(0.035 * side, 0.010 * a.chance(n + 7.0), -0.028 * away))
				a.tilt("all", Vector3(0, -0.22 * side, 0))
				a.show_part("tongue", lerpf(1.0, 0.75, away))
				a.tilt("tongue", Vector3(0.06 * sin(t * 6.0) + 0.10, 0, 0))
				a.tilt("tail", Vector3(0.16 + 0.05 * sin(t * 3.0), 0, 0))
		"gentle":  # Settles, and shivers itself warm before it goes on.
			var air := smoothstep(1.0, 0.45, t)
			var warm := Animal.during(t, 1.1, 3.5, 0.4)
			if air > 0.0:
				_air(a, air)
				a.slide("all", Vector3(0, 0.05, 0) * air)
				if not _silk(a):
					_hold(a, -0.16 * (1.0 - air), 1.0 - air)
				else:
					_hold(a, 0.06 * (1.0 - air))
			else:
				_settled(a, 0.22 * warm + 0.085 * warm * sin(t * 71.0))
			a.tilt("body", Vector3(-0.06 * warm, 0, 0))
			a.watch("head", 0.3 * warm, 0.4)
		"sleep":
			_settled(a)
			a.breathe("body", 0.012, 0.2)
			a.tilt("feelers", Vector3(0.45, 0, 0))
			a.tilt("head", Vector3(0.16, 0, 0))
		"wary":
			_settled(a)
			a.tilt("feelers", Vector3(-0.35, 0, 0))
		_:
			_settled(a, 0.03 * a.chance(floorf(a.clock * 0.6)))
			a.breathe("tail", 0.02, 0.5)
			a.tilt("feelers", Vector3(0.10 * a.chance(floorf(a.clock * 1.3)), 0.08 * a.chance(floorf(a.clock * 0.9)), 0))
			a.tilt("head", Vector3(0, 0.12 * a.chance(floorf(a.clock * 0.5)), 0))

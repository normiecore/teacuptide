extends RefCounted
## Waders from the far north, here for the summer. The turnstone is thick-set, with a short wedge of a bill and orange legs. The
## stint and the sanderling are neat little sandpipers. The far eastern curlew is several times their size, and a third of it is bill.

const KINDS := [
	{"id": "turnstone", "name": "Ruddy turnstone", "shape": "stout", "big": 1.0, "back": "8d6350", "dark": "2a252b", "bill": "2b2730", "legs": "b07a5c", "tip": "2a252b"},
	{"id": "stint", "name": "Red-necked stint", "shape": "neat", "big": 0.70, "back": "82756a", "dark": "463d39", "bill": "2b2730", "legs": "332e36", "tip": "3c3535"},
	{"id": "sanderling", "name": "Sanderling", "shape": "neat", "big": 0.93, "back": "a8abad", "dark": "7d8184", "bill": "2b2730", "legs": "2b2730", "tip": "38353c"},
	{"id": "curlew", "name": "Far eastern curlew", "shape": "curlew", "big": 1.14, "back": "98887a", "dark": "4d423b", "bill": "4a3c3a", "legs": "8c959b", "tip": "4b3e37"},
]
const ABOUT := {"size": 0.24, "coat": "feather", "speed": 0.55, "gait": "strut", "stride": 0.085, "flap": {"rate": 5.5, "high": 0.62, "low": 0.55, "glide": 0.22}, "hidden": ["shell"], "reach": 0.6}
const WHITE := Color("f4efe4")
const RUFOUS := Color("9f6f58")
const CALM := -2.51  ## For kit.glow: without the clay specks, which look like dirt on white.

## Points are (y, z) and sizes (side, up). `neck` and `nape` are where it bends. `stoop` is body, neck and head, bill to the sand.
const SHAPES := {
	"stout": {
		"body": [[0.093, -0.088, 0.013, 0.011], [0.088, -0.050, 0.033, 0.029], [0.089, -0.004, 0.0420, 0.0385], [0.101, 0.034, 0.0375, 0.0375], [0.121, 0.055, 0.0275, 0.0285], [0.138, 0.062, 0.0225, 0.0230]],
		"head": [[0.142, 0.054, 0.0215, 0.0215], [0.1475, 0.070, 0.0245, 0.0235], [0.1435, 0.090, 0.0125, 0.0115]],
		"bill": [[0.1425, 0.090, 0.0068, 0.0072], [0.1415, 0.106, 0.0044, 0.0046], [0.1435, 0.124, 0.0014, 0.0014]],
		"eye": [0.0186, 0.1515, 0.0790, 0.0066], "neck": [0.106, 0.036], "nape": [0.134, 0.058], "hip": [0.018, 0.074, -0.004], "foot": 0.004, "leg": 0.0050, "toe": 0.027,
		"wing": [[0.032, 0.112, 0.034, 0.009, 0.015], [0.0400, 0.099, 0.002, 0.011, 0.0270], [0.0310, 0.094, -0.052, 0.009, 0.0205], [0.0150, 0.0945, -0.096, 0.005, 0.0095], [0.0050, 0.096, -0.132, 0.0015, 0.002]],
		"span": 0.225, "chord": 0.070, "tail": [0.093, -0.072, 0.089, -0.122], "stoop": [0.75, 0.40, 0.0]},
	"neat": {
		"body": [[0.094, -0.086, 0.011, 0.010], [0.089, -0.048, 0.029, 0.026], [0.091, -0.002, 0.0365, 0.0345], [0.103, 0.032, 0.0320, 0.0325], [0.121, 0.050, 0.0230, 0.0245], [0.138, 0.056, 0.0200, 0.0205]],
		"head": [[0.143, 0.050, 0.0198, 0.0200], [0.1485, 0.066, 0.0228, 0.0224], [0.1450, 0.086, 0.0095, 0.0090]],
		"bill": [[0.1445, 0.086, 0.0045, 0.0048], [0.1435, 0.104, 0.0030, 0.0032], [0.1400, 0.124, 0.0015, 0.0015]],
		"eye": [0.0172, 0.1515, 0.0745, 0.0066], "neck": [0.106, 0.034], "nape": [0.134, 0.052], "hip": [0.016, 0.076, -0.004], "foot": 0.004, "leg": 0.0040, "toe": 0.023,
		"wing": [[0.028, 0.112, 0.032, 0.008, 0.013], [0.0345, 0.100, 0.002, 0.010, 0.0245], [0.0270, 0.095, -0.050, 0.008, 0.0190], [0.0130, 0.0955, -0.096, 0.005, 0.0090], [0.0040, 0.097, -0.140, 0.0015, 0.002]],
		"span": 0.215, "chord": 0.060, "tail": [0.094, -0.070, 0.091, -0.118], "stoop": [0.75, 0.40, 0.0]},
	"curlew": {
		"body": [[0.190, -0.148, 0.018, 0.016], [0.180, -0.090, 0.048, 0.043], [0.182, -0.018, 0.0600, 0.0560], [0.204, 0.040, 0.0480, 0.0500], [0.248, 0.072, 0.0265, 0.0285], [0.294, 0.086, 0.0205, 0.0215]],
		"head": [[0.303, 0.076, 0.0205, 0.0210], [0.3085, 0.096, 0.0250, 0.0232], [0.3030, 0.122, 0.0110, 0.0105]],
		"bill": [[0.3025, 0.121, 0.0070, 0.0074], [0.3000, 0.165, 0.0046, 0.0052], [0.2850, 0.210, 0.0036, 0.0040], [0.2560, 0.248, 0.0026, 0.0027]],
		"eye": [0.0190, 0.3130, 0.1060, 0.0070], "neck": [0.212, 0.048], "nape": [0.290, 0.084], "hip": [0.026, 0.156, -0.010], "foot": 0.000, "leg": 0.0066, "toe": 0.042,
		"wing": [[0.044, 0.216, 0.040, 0.011, 0.020], [0.0560, 0.198, -0.010, 0.014, 0.0390], [0.0440, 0.188, -0.090, 0.012, 0.0300], [0.0210, 0.187, -0.158, 0.007, 0.0140], [0.0060, 0.188, -0.212, 0.002, 0.003]],
		"span": 0.36, "chord": 0.112, "tail": [0.188, -0.128, 0.182, -0.205], "stoop": [0.70, 0.40, 0.0]},
}


static func _at(p: Array, g: float) -> Vector3:
	return Vector3(0, p[0], p[1]) * g


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var id: String = k.id
	var g: float = k.big
	var f: Dictionary = SHAPES[k.shape]
	var back := Color(k.back)
	var dark := Color(k.dark)
	var tip := Color(k.tip)
	var m := a.kit
	var points := func(list: Array) -> Array: return list.map(func(p: Array) -> Vector3: return _at(p, g))
	var sizes := func(list: Array) -> Array: return list.map(func(p: Array) -> Vector2: return Vector2(p[2], p[3]) * g)
	var hip := Vector3(f.hip[0], f.hip[1], f.hip[2]) * g
	var nape := _at(f.nape, g)
	var neck := _at(f.neck, g)
	m.glow = CALM
	a.joint("body", Vector3(0, hip.y, hip.z))
	a.joint("neck", neck, "body")
	a.joint("head", nape, "neck")
	a._from_here(Figure._along.bind([_at(f.body[1], g), neck, nape], PackedInt32Array([a.names["body"], a.names["body"], a.names["neck"]])))
	a.loft(points.call(f.body), sizes.call(f.body), _coat.bind(id, back, dark, g), 16 if id == "curlew" else 14, 18 if id == "curlew" else 16)
	a.on("head")
	m.glow = Figure.FACE
	var e := Vector3(f.eye[0], f.eye[1], f.eye[2]) * g
	a.loft(points.call(f.head), sizes.call(f.head), _face.bind(id, back, dark, e, g), 16 if id == "turnstone" else 12, 11 if id == "turnstone" else 8, Vector3.RIGHT, 0.6)
	var bill := Color(k.bill)
	a.loft(points.call(f.bill), sizes.call(f.bill), func(u: float, v: float, _p: Vector3) -> Color:
		return bill.lerp(Color("b98a7c"), smoothstep(0.1, -0.4, Figure.up_of(u)) * smoothstep(0.62, 0.30, v)) if id == "curlew" else bill, 7, 10 if id == "curlew" else 5)
	a.eyes(e, float(f.eye[3]) * g, Color("6b4a38") if id == "turnstone" else null, Vector3(0.90, 0.08, 0.42), 0.74)
	m.glow = CALM
	for s: float in [-1.0, 1.0]:
		var w: Array = f.wing
		Plumage.folded(a, s, w.map(func(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2]) * g), w.map(func(p: Array) -> Vector2: return Vector2(p[3], p[4]) * g),
				_folded.bind(id, back, dark, tip), 8, 12)
		Plumage.spread(a, s, Vector3(w[0][0] * 0.9, w[0][1], w[0][2] - 0.008) * g, float(f.span) * g, float(f.chord) * g, _open.bind(id, back, dark, tip), 0.85, 0.62, 0, 11, 4)
		if id == "sanderling":
			_three_toes(a, s, hip, Vector3(f.hip[0] * 1.1, 0, f.foot) * g, float(f.leg) * g, float(f.toe) * g, Color(k.legs))
		else:
			Plumage.leg(a, s, hip, Vector3(f.hip[0] * 1.1, 0, f.foot) * g, float(f.leg) * g, float(f.toe) * g, Color(k.legs), float(f.leg) * 2.3 * g, WHITE if id != "curlew" else Color("c9bda9"))
	var tail: Array = f.tail
	Plumage.tail(a, Vector3(0, tail[0], tail[1]) * g, Vector3(0, tail[2], tail[3]) * g, 0.030 * g, 0.044 * g * (1.5 if id == "curlew" else 1.0), func(x: float, y: float, _p: Vector3) -> Color:
		match id:
			"turnstone":
				return WHITE.lerp(dark, smoothstep(0.42, 0.55, y))
			"curlew":
				return back.lerp(dark, 0.7 * smoothstep(0.1, 0.6, sin(y * 32.0)))
		return WHITE.darkened(0.12).lerp(dark, smoothstep(0.42, 0.22, absf(x - 0.5))), 0.25, 5, 6 if id != "curlew" else 8)
	# A shell to turn over: a cockle, cream outside and pink within. It hinges at its far edge.
	m.glow = 0.0
	var r := 0.021
	var mid := Vector3(0, 0.001, shell_z(kind) + 0.006)
	a.joint("shell", mid + Vector3(0, 0, r), "all")
	m.surf(12, 6, func(u: float, v: float) -> Vector3:
		var out := sin(minf(v / 0.67, 1.0) * PI * 0.5) if v < 0.67 else lerpf(0.94, 0.02, (v - 0.67) / 0.33)
		var up := cos(minf(v / 0.67, 1.0) * PI * 0.5) * 0.0145 if v < 0.67 else lerpf(0.0, 0.0095, (v - 0.67) / 0.33)
		var rib := 1.0 + 0.05 * (1.0 if roundi(u * 12.0) % 2 == 0 else -1.0) * smoothstep(0.3, 0.67, v)
		return mid + Vector3(cos(u * TAU) * out * r * 1.12 * rib, up, sin(u * TAU) * out * r * rib),
		func(u: float, v: float, _p: Vector3) -> Color:
			return Color("d9bfa4").lerp(Color("a9745c"), 0.55 * smoothstep(-0.2, 0.8, cos(v * 22.0))) if v < 0.6 else Color("e3b9ab"), true)


## Plumage.leg without the toe behind, which no sanderling has.
static func _three_toes(a: Animal, s: float, hip: Vector3, foot: Vector3, thick: float, toe: float, color: Color) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(foot.x * s, thick * 0.8, foot.z)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	var knee := from.lerp(to, 0.42) + Vector3(0, 0, -(from.y - to.y) * 0.13)
	a.kit.tube([from, knee, to], [thick * 1.15, thick * 0.95, thick], color, 5, 4)
	a.kit.ball(from.lerp(knee, 0.25), Vector3(thick * 2.3, (from.y - knee.y) * 0.85, thick * 2.9), WHITE, 7, 5)
	for j in 3:
		a.kit.tube([to, to + Vector3((j - 1) * toe * 0.52, -thick * 0.3, toe * (1.0 if j == 1 else 0.82))], [thick * 0.85, thick * 0.55], color, 4, 1)


static func _coat(u: float, v: float, p: Vector3, id: String, back: Color, dark: Color, g: float) -> Color:
	var up := Figure.up_of(u)
	var q := p / g
	var top := smoothstep(0.05, 0.35, up)
	match id:
		"turnstone":
			# Chestnut above with black bars; below it white, under a black bib that sends a lobe back along each side.
			var c := WHITE.lerp(back.lerp(dark, smoothstep(0.1, 0.6, sin(q.z * 125.0 + 1.0))), top * smoothstep(0.80, 0.70, v))
			var bib := smoothstep(0.50, 0.55, v + 0.07 * smoothstep(-0.75, -0.25, up)) * smoothstep(0.90, 0.84, v + 0.10 * smoothstep(-0.5, -1.0, up)) * smoothstep(0.42, 0.20, up)
			c = c.lerp(WHITE, top * smoothstep(0.27, 0.20, v))  # The white back and rump that show as it flies.
			return c.lerp(dark, bib)
		"stint":
			var c := WHITE.lerp(back.lerp(dark, 0.7 * smoothstep(0.2, 0.7, sin(q.z * 150.0) * cos(q.x * 190.0))), top)
			c = c.lerp(WHITE.lerp(dark, smoothstep(0.80, 0.95, up)), top * smoothstep(0.24, 0.17, v))  # A dark line down a white rump.
			return c.lerp(RUFOUS, smoothstep(0.62, 0.74, v + 0.05 * up))
		"sanderling":
			return WHITE.lerp(back, top * smoothstep(1.0, 0.8, v) + 0.5 * top * smoothstep(0.8, 1.0, v))
	var c := Color("d3c6b0").lerp(back, smoothstep(-0.2, 0.5, up))
	var streak := smoothstep(0.05, 0.6, cos(u * TAU * 4.0) * cos(v * 24.0 * PI))
	return c.lerp(dark, streak * (0.45 + 0.35 * smoothstep(-0.2, 0.5, up)) * smoothstep(-0.95, -0.5, up + 0.6 * smoothstep(0.45, 0.6, v)))


static func _face(u: float, v: float, p: Vector3, id: String, back: Color, dark: Color, e: Vector3, g: float) -> Color:
	var up := Figure.up_of(u)
	var d := (p - e) / (0.024 * g)  # From the eye, in heads.
	match id:
		"turnstone":
			# A black line over the brow and down through the eye to the bib, another back from the bill, and white between them.
			var c := WHITE.lerp(dark, 0.75 * smoothstep(0.78, 0.92, up) * smoothstep(0.62, 0.45, v))
			var bar := smoothstep(0.30, 0.16, absf(d.z + 0.05 - 0.30 * maxf(d.y, 0.0))) * smoothstep(0.62, 0.45, d.y)
			var jaw := smoothstep(0.26, 0.12, absf(d.y + 0.62 + 0.28 * d.z)) * smoothstep(-0.95, -0.7, up)
			return c.lerp(dark, clampf(maxf(bar, jaw), 0.0, 1.0))
		"stint":
			var c := RUFOUS.lerp(back.lerp(dark, 0.45), smoothstep(0.55, 0.80, up))
			c = c.lerp(dark, 0.55 * smoothstep(0.20, 0.08, absf(d.y + 0.05)))
			return c.lerp(WHITE, 0.55 * smoothstep(0.80, 0.95, v) * smoothstep(0.2, -0.3, up))
		"sanderling":
			var c := WHITE.lerp(back, smoothstep(0.50, 0.80, up) * smoothstep(1.0, 0.8, v))
			return c.lerp(dark, 0.45 * smoothstep(0.22, 0.06, absf(d.y + 0.05)) * smoothstep(0.3, 0.0, d.z))
	var c := Color("cfc1ab").lerp(back.lerp(dark, 0.45), smoothstep(0.35, 0.70, up))
	c = c.lerp(dark, 0.30 * smoothstep(0.2, 0.8, cos(u * TAU * 4.0) * cos(v * 14.0 * PI)) * smoothstep(-0.8, -0.3, up))
	c = c.lerp(dark, 0.40 * smoothstep(0.24, 0.08, absf(d.y + 0.08)))
	return c.lerp(WHITE, 0.45 * smoothstep(0.50, 0.38, d.length()))


static func _folded(u: float, v: float, _p: Vector3, id: String, back: Color, dark: Color, tip: Color) -> Color:
	var low := 1.0 - absf(u - 0.5) * 2.0  # The path runs backwards, so u is 0 along the upper edge.
	var ends := smoothstep(0.68, 0.76, v)
	match id:
		"turnstone":  # Harlequin: black at the shoulder, chestnut, a black bar, chestnut again.
			var c := back.lerp(dark, smoothstep(0.20, 0.12, v))
			c = c.lerp(dark, smoothstep(0.085, 0.040, absf(v - 0.43 - 0.10 * low)))
			c = c.lerp(WHITE, 0.85 * smoothstep(0.80, 0.95, low) * smoothstep(0.24, 0.32, v) * smoothstep(0.62, 0.54, v))
			return c.lerp(tip, ends)
		"sanderling":
			var c := back.lerp(WHITE, 0.45 * smoothstep(0.3, 0.9, sin(v * 40.0 + low * 5.0)))
			c = c.lerp(tip, smoothstep(0.20, 0.13, v) * smoothstep(0.25, 0.5, low))  # The dark shoulder.
			return c.lerp(tip, ends)
	var scale := smoothstep(0.0, 0.7, sin(v * (44.0 if id == "stint" else 60.0)) * cos(u * TAU * 2.0))
	var c := back.lerp(dark, 0.72 * scale)
	if id == "stint":
		c = c.lerp(RUFOUS, 0.45 * smoothstep(0.50, 0.2, v) * (1.0 - scale))
	return c.lerp(tip, ends * (1.0 if id == "stint" else 0.7))


static func _open(along: float, across: float, _p: Vector3, id: String, back: Color, dark: Color, tip: Color) -> Color:
	var c := back
	if id == "curlew":
		c = back.lerp(dark, 0.55 * smoothstep(0.1, 0.7, sin(across * 19.0) * cos(along * 44.0)))
		return c.lerp(tip, 0.75 * smoothstep(0.50, 0.75, along) * smoothstep(0.9, 0.5, across))
	if id == "turnstone":
		c = back.lerp(dark, smoothstep(0.22, 0.32, along)).lerp(WHITE, smoothstep(0.10, 0.04, along))
	elif id == "sanderling":
		c = back.lerp(tip, maxf(smoothstep(0.30, 0.10, across), smoothstep(0.55, 0.70, along)))
	c = c.lerp(tip, smoothstep(0.55, 0.75, along) + smoothstep(0.80, 0.95, across) * 0.8 if id != "stint" else 0.8 * smoothstep(0.5, 0.75, along))
	# The white bar that all three show as they get up.
	return c.lerp(WHITE, (0.55 if id == "stint" else 0.95) * smoothstep(0.24, 0.10, absf(across - 0.60)) * smoothstep(0.12, 0.2, along) * smoothstep(0.88, 0.74, along))


## Bends down by `k`: 1 has the bill on the sand. The feet stay where they are.
static func stoop(a: Animal, k: float, up := 0.0) -> void:
	var by: Array = SHAPES[KINDS[a.kind].shape].stoop
	a.tilt("body", Vector3(by[0] * k, 0, 0))
	a.tilt("neck", Vector3(by[1] * k, 0, 0))
	a.tilt("head", Vector3(by[2] * k - up, 0, 0))


## Where the bill meets the sand when it stoops.
static func shell_z(kind: int) -> float:
	var f: Dictionary = SHAPES[KINDS[kind].shape]
	var g: float = KINDS[kind].big
	var p := _at(f.bill[-1], g)
	var turn := 0.0
	for each: Array in [[_at(f.nape, g), f.stoop[2]], [_at(f.neck, g), f.stoop[1]], [Vector3(0, f.hip[1], f.hip[2]) * g, f.stoop[0]]]:
		p = each[0] + (p - each[0]).rotated(Vector3.RIGHT, each[1])
	return p.z


## One stone's worth of work, `t` from 0 to `long` seconds. A turnstone flips a shell and looks beneath it. The others prod.
static func turn_over(a: Animal, t: float, long: float) -> void:
	var u := t / long
	if u <= 0.0 or u >= 1.0:
		return
	if a.kind == 0:
		var down := Animal.during(u, 0.0, 0.42, 0.20)
		var over := smoothstep(0.26, 0.48, u)
		var look := Animal.during(u, 0.40, 0.98, 0.14)
		var peck := Animal.during(u, 0.66, 0.84, 0.08)
		stoop(a, maxf(down, look * (0.70 + 0.26 * peck)), 0.55 * smoothstep(0.24, 0.36, u) * down)
		a.tilt("head", Vector3(0, 0, 0.55 * look * (1.0 - peck)))
		a.show_part("shell", Animal.during(u, 0.0, 1.0, 0.07))
		a.tilt("shell", Vector3(PI * over, 0, 0))
		a.slide("shell", Vector3(0, 0.0145 * over + 0.012 * sin(over * PI), 0))
	elif a.kind == 3:  # The curlew feels about, slowly, with the whole of its bill.
		var down := Animal.during(u, 0.0, 1.0, 0.24)
		stoop(a, down * (0.97 + 0.025 * sin(t * 7.0)))
		a.tilt("head", Vector3(0, 0, 0.16 * sin(t * 4.0) * down))
	else:  # Like a sewing machine.
		var down := Animal.during(u, 0.0, 1.0, 0.16)
		stoop(a, down * (0.90 + 0.085 * sin(t * TAU * 4.5)))
		a.tilt("body", Vector3(0, 0.22 * sin(t * 1.9) * down, 0))


## Where it goes in "gentle": seconds, x, z and the way it faces.
const ROUND := [[0.0, 0.0, 0.0, 0.0], [0.22, 0.0, 0.0, -1.35], [0.72, -0.11, 0.01, -1.35], [0.90, -0.11, 0.01, 0.35], [1.80, -0.11, 0.01, 0.35], [1.98, -0.11, 0.01, 1.5], [2.55, 0.11, 0.01, 1.5], [2.73, 0.11, 0.01, -0.35], [3.45, 0.11, 0.01, -0.35], [3.60, 0.11, 0.01, -1.5], [3.86, 0.0, 0.0, -1.4], [4.0, 0.0, 0.0, 0.0]]


static func act(a: Animal, what: String, t: float) -> void:
	var tall := a.kind == 3
	match what:
		"go", "run":
			# Each takes steps of its own size.
			a.open_wings(0.0)
			var stride := 0.20 if tall else 0.085 * float(KINDS[a.kind].big)
			a.legs(Animal.TWO, stride, 0.46 if tall else 0.50, stride * 0.10)
			var k := a.way / stride
			a.slide("all", Vector3(0, absf(sin(k * TAU)) * stride * 0.025, 0))
			a.tilt("body", Vector3(0.05, 0, 0))
			if tall:
				a.tilt("neck", Vector3(0.07 * sin(k * TAU * 2.0), 0, 0))
				a.tilt("head", Vector3(-0.07 * sin(k * TAU * 2.0), 0, 0))
			else:
				a.tilt("neck", Vector3(0.18, 0, 0))
				a.tilt("head", Vector3(-0.18, 0, 0))
			a.glance("head", 0.30, 1.7, 0.08)
		"habit":
			a.open_wings(0.0)
			var each := 4.0 if tall else 2.6
			var n := floorf(t / each)
			var u := t - n * each
			turn_over(a, u - 0.25, each - 0.85)
			a.tilt("head", Vector3(0, 0.5 * a.chance(n) * smoothstep(each - 0.6, each - 0.4, u) * smoothstep(each, each - 0.12, u), 0))
		"gentle":  # Works its way round in front of you, one side and then the other, and back.
			a.open_wings(0.0)
			var i := 0
			while i < ROUND.size() - 2 and t > ROUND[i + 1][0]:
				i += 1
			var from: Array = ROUND[i]
			var to: Array = ROUND[i + 1]
			var k := smoothstep(0.0, 1.0, clampf((t - from[0]) / (to[0] - from[0]), 0.0, 1.0))
			a.slide("all", Vector3(lerpf(from[1], to[1], k), 0, lerpf(from[2], to[2], k)))
			a.tilt("all", Vector3(0, lerpf(from[3], to[3], k), 0))
			if t < 4.0 and (from[1] != to[1] or from[3] != to[3]):
				for leg: String in ["leg_l", "leg_r"]:
					var step := sin(t * TAU * (2.6 if tall else 4.5) + (0.0 if leg == "leg_l" else PI)) * sin(k * PI)
					a.tilt(leg, Vector3(-0.42 * step, 0, 0))
					a.slide(leg, Vector3(0, 0.008 * maxf(0.0, step), 0))
			turn_over(a, t - 0.86, 0.98)
			turn_over(a, t - 2.69, 0.80)
		"sleep":  # Bill along its back, and one leg put away.
			a.open_wings(0.0)
			a.shut = true
			a.breathe("body", 0.025, 0.24)
			var g: float = KINDS[a.kind].big * (1.6 if tall else 1.0)
			a.tilt("neck", Vector3(-0.35 if not tall else -0.20, 0, 0))
			a.tilt("head", Vector3(0.25 if not tall else 0.10, 2.75 if not tall else 2.95, 0))
			a.slide("neck", Vector3(0, -0.012 if not tall else -0.008, -0.004) * g)
			a.slide("head", Vector3(0, -0.012 if not tall else -0.004, -0.006) * g)
			a.swell("leg_r", Vector3(0.7, 0.35, 0.7))
			a.tilt("body", Vector3(0, 0, 0.05))
		"fly":
			a.usual(what, t)
			for leg: String in ["leg_l", "leg_r"]:
				a.slide(leg, Vector3(0, 0.010, -0.010))
			a.tilt("neck", Vector3(0.50 if not tall else 0.62, 0, 0))
			a.tilt("head", Vector3(-0.48 if not tall else -0.55, 0, 0))
		"wary":
			a.usual(what, t)
			a.tilt("neck", Vector3(-0.12, 0, 0))
		_:
			a.usual(what, t)
			var bob := Animal.during(fposmod(a.clock, 4.7), 1.0, 1.5, 0.2)  # A quick dip now and then.
			a.tilt("body", Vector3(0.10 * bob, 0, 0))

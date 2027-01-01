extends RefCounted
## Geckos: big lidless eyes with upright pupils, and a tongue that keeps them clean. The leaf-tailed gecko looks like bark with
## a leaf behind it, the knob-tailed is nearly all head, and only the two climbers of smooth walls have padded toes.

const KINDS := [
	{"id": "leaf", "name": "Leaf-tailed", "back": "8c7763", "mark": "493a31", "light": "b5a086", "belly": "d3c6b0", "leg": "836f5c", "eye": "c0b390"},
	{"id": "dtella", "name": "House dtella", "back": "a0958a", "mark": "55483f", "light": "c4b9aa", "belly": "e2dacb", "leg": "a3988c", "eye": "bba67c", "pads": true},
	{"id": "velvet", "name": "Velvet gecko", "back": "46353a", "mark": "2d2326", "light": "d8c59c", "belly": "dccfb4", "leg": "4a3b35", "eye": "c2ae84", "pads": true},
	{"id": "knob", "name": "Knob-tailed", "back": "7f675e", "mark": "56443f", "light": "e3cfae", "belly": "eee3cf", "leg": "8f776c", "eye": "a18a66"},
]
const ABOUT := {"size": 0.24, "coat": "scale", "speed": 0.20, "stride": 0.082, "gait": "crawl", "hidden": ["tongue"], "reach": 0.15}
const OFF := Vector3(0.097, 0, 0.170)  ## Where the glaze has no specks. See _clean().
const SHAPES := {
	"leaf": [
		[0.1200, 0.0170, 0.0008, 0.0006, 0.0006], [0.1188, 0.0170, 0.0056, 0.0036, 0.0032], [0.1120, 0.0176, 0.0110, 0.0068, 0.0050],
		[0.1000, 0.0186, 0.0172, 0.0098, 0.0068], [0.0860, 0.0190, 0.0222, 0.0100, 0.0082], [0.0760, 0.0186, 0.0198, 0.0088, 0.0082],
		[0.0650, 0.0176, 0.0132, 0.0076, 0.0080], [0.0480, 0.0168, 0.0178, 0.0080, 0.0084], [0.0230, 0.0162, 0.0218, 0.0082, 0.0088],
		[-0.0020, 0.0158, 0.0200, 0.0080, 0.0086], [-0.0190, 0.0148, 0.0135, 0.0068, 0.0076], [-0.0290, 0.0134, 0.0074, 0.0054, 0.0058],
		[-0.0370, 0.0118, 0.0125, 0.0046, 0.0048], [-0.0490, 0.0100, 0.0232, 0.0042, 0.0042], [-0.0620, 0.0084, 0.0246, 0.0038, 0.0038],
		[-0.0780, 0.0066, 0.0160, 0.0032, 0.0032], [-0.0920, 0.0050, 0.0058, 0.0024, 0.0024], [-0.1140, 0.0034, 0.0018, 0.0016, 0.0016], [-0.1190, 0.0030, 0.0004, 0.0004, 0.0004]],
	"dtella": [
		[0.1200, 0.0170, 0.0008, 0.0006, 0.0006], [0.1188, 0.0170, 0.0050, 0.0036, 0.0032], [0.1120, 0.0178, 0.0094, 0.0070, 0.0050],
		[0.1000, 0.0186, 0.0136, 0.0094, 0.0068], [0.0870, 0.0188, 0.0160, 0.0094, 0.0080], [0.0770, 0.0182, 0.0145, 0.0084, 0.0080],
		[0.0670, 0.0174, 0.0120, 0.0078, 0.0080], [0.0480, 0.0168, 0.0152, 0.0084, 0.0088], [0.0230, 0.0166, 0.0172, 0.0088, 0.0092],
		[-0.0020, 0.0160, 0.0158, 0.0084, 0.0088], [-0.0190, 0.0148, 0.0112, 0.0072, 0.0076], [-0.0290, 0.0134, 0.0082, 0.0062, 0.0064],
		[-0.0420, 0.0112, 0.0086, 0.0060, 0.0060], [-0.0620, 0.0084, 0.0072, 0.0050, 0.0050], [-0.0850, 0.0058, 0.0048, 0.0036, 0.0036],
		[-0.1050, 0.0040, 0.0028, 0.0022, 0.0022], [-0.1200, 0.0028, 0.0005, 0.0005, 0.0005]],
	"velvet": [
		[0.1200, 0.0172, 0.0008, 0.0006, 0.0006], [0.1188, 0.0172, 0.0056, 0.0038, 0.0034], [0.1120, 0.0180, 0.0104, 0.0074, 0.0054],
		[0.1000, 0.0188, 0.0150, 0.0098, 0.0072], [0.0860, 0.0190, 0.0180, 0.0098, 0.0084], [0.0760, 0.0184, 0.0160, 0.0088, 0.0084],
		[0.0660, 0.0176, 0.0130, 0.0082, 0.0084], [0.0480, 0.0170, 0.0170, 0.0088, 0.0090], [0.0230, 0.0168, 0.0192, 0.0092, 0.0094],
		[-0.0020, 0.0162, 0.0178, 0.0088, 0.0090], [-0.0190, 0.0150, 0.0124, 0.0076, 0.0080], [-0.0280, 0.0136, 0.0088, 0.0066, 0.0068],
		[-0.0420, 0.0118, 0.0112, 0.0074, 0.0074], [-0.0600, 0.0098, 0.0110, 0.0068, 0.0068], [-0.0820, 0.0070, 0.0076, 0.0050, 0.0050],
		[-0.1040, 0.0044, 0.0036, 0.0028, 0.0028], [-0.1180, 0.0030, 0.0005, 0.0005, 0.0005]],
	"knob": [
		[0.1120, 0.0250, 0.0010, 0.0008, 0.0008], [0.1105, 0.0250, 0.0070, 0.0052, 0.0046], [0.1030, 0.0262, 0.0142, 0.0100, 0.0074],
		[0.0900, 0.0276, 0.0202, 0.0138, 0.0100], [0.0750, 0.0280, 0.0238, 0.0140, 0.0118], [0.0630, 0.0268, 0.0212, 0.0118, 0.0118],
		[0.0530, 0.0246, 0.0140, 0.0098, 0.0104], [0.0380, 0.0232, 0.0176, 0.0106, 0.0118], [0.0150, 0.0224, 0.0208, 0.0112, 0.0128],
		[-0.0080, 0.0214, 0.0184, 0.0104, 0.0120], [-0.0230, 0.0202, 0.0126, 0.0086, 0.0094], [-0.0310, 0.0188, 0.0094, 0.0072, 0.0076],
		[-0.0420, 0.0168, 0.0106, 0.0076, 0.0078], [-0.0540, 0.0146, 0.0078, 0.0058, 0.0058], [-0.0650, 0.0130, 0.0034, 0.0030, 0.0030],
		[-0.0710, 0.0124, 0.0022, 0.0021, 0.0021], [-0.0755, 0.0121, 0.0042, 0.0040, 0.0040], [-0.0800, 0.0120, 0.0036, 0.0035, 0.0035], [-0.0825, 0.0120, 0.0005, 0.0005, 0.0005]],
}
const ROWS := {
	"leaf": [1, 1, 2, 2, 2, 2, 3, 4, 4, 3, 2, 2, 2, 2, 2, 2, 2, 1],
	"dtella": [1, 1, 2, 2, 2, 2, 3, 4, 4, 3, 2, 3, 3, 3, 2, 2],
	"velvet": [1, 1, 2, 2, 2, 2, 3, 5, 5, 4, 2, 3, 4, 4, 3, 2],
	"knob": [1, 1, 2, 3, 2, 2, 3, 4, 4, 3, 2, 2, 2, 2, 1, 1, 1, 1],
}


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var shape: Array = SHAPES[k.id]
	var knob: bool = k.id == "knob"
	var leaf: bool = k.id == "leaf"
	var m := a.kit
	var neck := 0.053 if knob else 0.066
	var tail_at := [-0.031, -0.052] if knob else [-0.029, -0.056, -0.084]
	a.joint("body", Vector3(0, 0.020 if knob else 0.015, -0.006))
	a.joint("chest", Vector3(0, 0.022 if knob else 0.016, 0.020), "body")
	a.joint("head", Vector3(0, 0.024 if knob else 0.017, neck), "chest")
	var line := [["head", neck, 0.010], ["chest", 0.020, 0.022], ["body"]]
	for i in tail_at.size():
		var each := "tail_%d" % (i + 1)
		a.joint(each, Vector3(0, _five(shape, tail_at[i])[1], tail_at[i]), "body" if i == 0 else "tail_%d" % i)
		line.append([each, tail_at[i], 0.010])
	_along_joints(a, line)
	_clean(a, OFF, func() -> void:
		_skin(a, shape, ROWS[k.id], 14, func(u: float, _v: float, p: Vector3) -> Color:
			var up := Figure.up_of(u)
			var under := smoothstep(-0.30, -0.65, up)
			return _mark(k, p.z, u, up).lerp(Color(k.belly), under), neck + 0.008)
		if leaf:  # A fringe of small points round the leaf and along the flanks.
			for s: float in [-1.0, 1.0]:
				for z: float in [-0.0405, -0.0480, -0.0555, -0.0630, -0.0705, -0.0780, -0.0855, 0.034, 0.022, 0.010]:
					var root := _on(shape, z, 0.5 - s * 0.255, -0.0020)
					var back := 0.45 if z > -0.06 else 0.9
					_spike(a, root, root + Vector3(s, 0.10, -back).normalized() * (0.0058 if z < 0.0 else 0.0044), 0.0019, Color(k.back), Color(k.light), 0.3)
		else:
			_spots(a, shape, k))
	# Face.
	a.on("head")
	m.glow = Figure.FACE
	var nose: float = shape[0][0]
	_mouth(a, shape, 0.066 if knob else 0.079, 0.215, 0.225, 0.0008, Color(k.mark).darkened(0.25))
	for s: float in [-1.0, 1.0]:
		m.ball(_on(shape, nose - 0.0060, 0.5 - s * 0.17), Vector3(0.0010, 0.0009, 0.0011), Figure.DARK, 5, 3)
		m.ball(_on(shape, 0.0585 if knob else 0.0740, 0.5 - s * 0.245, -0.0005), Vector3(0.0009, 0.0026, 0.0014), Color(k.mark).darkened(0.35), 5, 4)
	# Eyes that never close. The pupils are on a joint of their own, so that they can narrow in the light.
	var size := 0.0090 if knob else (0.0066 if leaf else 0.0062)
	var eye := _on(shape, 0.0905 if knob else 0.0985, 0.335, -0.0050 if knob else -0.0034)
	var out := Vector3(0.86, 0.30, 0.42).normalized()
	for s: float in [-1.0, 1.0]:
		var at := Vector3(eye.x * s, eye.y, eye.z)
		var o := Vector3(out.x * s, out.y, out.z)
		m.ball(at - o * size * 0.16, Vector3.ONE * size * 1.05, Color(k.light).lerp(Color(k.back), 0.70), 8, 5)
		m.ball(at + o * size * 0.10, size * 0.97, Color(k.eye), 10, 6)
	a.joint("pupils", eye + out * size, "head")
	for s: float in [-1.0, 1.0]:
		var o := Vector3(out.x * s, out.y, out.z)
		var across := o.cross(Vector3.UP).normalized()
		var tall := across.cross(o).normalized()
		var at := Vector3(eye.x * s, eye.y, eye.z) + o * size * 0.10
		m.surf(8, 4, func(u: float, v: float) -> Vector3:  # An upright slit, wide in the middle, that follows the curve of the eye.
			var y := cos(v * PI)
			var x := sin(v * PI) * cos(u * TAU) * 0.40
			var d := (o + across * x + tall * y * 0.80).normalized()
			return at + d * size * (1.0 + 0.035 * sin(v * PI) * maxf(sin(u * TAU), -0.6)), Figure.DARK, true)
	a.on("head")
	for s: float in [-1.0, 1.0]:
		var o := Vector3(out.x * s, out.y + 0.42, out.z + 0.10).normalized()
		m.ball(Vector3(eye.x * s, eye.y, eye.z) + out * Vector3(s, 1, 1) * size * 0.10 + o * size * 0.96, size * 0.17, Figure.GLINT, 5, 3)
	# The tongue, already round the side of the face and up over one eye. It grows out of the mouth.
	var path := [_on(shape, nose - 0.0030, 0.775, -0.0020), _on(shape, nose - 0.0045, 0.755, 0.0020), _on(shape, lerpf(nose, eye.z, 0.62), 0.725, 0.0022)]
	var near_eye := Vector3(-eye.x, eye.y, eye.z)
	var o := Vector3(-out.x, out.y, out.z)
	path.append(near_eye + (o + Vector3(0, -0.45, 0.45)).normalized() * size * 1.26)
	path.append(near_eye + (o + Vector3(0, 0.30, 0.05)).normalized() * size * 1.32)
	a.joint("tongue", path[0], "head")
	m.tube(path, [0.0024, 0.0026, 0.0028, 0.0033, 0.0024], Color("cc8f8a"), 7, 12)
	m.glow = 0.0
	# Legs out at the sides, toes spread like stars.
	var pads: bool = k.get("pads", false)
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := (0.040 if knob else 0.050) if front else (-0.012 if knob else -0.010)
		var hip_y := 0.021 if knob else 0.0155
		var knee := Vector3(s * 0.0285, 0.0225 if knob else 0.0175, z + (-0.004 if front else 0.0105))
		var ankle := Vector3(s * 0.0360, 0.0085 if knob else 0.0070, z + (0.0035 if front else -0.0020))
		var foot := Vector3(s * 0.0410, 0.0030, z + (0.0080 if front else 0.0010))
		var toes := []
		for i in 5:
			var turn := (i - 2) * 0.56 + (0.70 if front else 1.05)
			var d := Vector3(s * sin(turn), 0, cos(turn))
			var long: float = [0.0085, 0.0112, 0.0122, 0.0116, 0.0088][i] * (1.12 if leaf else (0.82 if knob else 1.0))
			toes.append([foot + d * 0.0012, foot + d * long + Vector3(0, -0.0022, 0), 0.0015 if pads else 0.0013, 0.80 if pads else 0.62])
		var c := Color(k.leg)
		var bar := Color(k.mark) if k.id != "velvet" else Color(k.light)
		var skin := func(_u: float, v: float, _p: Vector3) -> Color: return c.lerp(bar, (0.75 if leaf else 0.35) * smoothstep(0.3, 0.9, sin(v * 27.0)))
		var thin := 0.86 if leaf else (0.80 if knob else 1.0)
		_leg(a, leg, "chest" if front else "body", [Vector3(s * 0.010, hip_y, z), knee, ankle, foot],
				[(0.0066 if front else 0.0080) * thin, (0.0050 if front else 0.0060) * thin, 0.0034 * thin, Vector2(0.0032, 0.0024)], skin, toes, c.lightened(0.25) if pads else Color(k.mark).darkened(0.2))
		if pads:
			_clean(a, OFF, func() -> void:
				for toe: Array in toes:
					m = a.kit
					m.ball((toe[0] as Vector3).lerp(toe[1], 0.80) + Vector3(0, 0.0002, 0), Vector3(0.0030, 0.0013, 0.0030), c.lightened(0.14), 6, 2))


## `up` is 1 along the back, 0 at the sides and -1 along the belly.
static func _mark(k: Dictionary, z: float, u: float, up: float) -> Color:
	var back := Color(k.back)
	var mark := Color(k.mark)
	var light := Color(k.light)
	var blotch := sin(z * 215.0 + 2.1 * sin(u * 19.0)) + 0.7 * sin(u * 25.0 + z * 90.0)
	match k.id:
		"leaf":  # Like lichen on sandstone: grey, blotched dark and pale, with a dark bar over the root of the tail.
			var c := back.lerp(mark, 0.95 * smoothstep(0.20, 0.85, blotch)).lerp(light, 0.90 * smoothstep(-0.35, -1.0, blotch))
			c = c.lerp(mark, 0.6 * smoothstep(0.010, 0.004, absf(z + 0.030)))
			return c.lerp(mark, 0.6 * smoothstep(0.45, 0.8, sin(z * TAU / 0.017)) * smoothstep(-0.066, -0.084, z))
		"velvet":  # Nearly black, with cream saddles across the back and rings on the tail.
			var saddle := smoothstep(0.05, 0.55, sin((z - 0.066) * TAU / 0.0215 + 1.6)) * smoothstep(-0.05, 0.40, up + (0.35 if z < -0.03 else 0.0))
			var c := back.lerp(light, saddle * smoothstep(0.078, 0.070, z))
			return c.lerp(light, 0.42 * smoothstep(0.082, 0.092, z) * smoothstep(0.1, 0.7, up))
		"knob":  # Warm brown, with three pale bands over the nape and shoulders.
			var c := back.lerp(Color(k.belly), 0.30 * smoothstep(0.35, -0.2, up)).lerp(mark, 0.30 * smoothstep(0.3, 1.2, blotch))
			for at: float in [0.0660, 0.0510, 0.0360]:
				var off := absf(z - at + 0.006 * (1.0 - up))
				c = c.lerp(mark, 0.75 * smoothstep(0.0085, 0.0055, off)).lerp(light, 0.95 * smoothstep(0.0050, 0.0022, off))
			return c
		_:  # Pale grey, with thin broken darker bars.
			var c := back.lerp(mark, 0.62 * smoothstep(0.35, 0.9, sin(z * TAU / 0.0190 + 0.9 * sin(u * 25.0))) * smoothstep(0.0, 0.5, up))
			var stripe := smoothstep(0.42, 0.20, absf(up - 0.25)) * smoothstep(0.066, 0.074, z)
			return c.lerp(mark, 0.55 * stripe)


static func _spots(a: Animal, shape: Array, k: Dictionary) -> void:
	var light := Color(k.light)
	match k.id:
		"knob":
			for i in 7:
				for j in 4:
					var u := lerpf(0.31, 0.69, (j + 0.5 * (i % 2)) / 3.5)
					_spot(a, shape, 0.0225 - i * 0.0092, u, 0.0017 + 0.0004 * a.kit.rng.randf_range(-1, 1), 5, light, light)
		"dtella":
			for i in 9:
				for j in 3:
					var u := lerpf(0.34, 0.66, (j + 0.5 * (i % 2)) / 2.5)
					_spot(a, shape, 0.0620 - i * 0.0098, u, 0.0019 + 0.0004 * a.kit.rng.randf_range(-1, 1), 5, Color(k.mark), Color(k.mark))


## A small patch with a clean edge that lies on the skin.
static func _spot(a: Animal, shape: Array, z: float, u: float, r: float, n: int, middle: Color, rim: Color) -> void:
	var f := _five(shape, z)
	var du: float = r / (TAU * (f[2] + f[3]) * 0.5)
	var out := func(u_: float) -> Vector3: return Vector3(sin(u_ * TAU) / f[2], Figure.up_of(u_) / f[3], 0).normalized()
	var at := a.kit.points.size()
	a.kit._point(_on(shape, z, u, 0.0005), out.call(u), middle, 0.0)
	for i in n:
		var t := (i + 0.5) * TAU / n
		a.kit._point(_on(shape, z + r * cos(t), u + du * sin(t), 0.0004), out.call(u + du * sin(t)), rim, 0.0)
	for i in n:
		a.kit.indices.append_array([at, at + 1 + (i + 1) % n, at + 1 + i])


static func act(a: Animal, what: String, t: float) -> void:
	_pupils(a, 0.75)
	match what:
		"go", "run":
			_crawl(a, a.way / float(ABOUT.stride), clampf(a.pace * 14.0, 0.0, 1.0), 0.19, 0.62, 0.30)
		"habit":  # Keeps still, looks, and then licks its own eye, slowly and more than once.
			_lie(a, 1.0)
			a.breathe("chest", 0.02, 0.6)
			var s := fposmod(t, 5.4)
			var lick := Animal.during(s, 1.1, 4.3, 0.35)
			var wipe := sin((s - 1.4) * 4.6)
			a.tilt("head", Vector3(-0.22, 0.22 * a.chance(floorf(t / 5.4)) * (1.0 - lick) - 0.10 * lick, 0.14 * lick))
			a.show_part("tongue", lick)
			a.tilt("tongue", Vector3(0.10 * wipe * lick, 0, 0))
			_pupils(a, 0.75 - 0.35 * lick)
		"gentle":  # Its tail goes slowly from side to side. One step nearer, and then one more. Later it takes both back.
			var k := Animal.during(t, 0.0, 3.7, 0.35)
			var steps := smoothstep(0.7, 1.2, t) + smoothstep(1.8, 2.3, t) - 2.0 * smoothstep(3.0, 3.8, t)
			_lie(a, 1.0 - k)
			_crawl(a, 0.30 + steps * 0.5, k, 0.12, 0.55, 0.30)
			a.slide("all", Vector3(0, 0, steps * float(ABOUT.stride) * 0.40))
			a.tilt("head", Vector3(-0.16 * k, 0, 0))
			for i in 3:
				a.tilt("tail_%d" % (i + 1), Vector3(0, 0.34 * k * sin(t * 3.4 - i * 0.8), 0))
			_pupils(a, 0.75 + 0.30 * k)
		"sleep":  # Flat, with its eyes open, because it has no lids. The pupils close to threads.
			_lie(a, 1.7)
			a.breathe("chest", 0.025, 0.25)
			a.slide("body", Vector3(0, -0.0035 if KINDS[a.kind].id != "knob" else -0.0060, 0))
			a.tilt("head", Vector3(0.12, 0.10, 0))
			_pupils(a, 0.22)
		_:
			_lie(a, 1.0)
			a.breathe("chest", 0.02, 0.6)
			a.tilt("head", Vector3(-0.22 if what == "wary" else -0.14, 0, 0))
			a.glance("head", 0.08 if what == "wary" else 0.42, 3.2, 0.08)
			a.watch("head", 0.8 if what == "wary" else 0.5 * a.ease_, 0.7)


static func _lie(a: Animal, much: float) -> void:
	a.tilt("body", Vector3(0, -0.10 * much, 0))
	a.tilt("chest", Vector3(0, 0.20 * much, 0))
	a.curl("tail", Vector3(0, 0.62 * much, 0))


## How wide the pupils are open: 1 is wide and 0.2 a thread.
static func _pupils(a: Animal, k: float) -> void:
	a.swell("pupils", Vector3(1.0, 1.0, k))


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

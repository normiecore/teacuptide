extends RefCounted
## Goannas: long low lizards with a long neck held up, long claws, a forked tongue, and a tail half as long again as the rest.

const KINDS := [
	{"id": "lace", "name": "Lace monitor, speckled", "back": "34363f", "mark": "dccf9f", "belly": "d3c9a6", "leg": "2f3038", "head": "2c2d35", "eye": "5e4a34"},
	{"id": "banded", "name": "Lace monitor, banded", "back": "cdb983", "mark": "2f2a2c", "belly": "ddd0a4", "leg": "39332f", "head": "4a4136", "eye": "5e4a34"},
	{"id": "sand", "name": "Sand goanna", "back": "6b5a49", "mark": "dcc27a", "belly": "e2d6ae", "leg": "4f4339", "head": "85715b", "eye": "6b5030", "whole": 0.76},
	{"id": "perentie", "name": "Perentie", "back": "54483f", "mark": "e4d3a4", "belly": "eadfc0", "leg": "4b3a30", "head": "d6c59c", "eye": "6b5030", "whole": 1.15},
	{"id": "emerald", "name": "Emerald tree monitor", "back": "6f9168", "mark": "23382c", "belly": "b7c19a", "leg": "678a62", "head": "7a9a6e", "eye": "6e5a34", "whole": 0.62, "slim": 0.84},
]
const ABOUT := {"size": 1.05, "coat": "scale", "speed": 0.42, "stride": 0.27, "gait": "crawl", "hidden": ["tongue"], "reach": 0.5}
const OFF := Vector3(0.266, 0, 2.70)  ## Where the glaze has no specks. See _clean().
const HIP := 0.120
const SHAPE := [
	[0.5000, 0.1455, 0.0012, 0.0009, 0.0009], [0.4975, 0.1455, 0.0091, 0.0070, 0.0061], [0.4880, 0.1460, 0.0138, 0.0108, 0.0087],
	[0.4680, 0.1475, 0.0178, 0.0147, 0.0112], [0.4460, 0.1480, 0.0227, 0.0173, 0.0143], [0.4270, 0.1455, 0.0246, 0.0173, 0.0166],
	[0.4080, 0.1390, 0.0198, 0.0156, 0.0166], [0.3800, 0.1265, 0.0176, 0.0160, 0.0176], [0.3500, 0.1115, 0.0215, 0.0200, 0.0212],
	[0.3200, 0.0980, 0.0300, 0.0250, 0.0260], [0.2700, 0.0860, 0.0405, 0.0300, 0.0320], [0.2100, 0.0820, 0.0455, 0.0320, 0.0360],
	[0.1500, 0.0800, 0.0400, 0.0300, 0.0340], [0.1080, 0.0770, 0.0300, 0.0255, 0.0290], [0.0700, 0.0720, 0.0230, 0.0235, 0.0245],
	[0.0000, 0.0580, 0.0172, 0.0200, 0.0195], [-0.1000, 0.0400, 0.0118, 0.0155, 0.0150], [-0.2500, 0.0220, 0.0074, 0.0112, 0.0112],
	[-0.4000, 0.0120, 0.0048, 0.0076, 0.0076], [-0.5400, 0.0060, 0.0022, 0.0035, 0.0035], [-0.5500, 0.0055, 0.0006, 0.0006, 0.0006]]
const ROWS := [1, 1, 2, 3, 2, 2, 2, 2, 2, 4, 5, 5, 4, 2, 4, 6, 7, 5, 3, 1]


static func build(a: Animal, kind: int) -> void:
	var k: Dictionary = KINDS[kind]
	var shape: Array = SHAPE
	if k.has("slim"):
		shape = SHAPE.map(func(f: Array) -> Array: return [f[0], f[1], f[2] * k.slim, f[3] * k.slim, f[4] * k.slim])
	var belly := Color(k.belly)
	var head := Color(k.head)
	var m := a.kit
	a.joint("body", Vector3(0, 0.078, HIP))
	a.joint("chest", Vector3(0, 0.082, 0.215), "body")
	a.joint("neck", Vector3(0, 0.103, 0.335), "chest")
	a.joint("head", Vector3(0, 0.145, 0.425), "neck")
	var tail_at := [0.070, -0.060, -0.210, -0.360]
	for i in 4:
		a.joint("tail_%d" % (i + 1), Vector3(0, _five(shape, tail_at[i])[1], tail_at[i]), "body" if i == 0 else "tail_%d" % i)
	_along_joints(a, [["head", 0.425, 0.022], ["neck", 0.335, 0.045], ["chest", 0.215, 0.060], ["body"], ["tail_1", 0.070, 0.030], ["tail_2", -0.060, 0.050], ["tail_3", -0.210, 0.070], ["tail_4", -0.360, 0.080]])
	_clean(a, OFF, func() -> void:
		_skin(a, shape, ROWS, 12, func(u: float, _v: float, p: Vector3) -> Color:
			var up := Figure.up_of(u)
			return _mark(k, belly, p.z, up), 0.41)
		_spots(a, shape, k))
	# Face.
	a.on("head")
	m.glow = Figure.FACE
	_mouth(a, shape, 0.432, 0.225, 0.235, 0.0011, Color("2c2628"))
	for s: float in [-1.0, 1.0]:
		m.ball(_on(shape, 0.479, 0.5 - s * 0.19), Vector3(0.0016, 0.0017, 0.0032), Figure.DARK, 5, 3)
		m.ball(_on(shape, 0.4215, 0.5 - s * 0.225, -0.0008), Vector3(0.0016, 0.0056, 0.0038), Color("2c2628"), 6, 4)
	m.glow = 0.0
	a.eyes(_on(shape, 0.4560, 0.335, -0.0034), 0.0076, Color(k.eye), Vector3(0.86, 0.26, 0.42), 0.70)
	# The tongue: long and thin, and forked.
	var y: float = shape[0][1] - 0.0015
	a.joint("tongue", Vector3(0, y, 0.480), "head")
	m.glow = Figure.FACE
	var pink := Color("7d6578")
	m.tube([Vector3(0, y, 0.480), Vector3(0, y - 0.001, 0.512), Vector3(0, y - 0.004, 0.532)], [0.0026, 0.0024, 0.0020], pink, 4, 3)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.0006, y - 0.0036, 0.529), Vector3(s * 0.0040, y - 0.0060, 0.545), Vector3(s * 0.0095, y - 0.0065, 0.560)], [0.0014, 0.0011, 0.0003], pink.darkened(0.35), 3, 3)
	m.glow = 0.0
	# Legs bent out at the side, with long toes and long curved claws.
	var fat: float = k.get("slim", 1.0)
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		var front := leg[4] == "f"
		var z := 0.312 if front else HIP
		var out := 0.0 if front else 0.006
		var knee := Vector3(s * (0.072 + out), 0.070, z + (-0.016 if front else 0.026))
		var ankle := Vector3(s * (0.080 + out), 0.024, z + (0.002 if front else -0.012))
		var foot := Vector3(s * (0.087 + out), 0.0080, z + (0.018 if front else 0.010))
		var toes := []
		for i in 5:
			var turn := (i - 2) * 0.33 + (0.25 if front else 0.55)
			var d := Vector3(s * sin(turn), 0, cos(turn))
			var long: float = [0.030, 0.038, 0.043, 0.042, 0.030][i] if front else [0.028, 0.036, 0.044, 0.050, 0.032][i]
			toes.append([foot + d * 0.004, foot + d * long + Vector3(0, -0.0070, 0), 0.0040 * fat, 0.60])
		var c := Color(k.leg)
		var dots := Color(k.mark) if k.id != "banded" else Color(k.back)
		var skin := func(u: float, v: float, p: Vector3) -> Color:
			if k.id == "emerald":
				return c.lerp(Color(k.mark), 0.45 * smoothstep(0.5, 0.9, sin(v * 26.0)))
			return c.lerp(dots, 0.72 * smoothstep(0.45, 0.9, sin(v * 31.0) + 0.35 * sin(u * 12.6 + p.z * 90.0)))
		_leg(a, leg, "chest" if front else "body", [Vector3(s * 0.016, 0.082, z - (0.008 if front else 0.0)), knee, ankle, foot],
				[0.0180 * fat, (0.0150 if front else 0.0175) * fat, 0.0100 * fat, Vector2(0.0100, 0.0070) * fat] if front else [0.0255 * fat, 0.0185 * fat, 0.0110 * fat, Vector2(0.0100, 0.0070) * fat], skin, toes, Color("2c2729"))


## `up` is 1 along the back, 0 at the sides and -1 along the belly.
static func _mark(k: Dictionary, belly: Color, z: float, up: float) -> Color:
	var back := Color(k.back)
	var mark := Color(k.mark)
	var head := Color(k.head)
	var on_head := smoothstep(0.400, 0.422, z)
	var tail := smoothstep(0.085, 0.045, z)
	var under := smoothstep(-0.35, -0.75, up)
	match k.id:
		"lace":  # Blue-black. Black and cream bars round the snout and throat, and bands down the tail that widen to its tip.
			var c := back.lerp(head, on_head)
			var bars := smoothstep(0.1, 0.5, sin((z - 0.490) * TAU / 0.0245 + 0.8)) * smoothstep(0.30, -0.05, up) * smoothstep(0.385, 0.40, z)
			c = c.lerp(mark, 0.9 * bars)
			var n := pow(clampf((0.09 - z) / 0.64, 0.0, 1.0), 0.80)
			c = c.lerp(mark, 0.88 * tail * smoothstep(0.30, 0.62, sin(n * TAU * 7.0 - 1.2)))
			return c.lerp(belly.lerp(back, 0.35 + 0.35 * sin(z * 120.0)), under * (1.0 - tail) * (1.0 - on_head))
		"banded":  # Bell's form: cream, with very broad black bands from the shoulders to the end of the tail.
			var c := back.lerp(mark, smoothstep(-0.10, 0.25, sin((z - 0.335) * TAU / 0.112 - 1.2)) * smoothstep(0.365, 0.340, z))
			var neck := smoothstep(0.35, 0.7, sin((z - 0.36) * TAU / 0.040)) * smoothstep(0.335, 0.355, z)
			c = c.lerp(mark, 0.55 * neck)
			c = c.lerp(head, on_head * smoothstep(-0.05, 0.45, up))
			return c.lerp(mark, 0.8 * on_head * smoothstep(0.3, 0.7, sin((z - 0.490) * TAU / 0.026 + 0.8)) * smoothstep(0.35, 0.0, up))
		"sand":  # Brown, thin dark tail bands, and the last of the tail plain pale yellow. A dark stripe runs back from the eye.
			var c := back.lerp(head, on_head).lerp(belly, 0.45 * smoothstep(0.3, -0.3, up))
			var stripe := smoothstep(0.66, 0.28, absf(up - 0.46)) * smoothstep(0.352, 0.375, z) * smoothstep(0.468, 0.452, z)
			c = c.lerp(mark, 0.6 * smoothstep(0.35, 0.15, absf(up - 0.0)) * smoothstep(0.352, 0.375, z)).lerp(Color("352a28"), 0.9 * stripe)
			c = c.lerp(mark, 0.60 * tail * smoothstep(0.2, 0.7, sin(z * TAU / 0.046)))
			c = c.lerp(mark.lightened(0.12), smoothstep(-0.300, -0.330, z))
			return c.lerp(belly, under)
		"perentie":  # Brown. The neck and throat are cream with a dark net over them.
			var pale := smoothstep(0.330, 0.362, z)
			var c := back.lerp(head, pale)
			var net := maxf(smoothstep(0.35, 0.8, sin(z * TAU / 0.030 + 2.0 * up)), smoothstep(0.35, 0.8, sin(z * TAU / 0.030 - 2.0 * up + 2.0)))
			c = c.lerp(Color("3a2c28"), 0.62 * net * pale * smoothstep(0.478, 0.455, z))
			c = c.lerp(mark, 0.80 * tail * smoothstep(0.35, 0.75, sin(z * TAU / 0.066)))
			return c.lerp(belly, under)
		_:  # Bright green with thin dark bands.
			var c := back.lerp(head, on_head).lerp(belly, 0.5 * smoothstep(0.1, -0.5, up))
			var thin := smoothstep(0.62, 0.92, sin(z * TAU / 0.041 + 0.5 * absf(up))) * smoothstep(-0.25, 0.15, up)
			c = c.lerp(mark, 0.85 * thin * (1.0 - on_head) * smoothstep(-0.52, -0.2, z))
			return c.lerp(belly, under)


## Spots with a clean edge: small patches that lie on the skin, in rows across the back as they are on the animal.
static func _spots(a: Animal, shape: Array, k: Dictionary) -> void:
	var mark := Color(k.mark)
	match k.id:
		"lace":
			for i in 15:
				for j in 4:
					var u := lerpf(0.29, 0.71, (j + 0.5 * (i % 2)) / 3.5)
					var r := 0.0056 + 0.0014 * a.kit.rng.randf_range(-1, 1)
					_spot(a, shape, 0.392 - i * 0.0212 + 0.003 * a.kit.rng.randf_range(-1, 1), u, r * smoothstep(0.42, 0.36, 0.392 - i * 0.0212) * 0.5 + r * 0.5, 5, mark, mark)
		"sand":
			for i in 13:
				for j in 5:
					var u := lerpf(0.28, 0.72, (j + 0.5 * (i % 2)) / 4.5)
					_spot(a, shape, 0.345 - i * 0.0215 + 0.003 * a.kit.rng.randf_range(-1, 1), u, 0.0060 + 0.0012 * a.kit.rng.randf_range(-1, 1), 5, mark, mark.darkened(0.06))
		"perentie":
			for i in 9:
				for j in 4:
					var u := lerpf(0.29, 0.71, (j + 0.5 * (i % 2)) / 3.5)
					_spot(a, shape, 0.322 - i * 0.0290, u, 0.0122 - 0.0030 * absf(i - 3.5) / 3.5, 8, Color(k.back).lerp(mark, 0.18), mark)


static func _spot(a: Animal, shape: Array, z: float, u: float, r: float, n: int, middle: Color, rim: Color) -> void:
	var f := _five(shape, z)
	var du: float = r / (TAU * (f[2] + f[3]) * 0.5)
	var out := func(u_: float) -> Vector3: return Vector3(sin(u_ * TAU) / f[2], Figure.up_of(u_) / f[3], 0).normalized()
	var at := a.kit.points.size()
	a.kit._point(_on(shape, z, u, 0.0012), out.call(u), middle, 0.0)
	for i in n:
		var t := (i + 0.5) * TAU / n
		var p := _on(shape, z + r * cos(t), u + du * sin(t), 0.0010)
		a.kit._point(p, out.call(u + du * sin(t)), rim, 0.0)
	for i in n:
		a.kit.indices.append_array([at, at + 1 + (i + 1) % n, at + 1 + i])


static func act(a: Animal, what: String, t: float) -> void:
	var whole: float = KINDS[a.kind].get("whole", 1.0)
	a.swell("all", Vector3.ONE * whole)
	match what:
		"go", "run":  # A swinging walk, head up, tasting the air as it goes.
			_crawl(a, a.way / (float(ABOUT.stride) * whole), clampf(a.pace * 6.0, 0.0, 1.0), 0.13, 0.50, 0.34)
			_flick(a, fposmod(a.clock, 2.3), 0.5)
		"habit":  # Tongue out twice, then up on its hind legs and tail for a look round.
			_lie(a, 1.0)
			_flick(a, t, 0.35)
			_flick(a, t - 0.6, 0.35)
			var s := fposmod(t - 1.0, 9.0) if t > 1.0 else 0.0
			var up := Animal.during(s, 0.0, 7.4, 1.0)
			_stand(a, up)
			a.breathe("chest", 0.012, 0.35)
			var beat := t / 1.9
			var n := floorf(beat)
			a.tilt("head", Vector3(0, 0.75 * up * lerpf(a.chance(n), a.chance(n + 1.0), smoothstep(0.0, 0.16, beat - n)), 0))
			_flick(a, fposmod(t, 4.0) - 2.6, 0.4)
		"gentle":  # Lets itself down flat in the sun beside you and shuts its eyes.
			var k := Animal.during(t, 0.0, 3.6, 0.8)
			_lie(a, 1.0)
			_flat(a, k)
			a.breathe("chest", 0.015 * k, 0.3)
			a.shut = t > 1.1 and t < 2.9
		"sleep":
			a.shut = true
			_lie(a, 2.0)
			_flat(a, 1.0)
			a.breathe("chest", 0.02, 0.2)
			a.tilt("neck", Vector3(0, 0.35, 0))
		_:
			_lie(a, 1.0)
			a.breathe("chest", 0.012, 0.35)
			var wary := what == "wary"
			a.tilt("neck", Vector3(-0.14 if wary else 0.0, 0, 0))
			a.glance("head", 0.10 if wary else 0.55, 3.0, 0.10)
			a.watch("head", 0.8 if wary else 0.5 * a.ease_, 0.9)
			_flick(a, fposmod(a.clock, 4.1), 0.45)


static func _lie(a: Animal, much: float) -> void:
	a.tilt("chest", Vector3(0, 0.10 * much, 0))
	a.tilt("neck", Vector3(0, 0.08 * much, 0))
	for i in 4:
		a.tilt("tail_%d" % (i + 1), Vector3(0, [0.18, 0.24, -0.04, -0.30][i] * much, 0))


## Down on its belly: legs folded flat, chin on the ground.
static func _flat(a: Animal, k: float) -> void:
	a.slide("body", Vector3(0, -0.035 * k, 0))
	for leg: String in ["leg_fl", "leg_fr", "leg_bl", "leg_br"]:
		var s := -1.0 if leg.ends_with("l") else 1.0
		a.swell(leg, Vector3(1.0 + 0.12 * k, 1.0 - 0.45 * k, 1.0))
		a.tilt(leg, Vector3(0, s * (0.55 if leg[4] == "b" else 0.25) * k, 0))
	a.tilt("chest", Vector3(0.05 * k, 0, 0))
	a.tilt("neck", Vector3(0.58 * k, 0, 0))
	a.tilt("head", Vector3(-0.56 * k, 0, 0))
	a.tilt("tail_1", Vector3(0.20 * k, 0, 0))
	a.tilt("tail_2", Vector3(-0.09 * k, 0, 0))
	a.tilt("tail_3", Vector3(-0.07 * k, 0, 0))


## A tripod: hind legs and tail. The hips stay over the feet, and the fore legs hang.
static func _stand(a: Animal, k: float) -> void:
	var lean := 1.02 * k
	a.slide("body", Vector3(0, 0.036 * k, 0))
	a.tilt("body", Vector3(-lean, 0, 0))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		a.tilt("leg_b" + side, Vector3(lean, 0, 0))
		a.swell("leg_b" + side, Vector3(1.0, 1.0 + 0.46 * k, 1.0))
		a.tilt("leg_f" + side, Vector3(0.35 * k, 0, -s * 0.62 * k))
	a.tilt("chest", Vector3(-0.10 * k, 0, 0))
	a.tilt("neck", Vector3(0.42 * k, 0, 0))
	a.tilt("head", Vector3(0.55 * k, 0, 0))
	a.tilt("tail_1", Vector3(lean - 0.02 * k, 0, 0))


## The tongue comes out, wavers and is gone.
static func _flick(a: Animal, s: float, long: float) -> void:
	var out := Animal.during(s, 0.0, long, 0.12)
	if out > 0.0:
		a.show_part("tongue", out)
		a.tilt("tongue", Vector3(0.35 * sin(s * 24.0) * out, 0, 0))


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

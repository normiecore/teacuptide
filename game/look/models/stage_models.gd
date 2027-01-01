class_name StageModels
extends RefCounted
## The bowerbird's stage beside the Green Pool: an arch of bent twigs, a swept floor with blue things round its edge, and a
## front row of three. In its own space it looks along +z. Sized for a bird up to knee height.

const TWIG := Color("8a5a34")
const PALE := Color("c89a5c")
const DARK := Color("5b3a26")
const STONE := Color("b3b09c")
const MOSS := Color("4f9a3f")
const BRIGHT := Color("a5cf52")
const BLUE := Color("2f62c8")
const DEEP := Color("1f3f9a")

const HIGH := 0.98  ## Of the arch.
const HOOPS := [-0.17, 0.0, 0.17]  ## How far back each of its three ribs stands.
const ROW := [Vector3(0.12, 0, 1.12), Vector3(0.72, 0, 1.26), Vector3(0.43, 0, 1.20)]  ## The seats. The one on the end is kept.
const KEPT := 1
const SEAT_TOP := 0.165
const BENCHES := [Vector3(-1.08, 0, 0.91), Vector3(-0.59, 0, 1.08), Vector3(-0.06, 0, 1.19), Vector3(0.44, 0, 1.25)]  ## The proper ones, up to the one that is kept.
const CURTAIN := 0.27  ## How far forward it hangs.
const OPEN := 0.55  ## How far out the middle of each half is once it is drawn.
const SHUT := 0.19
## Where the blue things lie round the edge, and in a row once everything has been taken apart.
const BLUES := [Vector3(-0.42, 0.06, 0.27), Vector3(-0.20, 0.06, 0.42), Vector3(0.05, 0.06, 0.46), Vector3(0.27, 0.06, 0.41), Vector3(-0.54, 0.05, 0.03)]
const IN_ROW := [Vector3(-0.44, 0.06, 0.32), Vector3(-0.27, 0.06, 0.36), Vector3(-0.09, 0.06, 0.38), Vector3(0.08, 0.06, 0.38), Vector3(0.25, 0.06, 0.37)]


## Along one rib, from its left foot over the top to its right foot.
static func _along(k: float, wide := 0.46, high := HIGH) -> Vector3:
	var a := PI * (1.0 - k)
	return Vector3(cos(a) * wide * (1.0 + 0.10 * sin(a)), pow(sin(a), 0.72) * high, 0)


## `ribs` is which of the three are up. `mended` is how the neighbours do it.
static func stage(m: MeshKit, ribs: Array, mended: bool, opening: bool, seat: String, story := false, built := 0, drawn := true) -> void:
	m.keep_shape = true
	_floor(m)
	if mended:
		for i: int in ribs:
			var on := m.xf
			m.xf = on * put_up(i)
			branch(m, i)
			if story:
				given(m, i)
			m.xf = on
			if not story:
				odd_bit(m, i)
		if ribs.size() < 3:
			_pile(m, 3 - ribs.size())
		else:
			_weave(m, 14, 0.11)
	else:
		for i in 3:
			_rib(m, HOOPS[i], i)
		_weave(m, 26, 0.045)
		_leaves(m)
	if opening:
		_bunting(m)
		if story:
			_rail(m)
			if drawn:
				for s: float in [-1.0, 1.0]:
					var on := m.xf
					m.xf = on * Transform3D(Basis.IDENTITY, Vector3(s * OPEN, 0, CURTAIN))
					curtain(m, s)
					m.xf = on
	if built >= 0:
		seats(m, seat, built)


static func _floor(m: MeshKit) -> void:
	m.stuff = "moss"
	m.surf(20, 4, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.62, 0.92, 1.0, 1.05][roundi(v * 4.0)] * (1.0 + 0.035 * sin(u * TAU * 5.0))
		return Vector3(cos(u * TAU) * r * 0.62, [0.035, 0.035, 0.030, 0.0, -0.10][roundi(v * 4.0)], sin(u * TAU) * r * 0.52 + 0.06),
		func(u: float, v: float, _p: Vector3) -> Color: return MOSS.lerp(BRIGHT, 0.35 + 0.25 * sin(u * TAU * 4.0) - 0.4 * v), true)
	m.stuff = "stone"  # Flat stones, laid by somebody who minds which goes where.
	for s: Array in [[0.0, 0.02, 0.17, 0.14], [-0.27, 0.05, 0.12, 0.13], [0.27, 0.04, 0.12, 0.12], [-0.13, 0.27, 0.13, 0.095], [0.14, 0.28, 0.13, 0.09], [-0.14, -0.20, 0.13, 0.085], [0.14, -0.21, 0.12, 0.08]]:
		var c := m.vary(STONE, 0.05)
		var turn := m.rng.randf() * TAU
		m.surf(9, 3, func(u: float, v: float) -> Vector3:
			var r: float = [0.0, 0.84, 1.0, 1.0][roundi(v * 3.0)] * (1.0 + 0.07 * sin(u * TAU * 3.0 + turn))
			return Vector3(s[0] + cos(u * TAU) * r * s[2], [0.064, 0.063, 0.050, 0.015][roundi(v * 3.0)], s[1] + sin(u * TAU) * r * s[3]),
			func(_u: float, v: float, _p: Vector3) -> Color: return c.lightened(0.10) if v < 0.5 else c.darkened(0.12), true)
	m.stuff = ""


## One rib as he makes them: a bundle of thin twigs, all bent the same way and trimmed.
static func _rib(m: MeshKit, back: float, which: int) -> void:
	m.stuff = "bark"
	for i in 4:
		var o := i * TAU / 4.0 + which
		var off := Vector3(cos(o), 0, sin(o)) * 0.022
		var over := 0.5 + 0.09 * float(i % 2 * 2 - 1)  # Tips from both sides pass each other at the top.
		for s: float in [0.0, 1.0]:
			if (i + int(s)) % 2 == 0:
				continue
			var path := range(6).map(func(j: int) -> Vector3:
				var k := j / 5.0 * (over + 0.13)
				var p := _along(1.0 - k if s > 0.0 else k) + Vector3(0, 0, back) + off
				return p + Vector3(0, 0.10 * smoothstep(0.75, 1.0, j / 5.0), 0))
			m.tube(path, [0.024, 0.022, 0.019, 0.016, 0.012, 0.005], m.vary([TWIG, PALE, TWIG, DARK][(i + which) % 4], 0.03), 5, 8)
	m.stuff = ""


## Thin twigs in and out between the ribs. `loose` is how far each strays.
static func _weave(m: MeshKit, count: int, loose: float) -> void:
	m.stuff = "bark"
	for i in count:
		var k := (i + 0.5) / count
		var p := _along(k, 0.475, HIGH + 0.015)
		var up := (_along(minf(k + 0.04, 1.0)) - _along(maxf(k - 0.04, 0.0))).normalized()
		var stray := func() -> Vector3: return up * m.rng.randf_range(-loose, loose)
		var out := (p - Vector3(0, 0.35, 0)).normalized() * 0.020 * float(i % 2 * 2 - 1)
		m.tube([p + Vector3(0, 0, -0.27) + stray.call(), p + out + Vector3(0, 0, -0.09), p - out + Vector3(0, 0, 0.09), p + Vector3(0, 0, 0.27) + stray.call()],
				[0.007, 0.011, 0.011, 0.006], m.vary([PALE, TWIG, DARK][i % 3], 0.04), 4, 5)
	m.stuff = ""


## Ivy up one side and a few flowers of his own colour, on the arch as he keeps it.
static func _leaves(m: MeshKit) -> void:
	m.stuff = "leaf"
	for i in 17:
		var k := 0.04 + 0.60 * i / 16.0
		var p := _along(k, 0.50, HIGH + 0.03) + Vector3(0, 0, 0.21 + 0.03 * sin(i * 2.0))
		var a := i * 2.4
		m.blade(p, Vector3(cos(a) * 0.7, sin(a) * 0.7, 0.55) * 0.115, 0.036, Color("2f7d3f"), Color("8fc75a"), 0.1, 0.02)
	m.stuff = ""
	for i in 3:
		_flower(m, _along([0.10, 0.34, 0.60][i], 0.51, HIGH + 0.03) + Vector3(0, 0.01, 0.26), 0.055, Vector3(0, 0.25, 1))


static func _flower(m: MeshKit, p: Vector3, r: float, look: Vector3) -> void:
	m.stuff = "petal"
	var out := look.normalized()
	var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.FORWARD).normalized()
	var up := side.cross(out)
	for i in 5:
		var a := i * TAU / 5.0
		m.blade(p, (side * cos(a) + up * sin(a) + out * 0.25) * r, r * 0.40, Color("6f9cf0"), BLUE, 0.0, 0.0)
	m.ball(p + out * r * 0.22, r * 0.24, Color("ffd873"), 6, 4)
	m.stuff = ""


# --- What the neighbours build ----------------------------------------------------------------------------------------


## A stout bent branch, each of a different sort, with its feet at the height of the floor.
static func branch(m: MeshKit, i: int) -> void:
	m.stuff = "wood" if i == 1 else "bark"
	var c: Color = [TWIG, Color("d9b27c"), Color("a5533a")][i]
	var high: float = [HIGH - 0.03, HIGH + 0.07, HIGH - 0.09][i]
	var wide: float = [0.47, 0.43, 0.50][i]
	m.tube(range(8).map(func(j: int) -> Vector3:
		return _along(j / 7.0, wide, high) + Vector3(0.018 * sin(j * 2.3 + i), 0.020 * sin(j * 3.1 + i * 2), 0.02 * sin(j * 1.7 + i))), [0.040, 0.037, 0.034, 0.031, 0.030, 0.031, 0.034, 0.037], c, 7, 14)
	for j in 2:  # Stubs of side branches, sawn off by somebody in a hurry.
		var k := 0.27 + 0.43 * j
		var p := _along(k, wide, high)
		var way := (p - Vector3(0, 0.3, 0)).normalized()
		m.tube([p, p + way * 0.10], [0.022, 0.018], c, 6, 1)
		m.ball(p + way * 0.103, Vector3(0.018, 0.018, 0.018), Color("ead0a0"), 6, 4)
	m.stuff = ""


## Where a branch stands once it is up: none of them quite straight.
static func put_up(i: int) -> Transform3D:
	return Transform3D(Basis.from_euler([Vector3(-0.05, 0.10, 0.07), Vector3(0.03, -0.09, -0.05), Vector3(0.07, 0.06, 0.09)][i]), Vector3(0.012 * i, 0, HOOPS[i] * 1.12))


## What is added with each: a strip of towel round the top, a stone the wrong way up for a foot, and a spare plank across.
static func odd_bit(m: MeshKit, i: int) -> void:
	match i:
		0:
			m.stuff = "cloth"
			var at := put_up(0) * _along(0.30, 0.47, HIGH - 0.03)
			for j in 3:
				var o := (j - 1) * 0.034
				m.tube([at + Vector3(-0.050 + o * 0.5, 0.035 + o, 0), at + Vector3(o * 0.5, o, 0.050), at + Vector3(0.045 + o * 0.5, -0.03 + o, 0)], [0.017, 0.020, 0.017], Color("f4ecd9") if j % 2 else Color("3f83a8"), 5, 4)
			for s: float in [-1.0, 1.0]:  # Two ends hanging from a knot.
				m.surf(3, 5, func(u: float, v: float) -> Vector3:
					return at + Vector3(-0.01 + s * (0.02 + 0.05 * v) + (u - 0.5) * 0.065, 0.0 - v * (0.20 + 0.04 * s), 0.058 + 0.02 * sin(v * 4.0 + s)),
					func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f83a8") if roundi(v * 5.0) in [2, 4] else Color("f4ecd9"), false, false, func(_u: float, v: float) -> float: return 0.03 * v)
			m.ball(at + Vector3(0, 0, 0.062), Vector3(0.028, 0.026, 0.022), Color("f4ecd9"), 7, 5)
		1:
			m.stuff = "stone"  # One of the small stone heads from round the pool, on its head.
			var at := Vector3(0.60, 0.12, 0.02)
			var grey := Color("a7ab9b")
			m.ball(at, Vector3(0.115, 0.085, 0.105), func(_u: float, _v: float, p: Vector3) -> Color: return grey.lerp(MOSS, 0.75 * smoothstep(0.15, 0.20, p.y)), 11, 7)
			for s: float in [-1.0, 1.0]:
				m.ball(at + Vector3(s * 0.058, -0.075, 0.035), Vector3(0.040, 0.040, 0.040), grey, 8, 6)
				m.ball(at + Vector3(s * 0.062, -0.078, 0.066), Vector3(0.024, 0.009, 0.012), Color("3c423c"), 6, 4)
			m.tube([at + Vector3(-0.06, 0.012, 0.088), at + Vector3(0, -0.006, 0.106), at + Vector3(0.06, 0.012, 0.088)], [0.006, 0.007, 0.006], Color("4d554d"), 4, 5)
		2:
			m.stuff = "wood"
			m.box(Vector3(0.01, HIGH + 0.055, 0.13), Vector3(0.80, 0.085, 0.035), Color("e0b878"), Vector3(0, 0.04, -0.12), 0.008)
			m.stuff = "iron"
			for x: float in [-0.30, 0.31]:
				m.ball(Vector3(x, HIGH + 0.055 - x * 0.12, 0.153), Vector3(0.013, 0.013, 0.008), Color("55585e"), 6, 4)
	m.stuff = ""


## In the story: what each neighbour gave, tied to its branch. Olive's towel rail, an oar and a bit of fence, in the branch's own space.
static func given(m: MeshKit, i: int) -> void:
	m.stuff = "wood"
	match i:
		0:
			m.stick(Vector3(-0.44, 0.02, 0.05), Vector3(-0.50, 1.10, 0.06), 0.020, Color("efe6d2"), 7)
			m.stick(Vector3(-0.18, 0.55, 0.05), Vector3(-0.22, 1.12, 0.06), 0.020, Color("efe6d2"), 7)
			for y: float in [0.70, 0.90, 1.08]:
				m.stick(Vector3(-0.56, y, 0.06), Vector3(-0.14, y + 0.03, 0.06), 0.016, Color("efe6d2"), 7)
			m.stuff = "cloth"
			m.surf(4, 6, func(u: float, v: float) -> Vector3: return Vector3(-0.45 + u * 0.17, 0.925 - 0.21 * v, 0.082 + 0.012 * sin(u * 9.0 + v * 2.0)),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f83a8") if roundi(v * 6.0) in [4, 5] else Color("f4ecd9"), false, false, func(_u: float, v: float) -> float: return 0.02 * v)
		1:
			m.stick(Vector3(0.50, 0.0, 0.05), Vector3(0.40, 1.02, 0.05), 0.022, Color("caa06a"), 8)
			m.surf(10, 8, func(u: float, v: float) -> Vector3:
				var wide := 0.078 * pow(sin(PI * clampf(0.10 + v * 0.84, 0.0, 1.0)), 0.6)
				return Vector3(0.40 - 0.030 * v + cos(u * TAU) * wide, 1.00 + v * 0.34, 0.05 + sin(u * TAU) * 0.014),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("d9694a") if v > 0.55 else Color("caa06a"), true)
		2:
			for k in 4:
				var x := -0.26 + k * 0.17
				m.box(Vector3(x, 0.99 + 0.02 * sin(k * 2.0), 0.07), Vector3(0.060, 0.30, 0.022), [Color("b7a58a"), Color("c8b595"), Color("a8967c"), Color("bfae90")][k], Vector3(0, 0, 0.05 * sin(k * 3.0)), 0.006)
			for y: float in [0.92, 1.05]:
				m.box(Vector3(0.0, y, 0.052), Vector3(0.66, 0.034, 0.020), Color("9c8a70"), Vector3(0, 0, -0.04), 0.005)
	m.stuff = "knit"
	var at: Vector3 = [Vector3(-0.43, 0.62, 0.03), Vector3(0.44, 0.60, 0.03), Vector3(0.0, 0.93, 0.04)][i]  # Tied on with what there was.
	for k in 3:
		m.ball(at + Vector3(0, k * 0.022, 0), Vector3(0.050, 0.014, 0.046), BLUE if k % 2 else Color("f3e6cc"), 8, 4)
	m.stuff = ""


## The rope the curtain runs on.
static func _rail(m: MeshKit) -> void:
	m.stuff = "bark"
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.76, -0.05, CURTAIN), Vector3(s * 0.77, 1.00, CURTAIN)], [0.022, 0.016], DARK, 6, 2)
	m.stuff = ""
	m.tube([Vector3(-0.77, 0.96, CURTAIN), Vector3(0, 0.935, CURTAIN), Vector3(0.77, 0.96, CURTAIN)], [0.008, 0.008, 0.008], Color("d9c49a"), 5, 8)


## One half of the curtain, its middle at 0: two of Olive's towels, sewn together by somebody who was in a hurry.
static func curtain(m: MeshKit, side: float) -> void:
	m.stuff = "cloth"
	var cream := Color("f4ecd9")
	var stripe := Color("3f83a8") if side < 0.0 else Color("d9694a")
	m.surf(20, 12, func(u: float, v: float) -> Vector3:
		var fold := sin(u * TAU * 4.0 + side) * lerpf(0.010, 0.026, v)
		return Vector3((u - 0.5) * 0.385, 0.945 - 0.80 * v - 0.014 * absf(sin(u * PI * 5.0)) * (1.0 - v), fold),
		func(_u: float, v: float, _p: Vector3) -> Color: return stripe if roundi(v * 12.0) in [5, 7, 11] else cream, false, false)
	m.stuff = ""
	for i in 6:
		m.ball(Vector3((i / 5.0 - 0.5) * 0.36, 0.948, 0), Vector3(0.011, 0.014, 0.014), DARK, 6, 4)


## Tilly's ears, out of folded paper, on a band. In the space of whoever wears them: a bowerbird's head.
static func paper_ears(m: MeshKit) -> void:
	m.keep_shape = true
	var paper := Color("f6efdc")
	var top := Vector3(0, 0.238, 0.040)
	m.stuff = "cloth"
	for s: float in [-1.0, 1.0]:
		var root := top + Vector3(s * 0.026, -0.004, 0)
		m.surf(6, 6, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.0
			var wide := 0.0245 * pow(sin(PI * clampf(0.18 + 0.80 * v, 0.0, 1.0)), 0.7)
			return root + Vector3(s * 0.016 * v + x * wide, 0.064 * v, 0.010 * x * x + 0.004),
			func(u: float, v: float, _p: Vector3) -> Color: return Color("e7a79a") if absf(u - 0.5) < 0.22 and v > 0.1 and v < 0.8 else paper, false, false)
	m.tube([top + Vector3(-0.040, -0.022, -0.004), top + Vector3(-0.024, 0.000, 0), top + Vector3(0, 0.005, 0), top + Vector3(0.024, 0.000, 0), top + Vector3(0.040, -0.022, -0.004)], [0.004, 0.004, 0.004, 0.004, 0.004], Color("e0d3b0"), 5, 8)
	m.stuff = ""


## The ten that came back, on a string across the back, and a nail for the eleventh.
static func lids(m: MeshKit) -> void:
	m.stuff = "wood"
	m.box(Vector3(0, 0.50, -0.33), Vector3(0.92, 0.030, 0.022), PALE, Vector3.ZERO, 0.005)
	m.box(Vector3(0, 0.28, -0.33), Vector3(0.96, 0.030, 0.022), PALE, Vector3.ZERO, 0.005)
	m.stuff = "iron"
	for i in 11:
		var at := Vector3(-0.38 + (i % 6) * 0.152, 0.47 if i < 6 else 0.25, -0.312)
		m.ball(at + Vector3(0, 0.022, 0), Vector3(0.007, 0.007, 0.014), Color("55585e"), 6, 4)
		if i < 10:
			var r := 0.040 + 0.0026 * i
			m.ball(at - Vector3(0, r * 0.7, 0), Vector3(r, r, 0.010), [BLUE, Color("6f9cf0"), DEEP][i % 3], 14, 5)
			m.ball(at - Vector3(0, r * 0.7, -0.012), Vector3(0.011, 0.011, 0.010), Color("e9d9a8"), 7, 4)
	m.stuff = ""


## Taken apart, and stacked by size.
static func _pile(m: MeshKit, share: int) -> void:
	m.stuff = "bark"
	for row in share + 1:
		for i in 6 - row:
			var y := 0.085 + row * 0.040
			var z := -0.23 + (i + row * 0.5) * 0.047
			var long := 0.33 - 0.03 * row
			m.tube([Vector3(-long + m.rng.randf_range(-0.03, 0.03), y, z), Vector3(0, y + 0.008, z), Vector3(long + m.rng.randf_range(-0.03, 0.03), y, z)], [0.021, 0.024, 0.017], m.vary([TWIG, PALE, DARK][(i + row) % 3], 0.03), 5, 2)
	m.stuff = ""
	for x: float in [-0.19, 0.19]:  # Tied, with a bow.
		var high := 0.10 + (share + 1) * 0.040
		m.tube([Vector3(x, 0.07, -0.26), Vector3(x, high * 0.8, -0.22), Vector3(x, high + 0.01, -0.11), Vector3(x, high * 0.8, 0.0), Vector3(x, 0.07, 0.04)], [0.010, 0.010, 0.010, 0.010, 0.010], BLUE, 4, 8)


# --- The blue things ------------------------------------------------------------------------------------------------------


static func treasures(m: MeshKit, in_row: bool, but := -1) -> void:
	m.keep_shape = true
	for i in BLUES.size():
		if i != but:
			var on := m.xf
			m.xf = on * Transform3D(Basis.IDENTITY, (IN_ROW if in_row else BLUES)[i])
			treasure(m, i)
			m.xf = on


## A bottle top, a feather, a button, a piece of sea glass and a flower.
static func treasure(m: MeshKit, i: int) -> void:
	match i:
		0:
			m.stuff = "smooth"
			m.surf(18, 5, func(u: float, v: float) -> Vector3:
				var row := roundi(v * 5.0)
				var r: float = [0.0, 0.040, 0.052, 0.062, 0.062, 0.0][row] * (1.0 + (0.07 if row in [3, 4] else 0.0) * float(roundi(u * 18.0) % 2))
				return Vector3(cos(u * TAU) * r, [0.036, 0.036, 0.030, 0.006, 0.0, 0.0][row], sin(u * TAU) * r),
				func(_u: float, v: float, _p: Vector3) -> Color: return Color("f4ecd9") if v < 0.1 else BLUE.lightened(0.12) if v < 0.5 else BLUE, true)
		1:
			m.stuff = "feather"
			m.surf(4, 9, func(u: float, v: float) -> Vector3:
				var wide := 0.034 * sqrt(maxf(0.02, sin(PI * clampf(v * 0.9 + 0.06, 0.0, 1.0)))) * smoothstep(0.0, 0.28, v) + 0.003
				return Vector3((v - 0.5) * 0.21, 0.014 + 0.045 * v * v + 0.010 * (1.0 - absf(u * 2.0 - 1.0)), (u - 0.5) * 2.0 * wide + 0.03 * sin(v * 2.0)),
				func(u: float, v: float, _p: Vector3) -> Color: return Color("f0ead8") if is_equal_approx(u, 0.5) else BLUE.lightened(0.10).lerp(DEEP, float(roundi(v * 9.0) % 3 == 0) * 0.7), false, false)
		2:
			m.stuff = "smooth"
			m.surf(16, 6, func(u: float, v: float) -> Vector3:
				var row := roundi(v * 6.0)
				var r: float = [0.0, 0.036, 0.040, 0.058, 0.064, 0.056, 0.0][row]
				return Vector3(cos(u * TAU) * r, [0.016, 0.016, 0.026, 0.028, 0.016, 0.0, 0.0][row], sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return DEEP.lightened(0.08) if v < 0.3 else BLUE.lightened(0.05), true)
			for x: float in [-0.014, 0.014]:
				for z: float in [-0.014, 0.014]:
					m.ball(Vector3(x, 0.017, z), Vector3(0.006, 0.003, 0.006), Color("101a40"), 6, 3)
		3:
			m.stuff = "smooth"
			m.glow = 0.12
			m.ball(Vector3(0, 0.026, 0), Vector3(0.062, 0.028, 0.044), func(u: float, _v: float, p: Vector3) -> Color: return Color("3f9fd8").lerp(Color("a6e4f2"), smoothstep(0.02, 0.055, p.y) * (0.6 + 0.4 * sin(u * TAU))), 9, 6, 0.10)
			m.glow = 0.0
		4:
			_flower(m, Vector3(0, 0.022, 0), 0.075, Vector3(0.1, 1, 0.35))
			m.tube([Vector3(0, 0.018, -0.02), Vector3(0.03, 0.010, -0.10)], [0.006, 0.004], Color("5b9a45"), 4, 2)
	m.stuff = ""


# --- The front row ----------------------------------------------------------------------------------------------------------


static func seats(m: MeshKit, seat: String, built := 0) -> void:
	# A toadstool, a stump and a round stone. Once there are proper ones only the stump stays.
	for i in built:
		bench(m, BENCHES[i])
	if built == 0:
		_toadstool(m, ROW[0])
	_stump(m, ROW[KEPT])
	if built == 0:
		m.stuff = "stone"
		m.ball(ROW[2] + Vector3(0, 0.068, 0), Vector3(0.122, 0.092, 0.108), func(_u: float, _v: float, p: Vector3) -> Color: return Color("8f9d9b").lerp(MOSS, 0.7 * smoothstep(0.05, -0.01, p.y)), 12, 8, 0.03)
		m.stuff = ""
	var top := ROW[KEPT] + Vector3(0, SEAT_TOP + 0.006, 0)
	match seat:
		"leaf": _kept(m, top)
		"wrong_leaf": _wrong(m, top)
		"feather": _feather(m, top, Color("a9b0b4"), Color("7d868c"))
		"white_feather": _feather(m, top, Color("f4f3ec"), Color("cfd6d6"))


## A plank on two short legs, for somebody with a tail.
static func bench(m: MeshKit, at: Vector3) -> void:
	m.stuff = "wood"
	for x: float in [-0.075, 0.075]:
		m.box(at + Vector3(x, 0.065, 0), Vector3(0.022, 0.13, 0.13), Color("b98a55"), Vector3.ZERO, 0.004)
	m.box(at + Vector3(0, 0.145, 0), Vector3(0.215, 0.030, 0.175), Color("e0b878"), Vector3.ZERO, 0.007)
	m.stuff = ""


static func _feather(m: MeshKit, p: Vector3, c: Color, dark: Color) -> void:
	m.stuff = "feather"
	m.surf(4, 8, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		return p + Basis(Vector3.UP, 0.6) * Vector3(x * 0.036 * sin(PI * clampf(v * 0.85 + 0.10, 0.0, 1.0)), 0.006 + 0.05 * v * v, (v - 0.45) * 0.26),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("f6f1e4") if is_equal_approx(u, 0.5) else c.lerp(dark, v), false, false)
	m.stuff = ""


static func _toadstool(m: MeshKit, at: Vector3) -> void:
	m.stuff = "smooth"
	m.tube([at, at + Vector3(0, 0.11, 0)], [0.045, 0.036], Color("efe3c8"), 8, 2)
	m.surf(14, 5, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 5.0)
		var r: float = [0.0, 0.072, 0.112, 0.118, 0.095, 0.0][row]
		return at + Vector3(cos(u * TAU) * r, [0.168, 0.160, 0.132, 0.108, 0.098, 0.104][row], sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return Color("c94f35") if v < 0.7 else Color("f3e6cc"), true)
	for i in 5:
		var a := i * 2.4 + 0.5
		var r := 0.03 + 0.012 * i
		m.ball(at + Vector3(cos(a) * r, 0.170 - r * r * 2.6, sin(a) * r), Vector3(0.012, 0.005, 0.012), Color("fbf3e0"), 6, 3)
	m.stuff = ""


static func _stump(m: MeshKit, at: Vector3) -> void:
	m.stuff_at = func(_u: float, v: float, _p: Vector3) -> String: return "wood" if v < 0.36 else "bark"
	m.surf(14, 7, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 7.0)
		var r: float = [0.0, 0.055, 0.098, 0.108, 0.103, 0.108, 0.135, 0.15][row] * (1.0 + (0.10 * sin(u * TAU * 5.0) if row > 5 else 0.0))
		return at + Vector3(cos(u * TAU) * r, [SEAT_TOP, SEAT_TOP, SEAT_TOP, 0.155, 0.10, 0.05, 0.015, -0.03][row], sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return [Color("d9a868"), Color("f0cf96"), Color("d9a868"), Color("8a6040"), Color("7a5236"), Color("7a5236"), Color("6a5a38"), MOSS][roundi(v * 7.0)], true)
	m.stuff_at = Callable()


## A small heart of a leaf, fresh, laid straight, with its stalk to the back.
static func _kept(m: MeshKit, p: Vector3) -> void:
	m.stuff = "leaf"
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var wide := 0.088 * pow(sin(PI * clampf(0.06 + 0.94 * pow(v, 0.62), 0.0, 1.0)), 0.75)
		return p + Vector3(x * wide, 0.004 + 0.014 * absf(x) * sin(v * PI), -0.075 + 0.185 * v - 0.028 * absf(x) * (1.0 - v)),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("e2f59a") if is_equal_approx(u, 0.5) else Color("57b83c").lerp(Color("9fdc4a"), 0.6 * v + 0.25 * float(roundi(v * 8.0) % 2)), false, false)
	m.stuff = ""
	m.tube([p + Vector3(0, 0.005, -0.07), p + Vector3(0.012, 0.012, -0.125)], [0.006, 0.004], Color("a5533a"), 5, 2)


## A long narrow one, rusty, curled up at the ends and put down crooked.
static func _wrong(m: MeshKit, p: Vector3) -> void:
	m.stuff = "leaf"
	var turn := Basis(Vector3.UP, 0.9)
	m.surf(4, 9, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		return p + turn * Vector3(x * 0.040 * sin(PI * clampf(v * 0.94 + 0.03, 0.0, 1.0)), 0.004 + 0.32 * pow(v - 0.45, 2.0) + 0.010 * absf(x), (v - 0.5) * 0.30),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("f0c070") if is_equal_approx(u, 0.5) else Color("c8632c").lerp(Color("8f3a22"), v), false, false)
	m.stuff = ""


## Small flags on a string, and three lights.
static func _bunting(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.stuff = "bark"
		m.tube([Vector3(s * 0.68, -0.05, 0.36), Vector3(s * 0.70, 0.86, 0.34)], [0.024, 0.017], TWIG, 6, 2)
	m.stuff = ""
	var hang := func(k: float) -> Vector3:
		return Vector3(lerpf(-0.70, 0.70, k), 0.84 + 0.40 * sin(k * PI) - 0.09 * absf(sin(k * PI * 2.0)), 0.34)
	m.tube(range(13).map(func(i: int) -> Vector3: return hang.call(i / 12.0)), range(13).map(func(_i: int) -> float: return 0.006), Color("f3e6cc"), 4, 24)
	m.stuff = "cloth"
	for i in 9:
		var p: Vector3 = hang.call((i + 0.75) / 10.5)
		var c: Color = [BLUE, Color("f6efdc"), Color("6fb4e8")][i % 3]
		m.surf(2, 2, func(u: float, v: float) -> Vector3: return p + Vector3((u - 0.5) * 0.085 * (1.0 - v), -0.105 * v, 0.006), c, false, false, func(_u: float, v: float) -> float: return 0.04 * v)
	m.stuff = "smooth"
	for k: float in [0.0, 0.5, 1.0]:
		var p: Vector3 = hang.call(k) + Vector3(0, -0.09, 0.02)
		m.glow = 1.0
		m.ball(p, Vector3(0.050, 0.060, 0.050), Color("ffdf94"), 9, 6)
		m.glow = 0.0
		m.ball(p + Vector3(0, 0.056, 0), Vector3(0.026, 0.014, 0.026), DARK, 7, 4)
	m.stuff = ""

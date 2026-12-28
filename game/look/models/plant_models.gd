class_name PlantModels
extends RefCounted
## Every plant at each stage: 0 seedling, 1 young, 2 grown. Gifts (flowers, berries, roots) are a separate mesh so
## they can disappear when picked. Meshes are made once and shared.

const WET := Color("54382a")
const DRY := Color("b48e68")

static var _made := {}
static var _parts := {}


## A dry one has pale soil, and its leaves hang if it is small.
static func body(id: String, stage: int, dry := false) -> ArrayMesh:
	return _mesh(id, stage, false, dry)


## The same for one of two on a square of a garden bed, where the earth it stands in must end at the boards.
static func in_a_bed(id: String, stage: int, dry := false) -> ArrayMesh:
	var key := "%s %d %s bed" % [id, stage, dry]
	if not _made.has(key):
		_made[key] = Better.moved(body(id, stage, dry), func(points: PackedVector3Array, colors: PackedColorArray) -> void:
			for i in points.size():
				if points[i].y < 0.07 and _is_soil(colors[i], DRY if dry else WET):
					points[i] *= Vector3(0.5, 1.0, 0.5))
	return _made[key]


static func gift(id: String) -> ArrayMesh:
	return _mesh(id, 2, true)


## A newly planted seedling in two parts: its soil, and the rest.
static func pieces(id: String) -> Array:
	if not _parts.has(id):
		var kit := MeshKit.new(hash(id) % 1000)
		_draw_body(kit, MeshKit.new(1), id, 0, true)
		_parts[id] = kit.split().map(func(p: Dictionary) -> Mesh: return p.mesh)
	return _parts[id]


## How high to float a label or a sparkle over it.
static func height(id: String, stage: int) -> float:
	id = Crosses.like(id)
	return 0.35 if stage == 0 else {"lilly_pilly": 2.0, "moonflower": 1.15, "taro": 0.9, "nest_fern": 0.75, "ginger": 1.35, "banana": 1.85}.get(id, ShorePlants.HEIGHT.get(id, FruitTrees.HEIGHT.get(id, NativeTrees.HEIGHT.get(id, 0.45)))) * (0.65 if stage == 1 else 1.0)


## A grown one with its flowers or fruit, drawn into something bigger, for the places where they grow wild.
static func grown(into: MeshKit, id: String) -> void:
	drawing(id).call(into, into, 1.0)


static func drawing(id: String) -> Callable:
	id = Crosses.like(id)
	return Callable(ShorePlants if ShorePlants.has(id) else FruitTrees if FruitTrees.has(id) else NativeTrees if NativeTrees.has(id) else PlantModels, "_" + id)


static func _mesh(id: String, stage: int, gifts: bool, dry := false) -> ArrayMesh:
	if Crosses.is_one(id):
		return _crossed(id, stage, gifts, dry)
	var key := "%s %d %s %s" % [id, stage, gifts, dry]
	var sculpted := Sculpt.mesh("plant_%s_%s" % [id, "gift" if gifts else str(stage)]) if stage > 0 else null
	if sculpted != null and not _made.has(key):
		_made[key] = Better.repainted(sculpted, _dry_soil) if dry else sculpted
	if not _made.has(key):
		var green := MeshKit.new(hash(id) % 1000 + stage)
		var fruit := MeshKit.new(hash(id) % 1000 + 7)
		_draw_body(green, fruit, id, stage, dry, not gifts)
		_made[key] = (fruit if gifts else green).mesh()
	return _made[key]


## A cross is the plant it takes after, with petals of its own colour.
static func _crossed(id: String, stage: int, gifts: bool, dry: bool) -> ArrayMesh:
	var from := Crosses.like(id)
	if not gifts:
		return _mesh(from, stage, false, dry)
	if not _made.has(id):
		var to := Color(Wardrobe.dyes()[id])
		_made[id] = Better.repainted(_mesh(from, stage, true), func(colors: PackedColorArray) -> void:
			for i in colors.size():
				colors[i] = _petal(colors[i], from, to))
	return _made[id]


## The middle of each of the daisies, as hues, which stays the gold it was.
const GOLD := {"pigface": [0.08, 0.17], "sea_daisy": [0.05, 0.108], "paper_daisy": [0.08, 0.118]}
const PETAL := {"pigface": Color("ea5a9d"), "sea_daisy": Color("fbd23c"), "paper_daisy": Color("fbdcc0"), "beach_glory": Color("b06ac4"), "moonflower": Color("fbf6e6"), "ginger": Color("d93c3a")}


## Whatever isn't a stem, a leaf or a golden middle, as light or as dark beside the others as it was.
static func _petal(c: Color, from: String, to: Color) -> Color:
	var gold: Array = GOLD.get(from, [1.0, 1.0])
	if c.g >= c.r and c.g >= c.b or c.s > 0.3 and c.h > gold[0] and c.h < gold[1]:
		return c
	var light := clampf(c.get_luminance() / PETAL[from].get_luminance(), 0.55, 1.3)
	return Color(to.r * light, to.g * light, to.b * light, c.a).clamp()


## The arrays of a plant and of its simpler copies (see Better.parts_of), less every triangle that is soil.
static func without_soil(parts: Array) -> Array:
	var colors: PackedColorArray = parts[0][Mesh.ARRAY_COLOR]
	var soil := PackedByteArray()
	soil.resize(colors.size())
	for i in colors.size():
		soil[i] = int(_is_soil(colors[i]))
	var left := func(corners: PackedInt32Array) -> PackedInt32Array:
		var out := PackedInt32Array()
		for i in range(0, corners.size(), 3):
			if soil[corners[i]] + soil[corners[i + 1]] + soil[corners[i + 2]] < 3:
				out.append_array(corners.slice(i, i + 3))
		return out
	var arrays: Array = parts[0].duplicate()
	arrays[Mesh.ARRAY_INDEX] = left.call(arrays[Mesh.ARRAY_INDEX])
	var simpler := {}
	for off: float in parts[1]:
		simpler[off] = left.call(parts[1][off])
	return [arrays, simpler]


static func _is_soil(c: Color, like := WET) -> bool:
	var k := c.v / like.v
	return absf(c.g - like.g * k) < 0.012 and absf(c.b - like.b * k) < 0.012 and absf(c.r - like.r * k) < 0.012


## Sculpted beds are WET, lighter or darker, and nothing else in a plant is that brown.
static func _dry_soil(colors: PackedColorArray) -> void:
	for i in colors.size():
		var c := colors[i]
		if _is_soil(c):
			var k := c.v / WET.v
			colors[i] = Color(DRY.r * k, DRY.g * k, DRY.b * k, c.a).clamp()


static func _draw_body(green: MeshKit, fruit: MeshKit, id: String, stage: int, dry: bool, soil := true) -> void:
	if soil and id in Cuttings.IN_WATER:  # A little mud, under the water.
		green.part(0, "soil")
		green.ball(Vector3(0, -0.05, 0), Vector3(0.20, 0.05, 0.19), DRY if dry else WET, 10, 4, 0.06)
	elif soil:
		green.part(0, "soil")
		green.ball(Vector3(0, -0.02, 0), Vector3(0.40, 0.09, 0.38), DRY if dry else WET, 12, 5, 0.06)
	green.part(1, "leaves")
	if stage == 0:
		_seedling(green, id, dry)
		return
	var draw := drawing(id)
	if draw.is_valid():
		draw.call(green, fruit, 0.62 if stage == 1 else 1.0)
	else:
		_crate(green)


static func _seedling(g: MeshKit, id: String, dry: bool) -> void:
	var leaf: Color = {"pigface": Color("7fae6a"), "moonflower": Color("7fa58c"), "lilly_pilly": Color("a6604a"), "ginger": Color("8a8a4a"), "banana": Color("9ccf5a")}.get(id, ShorePlants.LEAF.get(id, FruitTrees.LEAF.get(id, NativeTrees.LEAF.get(id, Color("7db35a")))))
	if id in Cuttings.IN_WATER:
		NativeTrees.pod(g, leaf)
		return
	if dry:
		leaf = leaf.lerp(Color("c9b06a"), 0.45)
		g.tube([Vector3.ZERO, Vector3(0.0, 0.17, 0), Vector3(0.07, 0.23, 0.02), Vector3(0.14, 0.19, 0.04)], [0.025, 0.022, 0.02, 0.018], leaf.darkened(0.1), 5, 8)
		for i in 4:
			var a := i * PI * 0.5 + 0.4
			g.blade(Vector3(0.12 - 0.03 * (i / 2), 0.20, 0.03), Vector3(cos(a) * 0.55, -0.75, sin(a) * 0.55) * 0.2, 0.07, leaf, leaf.lightened(0.2), 0.1, 0.03)
		return
	g.stick(Vector3.ZERO, Vector3(0.02, 0.22, 0), 0.025, Color("8fae62"), 5)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		g.blade(Vector3(0.02, 0.13 + 0.05 * (i / 2), 0), Vector3(cos(a), 0.6, sin(a)) * 0.24, 0.075, leaf, leaf.lightened(0.25), 0.1, 0.03)


static func _pigface(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(34 * k):
		var a := i * 2.4
		var r := 0.07 * sqrt(i) * k
		g.tube([Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(cos(a) * (r + 0.05), 0.13 * k, sin(a) * (r + 0.05)), Vector3(cos(a) * (r + 0.06), 0.22 * k, sin(a) * (r + 0.06))],
				[0.035, 0.04, 0.008], g.vary(Color("7fae6a")).lerp(Color("d98a6a"), 0.25 * float(i % 4 == 0)), 5, 3)
	for i in 8:
		var a := i * 2.4 + 0.3
		var r := 0.12 * sqrt(i)
		f.daisy(Vector3(cos(a) * r, 0.25, sin(a) * r), 0.15, Color("e8559a"), Color("fbe59a"), 10)


static func _sea_spinach(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(26 * k):
		var a := i * 2.4
		var r := 0.055 * sqrt(i) * k
		var c := g.vary(Color("4f9a5a"))
		g.blade(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(cos(a) * 0.55, 0.9, sin(a) * 0.55) * 0.42 * k, 0.095 * k, c, Color("a9d77f"), 0.15, 0.03)
	for i in 7:
		var a := i * 2.4
		var r := 0.13 * sqrt(i)
		f.blade(Vector3(cos(a) * r, 0.26, sin(a) * r), Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5) * 0.26, 0.10, Color("9fd86a"), Color("e8f7a8"), 0.1, 0.03)


static func _taro(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(9 * k):
		var a := i * 2.4
		var tip := Vector3(cos(a) * (0.10 + 0.021 * i), 0.44 + 0.055 * i, sin(a) * (0.10 + 0.021 * i)) * k
		g.tube([Vector3.ZERO, tip * Vector3(0.5, 0.8, 0.5), tip], [0.025, 0.02, 0.015], Color("8f7a5a"), 5, 3)
		var out := Vector3(cos(a), -0.25, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var c := g.vary(Color("4c9468"))
		g.surf(6, 5, func(u: float, v: float) -> Vector3:
			var w := 0.17 * k * sin(PI * pow(clampf(v * 0.93 + 0.05, 0, 1), 0.65))
			return tip + out * (v - 0.28) * 0.36 * k + across * (u - 0.5) * 2.0 * w + Vector3(0, -absf(u - 0.5) * 0.10 + 0.05 * sin(v * PI), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("b7dd9a"), 0.7 * smoothstep(0.10, 0.02, absf(u - 0.5)) + 0.2 * v),
			false, false, func(_u: float, v: float) -> float: return 0.015 + v * 0.03)
	for i in 3:
		var a := i * 2.1 + 0.5
		f.ball(Vector3(cos(a) * 0.27, 0.07, sin(a) * 0.25), Vector3(0.11, 0.12, 0.10), Color("b98a68"), 8, 6, 0.08)


static func _moonflower(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 3:
		var a := i * TAU / 3.0
		g.stick(Vector3(cos(a) * 0.24, 0, sin(a) * 0.24), Vector3(cos(a) * 0.05, 1.05 * k, sin(a) * 0.05), 0.022, Color("a98a66"), 5)
	var vine := func(t: float) -> Vector3:
		return Vector3(cos(t * 11.0) * (0.25 - 0.17 * t), t * 1.02 * k, sin(t * 11.0) * (0.25 - 0.17 * t))
	g.tube(range(9).map(func(i: int) -> Vector3: return vine.call(i / 8.0)), [0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.018, 0.015, 0.01], Color("5f8a62"), 5, 30)
	for i in int(26 * k):
		var t := i / (26.0 * k)
		var at: Vector3 = vine.call(t)
		g.blade(at, Vector3(at.x, 0.05, at.z).normalized() * 0.18 + Vector3(0, 0.05, 0), 0.085, g.vary(Color("4f8566")), Color("9cc79a"), 0.0, 0.03)
	f.glow = -0.55
	for i in 6:
		var at: Vector3 = vine.call(0.28 + i * 0.13)
		var out := Vector3(at.x, 0.12, at.z).normalized()
		var side := out.cross(Vector3.UP).normalized()
		f.surf(12, 3, func(u: float, v: float) -> Vector3:
			var r := 0.13 * v * (1.0 + 0.10 * cos(u * TAU * 5.0))
			return at + out * (0.05 + 0.10 * v * v) + (side * cos(u * TAU) + side.cross(out) * sin(u * TAU)) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("f4f1df").lerp(Color("ffffff"), v), true, false)
	f.glow = 0.0


static func _lilly_pilly(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.05, 0.55, 0) * k, Vector3(0, 1.1, 0.03) * k], [0.10 * k, 0.07 * k, 0.05 * k], Color("8a6650"), 6, 5)
	g.sway = 0.025
	for i in 12:
		var a := i * 2.4
		var r := (0.06 + 0.019 * i) * k
		var c := g.vary(Color("4f8a58"), 0.05).lerp(Color("c9705a"), 0.55 * float(i % 4 == 1))
		g.ball(Vector3(cos(a) * r, (1.80 - 0.062 * i + 0.10 * sin(i * 1.7)) * k, sin(a) * r), Vector3(0.24, 0.23, 0.23) * k, c, 8, 6, 0.1)
	f.sway = 0.025
	for i in 16:
		var a := i * 2.4
		var at := Vector3(cos(a) * 0.44, 1.30 + 0.24 * sin(i * 1.3), sin(a) * 0.43)
		for j in 3:
			f.ball(at + Vector3(0.05 * cos(j * 2.1), -0.05 * j, 0.05 * sin(j * 2.1)), 0.052, Color("e2589a").lerp(Color("f4a6c6"), 0.3 * j), 6, 4)


## A nest of broad, wavy straps. What it gives is the soft brown fibre from its middle.
static func _nest_fern(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(15 * k):
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var long := (0.50 + 0.012 * i) * k
		var steep := 1.35 - 0.045 * i
		var c := g.vary(Color("5fae4e"), 0.05)
		g.surf(4, 7, func(u: float, v: float) -> Vector3:
			var w := (0.035 + 0.095 * sin(PI * pow(clampf(v * 0.94 + 0.03, 0, 1), 0.8))) * k * (1.0 + 0.10 * sin(v * 21.0 + i))
			return out * (0.05 + long * v * (0.42 + 0.42 * v)) + Vector3(0, 0.03 + long * steep * (v - 0.36 * v * v) - absf(u - 0.5) * -0.05, 0) + across * (u - 0.5) * 2.0 * w,
			func(u: float, v: float, _p: Vector3) -> Color: return (Color("5a4636") if absf(u - 0.5) < 0.13 and v < 0.72 else c.lerp(Color("c6e88a"), 0.45 * v)),
			false, false, func(_u: float, v: float) -> float: return v * v * 0.03)
	for i in 9:
		var a := i * 2.4 + 0.5
		var r := 0.03 + 0.012 * i
		f.tube([Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(cos(a) * r * 1.5, 0.24, sin(a) * r * 1.5), Vector3(cos(a) * r * 2.4, 0.33, sin(a) * r * 2.4), Vector3(cos(a) * r * 2.6, 0.27, sin(a) * r * 2.6)],
				[0.022, 0.026, 0.024, 0.016], Color("b9854e").lerp(Color("e0b679"), 0.12 * i), 5, 8)


## Tall leafy canes, and the flowers on canes of their own.
static func _ginger(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(6 * k + 0.5):
		var a := i * 2.4
		var foot := Vector3(cos(a) * 0.13, 0, sin(a) * 0.13)
		var top := foot + Vector3(cos(a) * 0.20, 1.18 + 0.10 * sin(i * 2.0), sin(a) * 0.20) * k
		var bent := foot.lerp(top, 0.55) + Vector3(0, 0.08, 0) * k
		g.tube([foot, bent, top], [0.026 * k, 0.022 * k, 0.012 * k], Color("7e9a4c"), 5, 5)
		for j in 6:
			var t := 0.34 + j * 0.13
			var at := foot.lerp(top, t) + Vector3(0, 0.05 * sin(t * PI), 0)
			var way := a + (0.9 if j % 2 else -0.9)
			var out := Vector3(cos(way), 0.25, sin(way))
			var across := out.cross(Vector3.UP).normalized()
			var c := g.vary(Color("3f8f52"), 0.05)
			g.surf(2, 4, func(u: float, v: float) -> Vector3:
				var w := 0.055 * k * sin(PI * clampf(v * 0.92 + 0.05, 0, 1))
				return at + out * v * 0.34 * k + Vector3(0, -0.16 * v * v * k - absf(u - 0.5) * 0.03, 0) + across * (u - 0.5) * 2.0 * w,
				func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("b5dc82"), 0.35 * v + 0.35 * float(absf(u - 0.5) < 0.1)), false, false,
				func(_u: float, v: float) -> float: return 0.01 + v * 0.03)
	for i in 3:
		var a := i * TAU / 3.0 + 0.6
		var head := Vector3(cos(a) * 0.31, 0.62 + 0.13 * i, sin(a) * 0.31)
		f.tube([Vector3(cos(a) * 0.20, 0.0, sin(a) * 0.20), head * Vector3(0.95, 0.5, 0.95), head], [0.018, 0.016, 0.018], Color("8a9a50"), 5, 4)
		for ring in 3:
			for j in 7:
				var b := j * TAU / 7.0 + ring * 0.45
				var lean := 0.95 - 0.36 * ring
				f.blade(head + Vector3(0, 0.02 * ring, 0), Vector3(cos(b) * lean, 0.55 + 0.35 * ring, sin(b) * lean).normalized() * (0.15 - 0.012 * ring), 0.040, Color("c9283f"), Color("f58a86"), 0.10, 0.01)
		f.ball(head + Vector3(0, 0.07, 0), Vector3(0.042, 0.075, 0.042), Color("e0475a"), 8, 6)


## A soft trunk, big arching leaves, and one hanging bunch.
static func _banana(g: MeshKit, f: MeshKit, k: float) -> void:
	var top := Vector3(0.02, 1.12, 0) * k
	g.tube([Vector3.ZERO, Vector3(0.01, 0.55, 0) * k, top], [0.115 * k, 0.095 * k, 0.06 * k], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("8f9a58").lerp(Color("a8bf62"), v), 9, 6)
	for i in int(7 * k + 0.5):
		var a := i * 2.4 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var rise := (0.62 - 0.05 * i) * k
		var c := g.vary(Color("62ad4a"), 0.05)
		g.surf(4, 8, func(u: float, v: float) -> Vector3:
			var w := 0.155 * k * pow(sin(PI * clampf(v * 0.80 + 0.17, 0, 1)), 0.7) * smoothstep(0.0, 0.18, v + 0.03)
			return top + out * (0.03 + 0.60 * v) * k + Vector3(0, rise * sin(v * 2.35) - 0.12 * v * v * k + absf(u - 0.5) * 0.10 * k, 0) + across * (u - 0.5) * 2.0 * w,
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("d9ec8e"), 0.30 * v + 0.45 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return 0.01 + v * v * 0.05)
	var hang := Vector3(0.24, 1.10, 0.20)
	f.tube([Vector3(0.03, 1.12, 0.02), hang + Vector3(-0.03, 0.09, -0.03), hang, hang + Vector3(0.02, -0.42, 0.02)], [0.028, 0.028, 0.024, 0.016], Color("8a9a50"), 6, 10)
	for ring in 3:
		for j in 6:
			var b := j * TAU / 6.0 + ring * 0.5
			var out := Vector3(cos(b), 0, sin(b))
			var from := hang + Vector3(0, -0.05 - ring * 0.095, 0) + out * 0.03
			f.tube([from, from + out * 0.075 + Vector3(0, 0.01, 0), from + out * 0.085 + Vector3(0, 0.085, 0)], [0.022, 0.030, 0.012], Color("f0cb45").lerp(Color("b9cf55"), 0.25 * ring), 6, 5)
	f.ball(hang + Vector3(0.02, -0.47, 0.02), Vector3(0.05, 0.095, 0.05), Color("8c3a5a"), 9, 7)


static func _crate(g: MeshKit) -> void:
	g.box(Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), Color("a98a66"))
	g.box(Vector3(0, 0.62, 0), Vector3(0.8, 0.06, 0.8), Color("c9b48a"))

class_name KnittingModels
extends RefCounted
## The knitting basket and what comes out of it: balls of wool, needles, fat stitches, and the pattern in the knitting.

const ACROSS := 13  ## Stitches in a row.
## The colours in the basket, by the flower they are dyed with, and where each ball lies.
const WOOL := ["moonflower", "pigface", "sea_daisy", "ginger", "coast_rosemary", "sea_spinach", "beach_glory"]
const LIES := [Vector3(0.0, 0.345, 0.02), Vector3(-0.195, 0.29, 0.03), Vector3(-0.105, 0.288, 0.178), Vector3(0.10, 0.288, 0.18),
	Vector3(0.195, 0.29, 0.045), Vector3(0.17, 0.275, -0.135), Vector3(-0.17, 0.275, -0.135)]
const BALL := 0.100
const RIM := 0.30
const WIDE := 0.36
const MATT := -2.9  ## Wool is lit softly from all round and has no specks of clay in it.
const CANE := Color("c99a5b")
const WOOD := Color("8a5a3c")
const EVERY := 54  ## Rows until the same patterns come round again.
const DOTS := ["X.X.X.X.X.X.X", ".............", ".X.X.X.X.X.X."]
const WAVES := ["X.....XXX....", "XX...XX.XX...", ".XX.XX...XX.X", "..XXX.....XXX"]
const CRABS := ["..X.X...X.X..", ".X.XXXXXXX.X.", "...XXXXXXX...", ".X.XXXXXXX.X.", ".XX..X.X..XX.", ".X...X.X...X.", "XX.........XX"]

static var _kept := {}


static func make_all() -> void:
	ObjectModels.get_mesh("knitting_basket")
	for name: String in ["basket", "needle", "stitch"]:
		get_mesh(name)
	for i in WOOL.size():
		get_mesh("ball%d" % i)


static func get_mesh(name: String) -> ArrayMesh:
	if not _kept.has(name):
		var m := MeshKit.new(hash(name) % 1000)
		if name.begins_with("ball"):
			ball(m, Vector3.ZERO, colour(WOOL[int(name.trim_prefix("ball"))]), int(name.trim_prefix("ball")))
		else:
			Callable(KnittingModels, "_" + name).call(m)
		_kept[name] = m.mesh()
	return _kept[name]


## A ball of any wool, wound one of seven ways.
static func ball_of(key: String, way: int) -> ArrayMesh:
	var name := "of.%s.%d" % [Knitted.dye_of(key), way]
	if not _kept.has(name):
		var m := MeshKit.new(100 + way)
		ball(m, Vector3.ZERO, colour(key), way)
		_kept[name] = m.mesh()
	return _kept[name]


static func colour(wool: String) -> Color:
	return Color(Wardrobe.dyes().get(Knitted.dye_of(wool), "f4f0e4")).lerp(Color("f6e6cc"), 0.13)  # Wool takes a dye more softly than cloth.


static var _matt: ShaderMaterial


## The paint of everything else without its shine, for stitches so small that a shine on each would glitter.
static func matt(look: Look) -> ShaderMaterial:
	if _matt == null:
		var shiny := "float coat = how.z * (1.0 - 0.5 * leaf) * (1.0 - fill * 0.8);"
		if not look.paint.shader.code.contains(shiny):
			return look.paint
		_matt = look.paint.duplicate()
		_matt.shader = Shader.new()
		_matt.shader.code = look.paint.shader.code.replace(shiny, "float coat = 0.04;")
	return _matt


# --- The pattern ------------------------------------------------------------------------------------------------------


## Which pattern a row belongs to, how far up in it, and how high it is, or nothing. Patterns come by themselves.
static func band(row: int) -> Array:
	var at := posmod(row, EVERY)
	for each: Array in [[7, DOTS], [21, WAVES], [36, CRABS]]:
		if at >= each[0] and at < each[0] + each[1].size():
			return [each[1], at - int(each[0])]
	return []


static func other(wool: String) -> String:
	wool = Knitted.dye_of(wool)
	return "coast_rosemary" if wool == "moonflower" else ("beach_glory" if wool == "sea_daisy" else "moonflower")


## The wool of one stitch.
static func at_stitch(row: int, i: int, wool: String) -> String:
	var b := band(row)
	return other(wool) if not b.is_empty() and b[0][b[1]][i] == "X" else wool


# --- Models -----------------------------------------------------------------------------------------------------------


## As it stands in the garden, with the needles put away in the wool.
static func _knitting_basket(m: MeshKit) -> void:
	_basket(m)
	m.part(3, "hang")
	for i in WOOL.size():
		ball(m, LIES[i], colour(WOOL[i]), i, 3)
	for s: float in [-1.0, 1.0]:
		m.xf = Transform3D(Basis.from_euler(Vector3(-0.42, 0.0, s * 0.62)), Vector3(s * -0.03, 0.27, -0.01 + s * 0.03))
		_needle(m)
	m.xf = Transform3D.IDENTITY


## Cane woven over and under, a rolled rim, two ears, and the end of a scarf over the front.
static func _basket(m: MeshKit) -> void:
	m.part(1, "shape")
	var round_ := func(a: float, r: float, y: float) -> Vector3: return Vector3(cos(a) * r, y, sin(a) * r)
	m.surf(40, 12, func(u: float, v: float) -> Vector3:
		var over := 1.0 if (roundi(u * 40.0) + roundi(v * 12.0)) % 2 else -1.0
		return round_.call(u * TAU, lerpf(0.275, WIDE - 0.012, pow(v, 0.7)) + 0.012 * over, 0.015 + (RIM - 0.02) * v),
		func(u: float, v: float, _p: Vector3) -> Color:
			return CANE.lightened(0.14) if (roundi(u * 40.0) + roundi(v * 12.0)) % 2 else CANE.darkened(0.34), true)
	for y: float in [0.025, RIM]:
		var r := 0.285 if y < 0.1 else WIDE
		var thick := 0.022 if y < 0.1 else 0.032
		m.tube(range(17).map(func(i: int) -> Vector3: return round_.call(i * TAU / 16.0, r, y)), range(17).map(func(_i: int) -> float: return thick),
				func(_u: float, v: float, _p: Vector3) -> Color: return WOOD.lightened(0.10 if int(v * 47.9) % 2 else 0.0), 6, 32)
	m.surf(20, 2, func(u: float, v: float) -> Vector3: return round_.call(u * TAU, (WIDE - 0.01) * v, 0.19), Color("5f4334"), true, false)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.35, 0.27, -0.10), Vector3(s * 0.42, 0.37, -0.06), Vector3(s * 0.42, 0.37, 0.06), Vector3(s * 0.35, 0.27, 0.10)], [0.02, 0.022, 0.022, 0.02], WOOD, 7, 12)
	m.part(2, "drape")
	_scarf_end(m)


const END_AT := Vector3(0.0, 0.21, 0.42)  ## The middle of the end that hangs out, for a thumb.


static func _scarf_end(m: MeshKit) -> void:
	var way := [Vector3(0, 0.30, 0.25), Vector3(0, 0.352, 0.345), Vector3(0, 0.335, 0.405), Vector3(0, 0.24, 0.425), Vector3(0, 0.115, 0.42)]
	var place := func(t: float) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * (way.size() - 1)
		var k := mini(int(x), way.size() - 2)
		return (way[k] as Vector3).lerp(way[k + 1], x - k)
	var rows := 9
	m.glow = MATT
	m.surf(1, 12, func(u: float, v: float) -> Vector3: return place.call(v) + Vector3((u - 0.5) * 0.20, -0.004, -0.004), colour("moonflower").darkened(0.45), false, false)
	for i in rows:  # Big stitches, each a V of two strands.
		var top: Vector3 = place.call((i - 0.25) / rows)
		var low: Vector3 = place.call((i + 1.0) / rows)
		var c := colour("ginger") if i in [2, 3, 7] else colour("moonflower")
		for j in 4:
			var x := (j - 1.5) * 0.052
			for s: float in [-1.0, 1.0]:
				m.tube([low + Vector3(x + s * 0.006, 0, 0.004), top + Vector3(x + s * 0.020, 0, 0.004)], [0.0135, 0.0145], c, 4, 1)
	for j in 6:
		var x := (j - 2.5) * 0.036
		m.tube([Vector3(x, 0.115, 0.42), Vector3(x * 1.15, 0.07, 0.425), Vector3(x * 1.35, 0.022, 0.432)], [0.013, 0.016, 0.012], colour("ginger" if j % 2 else "moonflower"), 5, 3)
	m.glow = 0.0


## A ball with the wool wound round it in fat strands.
static func ball(m: MeshKit, at: Vector3, color: Color, i: int, sides := 4) -> void:
	m.glow = MATT
	m.ball(at, BALL * 0.97, color.darkened(0.16), 10, 6)
	var turned := Basis.from_euler(Vector3(i * 1.7, i * 2.3, i * 0.9))
	for set_ in 2:
		var b := turned * Basis.from_euler(Vector3(1.25 * set_, 0.5 * set_, 0))
		for j in 5:
			var h := (j - 2) * 0.40
			var r := cos(h) * BALL
			var up := sin(h) * BALL
			var shade := m.vary(color, 0.03)
			m.tube(range(11).map(func(q: int) -> Vector3: return at + b * Vector3(cos(q * TAU / 10.0) * r, up, sin(q * TAU / 10.0) * r)),
					range(11).map(func(_q: int) -> float: return 0.0195 + 0.001 * set_), shade, sides, 9)
	m.glow = 0.0


const NEEDLE := 0.52


## Lies along +y from its knob to its point.
static func _needle(m: MeshKit) -> void:
	m.tube([Vector3(0, 0, 0), Vector3(0, NEEDLE * 0.5, 0), Vector3(0, NEEDLE * 0.9, 0), Vector3(0, NEEDLE, 0)], [0.0135, 0.0135, 0.0125, 0.004], Color("e8c48c"), 9, 8)
	m.ball(Vector3.ZERO, 0.027, Color("d9694a"), 10, 7)


## One stitch: a V of two fat strands. One unit is the width of a stitch, up is along the knitting, z is towards the eye.
## Darker low down, where strands lie over each other.
static func _stitch(m: MeshKit) -> void:
	m.glow = MATT
	for s: float in [-1.0, 1.0]:
		var path := [Vector3(s * 0.10, -0.62, -0.10), Vector3(s * 0.21, -0.22, 0.12), Vector3(s * 0.33, 0.22, 0.14), Vector3(s * 0.42, 0.62, -0.06)]
		m.tube(path, [0.16, 0.265, 0.265, 0.15], func(_u: float, v: float, p: Vector3) -> Color:
			var open_ := smoothstep(-0.14, 0.20, p.z) * lerpf(0.75, 1.0, smoothstep(0.0, 0.5, v))
			return Color(1, 1, 1, lerpf(0.45, 1.0, open_)) * Color(lerpf(0.72, 1.0, open_), lerpf(0.72, 1.0, open_), lerpf(0.72, 1.0, open_), 1.0), 5, 2)
	m.glow = 0.0

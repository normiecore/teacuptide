extends RefCounted
## Lights made of other things (core/layered.gd). See FurnitureModels for what the constants here mean.

const HEIGHT := {"paper_lantern": 0.75, "paper_lantern_off": 0.75, "hung_paper_lantern": 1.80, "hung_paper_lantern_off": 1.80}
const LAMPS := {"paper_lantern": [Vector3(0, 0.30, 0), 0.80], "hung_paper_lantern": [Vector3(0, 1.36, -0.20), 0.80]}
const UNDER := {"paper_lantern": [0.30, 0.30, 0.80], "hung_paper_lantern": []}
const TOUCH := {"paper_lantern": [Vector3(0, 0.30, 0)], "hung_paper_lantern": [Vector3(0, 1.40, -0.22)]}
const MATTER := {"paper_lantern": "metal", "hung_paper_lantern": "metal"}

const PAPER := Color("f6ecd2")
const COPPER := Color("b8683c")
const PRESSED := Color("8c9a5e")  ## The leaves, which have dried paler than they grew.
## The two flowers in its picture. In one somebody has made, the colours of theirs take the places of these: _with_flowers().
const FIRST := "pigface"
const SECOND := "coast_rosemary"
const HANGS := Vector3(0, 1.06, -0.22)  ## Where the foot of one on a wall is.
const PANELS := 6
const SHAPE := [[0.070, 0.130], [0.125, 0.182], [0.200, 0.212], [0.300, 0.220], [0.400, 0.205], [0.475, 0.165], [0.520, 0.120]]  ## Its paper: [height, radius].


static func own_look(thing: Dictionary) -> String:
	var flowers := Layered.parts(thing).filter(func(p: Variant) -> bool: return p is Dictionary and Wardrobe.dyes().has(Layered.bare(p))).map(Layered.bare)
	return ",".join(flowers.slice(0, 2))


static func own_mesh(id: String, own: String) -> ArrayMesh:
	var flowers := own.split(",")
	return _with_flowers(ObjectModels.get_mesh(id), flowers[0], flowers[-1])


## The lantern in its picture with two other flowers in it. All of its paper is a mixture of three colours, so each point
## is taken apart into how much there is of each, and put together again with the new ones. Copper and leaves are not such
## a mixture and stay. This way it keeps the simpler copies that were made of it.
static func _with_flowers(mesh: ArrayMesh, first: String, second: String) -> ArrayMesh:
	var dyes := Wardrobe.dyes()
	var apart := Basis(_v(PAPER), _v(Color(dyes[FIRST])), _v(Color(dyes[SECOND]))).inverse()
	var to := Basis(_v(PAPER), _v(Color(dyes[first])), _v(Color(dyes[second])))
	return Better.repainted(mesh, func(colors: PackedColorArray) -> void:
		for i in colors.size():
			var of := apart * _v(colors[i])
			if minf(of.x, minf(of.y, of.z)) > -0.04 and absf(of.x + of.y + of.z - 1.0) < 0.04:
				var new := to * of
				colors[i] = Color(new.x, new.y, new.z, colors[i].a))


static func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _paper_lantern(m: MeshKit) -> void: _lantern(m, true)
static func _paper_lantern_off(m: MeshKit) -> void: _lantern(m, false)
static func _hung_paper_lantern(m: MeshKit) -> void: _on_wall(m, true)
static func _hung_paper_lantern_off(m: MeshKit) -> void: _on_wall(m, false)


## The same on a copper arm.
static func _on_wall(m: MeshKit, lit: bool) -> void:
	m.part(1, "set")
	m.stuff = "brass"
	m.ball(Vector3(0, 1.74, -0.46), Vector3(0.05, 0.07, 0.022), COPPER, 10, 5)
	m.tube([Vector3(0, 1.71, -0.45), Vector3(0, 1.78, -0.36), Vector3(0, 1.79, -0.27), Vector3(0, 1.765, -0.22), Vector3(0, 1.75, -0.20)], [0.014, 0.013, 0.012, 0.011, 0.009], COPPER, 5, 9)
	m.xf = Transform3D(Basis.IDENTITY, HANGS)
	_lantern(m, lit)
	m.xf = Transform3D.IDENTITY


static func _wide(y: float) -> float:
	for i in SHAPE.size() - 1:
		if y <= SHAPE[i + 1][0]:
			return lerpf(SHAPE[i][1], SHAPE[i + 1][1], clampf((y - SHAPE[i][0]) / (SHAPE[i + 1][0] - SHAPE[i][0]), 0.0, 1.0))
	return SHAPE[-1][1]


## A point on the paper: `a` is how far round from the front, and `out` how far off it.
static func _on(a: float, y: float, out := 0.0) -> Vector3:
	var r := _wide(y) + out
	return Vector3(sin(a) * r, y, cos(a) * r)


## Paper round six bent wires, with a flower pressed into it between each two. The first flower and the second take turns.
static func _lantern(m: MeshKit, lit: bool) -> void:
	var dyes := Wardrobe.dyes()
	var tones := [Color(dyes[FIRST]), Color(dyes[SECOND])]
	m.part(2, "light")
	m.stuff = "smooth"
	m.glow = 1.62 if lit else 0.0
	m.surf(PANELS * 3, SHAPE.size() - 1, func(u: float, v: float) -> Vector3:
		return _on(u * TAU - PI / PANELS, SHAPE[roundi(v * (SHAPE.size() - 1))][0]), func(u: float, v: float, _p: Vector3) -> Color:
			var panel := u * PANELS
			var side := absf(fposmod(panel, 1.0) - 0.5) * 2.0  # 0 in the middle of a panel, 1 at its wires.
			var its: Color = tones[int(panel) % 2]
			var next: Color = tones[(int(panel) + (1 if fposmod(panel, 1.0) > 0.5 else PANELS - 1)) % 2]
			return PAPER.lerp(its.lerp(next, 0.5 * smoothstep(0.5, 1.0, side)), 0.34 + 0.22 * smoothstep(0.25, 0.75, absf(v - 0.5) * 2.0)), true)
	for i in PANELS:
		_pressed(m, i * TAU / PANELS, tones[i % 2], i, lit)
	m.glow = 0.0
	m.part(3, "set")
	m.stuff = "brass"
	for i in PANELS:
		var a := (i + 0.5) * TAU / PANELS
		m.tube(SHAPE.map(func(at: Array) -> Vector3: return _on(a, at[0], 0.003)), SHAPE.map(func(_at: Array) -> float: return 0.0065), COPPER, 3, 6)
	HomeKit.turned(m, Vector3.ZERO, [[0.030, 0.0], [0.030, 0.120], [0.045, 0.146], [0.078, 0.142], [0.080, 0.126]], COPPER, 12)
	HomeKit.turned(m, Vector3.ZERO, [[0.512, 0.118], [0.516, 0.134], [0.534, 0.134], [0.556, 0.086], [0.590, 0.050], [0.596, 0.0]], COPPER, 12)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.ball(Vector3(sin(a) * 0.110, 0.020, cos(a) * 0.110), Vector3(0.026, 0.022, 0.026), COPPER, 5, 3)
	m.part(4, "hang")
	m.tube([Vector3(-0.134, 0.525, 0), Vector3(-0.128, 0.610, 0), Vector3(-0.070, 0.690, 0), Vector3(0, 0.715, 0), Vector3(0.070, 0.690, 0), Vector3(0.128, 0.610, 0), Vector3(0.134, 0.525, 0)], [0.008, 0.008, 0.008, 0.010, 0.008, 0.008, 0.008], COPPER, 4, 9)
	m.stuff = ""


## One flower with its stalk and two leaves, flat against the paper and only just raised from it. The first is open like a
## daisy, the second has five round petals.
static func _pressed(m: MeshKit, a: float, tone: Color, which: int, lit: bool) -> void:
	var y := 0.325 + 0.022 * float([0, 1, -1][which % 3])
	var many := 8 if which % 2 == 0 else 5
	var long := 0.074 if which % 2 == 0 else 0.066
	var broad := 0.019 if which % 2 == 0 else 0.033
	m.glow = 1.30 if lit else 0.0
	m.stuff = "leaf"
	_flat(m, a, y - 0.085, Vector2(0.004 * (which % 3 - 1), -0.085), 0.085, 0.004, PRESSED, PRESSED)
	for side: float in [-1.0, 1.0]:
		_flat(m, a, y - 0.105 - 0.018 * side, Vector2(side * 0.034, 0.018), 0.036, 0.013, PRESSED, PRESSED.darkened(0.12))
	m.stuff = "petal"
	for i in many:
		var turn := i * TAU / many + which * 0.7
		_flat(m, a, y, Vector2(sin(turn), cos(turn)) * long * 0.56, long * 0.52, broad, PAPER.lerp(tone, 0.80), tone)
	m.glow = 1.55 if lit else 0.0
	_flat(m, a, y, Vector2(0, 0.0001), 0.017, 0.017, PAPER.lerp(tone, 0.25), PAPER.lerp(tone, 0.45), 0.006)


## A leaf or a petal as an oval, its middle `off` from a point on the paper: how long, how broad, and its colours from the
## middle to the edge.
static func _flat(m: MeshKit, a: float, y: float, off: Vector2, long: float, broad: float, middle: Color, edge: Color, out := 0.003) -> void:
	var way := off.normalized()
	var side := Vector2(-way.y, way.x)
	m.surf(6, 1, func(u: float, v: float) -> Vector3:
		var p := off + (way * cos(u * TAU) * long + side * sin(u * TAU) * broad) * v
		return _on(a + p.x / _wide(y + p.y), y + p.y, out + 0.003 * (1.0 - v)), func(_u: float, v: float, _p: Vector3) -> Color: return middle.lerp(edge, v), true)

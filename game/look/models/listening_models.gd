class_name ListeningModels
extends RefCounted
## The shell on Long Sand that is as high as a person, its inside, and what is found in its last room. In metres.

const CREAM := Color("fff1d6")
const BRICK := Color("d9694a")
const GLAZE := Color("6fa3ab")
const GOLD := Color("f2c14e")
const PLUM := Color("8a5a86")
const INK := Color("231f2a")
const WOOD := Color("a57a52")
const FILL := -2.6
const PER_TURN := 2.1  ## How much larger it is a turn further out.
const ROUND := 7.0  ## From the middle of the spiral to the middle of the passage, where the view is.
const TUBE := 2.35  ## Half as wide as the passage is there.
const TURNS := 2.6  ## From its mouth to the last room.
const ROOM := 5.4
const FLOOR := -1.50
const BOTTLES := 7

static var _made := {}


static func piece(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		m.keep_shape = true
		_draw(m, id)
		_made[id] = m.mesh()
	return _made[id]


static func _draw(m: MeshKit, id: String) -> void:
	match id:
		"shell": _shell(m)
		"floor": _floor(m)
		"pool": _disc(m, 3.4, Color("16344e"))
		"mushroom": _mushroom(m)
		"snail": _snail(m)
		"drop":
			m.stuff = "smooth"
			m.ball(Vector3.ZERO, Vector3(0.035, 0.07, 0.035), Color("a9dbe6"), 7, 6)
		"small_cloud":
			m.stuff = "smooth"
			for each: Array in [[0, 0, 0, 0.55], [0.62, -0.05, 0.05, 0.42], [-0.62, -0.06, 0.0, 0.44], [1.08, -0.10, 0.0, 0.26], [-1.10, -0.10, 0.05, 0.28], [0.25, 0.28, -0.1, 0.38], [-0.3, 0.25, 0.05, 0.36]]:
				m.ball(Vector3(each[0], each[1], each[2]), Vector3(each[3], each[3] * 0.8, each[3]), func(_u: float, v: float, _p: Vector3) -> Color: return Color("fffaf2").lerp(Color("a7a9cc"), smoothstep(0.4, 0.95, v)), 14, 10)
		"moon": m.ball(Vector3.ZERO, 0.85, CREAM, 40, 26)
		"moon_face": _moon_face(m)
		"moon_spots": _moon_spots(m)
		"player0", "player1", "player2": _player(m, int(id.right(1)))
		"player_shell0", "player_shell1", "player_shell2": _player_shell(m, int(id.right(1)))
		"chair": _chair(m)
		"reader": _reader(m)
		"paper": _paper(m)
		"standard_lamp": _standard_lamp(m)
		"track": _track(m)
		"engine": _engine(m)
		"wagon": _wagon(m)
		"platform": _platform(m)
		_:
			if id.begins_with("bottle"):
				_bottle(m, int(id.right(1)))


# --- The shell itself -------------------------------------------------------------------------------------------------


## Where its mouth is, and which way it looks: along +z.
const MOUTH := Vector3(0.34, 0.66, 0.62)


## With fewer pieces round it and along it, for the small one that stands at home.
static func _shell(m: MeshKit, round_ := 26, along := 110) -> void:
	m.stuff = "thrown"
	var turns := 3.4
	var spine := func(t: float) -> Array:  # Middle of the tube, how thick it is.
		var a := (t - 1.0) * turns * TAU + 0.0
		var g := pow(2.05, (t - 1.0) * turns)
		return [Vector3(cos(a) * 0.62 * g - 0.28, 0.66 + 1.02 * (1.0 - g), sin(a) * 0.62 * g), 0.60 * g, a, g]
	m.surf(round_, along, func(u: float, v: float) -> Vector3:
		var s: Array = spine.call(v)
		var out := Vector3(cos(s[2]), 0, sin(s[2]))
		var a := u * TAU
		var r: float = s[1] * (1.0 + 0.035 * sin(v * turns * TAU * 7.0) + 0.16 * smoothstep(0.985, 1.0, v))
		var shape := out * cos(a) * r + Vector3.UP * sin(a) * r * 1.08
		return s[0] + shape,
		func(u: float, v: float, _p: Vector3) -> Color:
			var band := fposmod(v * turns * 7.0 + 0.10 * sin(u * TAU * 3.0), 1.0)
			var c := CREAM.lerp(Color("e2a07c"), smoothstep(0.30, 0.42, band) * smoothstep(0.80, 0.68, band))
			c = c.lerp(BRICK, smoothstep(0.55, 0.95, sin((u + 0.06) * TAU)) * 0.55)
			return c.lerp(Color("f6b7a8"), smoothstep(0.975, 0.99, v)), true)
	# Its lip and its throat, with light at the back.
	m.stuff = "smooth"
	m.surf(30, 9, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k: float = [1.16, 1.24, 1.16, 1.00, 0.90, 0.78, 0.62, 0.42, 0.22, 0.0][roundi(v * 9.0)]
		var deep: float = [0.0, 0.05, 0.09, 0.04, -0.06, -0.20, -0.34, -0.46, -0.54, -0.56][roundi(v * 9.0)]
		return MOUTH + Vector3(cos(a) * 0.60 * k, sin(a) * 0.65 * k, -0.62 + deep + 0.02),
		func(_u: float, v: float, _p: Vector3) -> Color: return [Color("ffd9c8"), Color("ffd9c8"), Color("ffcdbd"), Color("f7b0a6"), Color("ea9595"), Color("d97b8c"), Color("b8627f"), Color("8f4f76"), Color("6b4069"), Color("6b4069")][roundi(v * 9.0)], true, false)


## The passage from its mouth inwards. Each turn is the same as the last, only smaller, so that turning and growing it
## at once is the same as walking in. UV.x goes round the passage, UV.y along it, in turns.
static func passage() -> ArrayMesh:
	if _made.has("passage"):
		return _made.passage
	var round_ := 28
	var along := 150
	var colors := [Color("ffe9d2"), Color("f7b9a4"), Color("d68fae"), Color("7d79b8"), Color("4c86a8"), Color("3f7f8e")]
	_made.passage = _inside(round_, along, func(u: float, v: float) -> Vector3:
		var turn := lerpf(-0.8, TURNS, v)
		var a := turn * TAU
		var size := pow(PER_TURN, -turn)
		var out := Vector3(cos(a), 0, sin(a))
		var b := u * TAU
		var r := TUBE * size
		return out * (ROUND * size + cos(b) * r) + Vector3.UP * sin(b) * r,
		func(_u: float, v: float) -> Color:
			var x := clampf(v * 1.15 - 0.15, 0.0, 0.999) * (colors.size() - 1)
			var c: Color = colors[int(x)].lerp(colors[int(x) + 1], x - int(x))
			return c,
		func(v: float) -> float: return lerpf(-0.8, TURNS, v))
	return _made.passage


## The last room: a round one.
static func room() -> ArrayMesh:
	if not _made.has("room"):
		_made.room = _inside(40, 24, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := ROOM * sin(v * PI)
			return Vector3(cos(a) * r, ROOM * (0.62 if v < 0.5 else 1.2) * cos(v * PI) + 1.1, sin(a) * r),
			func(_u: float, v: float) -> Color: return Color("ffe2c2").lerp(Color("eeb4c6"), smoothstep(0.06, 0.20, v)).lerp(Color("8d9fdc"), smoothstep(0.20, 0.36, v)).lerp(Color("4f8fc4"), smoothstep(0.36, 0.56, v)),
			func(v: float) -> float: return v)
	return _made.room


## The doorway between them, from the end of the passage to just inside the room, no lower than its floor.
static func doorway() -> ArrayMesh:
	if not _made.has("doorway"):
		_made.doorway = _inside(40, 5, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(TUBE + 0.02, 1.47, smoothstep(0.0, 1.0, v))
			return Vector3(cos(a) * r, maxf(sin(a) * r, lerpf(-2.4, -1.15, v)), 6.02 - 1.2 * v),
			func(_u: float, v: float) -> Color: return Color("3f7f8e").lerp(Color("ffe6cc"), smoothstep(0.55, 0.65, v)),
			func(v: float) -> float: return v)
	return _made.doorway


## A surface seen from within.
static func _inside(nu: int, nv: int, shape: Callable, color: Callable, along: Callable) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var p: Vector3 = shape.call(u, v)
			var du: Vector3 = shape.call(u + 0.004, v) - shape.call(u - 0.004, v)
			var dv: Vector3 = shape.call(u, minf(v + 0.004, 1.0)) - shape.call(u, maxf(v - 0.004, 0.0))
			points.append(p)
			normals.append(dv.cross(du))
			colors.append(color.call(u, v))
			uvs.append(Vector2(u, along.call(v)))
	# Whichever way round it was drawn, its normals look inwards, and the triangles go with them.
	var middle_v := nv / 2
	var middle := Vector3.ZERO
	for i in nu:
		middle += points[middle_v * (nu + 1) + i] / nu
	var some := middle_v * (nu + 1) + 3
	var flip := normals[some].dot(middle - points[some]) < 0.0
	for i in normals.size():
		normals[i] = (normals[i] * (-1.0 if flip else 1.0)).normalized() if normals[i].length() > 0.0 else (middle - points[i]).normalized()
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + nu + 1
			for t: Array in [[a, b, a + 1], [a + 1, b, b + 1]]:
				var face := (points[t[2]] - points[t[0]]).cross(points[t[1]] - points[t[0]])
				if face.dot(normals[t[0]] + normals[t[1]] + normals[t[2]]) >= 0.0:
					tris.append_array(t)
				else:
					tris.append_array([t[0], t[2], t[1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- What is in the last room -----------------------------------------------------------------------------------------


static func _disc(m: MeshKit, wide: float, c: Color) -> void:
	m.stuff = "smooth"
	m.surf(36, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * wide, 0, sin(u * TAU) * v * wide), c, true)


## Fine sand, raked by nobody.
static func _floor(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = 0.22
	m.surf(40, 24, func(u: float, v: float) -> Vector3:
		var r := v * 5.0
		return Vector3(cos(u * TAU) * r, 0.045 * sin(r * 5.0 + sin(u * TAU * 2.0)) * smoothstep(0.4, 1.4, r) + 0.42 * smoothstep(3.0, 5.2, r), sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff0d2").lerp(Color("e9cba6"), smoothstep(0.25, 0.6, v)), true)
	m.glow = 0.0


static func _bottle(m: MeshKit, i: int) -> void:
	var glass: Color = [Color("4f9d8f"), Color("6fb1c4"), Color("8a77b5"), Color("d9807a"), Color("e8ab4f"), Color("9dbb62"), Color("4a7fb0")][i]
	var high := 1.55 - i * 0.12
	var wide := 0.30 - i * 0.014
	m.stuff = "smooth"
	m.surf(20, 14, func(u: float, v: float) -> Vector3:
		var shape := [Vector2(0.0, 0.0), Vector2(0.9, 0.0), Vector2(1.0, 0.05), Vector2(1.0, 0.30), Vector2(1.0, 0.55), Vector2(0.86, 0.66), Vector2(0.42, 0.76), Vector2(0.34, 0.86), Vector2(0.34, 0.94), Vector2(0.46, 0.95), Vector2(0.46, 1.0), Vector2(0.30, 1.0), Vector2(0.28, 0.92), Vector2(0.0, 0.90)]
		var p: Vector2 = shape[mini(roundi(v * 14.0), 13)]
		return Vector3(cos(u * TAU) * p.x * wide, p.y * high, sin(u * TAU) * p.x * wide),
		func(_u: float, _v: float, p: Vector3) -> Color: return glass.lightened(0.22) if p.y < high * (0.52 - i * 0.055) else glass.darkened(0.10), true)
	m.stuff = "rope"
	m.tube([Vector3(0.36, 0.79 * high / 1.0, 0) * Vector3(wide * 1.25 / 0.36, 1, 0), Vector3(0, 0.79 * high, wide * 0.52), Vector3(-wide * 0.5, 0.79 * high, 0)], [0.018, 0.018, 0.018], CREAM, 5, 8)


static func _mushroom(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.tube([Vector3(0, -0.1, 0), Vector3(0.02, 0.35, 0), Vector3(0, 0.74, 0)], [0.11, 0.075, 0.085], CREAM, 10, 8)
	m.surf(24, 9, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0.0, 0.70), Vector2(0.24, 0.66), Vector2(0.44, 0.60), Vector2(0.50, 0.62), Vector2(0.49, 0.72), Vector2(0.42, 0.84), Vector2(0.30, 0.95), Vector2(0.16, 1.01), Vector2(0.06, 1.03), Vector2(0.0, 1.03)][roundi(v * 9.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("f0d3b8") if v < 0.28 else BRICK, true)
	for i in 6:
		var a := i * 2.4
		var r := 0.12 + 0.045 * i
		m.ball(Vector3(cos(a) * r, 1.03 - r * r * 1.15, sin(a) * r), Vector3(0.05, 0.022, 0.05), CREAM, 8, 5)


static func _snail(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = FILL
	m.tube([Vector3(0, 0.03, -0.24), Vector3(0, 0.05, 0.0), Vector3(0, 0.07, 0.18), Vector3(0, 0.20, 0.25)], [0.02, 0.07, 0.07, 0.055], Color("d9b48a"), 9, 12)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.025, 0.23, 0.26), Vector3(s * 0.06, 0.34, 0.29), 0.012, Color("d9b48a"))
		m.ball(Vector3(s * 0.06, 0.35, 0.29), 0.022, INK, 7, 5)
	m.glow = 0.0
	m.stuff = "thrown"
	m.ball(Vector3(0, 0.20, -0.04), Vector3(0.11, 0.17, 0.17), PLUM, 14, 10)
	m.ball(Vector3(0.07, 0.21, -0.03), Vector3(0.07, 0.10, 0.10), GOLD, 12, 8)


static func _moon_spots(m: MeshKit) -> void:
	m.stuff = "smooth"
	for spot: Array in [[-0.55, 0.42, 0.20], [0.62, -0.30, 0.17], [0.40, 0.62, 0.10], [-0.42, -0.62, 0.13], [-0.70, -0.12, 0.08]]:
		var out := Vector3(spot[0], spot[1], sqrt(maxf(0.0, 1.0 - spot[0] * spot[0] - spot[1] * spot[1])))
		var side := out.cross(Vector3.UP).normalized()
		var up := side.cross(out)
		m.surf(18, 2, func(u: float, v: float) -> Vector3: return (out + (side * cos(u * TAU) + up * sin(u * TAU)) * spot[2] * v).normalized() * 0.856, Color("f2b77c") * 1.4, true)
		m.surf(18, 2, func(u: float, v: float) -> Vector3: return (out + (side * cos(u * TAU) - up * sin(u * TAU)) * spot[2] * v).normalized() * 0.857, Color("f2b77c") * 1.4, true)


static func _moon_face(m: MeshKit) -> void:
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.34, 0.12, 0.79), Vector3(s * 0.22, 0.05, 0.84), Vector3(s * 0.10, 0.12, 0.85)], [0.018, 0.026, 0.018], INK, 6, 8)
	m.tube([Vector3(-0.10, -0.20, 0.835), Vector3(0, -0.24, 0.825), Vector3(0.10, -0.20, 0.835)], [0.016, 0.022, 0.016], INK, 6, 8)


## The three who play: a hermit crab each, and what they play on. Their houses are drawn by themselves.
static func _player(m: MeshKit, i: int) -> void:
	var c: Color = [Color("d9694a"), Color("6a90b8"), Color("d79a3c")][i]
	m.stuff = "smooth"
	m.glow = FILL
	m.ball(Vector3(0, 0.22, 0.10), Vector3(0.23, 0.17, 0.22), c, 14, 9)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.08, 0.32, 0.20), Vector3(s * 0.12, 0.74, 0.24), 0.026, c)
		m.ball(Vector3(s * 0.12, 0.79, 0.25), 0.085, INK, 10, 7)
		m.ball(Vector3(s * 0.12 + 0.025, 0.825, 0.32), 0.024, Color(1.35, 1.35, 1.3), 6, 4)
		for k in 2:
			m.tube([Vector3(s * 0.16, 0.20, 0.02 + k * 0.10), Vector3(s * (0.36 + k * 0.03), 0.22, 0.04 + k * 0.14), Vector3(s * (0.42 + k * 0.02), 0.0, 0.08 + k * 0.17)], [0.045, 0.036, 0.016], c, 7, 7)
	m.glow = 0.0
	match i:
		0:  # A drum.
			m.surf(20, 5, func(u: float, v: float) -> Vector3:
				var p: Vector2 = [Vector2(0, 0.0), Vector2(0.24, 0.0), Vector2(0.27, 0.05), Vector2(0.27, 0.27), Vector2(0.25, 0.30), Vector2(0, 0.30)][roundi(v * 5.0)]
				return Vector3(cos(u * TAU) * p.x, p.y, 0.62 + sin(u * TAU) * p.x),
				func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if v > 0.7 else GLAZE, true)
		1:  # A harp made of a scallop and three hairs.
			m.tube([Vector3(0.20, 0.04, 0.38), Vector3(0.12, 0.42, 0.36), Vector3(0.37, 0.66, 0.36), Vector3(0.66, 0.56, 0.38)], [0.045, 0.036, 0.034, 0.045], GOLD, 8, 14)
			m.tube([Vector3(0.20, 0.05, 0.38), Vector3(0.44, 0.22, 0.39), Vector3(0.66, 0.56, 0.38)], [0.04, 0.03, 0.04], GOLD, 8, 10)
			for k in 4:
				var x := 0.27 + k * 0.085
				m.stick(Vector3(x, 0.10 + (x - 0.20) * 0.75, 0.38), Vector3(x, 0.56 + 0.06 * sin(k * 1.1), 0.37), 0.008, CREAM, 4)
		2:  # Four bells on a bar.
			m.stuff = "wood"
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(s * 0.40, 0.0, 0.60), Vector3(s * 0.40, 0.44, 0.60), 0.028, WOOD)
			m.stick(Vector3(-0.44, 0.42, 0.60), Vector3(0.44, 0.42, 0.60), 0.026, WOOD)
			m.stuff = "smooth"
			for k in 4:
				var big := 0.105 - k * 0.013
				m.ball(Vector3(-0.27 + k * 0.18, 0.38 - big, 0.60), Vector3(big * 0.8, big, big * 0.8), GOLD, 10, 8)


static func _player_shell(m: MeshKit, i: int) -> void:
	m.stuff = "thrown"
	var c: Color = [GLAZE, PLUM, Color("8fa85e")][i]
	for k in 5:
		var g := pow(0.68, k)
		m.ball(Vector3(0.0, 0.34 + (1.0 - g) * 0.70, -0.16 - (1.0 - g) * 0.22), Vector3(0.36, 0.27, 0.34) * g, c.lerp(CREAM, float(k % 2) * 0.55), 18, 11)


static func _chair(m: MeshKit) -> void:
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.40, 0), Vector3(0.78, 0.24, 0.62), PLUM, 18, 10)
	m.ball(Vector3(0, 0.98, -0.46), Vector3(0.80, 0.78, 0.22), PLUM, 20, 13)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.78, 0.56, 0.02), Vector3(0.19, 0.34, 0.60), PLUM.lightened(0.06), 14, 10)
		m.ball(Vector3(s * 0.36, 1.05, -0.26), 0.035, GOLD, 7, 5)
		m.stuff = "wood"
		m.stick(Vector3(s * 0.58, 0.0, 0.42), Vector3(s * 0.55, 0.25, 0.38), 0.05, WOOD)
		m.stuff = "cloth"


## The one who lives here, sitting. It looks along +z.
static func _reader(m: MeshKit) -> void:
	var c := Color("d9694a")
	m.stuff = "smooth"
	m.glow = FILL
	m.ball(Vector3(0, 0.86, 0.10), Vector3(0.34, 0.32, 0.27), c, 18, 12)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.12, 1.08, 0.22), Vector3(s * 0.16, 1.40, 0.24), 0.032, c)
		m.ball(Vector3(s * 0.16, 1.46, 0.25), 0.10, INK, 12, 8)
		m.ball(Vector3(s * 0.16 + 0.03, 1.50, 0.335), 0.028, Color(1.35, 1.35, 1.3), 7, 5)
		m.tube([Vector3(s * 0.24, 0.62, 0.20), Vector3(s * 0.34, 0.66, 0.66), Vector3(s * 0.34, 0.26, 0.78)], [0.08, 0.065, 0.045], c, 8, 9)
		m.ball(Vector3(s * 0.35, 0.18, 0.84), Vector3(0.10, 0.07, 0.15), GLAZE, 10, 7)  # Slippers.
	m.tube([Vector3(-0.10, 0.80, 0.355), Vector3(0, 0.77, 0.37), Vector3(0.10, 0.80, 0.355)], [0.014, 0.018, 0.014], INK, 6, 7)
	# Spectacles.
	m.glow = 0.0
	m.stuff = "iron"
	for s: float in [-1.0, 1.0]:
		var ring := []
		for k in 13:
			ring.append(Vector3(s * 0.16 + cos(k * TAU / 12.0) * 0.125, 1.46 + sin(k * TAU / 12.0) * 0.125, 0.355))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.012), GOLD, 5, 24)


## A newspaper held up by two claws. 0 is its lower edge.
static func _paper(m: MeshKit) -> void:
	m.stuff = "smooth"
	for s: float in [-1.0, 1.0]:
		m.surf(6, 4, func(u: float, v: float) -> Vector3: return Vector3(s * u * 0.50, v * 0.72, 0.09 * sin(u * PI * 0.5) - 0.04), Color("f4ead2"), false, s < 0.0)
		m.surf(6, 4, func(u: float, v: float) -> Vector3: return Vector3(s * u * 0.50, v * 0.72, 0.09 * sin(u * PI * 0.5) - 0.045), Color("e6d9bd"), false, s > 0.0)
		for k in 7:  # Lines too small to read.
			var y := 0.56 - k * 0.075
			m.box(Vector3(s * 0.27, y, 0.035), Vector3(0.36 - 0.05 * (k % 3), 0.016, 0.004), Color("6b6474"), Vector3(0, s * -0.17, 0), 0.0)
	m.box(Vector3(-0.27, 0.645, 0.035), Vector3(0.36, 0.05, 0.004), INK, Vector3(0, 0.17, 0), 0.0)
	m.box(Vector3(0.27, 0.62, 0.035), Vector3(0.36, 0.10, 0.004), GLAZE, Vector3(0, -0.17, 0), 0.0)
	m.glow = FILL
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.52, 0.26, 0.05), Vector3(0.13, 0.17, 0.10), Color("d9694a"), 12, 8)


static func _standard_lamp(m: MeshKit) -> void:
	m.stuff = "wood"
	m.ball(Vector3(0, 0.03, 0), Vector3(0.26, 0.06, 0.26), WOOD, 14, 6)
	m.stick(Vector3(0, 0, 0), Vector3(0, 1.75, 0), 0.035, WOOD, 8)
	m.glow = 0.6
	m.surf(24, 2, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.42, 0.24, v)
		return Vector3(cos(u * TAU) * r, 1.62 + v * 0.42, sin(u * TAU) * r), Color("ffd58a"), true)


static func _track(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 34:
		var a := i * TAU / 34.0
		m.box(Vector3(cos(a) * 2.35, 0.03, sin(a) * 2.35), Vector3(0.62, 0.05, 0.13), WOOD, Vector3(0, -a, 0))
	m.stuff = "iron"
	for r: float in [2.17, 2.53]:
		var line := []
		for i in 37:
			line.append(Vector3(cos(i * TAU / 36.0) * r, 0.085, sin(i * TAU / 36.0) * r))
		m.tube(line, line.map(func(_p: Vector3) -> float: return 0.024), Color("6d7a86"), 5, 72)


static func _wheels(m: MeshKit, zs: Array) -> void:
	m.stuff = "iron"
	for z: float in zs:
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.19, 0.19, z), Vector3(0.035, 0.10, 0.10), Color("51606b"), 12, 8)


## It goes along +z.
static func _engine(m: MeshKit) -> void:
	_wheels(m, [-0.24, 0.0, 0.24])
	m.stuff = "smooth"
	m.box(Vector3(0, 0.27, 0), Vector3(0.36, 0.09, 0.80), INK.lightened(0.15))
	m.tube([Vector3(0, 0.46, -0.15), Vector3(0, 0.46, 0.38)], [0.17, 0.17], BRICK, 16, 4)
	m.ball(Vector3(0, 0.46, 0.39), Vector3(0.15, 0.15, 0.05), GOLD, 14, 7)
	m.tube([Vector3(0, 0.60, 0.25), Vector3(0, 0.80, 0.25), Vector3(0, 0.88, 0.25)], [0.05, 0.055, 0.085], INK.lightened(0.15), 10, 6)
	m.ball(Vector3(0, 0.64, 0.02), 0.07, GOLD, 10, 7)
	m.box(Vector3(0, 0.52, -0.27), Vector3(0.38, 0.44, 0.26), BRICK)
	m.box(Vector3(0, 0.77, -0.27), Vector3(0.46, 0.05, 0.36), GLAZE)
	m.glow = 0.9
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.19, 0.60, -0.27), Vector3(0.02, 0.15, 0.13), Color("ffc65a"), Vector3.ZERO, 0.0)
	m.glow = 0.0


static func _wagon(m: MeshKit) -> void:
	_wheels(m, [-0.20, 0.20])
	m.stuff = "wood"
	m.box(Vector3(0, 0.29, 0), Vector3(0.38, 0.08, 0.66), WOOD)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.18, 0.42, 0), Vector3(0.03, 0.18, 0.66), GLAZE)
		m.box(Vector3(0, 0.42, s * 0.32), Vector3(0.36, 0.18, 0.03), GLAZE)


static func _platform(m: MeshKit) -> void:
	m.stuff = "wood"
	m.box(Vector3(0, 0.16, 0), Vector3(1.5, 0.12, 0.7), WOOD)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.62, 0.0, -0.2), Vector3(s * 0.62, 1.30, -0.2), 0.04, CREAM)
	m.stuff = "smooth"
	m.box(Vector3(0, 1.34, 0.0), Vector3(1.55, 0.06, 0.75), BRICK, Vector3(0.12, 0, 0))
	m.glow = 0.9
	m.ball(Vector3(0.45, 1.14, 0.10), 0.075, Color("ffd16b"), 10, 7)
	m.glow = 0.0


const PIECES := ["shell", "floor", "pool", "mushroom", "snail", "drop", "small_cloud", "moon", "moon_face", "moon_spots", "player0", "player1", "player2", "player_shell0", "player_shell1", "player_shell2",
	"chair", "reader", "paper", "standard_lamp", "track", "engine", "wagon", "platform", "bottle0", "bottle1", "bottle2", "bottle3", "bottle4", "bottle5", "bottle6"]


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	for id: String in PIECES:
		piece(id)

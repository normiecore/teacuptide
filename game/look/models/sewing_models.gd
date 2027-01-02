class_name SewingModels
extends RefCounted
## The patchwork blanket people sew together, and the cushion each of them takes home. A blanket is put together from a
## few pieces drawn once, because it changes with every patch: a plain cloth, an edge, and a patch for each mark.
## What is sewn on is text, two letters a patch: its colour, and which of the people it was (see Friends.tidy_sewn).

const SIDE := 5  ## Patches along each side.
const WIDE := 1.74  ## Metres across all the patches. The hem goes round them.
const PATCH := WIDE / SIDE
## The colours of glazed pots. Each has the colour its mark is drawn in, which has to stand out on it.
const GLAZES := [
	[Color("eeb23f"), Color("8c3a22")],  # Honey.
	[Color("2f62a8"), Color("fbf0d8")],  # Cobalt.
	[Color("d5573b"), Color("fbeccb")],  # Coral.
	[Color("93cdb0"), Color("1f6a62")],  # Celadon.
	[Color("eda3ab"), Color("9c2f56")],  # Rose.
	[Color("16827f"), Color("f8e3a4")],  # Teal.
	[Color("76508f"), Color("f6dbe0")],  # Plum.
	[Color("f3e6c8"), Color("2f62a8")],  # Cream, with the blue of willow pattern plates.
]
## A mark for each person who can be remembered, in the order they came, and one for anybody after that.
const MARKS := ["plain", "spot", "stripe", "diamond", "ring", "cross", "check", "star", "half"]
const LINEN := Color("ffefc6")
const HEM := Color("1f6673")
const THREAD := Color("fdf4df")
const SAMPLE := "b1a0c2d3h4g3c0a2e1f0d1b2e3a1c5h2a3f1g0b0d2e0c1f3h1"  ## For the satchel's picture.
const HEIGHT := {"patchwork": 0.09, "patchwork_cushion": 0.24}
const KEPT := 16  ## Finished cloths remembered, so that a garden with a few is drawn quickly.

static var _parts := {}
static var _glazed := {}
static var _made := {}


static func has(id: String) -> bool:
	return HEIGHT.has(id)


## Everything a blanket or a cushion is made from, for tools/improve_meshes.py.
static func make_all() -> void:
	for mark: String in MARKS:
		_part(mark, true)
		_part(mark, false)
	for what: String in ["cloth", "tacks", "edge", "back"]:
		_part(what, true)


## A blanket or a cushion with just these patches.
static func get_mesh(id: String, sewn: String) -> ArrayMesh:
	var key := id + sewn
	if not _made.has(key):
		if _made.size() >= KEPT:
			_made.clear()
		var m := MeshKit.new()
		draw(m, id, sewn)
		_made[key] = _to_mesh(m)
	return _made[key]


## What the next one out of the satchel looks like.
static func stored(sim: Sim, id: String) -> ArrayMesh:
	return get_mesh(id, Friends.tidy_sewn(sim.next_stored(id).get("sewn")))


static func draw(m: MeshKit, id: String, sewn: String) -> void:
	m.keep_shape = true
	if id == "patchwork_cushion":
		_cushion(m, sewn)
	else:
		_blanket(m, sewn)


## One patch by itself, on its way down onto the cloth. The middle of it is at the middle.
static func patch(sewn: String, i: int) -> ArrayMesh:
	var m := MeshKit.new()
	_put(m, _patch(sewn, i, true), Transform3D(Basis.from_scale(Vector3(PATCH, 1, PATCH)), Vector3.ZERO), PATCH)
	return _to_mesh(m)


## Where patch `i` goes, from the middle of the blanket. It starts in the middle and goes round, so that a blanket looks
## like something however far it has got.
static func place(i: int) -> Vector3:
	var c := cell(i)
	var x := (c.x - 2) * PATCH
	var z := (c.y - 2) * PATCH
	return Vector3(x, _waves(x, z) + 0.006, z)


static func cell(i: int) -> Vector2i:
	var at := Vector2i(2, 2)
	var step := 1
	var way := Vector2i(1, 0)
	var left := i
	while left > 0:
		for turn in 2:
			for n in step:
				if left == 0:
					return at
				at += way
				left -= 1
			way = Vector2i(-way.y, way.x)
		step += 1
	return at


# --- Putting it together ------------------------------------------------------------------------------------------


## Cloth on grass is never quite flat.
static func _waves(x: float, z: float) -> float:
	return 0.040 + 0.011 * sin(x * 3.1 + z * 1.7) + 0.008 * sin(z * 4.3 - x * 1.9)


static func _blanket(m: MeshKit, sewn: String) -> void:
	_put(m, _part("cloth", true), Transform3D.IDENTITY)
	var many := sewn.length() / 2
	for i in many:
		var at := place(i)
		var across := Vector3(PATCH, _waves(at.x + 0.1, at.z) - _waves(at.x - 0.1, at.z), 0)  # It leans with the cloth under it.
		var along := Vector3(0, _waves(at.x, at.z + 0.1) - _waves(at.x, at.z - 0.1), PATCH)
		across.y *= PATCH / 0.2
		along.y *= PATCH / 0.2
		_put(m, _patch(sewn, i, true), Transform3D(Basis(across, Vector3.UP, along), at), PATCH)
	_put(m, _part("edge" if many == SIDE * SIDE else "tacks", true), Transform3D.IDENTITY)


static func _cushion(m: MeshKit, sewn: String) -> void:
	_put(m, _part("back", true), Transform3D.IDENTITY)
	for i in sewn.length() / 2:
		var c := cell(i)
		var a := _patch(sewn, i, false).duplicate()
		var points: PackedVector3Array = a[0].duplicate()
		var normals: PackedVector3Array = a[1].duplicate()
		for k in points.size():
			var x := (c.x - 2 + points[k].x) * 0.4
			var z := (c.y - 2 + points[k].z) * 0.4
			var up := (_pillow(x, z + 0.02) - _pillow(x, z - 0.02)).cross(_pillow(x + 0.02, z) - _pillow(x - 0.02, z)).normalized()
			normals[k] = (up + normals[k] * 0.8).normalized()
			points[k] = _pillow(x, z) + up * (points[k].y * 0.45 + 0.004)
		a[0] = points
		a[1] = normals
		_put(m, a, Transform3D.IDENTITY, 0.13)


## The top of a well-filled cushion, for x and z from -1 to 1.
static func _pillow(x: float, z: float) -> Vector3:
	var a := clampf(x, -1.0, 1.0)
	var b := clampf(z, -1.0, 1.0)
	var full := pow((1.0 - pow(absf(a), 3.0)) * (1.0 - pow(absf(b), 3.0)), 0.6)
	return Vector3(a * (0.335 - 0.035 * (1.0 - b * b)), 0.095 + 0.125 * full, b * (0.335 - 0.035 * (1.0 - a * a)))


static func _patch(sewn: String, i: int, fine: bool) -> Array:
	return _glaze(MARKS[int(sewn[i * 2 + 1])], sewn.unicode_at(i * 2) - 97, fine)


## A patch in its colours. The pieces are drawn in red, green and blue, which stand for the cloth, the mark and the thread.
static func _glaze(mark: String, color: int, fine: bool) -> Array:
	var key := "%s %d %s" % [mark, color, fine]
	if not _glazed.has(key):
		var a := _part(mark, fine).duplicate()
		var colors: PackedColorArray = a[2].duplicate()
		var cloth: Color = GLAZES[color][0]
		var drawn: Color = GLAZES[color][1]
		for k in colors.size():
			var c := colors[k]
			colors[k] = Color(cloth.r * c.r + drawn.r * c.g + THREAD.r * c.b, cloth.g * c.r + drawn.g * c.g + THREAD.g * c.b,
					cloth.b * c.r + drawn.b * c.g + THREAD.b * c.b, c.a)
		a[2] = colors
		_glazed[key] = a
	return _glazed[key]


## `weave` keeps the threads one size, however small a piece is drawn.
static func _put(m: MeshKit, a: Array, to: Transform3D, weave := 1.0) -> void:
	var base := m.points.size()
	m.points.append_array(to * (a[0] as PackedVector3Array))
	m.normals.append_array(a[1])
	m.colors.append_array(a[2])
	m.extras.append_array(a[3])
	m.uvs.append_array(Transform2D(0.0, Vector2.ONE * weave, 0.0, Vector2.ZERO) * (a[5] as PackedVector2Array))
	for k in a[0].size():
		m.stuffs.append(a[6][k * 2])
	var indices: PackedInt32Array = a[4].duplicate()
	for k in indices.size():
		indices[k] += base
	m.indices.append_array(indices)


## The mesh as it is, with no search for an improved copy of the whole: its pieces are improved already.
static func _to_mesh(m: MeshKit) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.points
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_COLOR] = m.colors
	arrays[Mesh.ARRAY_TEX_UV] = m.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = m.extras
	arrays[Mesh.ARRAY_INDEX] = m.indices
	var made := PackedFloat32Array()  # As in MeshKit.mesh.
	made.resize(m.points.size() * 2)
	for i in m.points.size():
		made[i * 2] = m.stuffs[i]
	arrays[Mesh.ARRAY_CUSTOM0] = made
	return Better.build(arrays, {})


# --- The pieces ---------------------------------------------------------------------------------------------------


## Points, normals, colours, extras, indices, places on the weave and what it is made of, for one piece.
static func _part(what: String, fine: bool) -> Array:
	var key := "%s %s" % [what, fine]
	if not _parts.has(key):
		var m := MeshKit.new(hash(what) % 1000)
		m.stuff = "cloth"
		m.glow = -1.75  # Cloth doesn't mirror the sky, which would wash its colours out. Between -1.5 and 0 it would shine blue at night.
		m.keep_shape = true  # Many of them lie side by side, and cloth has no hard edges to soften.
		match what:
			"cloth": _cloth(m)
			"tacks": _tacks(m)
			"edge": _edge(m)
			"back": _back(m)
			_: _square(m, what, fine)
		var a := m.mesh().surface_get_arrays(0)
		_parts[key] = [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_TEX_UV2], a[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_CUSTOM0]]
	return _parts[key]


## Plain linen with a hem.
static func _cloth(m: MeshKit) -> void:
	var half := WIDE * 0.5 + 0.045
	m.surf(16, 16, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0 * half
		var z := (v - 0.5) * 2.0 * half
		var rim := maxf(absf(u - 0.5), absf(v - 0.5)) * 2.0
		return Vector3(x, _waves(x, z) - 0.030 * smoothstep(0.95, 1.0, rim), z),
		func(_u: float, _v: float, p: Vector3) -> Color: return LINEN.darkened(0.02 + 0.02 * sin(p.x * 9.0) * sin(p.z * 8.0)), false, false)


## A tacked line wherever two patches will meet, so that it can be seen how much more there is to do.
static func _tacks(m: MeshKit) -> void:
	for way in 2:
		for line in SIDE + 1:
			for i in 20:
				var a := (line / float(SIDE) - 0.5) * WIDE
				var b := ((i + 0.5) / 20.0 - 0.5) * WIDE
				_tack(m, Vector2(a, b) if way else Vector2(b, a), way == 1, 0.026, 0.007, Color("7f9fae"))


static func _tack(m: MeshKit, at: Vector2, along: bool, long: float, thick: float, color: Color) -> void:
	var half := Vector2(thick, long) if along else Vector2(long, thick)
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(func(c: Vector2) -> Vector3:
		var p := at + c * half
		return Vector3(p.x, _waves(p.x, p.y) + 0.005, p.y))
	m.quad(corners[0], corners[1], corners[2], corners[3], color, Vector3(at.x, -9, at.y))


## Once it is done it gets a border all round, with big stitches in it and a tassel at each corner.
static func _edge(m: MeshKit) -> void:
	var half := WIDE * 0.5 + 0.022
	for side in 4:
		m.xf = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
		m.surf(20, 4, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * 2.0 * (half + 0.055 * (v * 2.0 - 1.0))  # The corners are mitred.
			var z := half + 0.055 * (v * 2.0 - 1.0)
			var there := m.xf * Vector3(x, 0, z)
			return Vector3(x, _waves(there.x, there.z) + 0.004 + 0.022 * sin(v * PI) - 0.026 * v * v, z), HEM, false, false)
		for i in 13:
			var x := (i - 6) * 0.136
			var there := m.xf * Vector3(x, 0, half)
			var y := _waves(there.x, there.z) + 0.024
			m.quad(Vector3(x - 0.04, y, half - 0.011), Vector3(x + 0.04, y, half - 0.011), Vector3(x + 0.04, y, half + 0.011), Vector3(x - 0.04, y, half + 0.011), GLAZES[0][0].lightened(0.25), Vector3(x, -9, half))
		var corner := Vector3(half + 0.045, 0.045, half + 0.045)
		m.ball(corner, 0.030, GLAZES[2][0], 8, 5)
		for i in 7:
			m.blade(corner, Vector3(0.050, -0.030, 0.050).rotated(Vector3.UP, (i - 3) * 0.16), 0.013, GLAZES[2][0], GLAZES[2][0].lightened(0.2), 0.0, 0.0)
	m.xf = Transform3D.IDENTITY


## The underside of a cushion, in linen, with a corded seam.
static func _back(m: MeshKit) -> void:
	m.surf(14, 14, func(u: float, v: float) -> Vector3:
		var top := _pillow(u * 2.0 - 1.0, v * 2.0 - 1.0)
		return Vector3(top.x, maxf(0.008, 0.095 - (top.y - 0.095) * 0.9), top.z), LINEN.darkened(0.12))
	for side in 4:
		var line := range(9).map(func(i: int) -> Vector3: return Basis(Vector3.UP, side * PI * 0.5) * _pillow(i / 4.0 - 1.0, 1.0))
		m.tube(line, line.map(func(_p: Vector3) -> float: return 0.013), HEM, 6, 16)


## How high a patch stands: puffed up, and pulled down where it is sewn on.
static func _puff(x: float, z: float) -> float:
	return 0.030 * (1.0 - pow(absf(x) * 2.0, 4.0)) * (1.0 - pow(absf(z) * 2.0, 4.0))


## A patch, one across, with a mark on it and stitches all round.
static func _square(m: MeshKit, mark: String, fine: bool) -> void:
	var n := 6 if fine else 3
	m.surf(n, n, func(u: float, v: float) -> Vector3: return Vector3(u - 0.5, _puff(u - 0.5, v - 0.5), v - 0.5),
		func(u: float, v: float, _p: Vector3) -> Color:
			return Color(0.80 + 0.20 * minf(1.0, 6.0 * minf(minf(u, 1.0 - u), minf(v, 1.0 - v))), 0, 0), false, false)
	match mark:
		"spot": _round(m, fine, func(_a: float) -> Vector2: return Vector2(0.0, 0.25))
		"ring": _round(m, fine, func(_a: float) -> Vector2: return Vector2(0.15, 0.28))
		"diamond": _round(m, fine, func(a: float) -> Vector2: return Vector2(0.0, 0.33 / (absf(cos(a)) + absf(sin(a)))))
		"star": _round(m, fine, func(a: float) -> Vector2: return Vector2(0.0, 0.15 + 0.19 * pow(0.5 + 0.5 * cos(a * 5.0 - PI * 0.5), 1.6)))
		"stripe":
			for i in 3:
				_strip(m, fine, Vector2(0, (i - 1) * 0.235), Vector2(0.37, 0.058))
		"cross":
			_strip(m, fine, Vector2.ZERO, Vector2(0.32, 0.075))
			for s: float in [-1.0, 1.0]:
				_strip(m, fine, Vector2(0, s * 0.1975), Vector2(0.075, 0.1225))
		"check":
			for s: float in [-1.0, 1.0]:
				_strip(m, fine, Vector2(s, s) * 0.165, Vector2(0.15, 0.15))
		"half":
			m.surf(4, 4, func(u: float, v: float) -> Vector3:
				var p := Vector2(-0.36 + 0.72 * u, 0.36 - 0.72 * v * u)
				return Vector3(p.x, _puff(p.x, p.y) + 0.006, p.y), Color(0, 1, 0), false, false)
	if fine:
		for side in 4:
			for i in 5:
				var x := (i - 2) * 0.185
				var turn := Basis(Vector3.UP, side * PI * 0.5)
				var line := [Vector3(x - 0.05, 0, 0.447), Vector3(x + 0.05, 0, 0.447), Vector3(x + 0.05, 0, 0.415), Vector3(x - 0.05, 0, 0.415)].map(func(p: Vector3) -> Vector3:
					return turn * Vector3(p.x, _puff(p.x, p.z) + 0.007, p.z))
				m.quad(line[0], line[1], line[2], line[3], Color(0, 0, 1), Vector3(0, -9, 0))


## Something round the middle. `reach` takes an angle and gives how far in and how far out it goes.
static func _round(m: MeshKit, fine: bool, reach: Callable) -> void:
	m.surf(20 if fine else 10, 2 if fine else 1, func(u: float, v: float) -> Vector3:
		var r: Vector2 = reach.call(u * TAU)
		var far := lerpf(r.x, r.y, v)
		var p := Vector2(cos(u * TAU), sin(u * TAU)) * far
		return Vector3(p.x, _puff(p.x, p.y) + 0.006, p.y), Color(0, 1, 0), false, false)


static func _strip(m: MeshKit, fine: bool, at: Vector2, half: Vector2) -> void:
	m.surf(5 if fine and half.x > 0.1 else 2, 1, func(u: float, v: float) -> Vector3:
		var p := at + Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0) * half
		return Vector3(p.x, _puff(p.x, p.y) + 0.006, p.y), Color(0, 1, 0), false, false)

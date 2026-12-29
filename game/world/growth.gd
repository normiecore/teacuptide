class_name Growth
extends RefCounted
## What grows, lies and was built on the island beyond the landings, and the small islets out at sea. Where each thing
## stands is worked out by tools/make_island.py. Here they get their shapes, and all of one stretch are joined into one mesh.

enum { PALM_TALL, PALM_LEAN, BROADLEAF, TREE_FERN, BANKSIA, SHRUB, SHRUB_FLOWER, BOULDER, CLUMP, WALL, HUT, MOUTH }

## The sculpted models for each, where there are some. The rest are drawn here.
const SCULPTED := {PALM_TALL: ["palm_tall"], PALM_LEAN: ["palm_lean"], BROADLEAF: ["broadleaf"], TREE_FERN: ["tree_fern"], BANKSIA: ["banksia"],
	BOULDER: ["boulder_a", "boulder_b", "boulder_c"]}
const LOOKS := 4  ## Different shapes of each, so that no two neighbours match.
const INNER := 84.0  ## The land is in pieces: five in the middle, and round them one at each landing and one between.

## Far islets: angle in degrees, distance from the middle, half its width, height, and what stands on top.
const ISLETS := [[33.0, 262.0, 15.0, 13.0, "arch"], [52.0, 300.0, 9.0, 17.0, ""], [118.0, 285.0, 17.0, 9.0, "door"], [186.0, 268.0, 8.0, 21.0, "nest"], [252.0, 300.0, 20.0, 8.0, "lamp"], [322.0, 275.0, 11.0, 14.0, ""]]


static func piece_at(x: float, z: float) -> int:
	var gap := TAU / 5.0
	var a := atan2(x, z)
	var near := posmod(roundi(a / gap), 5)
	if Vector2(x, z).length() < INNER:
		return 10 + near
	var off := wrapf(a - near * gap, -PI, PI)
	return near if absf(off) < deg_to_rad(13.0) else 5 + (near if off > 0.0 else posmod(near - 1, 5))


## One mesh for each piece of land. `things` holds six numbers each: what, x, y, z, turn and size.
static func build(things: PackedFloat32Array, look: Look) -> Array[MeshInstance3D]:
	var models := {}
	var groups := {}
	for i in range(0, things.size(), 6):
		var what := int(things[i])
		var at := Vector3(things[i + 1], things[i + 2], things[i + 3])
		var key := Vector3i(what, (i / 6) % LOOKS, int(_beside_landing(at) or what == HUT))  # The simplest copy of a hut has a door in splinters.
		if not models.has(key):
			models[key] = _simpler(_model(what, key.y), 0.045 if key.z else INF)
		var size := things[i + 5]
		var by := Vector3(1.0, 0.88 + 0.24 * fposmod(i * 0.137, 1.0), 1.0) * size
		var p := piece_at(at.x, at.z)
		if not groups.has(p):
			groups[p] = []
		groups[p].append([models[key], Transform3D(Basis(Vector3.UP, things[i + 4]).scaled_local(by), at), Color.WHITE])
	var out: Array[MeshInstance3D] = []
	for p: int in groups:
		var node := MeshInstance3D.new()
		node.name = "growth_%d" % p
		node.mesh = Nature._join(groups[p], false)
		node.material_override = look.paint
		look.set_far(node)
		out.append(node)
	return out


## One stretch is one mesh, which the graphics chip draws in full as soon as any of it is near. So each thing on it is
## put in as the simplest copy that will do: `off` is how far that may be from the true shape.
static func _simpler(parts: Array, off: float) -> Array:
	var best: float = 0.0
	for each: float in parts[1]:
		if each <= off + 0.001:
			best = maxf(best, each)
	return [MeshKit._only(parts[0], parts[1][best]).surface_get_arrays(0), {}] if best > 0.0 else [parts[0], {}]


static func _beside_landing(at: Vector3) -> bool:
	for i in 5:
		var a := i * TAU / 5.0
		if Vector2(at.x - sin(a) * Island.SHORE_AT, at.z - cos(a) * Island.SHORE_AT).length() < 24.0:
			return true
	return false


## The model sculpted for far away, once there is one, or the one drawn here.
static func _model(what: int, which: int) -> Array:
	var names: Array = SCULPTED.get(what, [])
	if not names.is_empty():
		var sculpted := Sculpt.mesh(names[which % names.size()])
		if sculpted:
			return Better.parts_of(sculpted)
	var m := MeshKit.new(what * 10 + which + 1)
	m.keep_shape = true
	match what:
		PALM_TALL: _palm(m, 4.6, 0.35 + 0.2 * which)
		PALM_LEAN: _palm(m, 3.3, 1.3 + 0.25 * which)
		BROADLEAF: _broadleaf(m, which)
		TREE_FERN: _tree_fern(m)
		BANKSIA: _banksia(m, which)
		SHRUB: _shrub(m, [Color("4f7a3c"), Color("6b8a45"), Color("3f6a44"), Color("7d8c4a")][which], false)
		SHRUB_FLOWER: _shrub(m, Color("557f42"), true, [Color("e58aa6"), Color("f6ead2"), Color("b58acb"), Color("f0b64e")][which])
		BOULDER: _boulder(m, which)
		CLUMP: _clump(m, which)
		WALL: _wall(m)
		MOUTH: _mouth(m)
		HUT: Scenery.cottage(m, Vector3.ZERO, 0.0, [Color("f3e3c8"), Color("a9c4bd"), Color("f0c98f"), Color("e6d3c0")][which], [Color("b8553f"), Color("4b6470"), Color("b8553f"), Color("c08a3e")][which], 2.6, 1.9, 0.0)  # Nobody is in: the windows stay dark.
	return Better.parts_of(m.mesh())


static func _crown(m: MeshKit, at: Vector3, radius: Vector3, low: Color, high: Color, nu := 7, nv := 4, lumps := 0.12) -> void:
	m.ball(at, radius, func(_u: float, _v: float, p: Vector3) -> Color:
		return low.lerp(high, smoothstep(-0.55, 0.95, (p.y - at.y) / radius.y)), nu, nv, lumps)


static func _palm(m: MeshKit, tall: float, lean: float) -> void:
	var top := Vector3(lean, tall, 0.2)
	m.tube([Vector3(0, -0.2, 0), Vector3(lean * 0.25, tall * 0.5, 0.05), top], [0.20, 0.13, 0.10], Color("a08163"), 4, 3)
	var turn := m.rng.randf() * TAU
	for i in 9:
		var a := turn + i * TAU / 9.0 + m.rng.randf_range(-0.12, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var long := 1.75 + 0.35 * (i % 2)
		var up := 0.75 - 0.35 * (i % 2)
		var c := m.vary(Color("4f8a3f"), 0.05)
		m.surf(2, 2 + i % 2, func(u: float, v: float) -> Vector3:
			return top + d * v * long + Vector3(0, up * sin(v * 2.2) - 1.25 * v * v - absf(u - 0.5) * 0.34, 0) + side * (u - 0.5) * (0.12 + 0.85 * sin(PI * minf(v * 0.85 + 0.12, 1.0))),
			func(u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.25 * (1.0 - v)).lerp(Color("c9d678"), v * 0.55 + 0.3 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return v * 0.08)


static func _broadleaf(m: MeshKit, which: int) -> void:
	var green: Color = [Color("3d7444"), Color("4f8440"), Color("2f6a4a"), Color("5f8b3c")][which]
	m.tube([Vector3(0, -0.2, 0), Vector3(0.12, 2.0, 0)], [0.20, 0.13], Color("6f5644"), 4, 1)
	for b: Array in [[0.0, 2.75, 0.0, 1.05, 0.85], [0.85, 2.15, 0.25, 0.85, 0.62], [-0.55, 2.25, 0.70, 0.80, 0.58], [-0.45, 2.05, -0.75, 0.85, 0.60]]:
		_crown(m, Vector3(b[0], b[1] + 0.12 * which * float(b[0] == 0.0), b[2]), Vector3(b[3], b[4], b[3]), green.darkened(0.42), m.vary(green.lerp(Color("b4cd68"), 0.42), 0.04), 7 if b[0] == 0.0 else 6, 4 if b[0] == 0.0 else 3, 0.14)


static func _tree_fern(m: MeshKit) -> void:
	m.tube([Vector3(0, -0.2, 0), Vector3(0.1, 2.3, 0)], [0.17, 0.13], Color("54453a"), 4, 1)
	var c := m.vary(Color("37793f"), 0.05)
	for i in 10:
		var a := i * TAU / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		m.surf(2, 3, func(u: float, v: float) -> Vector3:
			return Vector3(0.1, 2.3, 0) + d * v * 1.55 + Vector3(0, 0.62 * sin(v * 2.4) - 0.8 * v * v - absf(u - 0.5) * 0.14, 0) + side * (u - 0.5) * 0.75 * sin(PI * minf(v * 0.85 + 0.12, 1.0)),
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("a9cc66"), v * 0.55 + 0.25 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return v * 0.05)


## Bent by the wind, with flat plates of leaves.
static func _banksia(m: MeshKit, which: int) -> void:
	var bend := 0.7 + 0.25 * which
	m.tube([Vector3(0, -0.2, 0), Vector3(bend * 0.25, 0.9, 0), Vector3(bend, 1.75, 0.1)], [0.19, 0.13, 0.07], Color("7d6654"), 4, 2)
	m.tube([Vector3(bend * 0.3, 0.95, 0), Vector3(-0.35, 1.45, -0.2)], [0.10, 0.05], Color("7d6654"), 4, 1)
	var green := Color("5d7a4e") if which % 2 else Color("6d8450")
	for b: Array in [[bend, 1.95, 0.1, 0.95, 0.36], [bend * 0.35, 2.15, -0.45, 0.80, 0.32], [-0.45, 1.65, -0.2, 0.62, 0.28], [bend + 0.55, 1.65, 0.45, 0.55, 0.26]]:
		_crown(m, Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[3] * 0.85), green.darkened(0.45), m.vary(green.lerp(Color("c3c77c"), 0.35), 0.04), 7 if b[0] == bend else 6, 4 if b[0] == bend else 3, 0.12)


## A dark heart with leaves standing out of it all round.
static func _shrub(m: MeshKit, green: Color, flowers: bool, petal := Color.WHITE) -> void:
	m.sway = 0.004
	_crown(m, Vector3(0, 0.24, 0), Vector3(0.50, 0.42, 0.48), green.darkened(0.6), green.darkened(0.2), 5, 3, 0.15)
	m.sway = 0.0
	for i in 14:
		var a := i * 2.4
		var up := 0.15 + 0.85 * fposmod(i * 0.618, 1.0)
		var out := Vector3(cos(a) * sqrt(1.0 - up * up * 0.9), up * 0.95, sin(a) * sqrt(1.0 - up * up * 0.9))
		var side := out.cross(Vector3.UP).normalized() * 0.17
		var root := Vector3(0, 0.06, 0) + out * 0.42
		var tip := root + Vector3(0, 0.30, 0) + out * (0.22 + 0.06 * (i % 3))
		var mid := root.lerp(tip, 0.5) + out * 0.07
		var c := m.vary(green.lerp(Color("c6d27c"), 0.15 + 0.45 * up), 0.05)
		if flowers and i % 5 < 3 and up > 0.35:
			c = petal
			side *= 0.8
		var from := m.points.size()
		for p: Array in [[root, c.darkened(0.45), 0.0], [mid - side, c, 0.02], [mid + side, c.darkened(0.12), 0.02], [tip, c.lightened(0.12), 0.04]]:
			m.points.append(p[0])
			m.normals.append((out + Vector3(0, 0.35, 0)).normalized())
			m.colors.append(p[1])
			m.extras.append(Vector2(p[2], 0.0))
		m.indices.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2])
		m.by_hand(from, "leaf")


static func _boulder(m: MeshKit, which: int) -> void:
	var c: Color = [Color("a89a86"), Color("978e80"), Color("b39a7c"), Color("8f8b80")][which]
	var wide := Vector3([1.0, 0.85, 1.15, 0.9][which], [0.68, 0.95, 0.5, 0.75][which], [0.85, 0.8, 0.9, 1.05][which])
	m.ball(Vector3(0, wide.y * 0.45, 0), wide, func(_u: float, _v: float, p: Vector3) -> Color:
		return c.darkened(0.35).lerp(c, smoothstep(0.0, 0.5, p.y)).lerp(Color("aab17a"), smoothstep(0.7, 1.0, p.y / (wide.y * 1.45)) * 0.5), 6, 4, 0.16)


static func _clump(m: MeshKit, which: int) -> void:
	var low: Color = [Color("6f7d42"), Color("8a7f45"), Color("7d8a4a"), Color("9a8a4c")][which]
	var tip: Color = [Color("cfd08a"), Color("ead9a0"), Color("dcd796"), Color("f0dfaa")][which]
	var petal: Color = [Color("fbf3e2"), Color("c79ad2"), Color("f0b64e"), Color("ee8f7a")][which]
	for i in 6:
		var a := i * 2.4 + which
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * 0.05
		var at := d * 0.09
		var mid := at + d * 0.16 + Vector3(0, 0.42, 0)
		var end := at + d * (0.44 + 0.05 * (i % 3)) + Vector3(0, 0.62 + 0.08 * (i % 3), 0)
		var from := m.points.size()
		for p: Array in [[at - side, low, 0.0], [at + side, low, 0.0], [mid - side * 0.8, low.lerp(tip, 0.6), 0.05], [mid + side * 0.8, low.lerp(tip, 0.6), 0.05], [end, tip, 0.11]]:
			m.points.append(p[0])
			m.normals.append((Vector3.UP + d * 0.4).normalized())
			m.colors.append(p[1])
			m.extras.append(Vector2(p[2], 0.0))
		m.indices.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2, from + 2, from + 3, from + 4])
		m.by_hand(from, "leaf")
		if i % 3 == which % 3:  # Some carry a flower.
			from = m.points.size()
			for k in 4:
				m.points.append(end + Vector3(cos(k * TAU / 4.0), 0.25 * sin(k * TAU / 4.0) + 0.1, sin(k * TAU / 4.0)) * 0.085)
				m.normals.append(Vector3.UP)
				m.colors.append(petal)
				m.extras.append(Vector2(0.11, 0.0))
			m.indices.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
			m.by_hand(from, "petal")


## A length of dry stone wall, its open side facing +z.
static func _wall(m: MeshKit) -> void:
	for s: Array in [[-0.72, 0.42, 0.62], [0.02, 0.5, 0.78], [0.74, 0.44, 0.66]]:
		var c := m.vary(Color("b9ac94"), 0.07)
		# Only the sides that can be seen: its back is in the earth.
		var top: float = s[2] * 1.6
		var tilt := m.rng.randf_range(-0.05, 0.05)
		var middle := Vector3(s[0], top * 0.5, -0.3)
		var a := Vector3(s[0] - 0.40, top + tilt, 0.24 + tilt)
		var b := Vector3(s[0] + 0.40, top - tilt, 0.24 - tilt)
		var foot := Vector3(0, top + 0.4, -0.10)
		var deep := Vector3(0, 0, 0.62)
		m.quad(a, b, b - foot, a - foot, c.darkened(0.12), middle)
		m.quad(a - deep, b - deep, b, a, c.lightened(0.10), middle)
		m.quad(a - deep, a, a - foot, a - foot - deep, c.darkened(0.25), middle)
		m.quad(b, b - deep, b - foot - deep, b - foot, c.darkened(0.25), middle)


## A way into the rock, taller than a person, with a breath of cold light in it after dark.
static func _mouth(m: MeshKit) -> void:
	var from := m.points.size()
	var rim := 12
	m.points.append(Vector3(0, 1.3, -0.1))
	m.normals.append(Vector3.BACK)
	m.colors.append(Color("120d18"))
	m.extras.append(Vector2(0, -0.45))
	for i in rim + 1:
		var a := lerpf(-0.35, PI + 0.35, float(i) / rim)
		m.points.append(Vector3(cos(a) * 1.75, 0.9 + sin(a) * 2.1, 0.25))
		m.normals.append(Vector3.BACK)
		m.colors.append(Color("2b1a20"))
		m.extras.append(Vector2(0, -0.05))
		if i > 0:
			m.indices.append_array([from, from + i, from + i + 1])
	m.by_hand(from, "smooth")
	var path := []
	for i in 7:
		var a := lerpf(-0.55, PI + 0.55, i / 6.0)
		path.append(Vector3(cos(a) * (2.05 + 0.15 * sin(i * 2.0)), 0.9 + sin(a) * (2.35 + 0.15 * cos(i * 3.0)), 0.15))
	m.tube(path, [0.75, 0.55, 0.62, 0.8, 0.6, 0.5, 0.8], func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("9a5a3c").lerp(Color("d9a072"), 0.5 + 0.5 * sin(p.y * 3.2)).darkened(0.25 * smoothstep(1.0, -0.2, p.y)), 6, 12)


# --- Out at sea and along the water's edge -----------------------------------------------------------------------------


static func islet_height(x: float, z: float) -> float:
	for i: Array in ISLETS:
		var a := deg_to_rad(i[0])
		var d := Vector2(x, z).distance_to(Vector2(sin(a), cos(a)) * i[1])
		if d < i[2] + 8.0:
			return lerpf(1.5, Island.SEA_FLOOR, smoothstep(i[2] - 2.0, i[2] + 8.0, d))
	return Island.SEA_FLOOR


## What stands on top of three of the islets. The rocks themselves are part of the land.
static func islet_tops(look: Look) -> MeshInstance3D:
	var m := MeshKit.new(33)
	m.keep_shape = true
	for i: Array in ISLETS:
		var a := deg_to_rad(i[0])
		m.xf = Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a) * i[1], i[3] - 0.5, cos(a) * i[1]))
		match i[4]:
			"door":  # A door, and no house.
				m.box(Vector3(0, 1.8, 0), Vector3(1.9, 3.8, 0.25), Color("c2503c"))
				m.box(Vector3(0, 3.9, 0), Vector3(2.9, 0.45, 0.6), Color("efe2c8"))
				for s: float in [-1.0, 1.0]:
					m.box(Vector3(s * 1.15, 1.8, 0), Vector3(0.38, 3.9, 0.5), Color("efe2c8"))
				m.ball(Vector3(0.6, 1.7, 0.2), 0.16, Color("e9b44c"), 6, 4)
			"nest":
				m.tube([Vector3(0, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 1.5, 0), Vector3(0, 0.9, 0)], [2.4, 3.6, 3.0, 0.1], func(u: float, v: float, _p: Vector3) -> Color:
					return Color("7d6044").lerp(Color("b59468"), fposmod(sin(floorf(u * 20.0) * 7.0 + floorf(v * 9.0) * 3.0) * 43.0, 1.0)), 14, 9)
			"lamp":  # Somebody lights it.
				m.tube([Vector3(0, 0, 0), Vector3(0, 6.0, 0)], [1.25, 0.85], func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("f3e8d2") if fposmod(v * 2.0, 1.0) < 0.5 else Color("b8553f"), 10, 12)
				m.tube([Vector3(0, 6.0, 0), Vector3(0, 6.3, 0)], [1.25, 1.25], Color("4b6470"), 10, 1)
				m.glow = 1.0
				m.tube([Vector3(0, 6.3, 0), Vector3(0, 7.7, 0)], [0.75, 0.75], Color("f2dd9c"), 8, 1)
				m.glow = 0.0
				m.tube([Vector3(0, 7.7, 0), Vector3(0, 9.0, 0)], [1.15, 0.05], Color("4b6470"), 10, 1)
	return _node(m, look)


## The stream from high in the valley, over a fall of its own, down to the pool. The same water as in the pool.
static func stream(look: Look) -> MeshInstance3D:
	var way := [[-23.6, 0.1], [-27.0, 0.4], [-34.0, 2.6], [-42.0, 1.2], [-50.0, -0.6], [-54.0, -0.4], [-62.0, -3.5], [-74.0, -1.0], [-88.0, 4.0]]
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var z := -23.6
	var landing := Island.landing("river_mouth")
	var last := 0.0
	while z > -86.0:
		var k := 0
		while k < way.size() - 2 and z < way[k + 1][0]:
			k += 1
		var x := lerpf(way[k][1], way[k + 1][1], (way[k][0] - z) / (way[k][0] - way[k + 1][0]))
		var here := landing * Vector3(x, 0, z)
		var y := Island.ground(here.x, here.z)
		var falls := clampf((y - last) * 1.2 - 0.25, 0.0, 1.0) if last > 0.0 else 0.4
		last = y
		for i in 5:
			var u := i / 2.0 - 1.0
			var p := Vector3(x + u * (1.15 + 0.25 * sin(z * 0.9) + 0.5 * falls), 0, z)
			p.y = y + 0.18 + 0.15 * falls
			points.append(p)
			colors.append(Color(absf(u), falls, 0.2 + 0.35 * falls))
		if points.size() > 5:
			var b := points.size() - 10
			for i in 4:
				indices.append_array([b + i, b + i + 1, b + i + 5, b + i + 1, b + i + 6, b + i + 5])
		z -= 0.5 if z < -48.0 and z > -55.0 else 1.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = "stream"
	node.transform = landing
	node.mesh = mesh
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = load("res://look/shaders/pool.gdshader")
	node.material_override.set_shader_parameter("waves", look.waves)
	look.set_far(node)
	return node


static func _node(m: MeshKit, look: Look) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m.mesh()
	node.material_override = look.paint
	look.set_far(node)
	return node

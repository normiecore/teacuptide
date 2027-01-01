class_name SceneSetsLate
extends RefCounted
## More places that are only seen in a scene that takes the view, for parts 4 and 5 of the story. See world/scene_sets.gd.

const ALL := ["hill", "door", "village_dark", "village_lit", "village_most", "bakery", "edge", "old_hill", "old_room", "long_sand", "boathouse", "sea", "far_shore", "edge_open", "jetty", "wet_sand", "bunk"]
const INSIDE := ["bakery", "old_room", "boathouse", "bunk"]
const GRASS := Color("8f9a52")
const DRY := Color("c9b878")
const EARTH := Color("8a6446")
const SAND := Color("e4cf9f")
const DOOR_AT := Vector3(0.0, 0.0, -1.15)  ## The foot of the round door, in the middle of its frame.


static func has(place: String) -> bool:
	return place.trim_prefix("set:") in ALL


static func is_inside(place: String) -> bool:
	return place.trim_prefix("set:") in INSIDE


static func make(look: Look, place: String) -> Node3D:
	var root := Node3D.new()
	Callable(SceneSetsLate, "_" + place.trim_prefix("set:")).call(root, look)
	return root


static func floor_at(place: String, x: float, z: float) -> float:
	match place:
		"set:hill": return _hill_ground(x, z)
		"set:door": return _door_ground(x, z)
		"set:village_dark", "set:village_lit", "set:village_most": return _village_ground(x, z)
		"set:edge", "set:edge_open": return _edge_ground(x, z)
		"set:old_hill": return _old_hill_ground(x, z)
		"set:long_sand", "set:far_shore": return _long_ground(x, z)
		"set:wet_sand": return _long_ground(x, z)
		"set:jetty": return 1.0
		"set:sea": return -1.9
	return 0.0


## [x, y, z, how strong], in the set's own space.
static func lamps(place: String) -> Array:
	match place:
		"set:village_lit": return [[-1.15, 1.75, -0.85, 1.6], [-0.3, 1.1, 0.1, 1.1], [0.35, 0.9, 1.9, 0.5]]
		"set:old_room": return [[OldHouseModels.NAIL.x + 0.1, OldHouseModels.NAIL.y - 0.4, OldHouseModels.NAIL.z + 0.5, 1.5]]
		"set:bunk": return [[0.75, 1.55, -0.9, 1.4]]
		"set:bakery": return [[0.10, 0.72, 0.12, 1.5]]
	return []


## Ground that is closer together in the middle, where all of it happens. `color` takes (point).
static func _ground(m: MeshKit, height: Callable, half: float, cells: int, stuff: String, color: Callable) -> void:
	m.stuff = stuff
	m.surf(cells, cells, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var z := (0.5 - v) * 2.0
		x = x * lerpf(0.35, 1.0, x * x) * half
		z = z * lerpf(0.35, 1.0, z * z) * half
		return Vector3(x, height.call(x, z), z), func(_u: float, _v: float, p: Vector3) -> Color: return color.call(p))
	m.stuff = ""


static func _green(p: Vector3) -> Color:
	return GRASS.lerp(DRY, 0.30 + 0.25 * sin(p.x * 1.3 + 0.7) * cos(p.z * 1.1))


static func _tufts(m: MeshKit, height: Callable, many: int, from: Rect2, clear: Callable, tall := 0.34) -> void:
	for i in many:
		var at := Vector2(from.position.x + from.size.x * fposmod(i * 0.618034, 1.0), from.position.y + from.size.y * fposmod(i * 0.754878, 1.0))
		if clear.call(at):
			m.tuft(Vector3(at.x, height.call(at.x, at.y) - 0.02, at.y), 7, tall * (0.75 + 0.5 * fposmod(i * 0.37, 1.0)), Color("7f8d4c"), Color("cfc685"), 0.036, 0.6)


## Strokes of rain in a box round the middle, `half` wide and `high` up from `low`.
static func _rain(root: Node3D, half: float, low: float, high: float, many := 420) -> void:
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var colors := PackedColorArray()
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for i in many:
		var at := Vector3(luck.randf_range(-half, half), luck.randf_range(0.0, high), luck.randf_range(-half, half))
		var long := luck.randf_range(0.22, 0.42)
		var fast := luck.randf_range(0.85, 1.15)
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]:
			points.append(at + Vector3(corner.x * 0.006, 0, 0))
			uv.append(Vector2(low + corner.y * long, 0))
			uv2.append(Vector2(fast, 0))
			colors.append(Color(1, 1, 1, 1.0 - corner.y * 0.7))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = "rain"
	node.mesh = mesh
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/scene_rain.gdshader")
	paint.set_shader_parameter("high", high)
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-half - 2.0, low - 1.0, -half - 1.0), Vector3(half * 2.0 + 4.0, high + 2.0, half * 2.0 + 2.0))
	root.add_child(node)


# --- A hill in the rain, before anybody had dug in it ---------------------------------------------------------------------


static func _hill_ground(x: float, z: float) -> float:
	return 0.5 + 2.3 * exp(-(x * x / 9.0 + (z + 0.6) * (z + 0.6) / 6.0)) + 0.9 * exp(-((x + 6.0) * (x + 6.0) / 12.0 + (z + 5.0) * (z + 5.0) / 8.0)) + 0.03 * sin(x * 2.3) * cos(z * 2.0)


static func _hill(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(621)
	_ground(m, _hill_ground, 13.0, 64, "grass", _green)
	_tufts(m, _hill_ground, 90, Rect2(-7, -4, 14, 9), func(p: Vector2) -> bool: return p.distance_to(Vector2(0, -0.1)) > 0.9 and p.distance_to(Vector2(1.25, 0.55)) > 0.5)
	look.put(m, root, Vector3.ZERO, false)
	_rain(root, 6.0, 0.3, 7.0)


# --- Sid's own round door, in the side of the hill --------------------------------------------------------------------------


static func _door_ground(x: float, z: float) -> float:
	var bump := 1.62 * smoothstep(-0.95, -1.95, z) * smoothstep(-5.5, -2.6, z) * smoothstep(2.5, 0.7, absf(x + 0.1))
	return 0.5 + maxf(bump, 1.3 * smoothstep(-1.5, -6.5, z)) + 0.02 * sin(x * 2.1) * cos(z * 1.7) - 0.35 * smoothstep(3.0, 8.0, z)


static func _door(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(622)
	_ground(m, _door_ground, 11.0, 70, "grass", func(p: Vector3) -> Color: return _green(p).lerp(EARTH.lightened(0.18), 0.75 * smoothstep(1.5, 0.5, Vector2(p.x, (p.z + 0.5) * 0.8).length()) * smoothstep(-1.0, -0.7, p.z)))
	_tufts(m, _door_ground, 110, Rect2(-7, -5, 14, 9), func(p: Vector2) -> bool: return Vector2(p.x, p.y + 0.1).length() > 1.9 and (absf(p.x) > 1.1 or p.y < 0.0))
	look.put(m, root, Vector3.ZERO, false)
	var d := MeshKit.new(623)
	round_door(d, DOOR_AT + Vector3(0, 0.5, 0))
	look.put(d, root)


## A round door in a bank of earth, dug for somebody of half a metre. `p` is its foot.
static func round_door(m: MeshKit, p: Vector3) -> void:
	var r := 0.52
	var c := p + Vector3(0, r + 0.03, 0)
	m.stuff = "soil"
	m.surf(36, 4, func(u: float, v: float) -> Vector3:  # Patted earth round it, that runs back into the turf.
		var a := u * TAU
		var far: float = [1.0, 1.12, 1.35, 1.7, 2.1][roundi(v * 4.0)] * r
		var back: float = [0.02, 0.10, 0.03, -0.25, -0.75][roundi(v * 4.0)]
		return Vector3(c.x + cos(a) * far, maxf(c.y + sin(a) * far, p.y - 0.06), c.z + back), func(u: float, v: float, _q: Vector3) -> Color: return BurrowModels.EARTH.lerp(GRASS, smoothstep(0.55, 1.0, v)).darkened(0.06 * sin(u * 37.0)), true)
	m.stuff = ""
	BurrowModels.ring(m, c + Vector3(0, 0, 0.10), Vector3.RIGHT, Vector2.ONE * r, 0.050)
	var before := m.xf
	m.xf = before * Transform3D(Basis.IDENTITY, p + Vector3(-r * 0.95, 0, 0.06))
	BurrowModels.leaf(m, Vector2.ONE * r * 0.95, r + 0.03, Color("7a8f96"))
	m.xf = before
	m.stuff = "stone"
	m.box(p + Vector3(0, 0.015, 0.30), Vector3(0.80, 0.05, 0.28), Color("b3a48e"), Vector3.ZERO, 0.014)
	m.stuff = "straw"
	m.box(p + Vector3(0, 0.035, 0.68), Vector3(0.66, 0.035, 0.36), Color("c8a566"), Vector3.ZERO, 0.010)  # The mat.
	m.stuff = ""


# --- Washing Cove with nobody home ------------------------------------------------------------------------------------------


static func _village_ground(x: float, z: float) -> float:
	return 0.55 + 0.65 * smoothstep(-0.9, -1.7, z) * 0.0 + 0.9 * smoothstep(-2.6, -4.2, z) + 0.8 * smoothstep(-5.6, -7.0, z) + 0.015 * sin(x * 2.0) * cos(z * 1.6) - 0.5 * smoothstep(4.0, 9.0, z)


static func _village_dark(root: Node3D, look: Look) -> void:
	_cove(root, look, [])


static func _village_lit(root: Node3D, look: Look) -> void:
	_cove(root, look, [0])


static func _village_most(root: Node3D, look: Look) -> void:
	_cove(root, look, [1, 2, 3])


const HUTS := [[-0.50, -2.3, 0.16, "e3b27a", "55707c", "a83f30"], [1.75, -4.9, -0.28, "efe3cb", "a2452f", "33687c"], [-2.5, -7.6, 0.20, "8fb0b4", "a5512f", "cf962f"], [1.3, -8.2, -0.1, "cfd6cc", "9a7a3c", "a83f30"]]
const LINE := [Vector3(-0.9, 2.15, 0.15), Vector3(2.3, 2.20, -0.25)]


static func _cove(root: Node3D, look: Look, lit: Array) -> void:
	var m := MeshKit.new(624)
	_ground(m, _village_ground, 13.0, 56, "grass", func(p: Vector3) -> Color: return Color("7f9a52").lerp(Color("b9bd72"), 0.35 + 0.25 * sin(p.x * 1.4) * cos(p.z * 1.2)))
	_tufts(m, _village_ground, 60, Rect2(-6, -8, 12, 11), func(p: Vector2) -> bool: return absf(p.x) > 2.6, 0.26)
	look.put(m, root, Vector3.ZERO, false)
	var h := MeshKit.new(625)
	h.keep_shape = true
	for i in HUTS.size():
		var at := Vector3(HUTS[i][0], _village_ground(HUTS[i][0], HUTS[i][1] + 1.0), HUTS[i][1])
		CoveModels.hut(h, at, HUTS[i][2], Color(HUTS[i][3]), Color(HUTS[i][4]), Color(HUTS[i][5]), 1.0 if i in lit else 0.0)
	look.put(h, root)
	var l := MeshKit.new(626)
	l.keep_shape = true
	for i in 2:
		var foot := Vector3(LINE[i].x, _village_ground(LINE[i].x, LINE[i].z) - 0.1, LINE[i].z)
		CoveModels.pole(l, foot, LINE[i].y - foot.y + 0.04, [CoveModels.BRICK, CoveModels.SEA][i])
	CoveModels.rope(l, LINE[0], LINE[1], 0.10)
	CoveModels.hang(l, LINE[0], LINE[1], 0.10, 0.62, ["sheet", 0.95, 0.95, CoveModels.LINEN])
	look.put(l, root)


# --- In the bakery, before the stove is lit ---------------------------------------------------------------------------------------


static func _bakery(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(628)
	m.stuff = "wood"
	for i in 8:
		m.box(Vector3(0, -0.03, -1.3 + i * 0.36), Vector3(5.0, 0.06, 0.35), m.vary(Color("8a6a4c"), 0.05), Vector3.ZERO, 0.006)
	for i in 10:
		m.box(Vector3(0, 0.16 + i * 0.31, -1.35), Vector3(5.0, 0.30, 0.07), m.vary(Color("c79a6a"), 0.05), Vector3.ZERO, 0.008)
	m.box(Vector3(0.55, 1.28, -1.20), Vector3(1.5, 0.05, 0.26), Color("9a7856"), Vector3.ZERO, 0.008)
	m.stuff = "thrown"
	for i in 4:
		m.ball(Vector3(0.05 + i * 0.34, 1.40, -1.19), Vector3(0.10, 0.12 - 0.015 * (i % 2), 0.10), [CoveModels.CLAY, CoveModels.LINEN, CoveModels.SEA, CoveModels.MUSTARD][i], 12, 8)
	m.stuff = ""
	look.put(m, root, Vector3.ZERO, false)


# --- The open side of a garden, over the sea ---------------------------------------------------------------------------------


static func _edge_ground(x: float, z: float) -> float:
	return 5.0 if z < 0.55 + 0.06 * sin(x * 2.0) else -3.0


static func _edge_open(root: Node3D, look: Look) -> void:
	_edge(root, look, false)


## `rod`: with the fishing rod out over the water.
static func _edge(root: Node3D, look: Look, rod := true) -> void:
	var m := MeshKit.new(627)
	m.stuff = "grass"
	m.surf(30, 20, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 18.0
		var k := v * 20.0
		var z := lerpf(-13.0, 0.55, minf(k / 16.0, 1.0)) + 0.06 * sin(x * 2.0)
		return Vector3(x, 5.0 - [0.0, 0.05, 0.22, 0.60, 1.6][maxi(0, roundi(k) - 16)], z + [0.0, 0.10, 0.13, 0.08, -0.2][maxi(0, roundi(k) - 16)]),
		func(_u: float, _v: float, p: Vector3) -> Color: return HomeKit.grass_at(p) if p.y > 4.8 else EARTH.darkened(0.1 * sin(p.x * 7.0)))
	m.stuff = ""
	_tufts(m, func(_x: float, _z: float) -> float: return 5.0, 40, Rect2(-5, -5, 10, 5.4), func(p: Vector2) -> bool: return absf(p.x) > 1.0, 0.22)
	if not rod:
		look.put(m, root)
		return
	m.stuff = "wood"  # The rod, out over the water.
	m.tube([Vector3(0.62, 4.9, 0.25), Vector3(0.58, 5.55, 0.42), Vector3(0.36, 6.02, 0.86), Vector3(0.05, 6.10, 1.22)], [0.030, 0.026, 0.020, 0.013], Color("b48a58"), 7, 16)
	m.stuff = "stone"
	for i in 6:
		var a := i * TAU / 6.0
		m.ball(Vector3(0.62 + cos(a) * 0.14, 5.02, 0.25 + sin(a) * 0.14), Vector3(0.085, 0.07, 0.085), m.vary(Color("a89c86"), 0.05), 8, 5, 0.1)
	m.stuff = ""
	look.put(m, root)


# --- The hill where the old shell lies now ------------------------------------------------------------------------------------


static func _old_hill_ground(x: float, z: float) -> float:
	return 0.5 + 0.5 * smoothstep(-5.0, -11.0, z) + 0.03 * sin(x * 1.3) * cos(z * 1.1) - 0.8 * smoothstep(7.0, 13.0, z)


static func _old_hill(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(629)
	_ground(m, _old_hill_ground, 20.0, 60, "grass", _green)
	_tufts(m, _old_hill_ground, 120, Rect2(-10, -9, 20, 17), func(p: Vector2) -> bool: return p.length() > 4.6 and (absf(p.x) > 1.5 or p.y < 3.0), 0.38)
	look.put(m, root, Vector3.ZERO, false)


# --- Inside it ------------------------------------------------------------------------------------------------------------------


static func _old_room(root: Node3D, look: Look) -> void:
	var walls := ShaderMaterial.new()
	walls.shader = load("res://look/shaders/old_house.gdshader")
	walls.set_shader_parameter("open", 0.0)
	walls.set_shader_parameter("evening", Vector3(0.9, 0.7, 0.55))
	walls.set_shader_parameter("seam", 0.0)
	walls.set_shader_parameter("lamp", Vector4(OldHouseModels.NAIL.x, OldHouseModels.NAIL.y - 0.40, OldHouseModels.NAIL.z + 0.1, 1.35))
	var room := MeshInstance3D.new()
	room.mesh = OldHouseModels.room()
	room.material_override = walls
	room.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(room)
	var m := MeshKit.new(201)
	OldHouseModels.things(m)
	m.stuff = "wood"  # A table, and her scarf over the back of a chair.
	m.tube([Vector3(0.35, 0.55, 0.10), Vector3(0.35, 0.59, 0.10)], [0.42, 0.42], Color("b08a62"), 22, 1)
	m.ball(Vector3(0.35, 0.59, 0.10), Vector3(0.42, 0.006, 0.42), Color("b08a62"), 22, 4)
	m.stick(Vector3(0.35, 0, 0.10), Vector3(0.35, 0.56, 0.10), 0.05, Color("8d6c4c"), 8)
	m.ball(Vector3(0.35, 0.02, 0.10), Vector3(0.24, 0.03, 0.24), Color("8d6c4c"), 14, 5)
	m.stuff = ""
	look.put(m, root, Vector3.ZERO, false)
	var out := MeshKit.new(202)
	OldHouseModels.outside(out)
	look.put(out, root, Vector3.ZERO, false)
	var sky := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(40, 16)
	sky.mesh = quad
	sky.material_override = OldHouseModels.sky([Color("8fa9c9"), Color("e9d3c0"), Color("f6e6cf")])
	sky.position = Vector3(1.0, 5.2, -19.0)
	root.add_child(sky)


# --- Long Sand, and the far shore ------------------------------------------------------------------------------------------------


static func _long_ground(x: float, z: float) -> float:
	return 0.5 + 0.03 * sin(x * 0.9 + z * 0.4) - 0.8 * smoothstep(-5.0, -11.0, z) + 0.25 * smoothstep(5.0, 10.0, z)


static func _long_sand(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(630)
	_ground(m, _long_ground, 26.0, 56, "sand", func(p: Vector3) -> Color: return SAND.darkened(0.04 * sin(p.x * 1.7) * cos(p.z * 1.3)).lerp(Color("c9b083"), smoothstep(0.35, 0.05, p.y)))
	look.put(m, root, Vector3.ZERO, false)


static func _far_shore(root: Node3D, look: Look) -> void:
	_long_sand(root, look)
	var l := MeshKit.new(631)
	l.keep_shape = true
	var a := Vector3(-1.5, 2.35, 0.3)
	var b := Vector3(1.9, 2.35, 0.0)
	for p: Vector3 in [a, b]:
		CoveModels.pole(l, Vector3(p.x, 0.4, p.z), 1.97, CoveModels.BRICK)
	CoveModels.rope(l, a, b, 0.14)
	for i in 3:
		CoveModels.hang(l, a, b, 0.14, 0.2 + i * 0.3, ["sheet", 0.7, 0.95 - 0.1 * i, [CoveModels.LINEN, CoveModels.SEA, CoveModels.LINEN][i]])
	look.put(l, root)


static func _sea(_root: Node3D, _look: Look) -> void:
	pass


# --- The boathouse from inside, when it was in use ------------------------------------------------------------------------------------


static func _boathouse(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(632)
	m.stuff = "wood"
	var tar := Color("6a564a")
	for i in 20:  # Boards, with the day between them.
		var x := -4.9 + i * 0.5
		m.box(Vector3(x, 3.2, -4.6), Vector3(0.45, 6.6, 0.08), m.vary(tar, 0.06), Vector3.ZERO, 0.0)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * 3.6, 3.2, -4.4 + i * 0.5), Vector3(0.08, 6.6, 0.45), m.vary(tar, 0.06), Vector3.ZERO, 0.0)
	for z: float in [-4.4, -1.6, 1.2]:
		m.box(Vector3(0, 5.6, z), Vector3(7.4, 0.26, 0.24), tar.lightened(0.12), Vector3.ZERO, 0.02)
	m.box(Vector3(0, -0.05, 0), Vector3(7.6, 0.1, 12.0), Color("7d6854"), Vector3.ZERO, 0.0)
	look.put(m, root, Vector3.ZERO, false)
	var g := MeshKit.new(633)
	g.glow = 1.0
	g.box(Vector3(0, 3.2, -4.75), Vector3(9.8, 6.6, 0.02), Color("fff1cf"), Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:
		g.box(Vector3(s * 3.75, 3.2, 0.0), Vector3(0.02, 6.6, 9.4), Color("ffe7b8"), Vector3.ZERO, 0.0)
	look.put(g, root, Vector3.ZERO, false)


# --- The end of the jetty, with the village behind it ------------------------------------------------------------------------------------


static func _jetty(root: Node3D, look: Look) -> void:
	var land := SceneSets.make(look, "set:village")
	root.add_child(land)
	land.position = Vector3(1.0, -0.15, -13.0)
	var m := MeshKit.new(634)
	m.stuff = "wood"
	for i in 30:
		m.box(Vector3(0.02 * sin(i * 3.0), 0.965, 2.75 - i * 0.36), Vector3(2.0 + 0.05 * sin(i * 5.0), 0.07, 0.33), m.vary(Color("a98a66"), 0.07), Vector3.ZERO, 0.008)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(s * 0.95, -2.5, 2.6 - i * 2.4), Vector3(s * 0.95, 1.12 if i else 1.45, 2.6 - i * 2.4), 0.085, Color("7d6450"), 9)
	m.stuff = ""
	look.put(m, root)


# --- Rain on the cove --------------------------------------------------------------------------------------------------------------------


static func _wet_sand(root: Node3D, look: Look) -> void:
	_long_sand(root, look)
	_rain(root, 7.0, 0.2, 8.0, 520)


# --- Where somebody lay down for a minute ------------------------------------------------------------------------------------------------


static func _bunk(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(635)
	m.stuff = "wood"
	for i in 10:
		m.box(Vector3(0, -0.03, -1.6 + i * 0.36), Vector3(5.0, 0.06, 0.35), m.vary(Color("a5825f"), 0.05), Vector3.ZERO, 0.006)
	for i in 10:
		m.box(Vector3(0, 0.16 + i * 0.31, -1.75), Vector3(5.0, 0.30, 0.07), m.vary(Color("d9b98c"), 0.05), Vector3.ZERO, 0.008)
	m.box(Vector3(-0.35, 0.20, -1.15), Vector3(1.55, 0.30, 0.90), Color("9a7856"), Vector3.ZERO, 0.012)
	m.stick(Vector3(0.95, 1.22, -1.72), Vector3(0.95, 1.24, -1.58), 0.022, Color("7d5a3f"), 7)
	m.stuff = "cloth"
	m.box(Vector3(-0.35, 0.39, -1.15), Vector3(1.48, 0.11, 0.84), Color("e9dfca"), Vector3.ZERO, 0.02)
	m.ball(Vector3(-0.88, 0.50, -1.15), Vector3(0.19, 0.09, 0.28), Color("f4eee0"), 12, 8)
	m.stuff = ""
	look.put(m, root, Vector3.ZERO, false)

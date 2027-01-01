class_name SceneSets
extends RefCounted
## Places that are only ever seen in a scene that takes the view (play/scene_view.gd): the past, mostly. Each stands on its own in
## the open sea, so that it can be shown from wherever the player is, as often as they like.
## In a scene "place" is "set:NAME" and points are [x, z] in metres from the middle, or [x, z, how high over the ground].

const ALL := ["pool", "strand", "hut", "village"]
const MORE := ["res://world/scene_sets_middle.gd", "res://world/scene_sets_late.gd", "res://world/scene_sets_beside.gd", "res://world/scene_sets_beside_late.gd"]  ## Others, with the same five functions, asked for what isn't here.
const INSIDE := ["hut"]  ## With walls round them: no sky, sun or rain.
const AT := Vector3(900, 0, 900)  ## Out of sight of the island and of home.
const POOL := 0.62  ## How far the rock pool reaches from the middle, in metres.
const WATER := 0.30
const SAND := Color("e4cf9f")
const ROCK := Color("8b8579")


static func has(place: String) -> bool:
	return place.begins_with("set:") and (place.trim_prefix("set:") in ALL or other(MORE, place) != null)


## The first of these files whose has() knows the name, or null.
static func other(files: Array, what: String) -> GDScript:
	for path: String in files:
		if ResourceLoader.exists(path) and load(path).call("has", what):
			return load(path)
	return null


static func is_inside(place: String) -> bool:
	if other(MORE, place):
		return other(MORE, place).call("is_inside", place)
	return place.trim_prefix("set:") in INSIDE


static func make(look: Look, place: String) -> Node3D:
	if other(MORE, place):
		return other(MORE, place).call("make", look, place)
	var root := Node3D.new()
	Callable(SceneSets, "_" + place.trim_prefix("set:")).call(root, look)
	return root


static func floor_at(place: String, x: float, z: float) -> float:
	if place.trim_prefix("set:") not in ALL:
		return other(MORE, place).call("floor_at", place, x, z) if other(MORE, place) else 0.0
	match place:
		"set:pool": return _pool_ground(x, z)
		"set:strand": return _sand(x, z)
		"set:village": return _village_ground(x, z)
	return 0.0


## [x, y, z, how strong], in the set's own space.
static func lamps(place: String) -> Array:
	if other(MORE, place):
		return other(MORE, place).call("lamps", place)
	return [[0.42, TABLE + 0.25, 0.05, 1.5]] if place == "set:hut" else []


# --- A rock pool beside the jetty ----------------------------------------------------------------------------------------------


static func _pool_ground(x: float, z: float) -> float:
	var r := Vector2(x, z * 1.15).length() * (1.0 + 0.10 * sin(atan2(z, x) * 3.0 + 0.8))
	var beach := 0.46 + 0.045 * sin(x * 1.3 + 0.4) * cos(z * 1.1) - 0.62 * smoothstep(1.6, 6.0, z) + 0.25 * smoothstep(-2.0, -7.0, z)
	return lerpf(0.09 + 0.03 * sin(x * 9.0) * sin(z * 8.0), beach, smoothstep(POOL * 0.55, POOL * 1.15, r))


static func _pool(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(611)
	_ground(m, _pool_ground, 9.0, 72)
	m.stuff = "stone"
	for i in 15:  # Round the edge, open where she sits and where it is seen from.
		var a := i * TAU / 15.0
		if absf(wrapf(a - 3.65, -PI, PI)) < 0.45 or absf(wrapf(a - 0.75, -PI, PI)) < 0.45:
			continue
		var r := POOL * (1.22 + 0.16 * sin(i * 2.7))
		var at := Vector3(cos(a) * r, 0, sin(a) * r * 0.87)
		at.y = _pool_ground(at.x, at.z) - 0.03
		m.ball(at, Vector3(0.15 + 0.05 * sin(i * 1.9), 0.09 + 0.045 * sin(i * 3.3), 0.13), ROCK.lightened(0.10 * sin(i * 2.1)), 11, 7, 0.16)
	for each: Array in [[-2.3, -1.6, 0.55], [2.6, -2.2, 0.8], [3.4, 0.6, 0.45], [-3.6, 0.9, 0.6], [1.7, -3.4, 0.6]]:
		m.ball(Vector3(each[0], _pool_ground(each[0], each[1]), each[1]), Vector3(each[2], each[2] * 0.62, each[2] * 0.8), ROCK.darkened(0.06), 14, 9, 0.14)
	m.ball(Vector3(-0.17, 0.10, -0.10), Vector3(0.13, 0.065, 0.10), ROCK.darkened(0.12), 11, 7, 0.14)  # Something lives under this one.
	m.stuff = "wood"
	for i in 6:  # The jetty, going out.
		for s: float in [-0.45, 0.45]:
			m.stick(Vector3(2.5 + s, -0.6, 2.2 + i * 1.3), Vector3(2.5 + s, 0.98, 2.2 + i * 1.3), 0.06, Color("7a5f48"), 7)
	for i in 26:
		m.box(Vector3(2.5, 0.95, 1.9 + i * 0.27), Vector3(1.15, 0.05, 0.24), m.vary(Color("9a7c5e"), 0.06), Vector3.ZERO, 0.01)
	m.stuff = ""
	for i in 7:
		m.tuft(Vector3(-2.6 + 0.9 * i, _pool_ground(-2.6 + 0.9 * i, -3.9 - 0.5 * sin(i * 2.0)), -3.9 - 0.5 * sin(i * 2.0)), 9, 0.5, Color("7f9a55"), Color("b9c47c"))
	look.put(m, root)
	_water(root, POOL * 1.10)


static func _water(root: Node3D, wide: float) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = wide
	disc.bottom_radius = wide
	disc.height = 0.002
	disc.radial_segments = 32
	disc.rings = 0
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(0.35, 0.66, 0.76, 0.34)
	clear.roughness = 0.08
	var node := MeshInstance3D.new()
	node.mesh = disc
	node.material_override = clear
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = WATER
	root.add_child(node)


# --- An open beach ---------------------------------------------------------------------------------------------------------------


static func _sand(x: float, z: float) -> float:
	return 0.42 + 0.05 * sin(x * 0.7) * cos(z * 0.9 + 1.0) + 0.016 * sin(x * 2.3 + z * 1.7) - 0.80 * smoothstep(1.5, 7.0, z) + 0.75 * smoothstep(-2.0, -7.5, z) * (1.0 + 0.3 * sin(x * 0.6))


static func _strand(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(612)
	_ground(m, _sand, 14.0, 70)
	m.stuff = "stone"
	for each: Array in [[-5.2, -2.6, 0.7], [4.6, -3.3, 0.9], [-1.4, -4.6, 0.5], [6.6, -0.6, 0.5]]:
		m.ball(Vector3(each[0], _sand(each[0], each[1]), each[1]), Vector3(each[2], each[2] * 0.6, each[2] * 0.8), ROCK, 14, 9, 0.14)
	m.stuff = ""
	for i in 16:
		var x := -9.0 + 1.25 * i
		var z := -4.6 - 0.9 * sin(i * 2.4)
		m.tuft(Vector3(x, _sand(x, z), z), 10, 0.62, Color("7f9a55"), Color("b9c47c"))
	look.put(m, root)


# --- Nell's village, as it is seen from the sea -----------------------------------------------------------------------------


static func _village_ground(x: float, z: float) -> float:
	var hill := 9.0 * smoothstep(-9.0, -34.0, z + 2.0 * sin(x * 0.16)) * (1.0 + 0.25 * sin(x * 0.11 + 1.0))
	return 0.62 + 0.05 * sin(x * 0.7) * cos(z * 0.9) + 0.5 * smoothstep(-2.0, -8.0, z) + hill - 4.6 * smoothstep(3.0, 17.0, z)


static func _village(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(615)
	_ground(m, _village_ground, 44.0, 76, 7.0)
	var houses := [[-4.6, -6.6, 0.25, "cf962f", "b9603f"], [0.2, -8.0, -0.05, "33687c", "a2452f"], [4.8, -6.2, -0.30, "e07a88", "b9603f"], [-9.4, -9.6, 0.35, "f3ead6", "a2452f"], [9.6, -9.0, -0.35, "8fb95a", "b9603f"], [3.0, -13.0, -0.1, "b9603f", "33687c"], [-3.4, -13.6, 0.1, "f3ead6", "b9603f"]]
	for h: Array in houses:
		CoveModels.hut(m, Vector3(h[0], _village_ground(h[0], h[1]), h[1]), h[2], Color(h[3]), Color(h[4]), CoveModels.SEA, 0.0)
	# The one line that is full, with the scarf among the sheets.
	var a := Vector3(-3.4, _village_ground(-3.4, -0.4), -0.4)
	var b := Vector3(1.3, _village_ground(1.3, -0.4), -0.4)
	CoveModels.pole(m, a, 2.0, CoveModels.SEA)
	CoveModels.pole(m, b, 2.0, CoveModels.RED)
	a.y += 1.9
	b.y += 1.9
	CoveModels.rope(m, a, b, 0.14)
	for each: Array in [[0.04, "sheet", 0.95, 1.10, CoveModels.LINEN], [0.27, "sheet", 0.50, 0.62, Color("a9c9d6")], [0.41, "sheet", 1.05, 1.15, CoveModels.LINEN], [0.665, "sheet", 0.26, 1.28, Color("d2513f")], [0.75, "sheet", 0.95, 1.10, Color("dfe6e6")]]:
		CoveModels.hang(m, a, b, 0.14, each[0], [each[1], each[2], each[3], each[4]])
	m.stuff = "stone"
	for each: Array in [[-6.4, 1.6, 0.6], [6.2, 1.2, 0.8], [8.8, 3.0, 0.6], [-9.5, 2.6, 0.9], [3.6, -3.2, 0.35]]:
		m.ball(Vector3(each[0], _village_ground(each[0], each[1]), each[1]), Vector3(each[2], each[2] * 0.6, each[2] * 0.8), ROCK, 12, 8, 0.14)
	m.stuff = ""
	for i in 34:  # Trees up the hill.
		var x := -24.0 + 48.0 * fposmod(i * 0.618, 1.0)
		var z := -15.5 - 15.0 * fposmod(i * 0.377, 1.0)
		var y := _village_ground(x, z)
		var big := 1.1 + 0.6 * sin(i * 2.1)
		m.stick(Vector3(x, y - 0.2, z), Vector3(x, y + big * 1.3, z), 0.13, Color("8a7560"), 6)
		m.ball(Vector3(x, y + big * 1.9, z), Vector3(big * 1.15, big, big * 1.1), m.vary(Color("6f9150"), 0.07), 10, 7, 0.16)
	for i in 14:
		var x := -10.0 + 1.5 * i
		var z := -4.4 - 0.9 * sin(i * 2.4)
		m.tuft(Vector3(x, _village_ground(x, z), z), 9, 0.5, Color("7f9a55"), Color("b9c47c"))
	look.put(m, root)


## `green` is how far up the beach grass begins, if it does.
static func _ground(m: MeshKit, height: Callable, half: float, cells: int, green := 99.0) -> void:
	m.stuff = "sand"
	m.surf(cells, cells, func(u: float, v: float) -> Vector3:
		# Closer together in the middle, where all of it happens.
		var x := (u - 0.5) * 2.0
		var z := (0.5 - v) * 2.0
		x = x * lerpf(0.30, 1.0, x * x) * half
		z = z * lerpf(0.30, 1.0, z * z) * half
		return Vector3(x, height.call(x, z), z), func(_u: float, _v: float, p: Vector3) -> Color: return SAND.darkened(0.30 * smoothstep(0.34, 0.12, p.y)).lerp(Color("86a25a"), smoothstep(-green + 2.0, -green - 2.0, p.z + sin(p.x))).lightened(0.05 * sin(p.x * 5.0 + p.z * 3.0)))
	m.stuff = ""


# --- The hut before the sand came in --------------------------------------------------------------------------------------------------


const TABLE := 0.62  ## How high its top is.


static func _hut(root: Node3D, look: Look) -> void:
	var walls := ShaderMaterial.new()
	walls.shader = load("res://look/shaders/hut.gdshader")
	walls.set_shader_parameter("day", 0.0)
	walls.set_shader_parameter("flame", Vector3(0.42, TABLE + 0.24, 0.05))
	var room := MeshInstance3D.new()
	room.mesh = HutModels.room()
	room.material_override = walls
	room.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(room)
	var m := MeshKit.new(613)
	m.stuff = "wood"
	for i in 4:
		m.box(Vector3(0, TABLE - 0.02, -0.28 + i * 0.19), Vector3(1.35, 0.04, 0.18), m.vary(Color("b08a62"), 0.06), Vector3.ZERO, 0.008)
	for x: float in [-0.58, 0.58]:
		for z: float in [-0.25, 0.26]:
			m.stick(Vector3(x, 0, z), Vector3(x, TABLE - 0.03, z), 0.035, Color("8d6c4c"), 7)
	m.box(Vector3(-0.95, 0.20, -1.35), Vector3(1.25, 0.30, 0.85), Color("9a7856"), Vector3.ZERO, 0.012)  # A box to sleep on.
	m.stuff = "cloth"
	m.box(Vector3(-0.95, 0.39, -1.35), Vector3(1.18, 0.11, 0.80), Color("e9dfca"), Vector3.ZERO, 0.02)
	m.ball(Vector3(-1.34, 0.50, -1.40), Vector3(0.19, 0.09, 0.26), Color("f4eee0"), 12, 8)
	m.stuff = ""
	m.stick(Vector3(0.42, TABLE, 0.05), Vector3(0.42, TABLE + 0.16, 0.05), 0.036, Color("f4ecd8"), 12)
	m.ball(Vector3(0.42, TABLE + 0.01, 0.05), Vector3(0.10, 0.014, 0.10), Color("7f9fb4"), 14, 5)
	look.put(m, root, Vector3.ZERO, false)
	var f := MeshKit.new(614)
	f.keep_shape = true
	f.glow = 1.0
	f.ball(Vector3.ZERO, Vector3(0.022, 0.055, 0.022), Color("ffdc92"), 9, 7)
	look.put(f, root, Vector3(0.42, TABLE + 0.23, 0.05), false)
	var halo := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 1.1
	halo.mesh = card
	halo.material_override = (load("res://play/pastimes/boathouse.gd") as GDScript)._glow()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0.42, TABLE + 0.23, 0.05)
	root.add_child(halo)

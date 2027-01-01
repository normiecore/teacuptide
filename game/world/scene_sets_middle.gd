class_name SceneSetsMiddle
extends RefCounted
## The places made for the scenes of parts 2 and 3 of the story: see SceneSets, which asks here for what it doesn't have.

const ALL := ["bath_then", "bell_cave"]
const INSIDE := ["bath_then"]
const ROCK := [Color("7c6a78"), Color("94808a"), Color("6e6176"), Color("a08c90")]
const SAND := Color("dcc9a0")
const MOUTH := 3.6  ## How far from the middle the cave opens to the sea.


static func has(place: String) -> bool:
	return place.begins_with("set:") and place.trim_prefix("set:") in ALL


static func is_inside(place: String) -> bool:
	return place.trim_prefix("set:") in INSIDE


static func make(look: Look, place: String) -> Node3D:
	var root := Node3D.new()
	Callable(SceneSetsMiddle, "_" + place.trim_prefix("set:")).call(root, look)
	return root


static func floor_at(place: String, x: float, z: float) -> float:
	return _cave_floor(x, z) if place == "set:bell_cave" else 0.0


static func lamps(place: String) -> Array:
	return [[-2.75, 3.05, -2.62, 2.0], [2.75, 3.05, -2.62, 2.0]] if place == "set:bath_then" else []


# --- The bath house when it was new ---------------------------------------------------------------------------------------


static func _bath_then(root: Node3D, look: Look) -> void:
	var dome := MeshKit.new(161)
	BathModels.walls(dome)
	var tiles := ShaderMaterial.new()
	var one_side := Shader.new()  # The near wall is not drawn, or nobody could look in.
	one_side.code = (load("res://look/shaders/bath_house.gdshader") as Shader).code.replace("cull_disabled", "cull_front")
	tiles.shader = one_side
	tiles.set_shader_parameter("soft_edge", 1.0)
	tiles.set_shader_parameter("day", 1.0)
	var walls := MeshInstance3D.new()
	walls.mesh = dome.mesh()
	walls.material_override = tiles
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(walls)
	var m := MeshKit.new(641)
	m.stuff = "stone"
	for i in range(-5, 6):  # Flags, before there was a warm bath in the floor.
		for j in range(-5, 6):
			if Vector2(i, j).length() < 5.2:
				m.box(Vector3(i * 0.86 + 0.43 * (j % 2), -0.05, j * 0.86), Vector3(0.84, 0.10, 0.84), m.vary(Color("cfd6d4") if (i + j) % 2 else Color("a9bcc6"), 0.05), Vector3.ZERO, 0.006)
	m.stuff = ""
	look.put(m, root, Vector3.ZERO, false)
	var t := MeshKit.new(163)
	BathModels.things(t)
	look.put(t, root, Vector3.ZERO, false)


# --- The cave under the caves, when the sea still came in --------------------------------------------------------------------


static func _cave_floor(x: float, z: float) -> float:
	return 0.52 + 0.03 * sin(x * 2.1) * cos(z * 1.7) - 1.55 * smoothstep(0.6, 6.5, z) + 0.30 * smoothstep(1.7, 3.0, absf(x)) * smoothstep(4.5, 1.0, z)


static func _cave(root: Node3D, look: Look, wide: float) -> void:
	var m := MeshKit.new(642)
	m.stuff = "sand"
	m.surf(44, 44, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0 * wide * 1.35
		var z := lerpf(9.0, -4.2, v)
		return Vector3(x, _cave_floor(x, z), z), func(_u: float, _v: float, p: Vector3) -> Color: return SAND.darkened(0.34 * smoothstep(0.34, 0.05, p.y)))
	m.stuff = "stone"
	look.put(m, root)
	var r := MeshKit.new(643)
	r.stuff = "stone"
	# Walls and roof in one, in layers, seen from inside.
	r.surf(40, 30, func(u: float, v: float) -> Vector3: return _vault(u, v, wide), func(_u: float, _v: float, p: Vector3) -> Color: return _layer(p), false, false)
	r.ball(Vector3(0, 1.3, -4.3), Vector3(wide * 1.15, 2.2, 1.1), func(_u: float, _v: float, p: Vector3) -> Color: return _layer(p), 26, 18, 0.10)
	for each: Array in [[-2.5, -0.4, 0.45], [2.45, -1.5, 0.55], [2.6, 1.2, 0.40], [-2.3, 2.2, 0.55], [-2.2, -2.7, 0.5]]:
		r.ball(Vector3(each[0], _cave_floor(each[0], each[1]) + 0.05, each[1]), Vector3(each[2], each[2] * 0.7, each[2] * 0.9), _layer(Vector3(each[0], each[2], each[1])), 12, 8, 0.14)
	for i in 11:  # Points let down from the roof.
		var at := Vector3(1.9 * sin(i * 2.3), 2.75, -2.9 + 0.52 * i)
		r.tube([at, at - Vector3(0.02, 0.26 + 0.16 * sin(i * 1.9), 0)], [0.10, 0.012], _layer(at).lightened(0.10), 6, 2)
	# The brow over the mouth, from outside.
	for i in 9:
		var a := PI * i / 8.0
		r.ball(Vector3(cos(a) * (wide + 0.55), 0.2 + sin(a) * 3.15, MOUTH + 0.1), Vector3(0.95, 0.75, 0.8), _layer(Vector3(i, sin(a) * 2.0, 0)), 12, 9, 0.16)
	r.stuff = ""
	look.put(r, root)


static func _bell_cave(root: Node3D, look: Look) -> void:
	_cave(root, look, 2.75)


static func _vault(u: float, v: float, wide: float) -> Vector3:
	var a := lerpf(-0.20, PI + 0.20, u)
	var z := lerpf(-4.0, MOUTH, v)
	var rough := 1.0 + 0.05 * sin(a * 7.0 + z * 1.3) + 0.04 * sin(a * 13.0 - z * 2.1)
	var high := lerpf(2.55, 3.05, smoothstep(-1.0, MOUTH, z))
	return Vector3(cos(a) * wide * rough, 0.15 + sin(a) * high * rough, z)


static func _layer(p: Vector3) -> Color:
	var n := p.y * 2.3 + 0.4 * sin(p.x * 1.1 + p.z * 0.9)
	return ROCK[posmod(floori(n), 4)].lightened(0.05 * sin(n * 6.0))

class_name SceneSetsMiddle
extends RefCounted
## The places made for the scenes of parts 2 and 3 of the story: see SceneSets, which asks here for what it doesn't have.

const ALL := ["bath_then", "bell_cave", "lift_beach", "slope_foot", "rest_rock"]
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
	match place:
		"set:bell_cave": return _cave_floor(x, z)
		"set:lift_beach": return _beach(x, z)
		"set:slope_foot": return _slope(x, z)
	return 0.0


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


# --- The beach where the neighbours lift a side, beside the crab -----------------------------------------------------------------


const TOP := 0.80  ## How high over the sand the ground of home is there.
const CRUST := [Color("ecd9ba"), Color("d0a184"), Color("8fa58f")]


static func _beach(x: float, z: float) -> float:
	return 0.46 + 0.035 * sin(x * 0.9) * cos(z * 1.1) - 0.95 * smoothstep(-2.6, -7.0, z) - 0.10 * smoothstep(3.0, 9.0, z)


static func _rings(m: MeshKit, v: float, u: float) -> Color:
	return m.vary(CRUST[0].lerp(CRUST[1], smoothstep(0.55, 0.95, 0.5 + 0.5 * sin(v * 40.0 + 0.5 * sin(u * TAU * 3.0))) * 0.55), 0.015)


static func _lift_beach(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(644)
	SceneSets._ground(m, _beach, 16.0, 64)
	m.stuff = "stone"
	for each: Array in [[-4.6, -3.0, 0.6], [-6.0, 1.0, 0.8], [0.8, -4.4, 0.5]]:
		m.ball(Vector3(each[0], _beach(each[0], each[1]), each[1]), Vector3(each[2], each[2] * 0.6, each[2] * 0.8), SceneSets.ROCK, 13, 8, 0.14)
	m.stuff = ""
	for i in 6:
		var x := -5.6 + 0.9 * i
		m.tuft(Vector3(x, _beach(x, 3.3 + 0.5 * sin(i * 2.0)), 3.3 + 0.5 * sin(i * 2.0)), 9, 0.45, Color("7f9a55"), Color("b9c47c"))
	look.put(m, root)
	# The edge of home: shell, with the garden on it, going off to the right, and the crab's own shell behind.
	var h := MeshKit.new(645)
	var base := _beach(3.0, 0.0)
	h.stuff = "crab_shell"
	h.surf(40, 12, func(u: float, v: float) -> Vector3:
		var a := PI * 0.5 + PI * u
		var out := 1.0 - 0.42 * v * v
		return Vector3(5.6 + cos(a) * 3.55 * out + 0.03 * sin(a * 9.0), base + TOP - 0.06 - (TOP + 0.5) * v, sin(a) * 4.2 * out), func(u: float, v: float, _p: Vector3) -> Color: return _rings(h, v, u), false, true)
	h.stuff = "grass"
	h.surf(26, 8, func(u: float, v: float) -> Vector3:
		var a := PI * 0.5 + PI * u
		return Vector3(5.6 + cos(a) * 3.58 * v, base + TOP - 0.05 * v * v, sin(a) * 4.25 * v), func(_u: float, _v: float, p: Vector3) -> Color: return Color("7c9f58").lerp(Color("93b268"), 0.5 + 0.5 * sin(p.x * 3.0 + p.z * 2.0)), false, true)
	h.stuff = ""
	for i in 22:
		var a := PI * 0.5 + PI * (i + 0.5) / 22.0
		var at := Vector3(5.6 + cos(a) * (3.2 - 0.5 * (i % 3)), base + TOP - 0.03, sin(a) * (3.9 - 0.6 * (i % 3)))
		if absf(at.z) > 1.1 or at.x > 3.1:
			h.tuft(at, 6, 0.20, Color("6b9450"), Color("bfd484"), 0.03)
			if i % 3 == 0:
				h.daisy(at + Vector3(0.06, 0.16, 0), 0.06, Color("fbf6e6"), Color("f6d36b"), 6)
	h.stuff = "crab_shell"
	h.surf(44, 20, func(u: float, v: float) -> Vector3:
		var a := PI * 0.5 + PI * u
		var up := v * PI * 0.5
		return Vector3(8.6 + cos(a) * cos(up) * 4.6, base + 0.2 + sin(up) * 5.2, -0.8 + sin(a) * cos(up) * 4.4), func(u: float, v: float, _p: Vector3) -> Color: return h.vary(Color("e8b98a").lerp(Color("c9744f"), 0.5 + 0.5 * sin(v * 26.0 + 2.0 * sin(u * TAU))), 0.02), false, true)
	h.stuff = ""
	look.put(h, root)


# --- The foot of a slope at home ------------------------------------------------------------------------------------------------


static func _slope(x: float, z: float) -> float:
	return 2.5 + 1.15 * smoothstep(-0.8, -5.4, z) * (1.0 - 0.10 * sin(x * 0.8)) + 0.02 * sin(x * 2.0 + z)


static func _slope_foot(root: Node3D, look: Look) -> void:
	var m := MeshKit.new(646)
	m.stuff = "grass"
	m.surf(40, 40, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 9.0
		var z := lerpf(4.6, -6.4, v)
		return Vector3(x, _slope(x, z), z), func(_u: float, _v: float, p: Vector3) -> Color: return Color("7c9f58").lerp(Color("93b268"), 0.5 + 0.5 * sin(p.x * 2.1 + p.z * 1.7)).lerp(Color("e2cf9f"), 0.55 * smoothstep(0.55, 0.9, sin(p.x * 1.7 + 1.0) * sin(p.z * 2.3))))
	m.stuff = "crab_shell"  # Bare at the sides, and it leans.
	for s: float in [-1.0, 1.0]:
		m.surf(30, 8, func(u: float, v: float) -> Vector3:
			var z := lerpf(4.6, -6.4, u)
			return Vector3(s * (4.5 + 0.9 * sin(v * 2.0)), _slope(s * 4.5, z) + 0.06 - 3.4 * v, z), func(u: float, v: float, _p: Vector3) -> Color: return _rings(m, v, u), false, s < 0.0)
	m.surf(30, 8, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 9.0
		return Vector3(x, _slope(x, -6.4) + 0.06 - 3.4 * v, -6.4 - 0.9 * sin(v * 2.0)), func(u: float, v: float, _p: Vector3) -> Color: return _rings(m, v, u), false, false)
	m.stuff = ""
	for i in 46:
		var x := -4.1 + 8.2 * fposmod(i * 0.618, 1.0)
		var z := 3.6 - 9.6 * fposmod(i * 0.377, 1.0)
		if absf(x) < 1.0 and z > -5.2:
			continue
		m.tuft(Vector3(x, _slope(x, z), z), 6, 0.20 + 0.10 * (i % 3), Color("6b9450"), Color("bfd484"), 0.03)
		if i % 5 == 0:
			m.daisy(Vector3(x + 0.06, _slope(x, z) + 0.18, z), 0.06, Color("fbf6e6"), Color("f6d36b"), 6)
	look.put(m, root)


# --- The rock the crab rests against ------------------------------------------------------------------------------------------------


## A headland with a cave in it, in deep water, as high as the crab. The light in the cave is where somebody sings.
static func _rest_rock(root: Node3D, look: Look) -> void:
	var rock := Node3D.new()
	rock.name = "Beside"
	root.add_child(rock)
	var m := MeshKit.new(647)
	m.stuff = "stone"
	for each: Array in [[0.0, 0.0, 14.0, 17.0], [-3.0, 15.0, 11.0, 12.0], [-13.0, -5.0, 14.0, 21.0], [-2.0, -14.0, 11.0, 12.0], [-12.0, 12.0, 12.0, 17.0]]:
		m.ball(Vector3(each[0], -3.0, each[1]), Vector3(each[2], each[3], each[2] * 0.8), func(_u: float, _v: float, p: Vector3) -> Color: return _layer(p * 0.35), 26, 16, 0.12)
	m.stuff = ""
	look.put(m, rock)
	var hole := MeshKit.new(648)
	hole.ball(Vector3(11.0, 2.4, -7.5), Vector3(3.6, 4.0, 3.2), Color("2a2130"), 18, 12)
	look.put(hole, rock)

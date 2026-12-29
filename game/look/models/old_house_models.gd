class_name OldHouseModels
extends RefCounted
## Inside the old shell: one round room that goes up in a coil, with the front door in its far wall, a rug, a bed worn to
## the shape of who slept in it, a row of pots and a nail for the lamp. And outside the door, who came to it. In its own
## space: y is up from the floor, +z is towards the view.

const DOOR := Vector3(0.30, 1.06, -2.12)  ## The middle of the door.
const R := 0.98
const HINGE := Vector3(DOOR.x - R, DOOR.y, DOOR.z)
const NAIL := Vector3(-1.22, 1.78, -1.86)  ## Where the lamp hangs, inside.
const HOOK := Vector3(0.93, 1.72, -2.72)  ## And outside, when it was new.
const HIGH := 6.9
const ENTRY := Vector2i(0, -1)
const BED := Vector3(1.75, 0.0, -0.75)
const POTS := Vector3(-1.95, 0.0, -0.95)
const PAINT := VaneModels.PAINT
const BRASS := VaneModels.BRASS
const WOOD := Color("a97a4a")


static func at(t: Vector2i) -> Vector3:
	return Vector3(DOOR.x + t.x * 0.75, 0, t.y * 0.75)


static func can_walk(t: Vector2i) -> bool:
	return absi(t.x) <= 2 and t.y >= -1 and t.y <= 2 and t not in [Vector2i(2, -1), Vector2i(-2, -1), Vector2i(2, 0)]


## The walls and the floor for their own shader. UV counts stripes and ribs, and alpha is 1 on the floor. The wall has a
## round hole in it, a little smaller than the frame that goes over its edge. The room in the giant crab's old shell is made
## here too, larger (look/models/lodging_models.gd): `half` is half its width, `deep` how far back the wall is.
static func room(half := 2.75, deep := 2.12, high := HIGH, hole := DOOR, r_hole := R) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var across := 76
	var up := 44
	var place := func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.62, PI + 0.62, u)
		var k := v * PI * 0.5
		var out := pow(cos(k), 0.55)
		var c := cos(a)
		var s := sin(a)
		return Vector3(signf(c) * pow(absf(c), 0.62) * half * out + 0.75 * v * v, high * sin(k), -signf(s) * pow(absf(s), 0.55) * deep * out - 0.35 * v * v)
	for j in up + 1:
		for i in across + 1:
			var u := float(i) / across
			var v := float(j) / up
			var p: Vector3 = place.call(u, v)
			var w := minf(v, 0.98)
			var q: Vector3 = place.call(u, w)
			var n: Vector3 = ((place.call(u + 0.004, w) as Vector3) - q).cross((place.call(u, w + 0.004) as Vector3) - q).normalized()
			if n.dot(Vector3(0.3, 1.2, 0.6) - p) < 0.0:
				n = -n
			points.append(p)
			normals.append(n)
			var band := 0.5 + 0.5 * sin(u * 5.0 + v * 7.0)
			var c := Color("f0dccb").lerp(Color("e9b9a6"), band).lerp(Color("c9d6cf"), 0.55 * smoothstep(0.45, 1.0, v))
			colors.append(Color(c.r, c.g, c.b, 0.0))
			uvs.append(Vector2(v * 15.0 + u * 2.0, u * 34.0 + v * 6.0))
	for j in up:
		for i in across:
			var a := j * (across + 1) + i
			var middle := (points[a] + points[a + across + 2]) * 0.5
			if middle.z < hole.z * 0.57 and Vector2(middle.x - hole.x, middle.y - hole.y).length() < r_hole + 0.045:
				continue
			indices.append_array([a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1])
	var k0 := points.size()
	for j in 9:
		for i in 49:
			var a := i * TAU / 48.0
			var r := j / 8.0
			points.append(Vector3(cos(a) * r * half * 1.2, 0.0, sin(a) * r * (half * 1.09 if sin(a) > 0.0 else deep * 1.085)))
			normals.append(Vector3.UP)
			var c := Color("cdb496").lerp(Color("b4957a"), 0.5 + 0.5 * sin(r * 9.0 + a))
			colors.append(Color(c.r, c.g, c.b, 1.0))
			uvs.append(Vector2.ZERO)
	for j in 8:
		for i in 48:
			var a := k0 + j * 49 + i
			indices.append_array([a, a + 49, a + 1, a + 1, a + 49, a + 50])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _ring(middle: Vector3, r: float, thick: float, n := 28) -> Array:
	var path := []
	var radii := []
	for i in n + 1:
		path.append(middle + Vector3(cos(i * TAU / n), sin(i * TAU / n), 0) * r)
		radii.append(thick)
	return [path, radii]


static func things(m: MeshKit) -> void:
	m.stuff = "wood"
	var frame := _ring(DOOR + Vector3(0, 0, 0.03), R + 0.06, 0.115)
	m.tube(frame[0], frame[1], Color("d9c3a0"), 8, 48)
	m.box(Vector3(DOOR.x, 0.03, DOOR.z + 0.22), Vector3(1.5, 0.08, 0.42), Color("c9b79a"), Vector3.ZERO, 0.012)
	# The bed: a round cushion with a hollow in it, and a blanket that has been kicked off.
	m.stuff = "cloth"
	m.surf(30, 7, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.30, 0.52, 0.68, 0.80, 0.86, 0.84, 0.76][roundi(v * 7.0)]
		var y: float = [0.13, 0.14, 0.20, 0.30, 0.33, 0.24, 0.10, 0.0][roundi(v * 7.0)]
		return BED + Vector3(cos(u * TAU) * r, y + 0.012 * sin(u * TAU * 9.0), sin(u * TAU) * r * 0.86),
		func(u: float, v: float, _p: Vector3) -> Color: return (Color("c9614a") if roundi(u * 30.0) % 6 < 3 else Color("e0a05c")).darkened(0.18 * float(v < 0.35)), true)
	m.surf(12, 8, func(u: float, v: float) -> Vector3:
		return BED + Vector3(-0.95 + 0.75 * u, 0.05 + 0.31 * smoothstep(0.15, 0.6, u) + 0.022 * sin(v * 13.0 + u * 5.0), 0.15 + 0.62 * v + 0.10 * u), func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f83a8") if roundi(v * 8.0) % 2 else Color("e8dcc0"), false, false)
	# The rug, round, in rings.
	for i in 5:
		var r := 1.02 - 0.20 * i
		m.surf(36, 1, func(u: float, v: float) -> Vector3:
			return Vector3(DOOR.x - 0.05 + cos(u * TAU) * r * (1.0 - v), 0.018 + 0.004 * i, 0.35 + sin(u * TAU) * r * 0.86 * (1.0 - v)), [Color("7a3f3a"), Color("d8b27a"), Color("3f7f86"), Color("ead9b8"), Color("b9573f")][i], true, false)
	# Pots, each with something that came from the one before.
	for i in 5:
		var s := 0.55 + 0.23 * i
		var p := POTS + Vector3(-0.10 + 0.03 * i, 0.0, 0.0) + Vector3([0.80, 0.56, 0.27, -0.06, -0.33][i], 0.42 if i < 3 else 0.0, [-0.58, -0.50, -0.36, 0.20, 0.72][i])
		m.stuff = "clay"
		m.surf(14, 4, func(u: float, v: float) -> Vector3:
			var r: float = [0.10, 0.125, 0.15, 0.165, 0.14][roundi(v * 4.0)]
			return p + Vector3(cos(u * TAU) * r, [0.0, 0.08, 0.19, 0.24, 0.235][roundi(v * 4.0)], sin(u * TAU) * r) * s, m.vary(Color("c4744d"), 0.04), true)
		m.ball(p + Vector3(0, 0.215, 0) * s, Vector3(0.14, 0.03, 0.14) * s, Color("5b4236"), 10, 4)
		m.stuff = "leaf"
		for k in 3 + i:
			var a := k * 2.4 + i
			m.blade(p + Vector3(0, 0.22, 0) * s, Vector3(cos(a) * 0.12, 0.20 + 0.05 * i, sin(a) * 0.12) * s, 0.040 * s, Color("55803f"), Color("a9c66a"), 0.5, 0.0)
	m.stuff = "wood"  # The plank the small ones stand on.
	m.box(POTS + Vector3(0.42, 0.38, -0.46), Vector3(1.05, 0.07, 0.34), WOOD, Vector3(0, 0.42, 0), 0.010)
	for x: float in [0.0, 0.84]:
		m.box(POTS + Vector3(x, 0.17, -0.27 - 0.42 * x), Vector3(0.10, 0.36, 0.22), WOOD.darkened(0.15), Vector3(0, 0.42, 0), 0.010)
	m.stuff = "iron"
	m.stick(NAIL + Vector3(0, 0.02, -0.25), NAIL + Vector3(0, 0.05, 0.03), 0.022, Color("55565c"), 6)
	m.stuff = ""


## The whole of the door, about its hinge at the middle of its left side.
static func door(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "wood"
	var n := 9
	for i in n:
		var x := (i + 0.5) / n * 2.0 - 1.0
		var high := sqrt(1.0 - x * x * 0.97) * R
		m.box(Vector3((x + 1.0) * R, 0, 0), Vector3(R * 2.0 / n - 0.012, high * 2.0, 0.07), m.vary(PAINT, 0.035), Vector3.ZERO, 0.004)
	for y: float in [-0.42, 0.42]:
		m.box(Vector3(R, y, 0.05), Vector3(R * 1.72, 0.12, 0.04), PAINT.darkened(0.22), Vector3.ZERO, 0.004)
	m.stuff = "brass"
	var ring := _ring(Vector3(R, 0.60, 0.05), 0.17, 0.028, 14)
	m.tube(ring[0], ring[1], BRASS, 6, 26)
	m.ball(Vector3(R * 1.78, 0.0, 0.10), 0.065, BRASS, 10, 7)
	m.stuff = ""
	m.keep_shape = false


## The pane in its window, which lights up when somebody is behind it.
static func pane(m: MeshKit) -> void:
	m.keep_shape = true
	m.glow = 1.0
	m.ball(Vector3.ZERO, Vector3(0.150, 0.150, 0.02), Color("ffd58c"), 14, 6)
	m.glow = 0.0
	m.keep_shape = false


## The lamp, hanging from its ring at 0. `lit` is how it looks alight.
static func lamp(m: MeshKit, lit: bool, s := 1.0) -> void:
	m.keep_shape = true
	m.stuff = "brass"
	var ring := []
	for i in 11:
		ring.append(Vector3(cos(i * TAU / 10.0) * 0.055, -0.055 + sin(i * TAU / 10.0) * 0.055, 0) * s)
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.013 * s), BRASS, 5, 16)
	m.tube([Vector3(0, -0.11, 0) * s, Vector3(0, -0.16, 0) * s, Vector3(0, -0.25, 0) * s], [0.035 * s, 0.075 * s, 0.165 * s], BRASS, 14, 4)
	m.tube([Vector3(0, -0.56, 0) * s, Vector3(0, -0.62, 0) * s], [0.150 * s, 0.165 * s], BRASS.darkened(0.10), 14, 1)
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		m.stick(Vector3(cos(a) * 0.145, -0.24, sin(a) * 0.145) * s, Vector3(cos(a) * 0.145, -0.57, sin(a) * 0.145) * s, 0.011 * s, BRASS, 5)
	m.stuff = ""
	m.glow = 1.0 if lit else 0.0
	m.ball(Vector3(0, -0.41, 0) * s, Vector3(0.115, 0.150, 0.115) * s, Color("ffe0a0") if lit else Color("8f9a9c"), 12, 8)
	m.glow = 0.0
	m.keep_shape = false


# --- Outside -------------------------------------------------------------------------------------------------------------


## The step and the hill, as they were when the whole of the door was above the ground.
static func outside(m: MeshKit) -> void:
	m.stuff = "stone"
	m.box(Vector3(DOOR.x, -0.03, -2.75), Vector3(2.3, 0.14, 1.0), Color("c9b79a"), Vector3.ZERO, 0.014)
	m.stuff = "grass"
	m.surf(18, 10, func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-7.0, 7.0, u), -0.10 + 0.05 * sin(u * 19.0) * v - 0.25 * v, lerpf(-2.4, -9.0, v)), func(u: float, v: float, _p: Vector3) -> Color: return Color("8f8c4c").lerp(Color("6c7a44"), 0.5 + 0.5 * sin(u * 11.0 + v * 5.0)), false, false)
	m.stuff = ""
	for i in 26:
		var x := lerpf(-1.9, 2.5, fposmod(i * 0.618, 1.0))
		m.tuft(Vector3(x, -0.08, -3.9 - 1.9 * fposmod(i * 0.37, 1.0)), 5, 0.42, Color("7d6f42"), Color("d8c890"), 0.035, 0.6)
	m.stuff = "iron"  # The hook that the lamp was put on.
	m.tube([HOOK + Vector3(0.40, 0.34, 0.30), HOOK + Vector3(0.12, 0.20, 0.05), HOOK + Vector3(0, 0.08, 0), HOOK + Vector3(0, -0.02, 0)], [0.022, 0.020, 0.018, 0.014], Color("55565c"), 6, 10)
	m.stuff = ""


static func box(m: MeshKit) -> void:
	m.stuff = "wood"
	m.box(Vector3(0, 0.17, 0), Vector3(0.52, 0.34, 0.40), Color("b98a57"), Vector3(0, 0.1, 0), 0.012)
	for y: float in [0.09, 0.25]:
		m.box(Vector3(0, y, 0.21), Vector3(0.54, 0.05, 0.02), Color("8f6a45"), Vector3(0, 0.1, 0), 0.004)
	m.stuff = ""


## An evening behind the hills: from the top down, and a moon or a low sun.
static func sky(colors: Array) -> StandardMaterial3D:
	var to := Gradient.new()
	to.set_color(0, colors[0])
	to.set_color(1, colors[2])
	to.add_point(0.55, colors[1])
	var fades := GradientTexture2D.new()
	fades.width = 4
	fades.height = 128
	fades.fill_from = Vector2(0, 0)
	fades.fill_to = Vector2(0, 1)
	fades.gradient = to
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = fades
	paint.disable_fog = true
	return paint

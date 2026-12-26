class_name ArrangementModels
extends RefCounted
## Flowers, ferns and grasses standing in a pot, drawn from what is saved with it (core/arranging.gd).
##
## For anybody who wants one: mesh() is a pot with all that stands in it, as one mesh and one draw, and standing() only what
## stands in it. Draw either with Look.joined, close by, or as any other thing.

const SIZES := {"moonflower": 1.45, "blush_moonflower": 1.45, "beach_glory": 1.4, "blue_glory": 1.4, "midnight_glory": 1.4, "beach_hibiscus": 1.5, "nest_fern": 1.55, "tree_fern": 1.7, "silver_grass": 1.15, "sea_spinach": 1.35, "banksia": 1.25, "grass_tree": 1.1}
const SIZE := 1.3
const GREEN := Color("4f8040")
const HEAD := 0.13  ## How much of a stem its head is drawn on.


## A pot, a vase or a bowl from the wheel with everything in it. `look` is what is saved with it. It is kept, so asking again costs nothing.
static func mesh(id: String, look: Dictionary) -> ArrayMesh:
	return PotteryModels.made(id, look)


## Only the stems, as they stand in it, or null for none.
static func standing(id: String, look: Dictionary) -> ArrayMesh:
	return stems(Arranging.mouth(id, look), Arranging.tidy(look.get("stems")))


## All of it as one that is kept. A full jar is a few thousand triangles, so it has simpler copies for further off.
static func together(parts: Array) -> ArrayMesh:
	return Better.thinned(ClothesModels.joined(parts))


## `loose` for those in no pot, which go on down to the ground.
static func stems(rim: Vector2, all: Array, loose := false) -> ArrayMesh:
	if all.is_empty():
		return null
	var m := MeshKit.new(4)
	for s: Dictionary in all:
		_stem(m, rim, s, loose)
	return m.mesh()


static func _stem(m: MeshKit, rim: Vector2, s: Dictionary, loose := false) -> void:
	var line := Arranging.path(rim, s)
	if loose:
		var aside := Vector3(cos(s.turn), 0, sin(s.turn)) * -0.036
		m.tube([Vector3(aside.x, 0.004, aside.z), aside * 0.3 + Vector3(0, rim.x * 0.35, 0)], [0.010, 0.010], GREEN, 5, 2)
		line[0] = aside * 0.3 + Vector3(0, rim.x * 0.35, 0)
	var way := Arranging.faces(s)
	match s.id:
		"driftwood": _twig(m, line)
		"shells": _shell(m, line, way)
		"k_blue_feather": _feather(m, line)
		_:
			var short := minf(HEAD, s.long * 0.8)  # Next to the rim there is no room for leaves further down.
			var neck: Vector3 = line[3] - way * short * 0.6
			m.tube([line[0], line[1], line[2], neck], [0.010, 0.010, 0.009, 0.008], GREEN, 5, 6)
			FurnitureModels.SETS.kitchen.stem(m, s.id, neck, way, short * 0.6, false, SIZES.get(s.id, SIZE))


## A bleached branch with two arms, out of the tideline.
static func _twig(m: MeshKit, line: Array) -> void:
	var wood := Color("b9a48b")
	var way: Vector3 = (line[3] - line[1]).normalized()
	var side := way.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	var long: float = line[1].distance_to(line[3])
	m.tube([line[0], line[1], line[2] + side * 0.02, line[3] - side * 0.015], [0.016, 0.015, 0.012, 0.006], wood, 6, 8)
	for arm: Array in [[0.45, 1.0, 0.34], [0.68, -1.0, 0.26]]:
		var at: Vector3 = (line[1] as Vector3).lerp(line[3], arm[0]) + side * 0.012
		m.tube([at, at + (way * 0.7 + side * arm[1] * 0.55) * long * arm[2] * 0.6, at + (way + side * arm[1] * 0.6) * long * arm[2]], [0.010, 0.008, 0.004], wood.lightened(0.08), 5, 4)


## A scallop on a stick, its ribs towards whoever looks.
static func _shell(m: MeshKit, line: Array, way: Vector3) -> void:
	m.tube([line[0], line[1], line[2], line[3]], [0.007, 0.007, 0.006, 0.006], Color("b9a48b"), 5, 6)
	var flat := Vector3(way.x, 0.0, way.z)
	var front: Vector3 = (flat.normalized() if flat.length() > 0.05 else Vector3(line[3].x, 0, line[3].z + 0.01).normalized()) + Vector3(0, 0.35, 0)
	front = front.normalized()
	var side := front.cross(Vector3.UP).normalized()
	var up := side.cross(front).normalized()
	m.surf(15, 5, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		var r := 0.105 * v * (1.0 + 0.05 * cos(a * 11.0) * v)
		return line[3] - up * 0.02 + side * sin(a) * r + up * cos(a) * r + front * (0.030 * sin(v * PI * 0.8) + 0.006 * cos(a * 11.0) * v),
		func(u: float, v: float, _p: Vector3) -> Color: return Color("f6dcc6").lerp(Color("e39a86"), 0.5 + 0.5 * sin(v * 15.0)).lightened(0.1 * cos(u * 27.0)))
	m.surf(8, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.25, 1.25, u)
		return line[3] - up * 0.02 + (side * sin(a) + up * cos(a)) * 0.104 * v - front * 0.004, Color("f3d9c4"), false, false)


static func _feather(m: MeshKit, line: Array) -> void:
	var quill := Color("e9e2cf")
	m.tube(line, [0.006, 0.006, 0.005, 0.003], quill, 4, 7)
	var way: Vector3 = (line[3] - line[2]).normalized()
	var side := way.cross(Vector3(line[3].x, 0.0, line[3].z + 0.02).normalized()).normalized()
	if side.length() < 0.5:
		side = Vector3.RIGHT
	var face := side.cross(way)
	var from: Vector3 = (line[2] as Vector3).lerp(line[3], 0.1)
	var long := maxf(0.18, from.distance_to(line[3]) * 1.15)
	for s: float in [-1.0, 1.0]:
		m.surf(3, 8, func(u: float, v: float) -> Vector3:
			var wide := 0.045 * pow(sin(PI * clampf(pow(v, 0.8), 0.02, 0.98)), 0.7)
			return from + way * long * v + side * s * u * wide + way * u * 0.03 + face * 0.012 * u * u, func(u: float, v: float, _p: Vector3) -> Color:
				return Color("2f6db0").lerp(Color("7fc0e2"), u * 0.6 + 0.25 * sin(v * 26.0)))
		m.surf(3, 8, func(u: float, v: float) -> Vector3:
			var wide := 0.045 * pow(sin(PI * clampf(pow(v, 0.8), 0.02, 0.98)), 0.7)
			return from + way * long * v + side * s * u * wide + way * u * 0.03 + face * (0.012 * u * u - 0.002), Color("5b93c4"), false, false)

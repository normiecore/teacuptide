class_name BoathouseModels
extends RefCounted
## The old ferry landing at River Mouth: three lamps with a picture cut in each side, the boathouse on its stilts, and
## the bucket that is still in there. In the landing's own space.

const LAMPS := [Vector3(-0.5, 1.02, 3.68), Vector3(1.0, 1.02, 3.68), Vector3(2.5, 1.02, 3.68)]  ## The middle of each shade.
const SHADE := Vector3(0.58, 0.60, 0.58)
const HOUSE := Vector3(4.9, 0.5, 6.05)  ## The middle of its floor, out over the sea. The door looks back at the land.
const SIZE := Vector3(2.5, 1.75, 1.9)
const RIDGE := 1.05  ## How far the roof goes up from the walls.
const DOOR := Vector3(4.5, 0.5, 5.08)  ## The middle of the sill.
const DOOR_SIZE := Vector2(1.02, 1.62)
const TAR := Color("4e4038")
const BOARD := Color("8a7058")
const PALE := Color("b7a585")
const PAINT := Color("4f8f92")
const IRON := Color("5b6466")
const BRASS := Color("d0a04c")


## What never moves of the lamps: a post in the water for each, with an arm that holds it over the side.
static func posts(m: MeshKit) -> void:
	m.stuff = "wood"
	for p: Vector3 in LAMPS:
		RiverModels.pile(m, Vector3(p.x, 0, p.z), p.y - 0.46, 0.085)
		m.stuff = "iron"
		m.tube([p + Vector3(0, -0.48, 0), p + Vector3(0, -0.33, 0)], [0.15, 0.20], IRON, 10, 1)
		m.stuff = "wood"
	m.stuff = ""


## One shade, about its middle: the frame, the lid and the ring. The four sheets with the pictures are apart from it.
static func shade(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "iron"
	var h := SHADE * 0.5
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.stick(Vector3(x * h.x, -h.y, z * h.z), Vector3(x * h.x, h.y, z * h.z), 0.030, IRON, 5)
	for y: float in [-h.y, h.y]:
		m.box(Vector3(0, y, 0), Vector3(SHADE.x + 0.10, 0.055, SHADE.z + 0.10), IRON.darkened(0.08), Vector3.ZERO, 0.004)
	m.tube([Vector3(0, h.y + 0.02, 0), Vector3(0, h.y + 0.13, 0), Vector3(0, h.y + 0.22, 0)], [0.30, 0.13, 0.08], PAINT, 10, 4)
	var ring := []
	for i in 9:
		ring.append(Vector3(cos(i * TAU / 8.0) * 0.065, h.y + 0.28 + sin(i * TAU / 8.0) * 0.065, 0))
	m.tube(ring, [0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014, 0.014], BRASS, 5, 12)
	m.stuff = ""
	m.keep_shape = false


## The four sheets, one picture to each. UV runs over a strip of four.
static func sheets() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var h := SHADE * 0.5 * 0.97
	for i in 4:
		var turn := Basis(Vector3.UP, -i * PI * 0.5)
		for c: Array in [[-1.0, 1.0], [1.0, 1.0], [1.0, -1.0], [-1.0, -1.0]]:
			points.append(turn * Vector3(c[0] * h.x, c[1] * h.y, h.z))
			normals.append(turn * Vector3.BACK)
			uvs.append(Vector2((i + 0.5 + c[0] * 0.5) / 4.0, 0.5 - c[1] * 0.5))
		var k := i * 4
		indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The boathouse from outside: tarred boards on stilts, and a roof that somebody has mended in the middle.
static func house(m: MeshKit) -> void:
	var s := SIZE * 0.5
	var foot := Vector3(0, HOUSE.y, 0)
	var sill := Vector3(0.4, HOUSE.y, 0.97)
	m.xf = Transform3D(Basis(Vector3.UP, PI), HOUSE * Vector3(1, 0, 1))
	m.stuff = "wood"
	for x: float in [-s.x + 0.12, 0.0, s.x - 0.12]:
		for z: float in [-s.z + 0.12, s.z - 0.12]:
			RiverModels.pile(m, Vector3(foot.x + x, 0, foot.z + z), foot.y - 0.02, 0.11)
	m.stuff = "wood"
	m.box(foot + Vector3(0, -0.05, 0), Vector3(SIZE.x + 0.22, 0.12, SIZE.z + 0.12), TAR.lightened(0.12), Vector3.ZERO, 0.006)
	# Boards, upright, each its own length.
	var wall := func(from: Vector3, to: Vector3, out: Vector3, gable: bool, gap := Vector2(9, 9)) -> void:
		var long := from.distance_to(to)
		var n := roundi(long / 0.25)
		for i in n:
			var k := (i + 0.5) / n
			var p := from.lerp(to, k)
			var high := SIZE.y + (RIDGE * (1.0 - absf(k - 0.5) * 2.0) if gable else 0.0) - 0.03
			var low := 0.0
			if p.x > gap.x and p.x < gap.y:
				low = DOOR_SIZE.y + 0.06
			m.box(p + Vector3(0, (high + low) * 0.5, 0) + out * m.rng.randf_range(-0.012, 0.012), Vector3(long / n - 0.012 if out.x == 0.0 else 0.07, high - low, long / n - 0.012 if out.z == 0.0 else 0.07),
				m.vary(BOARD.lerp(TAR, m.rng.randf() * 0.55), 0.03), Vector3.ZERO, 0.006)
	wall.call(foot + Vector3(-s.x, 0, s.z), foot + Vector3(s.x, 0, s.z), Vector3.BACK, false, Vector2(sill.x - DOOR_SIZE.x * 0.5, sill.x + DOOR_SIZE.x * 0.5))
	wall.call(foot + Vector3(-s.x, 0, -s.z), foot + Vector3(s.x, 0, -s.z), Vector3.FORWARD, false)
	wall.call(foot + Vector3(-s.x, 0, -s.z), foot + Vector3(-s.x, 0, s.z), Vector3.LEFT, true)
	wall.call(foot + Vector3(s.x, 0, -s.z), foot + Vector3(s.x, 0, s.z), Vector3.RIGHT, true)
	# Round the door, and dark behind it.
	for d: float in [-1.0, 1.0]:
		m.box(sill + Vector3(d * (DOOR_SIZE.x * 0.5 + 0.05), DOOR_SIZE.y * 0.5, 0.0), Vector3(0.12, DOOR_SIZE.y + 0.06, 0.13), PAINT, Vector3.ZERO, 0.006)
	m.box(sill + Vector3(0, DOOR_SIZE.y + 0.06, 0.0), Vector3(DOOR_SIZE.x + 0.36, 0.14, 0.15), PAINT, Vector3.ZERO, 0.006)
	m.box(sill + Vector3(0, DOOR_SIZE.y * 0.5, -0.30), Vector3(DOOR_SIZE.x + 0.3, DOOR_SIZE.y, 0.02), Color("1b1714"), Vector3.ZERO, 0.0)
	# The board over it. Whatever it said has worn off, but for the shape at the end.
	m.box(Vector3(-0.72, 1.74, 1.01), Vector3(0.62, 0.40, 0.05), PALE, Vector3(0, 0, 0.05), 0.006)
	m.stuff = ""
	var ink := Color("3d5f66")
	var at := Vector3(-0.72, 1.72, 1.042)
	m.ball(at, Vector3(0.10, 0.065, 0.010), ink, 10, 4)
	for d: float in [-1.0, 1.0]:
		m.stick(at + Vector3(d * 0.08, 0.02, 0), at + Vector3(d * 0.16, 0.10, 0), 0.012, ink, 4)
		m.ball(at + Vector3(d * 0.165, 0.115, 0), Vector3(0.042, 0.050, 0.010), ink, 7, 4)
	# The roof: rows of shingles, and one great round patch of sailcloth and new boards.
	m.stuff = "wood"
	for side: float in [-1.0, 1.0]:
		var slope := Vector2(s.z + 0.22, RIDGE + 0.24)
		var lean := atan2(slope.y, slope.x)
		for row in 5:
			var k := (row + 0.5) / 5.0
			for i in 9:
				var x := (i + 0.5 + 0.5 * float(row % 2)) / 9.0 - 0.5
				if absf(x) > 0.5:
					continue
				var p := foot + Vector3(x * (SIZE.x + 0.36), SIZE.y + RIDGE - k * slope.y + 0.05, side * k * slope.x)
				var c := m.vary(Color("6d7478").lerp(Color("5f7050"), 0.7 * smoothstep(0.4, 1.0, k) * m.rng.randf()), 0.035)
				if Vector2((p.x - foot.x - 0.15), (k - 0.42) * 1.5).length() < 0.62:
					c = m.vary(Color("caa36c"), 0.05)
				m.box(p, Vector3(0.315, 0.045, slope.length() / 5.0 + 0.10), c, Vector3(side * lean * 0.92, 0, m.rng.randf_range(-0.03, 0.03)), 0.008)
	m.tube([foot + Vector3(-s.x - 0.2, SIZE.y + RIDGE + 0.09, 0), foot + Vector3(s.x + 0.2, SIZE.y + RIDGE + 0.09, 0)], [0.07, 0.07], TAR, 6, 1)
	# An oar, a coil and a ring that have been on the wall since.
	m.stick(foot + Vector3(-s.x - 0.10, 0.10, -0.2), foot + Vector3(-s.x - 0.07, 1.9, 0.25), 0.032, PALE, 5)
	m.box(foot + Vector3(-s.x - 0.10, 0.25, -0.17), Vector3(0.04, 0.52, 0.17), PAINT, Vector3(0.24, 0, 0), 0.006)
	m.stuff = ""
	m.xf = Transform3D()


const WINDOW := Vector3(5.70, 1.20, 5.03)  ## The middle of the pane, in the wall beside the door.


## The small window beside it. Nobody can see in, but with a lantern burning inside it can be seen from the beach.
static func window(m: MeshKit, lit: bool) -> void:
	m.stuff = "wood"
	for d: float in [-1.0, 1.0]:
		m.box(Vector3(d * 0.25, 0, 0), Vector3(0.07, 0.57, 0.10), PAINT, Vector3.ZERO, 0.005)
		m.box(Vector3(0, d * 0.25, 0), Vector3(0.57, 0.07, 0.10), PAINT, Vector3.ZERO, 0.005)
	m.box(Vector3(0, 0, -0.01), Vector3(0.03, 0.46, 0.06), PAINT, Vector3.ZERO, 0.003)
	m.stuff = ""
	m.glow = 1.0 if lit else 0.0
	m.box(Vector3(0, 0, 0.02), Vector3(0.46, 0.46, 0.03), Color("ffd98a") if lit else Color("2b2f33"), Vector3.ZERO, 0.0)
	m.glow = 0.0


## The door, from its hinge.
static func door(m: MeshKit) -> void:
	m.stuff = "wood"
	for i in 4:
		m.box(Vector3((i + 0.5) * DOOR_SIZE.x / 4.0, DOOR_SIZE.y * 0.5, 0), Vector3(DOOR_SIZE.x / 4.0 - 0.012, DOOR_SIZE.y - 0.02, 0.06), m.vary(PAINT.lightened(0.06), 0.03), Vector3.ZERO, 0.005)
	for y: float in [0.30, 1.28]:
		m.box(Vector3(DOOR_SIZE.x * 0.5, y, 0.045), Vector3(DOOR_SIZE.x - 0.08, 0.12, 0.04), PAINT.darkened(0.18), Vector3.ZERO, 0.004)
	m.stuff = "brass"
	m.ball(Vector3(DOOR_SIZE.x - 0.13, 0.80, 0.09), 0.055, BRASS, 8, 6)
	m.stuff = ""


## A wooden bucket with a rope handle, standing on its foot, `high` to the rim. Somebody has scratched a crab in it.
static func bucket(m: MeshKit, high: float) -> void:
	m.keep_shape = true
	m.stuff = "wood"
	var s := high
	var staves := func(u: float, v: float, _p: Vector3) -> Color:
		var c := Color("b98a57") if int(u * 12.0) % 2 else Color("a97a4a")
		return c.darkened(0.25 * smoothstep(0.25, 0.0, v))
	m.surf(24, 5, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.40, 0.54, v) * s
		return Vector3(cos(u * TAU) * r, v * s, sin(u * TAU) * r), staves, true, true)
	m.surf(24, 3, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.36, 0.49, v) * s
		return Vector3(cos(u * TAU) * r, (0.08 + 0.92 * v) * s, sin(u * TAU) * r), Color("8d6641"), true, false)
	m.surf(24, 1, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.54, 0.49, v) * s
		return Vector3(cos(u * TAU) * r, s, sin(u * TAU) * r), Color("cfa672"), true, true)
	m.ball(Vector3(0, 0.09 * s, 0), Vector3(0.37, 0.02, 0.37) * s, Color("8d6641"), 16, 4)
	m.stuff = "iron"
	for y: float in [0.24, 0.76]:
		var ring := []
		var thick := []
		for i in 21:
			var r := lerpf(0.40, 0.54, y) * s * 1.01
			ring.append(Vector3(cos(i * TAU / 20.0) * r, y * s, sin(i * TAU / 20.0) * r))
			thick.append(0.024 * s)
		m.tube(ring, thick, IRON, 5, 30)
	m.stuff = "rope"
	m.tube([Vector3(-0.50, 0.92, 0) * s, Vector3(-0.56, 1.10, 0.10) * s, Vector3(-0.30, 1.40, 0.26) * s, Vector3(0.10, 1.46, 0.28) * s, Vector3(0.46, 1.26, 0.18) * s, Vector3(0.50, 0.92, 0) * s], [0.030 * s, 0.030 * s, 0.030 * s, 0.030 * s, 0.030 * s, 0.030 * s], Color("d3b584"), 6, 24)
	m.stuff = ""
	var mark := Color("f6efdc")
	var on := func(x: float, y: float) -> Vector3:
		var r := lerpf(0.40, 0.54, y) + 0.008
		return Vector3(sin(x / r) * r, y, cos(x / r) * r) * s
	var line := func(from: Vector2, to: Vector2) -> void: m.stick(on.call(from.x, from.y), on.call(to.x, to.y), 0.013 * s, mark, 4)
	for i in 8:
		line.call(Vector2(cos(i * TAU / 8.0) * 0.13, 0.49 + 0.085 * sin(i * TAU / 8.0)), Vector2(cos((i + 1) * TAU / 8.0) * 0.13, 0.49 + 0.085 * sin((i + 1) * TAU / 8.0)))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			line.call(Vector2(side * (0.06 + 0.04 * i), 0.42), Vector2(side * (0.10 + 0.065 * i), 0.35))
		line.call(Vector2(side * 0.12, 0.52), Vector2(side * 0.20, 0.62))
		line.call(Vector2(side * 0.20, 0.62), Vector2(side * 0.16, 0.66))
	m.keep_shape = false


# --- Inside, a place of its own -------------------------------------------------------------------------------------

const HALF := 2.5  ## From the middle to a side wall.
const WALLS := 8.0  ## How high those are.
const TOP := 11.2  ## Under the ridge.
const BACK := -2.0
const CHALK := Rect2(-1.8, 0.0, 3.6, 6.6)  ## Where the drawings are on the back wall, in metres.
const HOLE := Vector3(0.0, 8.2, 0.0)
const ROPE := Vector3(-1.72, 8.62, -1.25)  ## Where it goes over its wheel.
const ENTRY := Vector2i(2, -1)
const BY_ROPE := Vector2i(-2, 0)
const BY_BUCKET := Vector2i(1, -1)
const BUCKET := Vector3(1.38, 0, -1.45)
const EXIT := Vector3(2.15, 0.95, -1.0)


static func at(t: Vector2i) -> Vector3:
	return Vector3(maxf(t.x * 0.85, -1.45), 0, t.y * 0.8)


static func can_walk(t: Vector2i) -> bool:
	return absi(t.x) <= 2 and t.y >= -1 and t.y <= 2 and t != Vector2i(-2, -1)


## The boards all round, for their own shader. Red says which part a point is (0 the back, 0.25 the floor, 0.5 the sides
## and the roof, 0.75 the sail, 1 the sky behind it all), and UV is where on that board wall it is, in metres.
static func room() -> ArrayMesh:
	var m := [PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	var sheet := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, part_: float, uv: Array) -> void:
		var k: int = m[0].size()
		for p: Vector3 in [a, b, c, d]:
			m[0].append(p)
			m[1].append(Color(part_, 0, 0))
		for p: Vector2 in uv:
			m[2].append(p)
		m[3].append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var near := 3.4
	sheet.call(Vector3(-9, 2, -9), Vector3(9, 2, -9), Vector3(9, 16, -9), Vector3(-9, 16, -9), 1.0, [Vector2(-9, 2), Vector2(9, 2), Vector2(9, 16), Vector2(-9, 16)])
	# It goes on past the gable, in black, so that the sky is seen through the hole alone.
	sheet.call(Vector3(-9, 0, BACK), Vector3(9, 0, BACK), Vector3(9, 16, BACK), Vector3(-9, 16, BACK), 0.0, [Vector2(-9, 0), Vector2(9, 0), Vector2(9, 16), Vector2(-9, 16)])
	sheet.call(Vector3(-HALF, 0, near), Vector3(HALF, 0, near), Vector3(HALF, 0, BACK), Vector3(-HALF, 0, BACK), 0.25, [Vector2(-HALF, near), Vector2(HALF, near), Vector2(HALF, BACK), Vector2(-HALF, BACK)])
	for s: float in [-1.0, 1.0]:
		var x := s * HALF
		sheet.call(Vector3(x, 0, near), Vector3(x, 0, BACK), Vector3(x, WALLS, BACK), Vector3(x, WALLS, near), 0.5, [Vector2(near, 0), Vector2(BACK, 0), Vector2(BACK, WALLS), Vector2(near, WALLS)])
		sheet.call(Vector3(x * 1.08, WALLS - 0.2, near), Vector3(x * 1.08, WALLS - 0.2, BACK), Vector3(0, TOP, BACK), Vector3(0, TOP, near), 0.5, [Vector2(near, WALLS), Vector2(BACK, WALLS), Vector2(BACK, WALLS + 4.4), Vector2(near, WALLS + 4.4)])
	var across := 22
	var k: int = m[0].size()
	for i in across + 1:
		for j in 7:
			m[0].append(Vector3(lerpf(-1.95, 1.95, i / float(across)), lerpf(6.62, 9.9, j / 6.0), BACK + 0.10))
			m[1].append(Color(0.75, 0, 0))
			m[2].append(Vector2(i / float(across), j / 6.0))
	for i in across:
		for j in 6:
			var q := k + i * 7 + j
			m[3].append_array([q, q + 7, q + 8, q, q + 8, q + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m[0]
	arrays[Mesh.ARRAY_COLOR] = m[1]
	arrays[Mesh.ARRAY_TEX_UV] = m[2]
	arrays[Mesh.ARRAY_INDEX] = m[3]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Beams, the wheel, a ladder with the top rungs gone, and what a ferry leaves lying about.
static func things(m: MeshKit) -> void:
	m.stuff = "wood"
	for y: float in [2.42, 4.75, 7.1]:
		if y < 6.0:  # The top one went with the wall.
			m.box(Vector3(0, y, BACK + 0.09), Vector3(HALF * 2.0, 0.16, 0.14), TAR.lightened(0.10), Vector3.ZERO, 0.012)
		for s: float in [-1.0, 1.0]:
			m.box(Vector3(s * (HALF - 0.06), y, 0.4), Vector3(0.14, 0.16, 4.8), TAR.lightened(0.10), Vector3.ZERO, 0.012)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * (HALF - 0.08), WALLS * 0.5, BACK + 0.10), Vector3(0.18, WALLS, 0.18), TAR.lightened(0.14), Vector3.ZERO, 0.014)
	m.box(Vector3(-1.62, ROPE.y + 0.20, ROPE.z), Vector3(0.34, 0.14, 0.14), TAR.lightened(0.16), Vector3.ZERO, 0.012)
	# Oars along the right.
	for i in 3:
		var x := 1.75 + 0.20 * i
		m.stick(Vector3(x, 0.05, -1.55 + 0.05 * i), Vector3(x + 0.10, 3.0 - 0.12 * i, -1.86), 0.030, PALE.darkened(0.06 * i), 6)
		m.box(Vector3(x + 0.09, 2.75 - 0.12 * i, -1.83), Vector3(0.17, 0.62, 0.035), [PAINT, Color("c9614a"), PAINT][i], Vector3(-0.09, 0, -0.03), 0.006)
	# A crate, and coils of rope on it and beside it.
	m.box(Vector3(-0.72, 0.17, -1.62), Vector3(0.52, 0.34, 0.40), BOARD.lightened(0.10), Vector3(0, 0.12, 0), 0.012)
	m.stuff = "rope"
	for p: Array in [[Vector3(-0.72, 0.37, -1.60), 0.17, 3], [Vector3(-2.12, 0.04, -1.55), 0.24, 4]]:
		for i in p[2]:
			var ring := []
			var thick := []
			for j in 13:
				ring.append(p[0] + Vector3(cos(j * TAU / 12.0) * (p[1] - 0.012 * i), i * 0.055, sin(j * TAU / 12.0) * (p[1] - 0.012 * i)))
				thick.append(0.030)
			m.tube(ring, thick, m.vary(Color("d3b584"), 0.03), 5, 16)
	m.stuff = "iron"
	var rim := []
	var r := []
	for j in 15:
		rim.append(ROPE + Vector3(0.09 + cos(j * TAU / 14.0) * 0.12, 0.02 + sin(j * TAU / 14.0) * 0.12, 0))
		r.append(0.026)
	m.tube(rim, r, IRON, 6, 18)
	m.stick(ROPE + Vector3(0.09, 0.02, -0.06), ROPE + Vector3(0.09, 0.02, 0.06), 0.05, IRON.darkened(0.1), 7)
	m.tube([Vector3(-2.40, 1.02, -0.62), Vector3(-2.30, 1.0, -0.62), Vector3(-2.28, 1.0, -0.72)], [0.03, 0.03, 0.02], IRON, 6, 5)  # A cleat.
	# A swallows' nest on the middle beam.
	m.stuff = "clay"
	m.surf(14, 4, func(u: float, v: float) -> Vector3:
		var out := [0.05, 0.15, 0.205, 0.19, 0.13][roundi(v * 4.0)] as float
		return NEST + Vector3(cos(u * TAU) * out, [0.0, 0.02, 0.09, 0.145, 0.10][roundi(v * 4.0)], sin(u * TAU) * out * 0.8), Color("9a7a58"), true, true)
	m.stuff = ""


const NEST := Vector3(1.55, 4.83, -1.82)


## One young swallow, from the edge of the nest up. Its beak is towards +Z.
static func chick(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "feather"
	m.ball(Vector3(0, 0.0, 0), Vector3(0.075, 0.09, 0.075), Color("e9d8bd"), 9, 6)
	m.ball(Vector3(0, 0.085, 0.005), Vector3(0.066, 0.062, 0.066), Color("33476b"), 9, 6)
	m.ball(Vector3(0, 0.068, 0.038), Vector3(0.045, 0.038, 0.034), Color("b9623c"), 8, 5)
	m.stuff = ""
	m.ball(Vector3(0, 0.078, 0.074), Vector3(0.034, 0.013, 0.020), Color("f0c457"), 7, 4)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.040, 0.100, 0.050), 0.011, Color("14161c"), 6, 4)
	m.keep_shape = false


## The lantern, hanging from 0. Its flame is apart from it.
static func lantern(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "brass"
	m.tube([Vector3(0, -0.02, 0), Vector3(-0.10, -0.10, 0), Vector3(-0.13, -0.20, 0)], [0.012, 0.012, 0.012], BRASS, 5, 6)
	m.tube([Vector3(0, -0.02, 0), Vector3(0.10, -0.10, 0), Vector3(0.13, -0.20, 0)], [0.012, 0.012, 0.012], BRASS, 5, 6)
	m.tube([Vector3(0, -0.10, 0), Vector3(0, -0.16, 0), Vector3(0, -0.24, 0)], [0.04, 0.09, 0.16], BRASS, 12, 3)
	m.tube([Vector3(0, -0.56, 0), Vector3(0, -0.62, 0)], [0.155, 0.17], BRASS.darkened(0.08), 12, 1)
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		m.stick(Vector3(cos(a) * 0.14, -0.23, sin(a) * 0.14), Vector3(cos(a) * 0.14, -0.57, sin(a) * 0.14), 0.013, BRASS, 5)
	m.stuff = ""
	m.keep_shape = false

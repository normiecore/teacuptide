extends RefCounted
## Inside the hill: a hall with a stove, a bedroom, a pantry and two rooms further on. Somebody small and busy has dug it
## all by hand. Everything indoors is one mesh and the hill seen from outside another, and only one of them is drawn at
## a time: see world/burrows.gd.

const Kit := preload("res://look/models/burrow_models.gd")
const SEATS := {"burrows": []}  ## For animals: see grass_shoulder.gd. Whoever comes in here lives here.
const FLOOR := 1.65
const TOP := 4.1
const STOVE := Vector3(-0.5, FLOOR, -15.36)
const WAY_IN := Vector3(-5.0, 2.35, -7.98)
const ROUND := 1.20  ## The way in, from its middle to its frame.
const LAND := Color("b9b06a")  ## The hills behind.
const UP := 0.86  ## How high that middle is.


static func dress(shore: Shore, _n: Nature) -> void:
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			if Shore.LAYOUTS.burrows[y][x] == "c":
				shore.block(Vector2i(x, y) + shore._origin)
	var rooms := Node3D.new()
	rooms.name = "rooms"
	shore.add_child(rooms)
	shore.extras.rooms = rooms
	var walls := MeshKit.new(311)
	_walls(walls, shore)
	_edge(walls, shore)
	await Cover.breath()
	var m := MeshKit.new(312)
	_hall(m)
	shore.tells("coat", _at(1.56, -15.46) + Vector3(0, 0.8, 0), 0.9, 26.0)
	_bedroom(m)
	await Cover.breath()
	_pantry(m)
	_last_room(m)
	_far_room(m)
	await Cover.breath()
	var node := shore._look.put(walls, rooms)  # Low rolls and pebbles: nobody would miss their shadow.
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.lighten_shadow(shore._look.put(m, rooms))
	var coat := MeshKit.new(318)  # By itself, because it can be tried on.
	Kit.coat(coat, _at(1.56, -15.46) + Vector3(0, 1.72, 0))
	shore.extras.coat = shore._look.put(coat, rooms)
	Look.lighten_shadow(shore.extras.coat)
	_door(shore, rooms)
	_digs(shore, rooms)
	await Cover.breath()
	_hill(shore)
	for f: Array in [[STOVE, 0.55], [Vector3(-1.5, FLOOR, -13.5), 0.75], [Vector3(-6.55, FLOOR, -15.05), 0.95], [Vector3(-3.0, FLOOR, -22.55), 1.1], [Vector3(6.5, FLOOR, -15.2), 0.8], [Vector3(6.6, FLOOR, -21.0), 0.95]]:
		shore.shade(Transform3D(Basis.IDENTITY, f[0]), Vector2.ONE * f[1], 0.6)
	shore.extras.lights_in = [Vector4(-0.5, 2.2, -14.9, 0.75), Vector4(-2.2, 3.5, -13.2, 0.55), Vector4(-5.6, 2.4, -15.3, 0.5), Vector4(3.4, 3.4, -22.3, 0.6), Vector4(5.4, 3.3, -15.3, 0.5)]
	shore.extras.lights_out = [Vector4(WAY_IN.x + 1.72, 3.6, -7.4, 0.6), Vector4(WAY_IN.x, 3.0, -8.8, 0.5)]
	Burrows.open_door(shore, false)
	Burrows.cover(shore, true)


# --- Walls --------------------------------------------------------------------------------------------------------------


## The line where the walls stand, as the ground was cut, from one side of the way in round to the other.
static func outline() -> PackedVector2Array:
	var per := Ground.PER_TILE
	var size := Shore.SIZE * per
	var open := BitMap.new()
	open.create(Vector2i(size, size))
	for j in size - 4:  # Not the front, where the whole width is open.
		for i in size:
			open.set_bit(i, j, Ground.height("burrows", (i + 0.5) / per - 8.0, (j + 0.5) / per - 24.0) < 2.9)
	var best := PackedVector2Array()
	for shape: PackedVector2Array in open.opaque_to_polygons(Rect2i(0, 0, size, size), 0.8):
		if shape.size() > best.size():
			best = shape
	var line := PackedVector2Array()
	for p in best:
		line.append(p / per - Vector2(8.0, 24.0))
	if not Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	# Even steps, then rounded off.
	var even := PackedVector2Array()
	var left := 0.0
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var far := a.distance_to(b)
		while left < far:
			even.append(a.lerp(b, left / far))
			left += 0.22
		left -= far
	for go in 2:
		var was := even.duplicate()
		for i in even.size():
			even[i] = (was[i - 1] + was[i] * 2.0 + was[(i + 1) % was.size()]) * 0.25
	# Begin at the way in.
	var first := 0
	for i in even.size():
		if even[i].y > -8.62 and even[(i + 1) % even.size()].y <= -8.62:
			first = i + 1
	var out := PackedVector2Array()
	for k in even.size():
		var p := even[(first + k) % even.size()]
		if p.y <= -8.62:
			out.append(p)
	return out


static func _walls(m: MeshKit, _shore: Shore) -> void:
	var line := outline()
	var out := PackedVector2Array()
	var inside := 0.0
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		out.append(Vector2(way.y, -way.x))
	for i in line.size():  # Whichever side is the earth.
		var q := line[i] + out[i] * 0.3
		inside += signf(Ground.height("burrows", q.x, q.y) - 2.9)
	if inside < 0.0:
		for i in out.size():
			out[i] = -out[i]
	Kit.lips(m, line, out, FLOOR, TOP)
	for i in range(3, line.size() - 3):
		if m.rng.randf() < 0.34:
			var what := m.rng.randi() % 6
			var high := m.rng.randf_range(3.55, 3.85) if what % 3 == 0 else m.rng.randf_range(3.32, 3.78) if what % 2 else m.rng.randf_range(1.95, 2.3)
			Kit.in_wall(m, Vector3(line[i].x, high, line[i].y), Vector3(out[i].x, 0, out[i].y), what)
	for go in 60:
		var p := Vector2(m.rng.randf_range(-7.0, 7.0), m.rng.randf_range(-22.8, -8.8))
		var clear := true
		for q in line:
			clear = clear and p.distance_to(q) > 0.95
		if clear and Ground.height("burrows", p.x, p.y) > 2.9:
			Kit.crumbs(m, Vector3(p.x, TOP, p.y))


## Where the turf has been left all round, for whoever looks in from above, and the slope in front of the way in.
static func _edge(m: MeshKit, shore: Shore) -> void:
	var path := []
	for i in 25:
		path.append([Vector2(-8.05, -8.0 - i * 0.67), Vector2(1, 0)])
	for i in 25:
		path.append([Vector2(-8.05 + i * 0.671, -24.08), Vector2(0, 1)])
	for i in 25:
		path.append([Vector2(8.05, -24.08 + i * 0.67), Vector2(-1, 0)])
	path[24][1] = Vector2(1, 1)
	path[25][1] = Vector2(1, 1)
	path[49][1] = Vector2(-1, 1)
	path[50][1] = Vector2(-1, 1)
	m.glow = Kit.MATT
	m.stuff = "grass"
	var n := path.size() - 1
	m.surf(n, 4, func(u: float, v: float) -> Vector3:
		var i := roundi(u * n)
		var k := roundi(v * 4.0)
		var deep := 0.52 + 0.14 * sin(i * 0.9) + 0.09 * sin(i * 2.1 + 1.0)
		var p: Vector2 = path[i][0] + path[i][1] * [-0.35, 0.0, 0.72, 0.95, 1.0][k] * (deep if k > 0 else 1.0)
		var land := shore.floor_at(path[i][0].x - path[i][1].x * 0.35, path[i][0].y - path[i][1].y * 0.35)
		return Vector3(p.x, [land - 0.03, maxf(land, TOP) + 0.05, TOP + 0.15, TOP + 0.10, TOP - 0.05][k], p.y),
		func(u: float, v: float, _q: Vector3) -> Color:
			return Kit.TURF.lerp(Kit.TURF_DARK, 0.35 + 0.25 * sin(u * 31.0)) if v < 0.8 else Kit.DAMP, false, false)
	# In front: turf going down to the path, for the lower edge of the picture.
	m.surf(28, 5, func(u: float, v: float) -> Vector3:
		var x := WAY_IN.x + (u - 0.5) * 34.0
		var bank := smoothstep(1.4, 3.4, absf(x - WAY_IN.x)) * (1.0 - v)
		return Vector3(x, WAY_IN.y - 0.03 - 1.6 * v + 1.5 * bank, -8.20 + v * 7.2),
		func(u: float, _v: float, q: Vector3) -> Color: return Color("cfa676").lerp(Kit.TURF.lerp(Kit.TURF_DARK, 0.3 + 0.2 * sin(u * 40.0)), smoothstep(0.8, 1.6, absf(q.x - WAY_IN.x))), false, false)
	m.glow = 0.0
	m.stuff = ""
	for i in range(1, n, 1):
		for k in 2:
			var p: Vector2 = path[i][0] + path[i][1] * m.rng.randf_range(0.1, 0.42) + Vector2(path[i][1].y, path[i][1].x) * m.rng.randf_range(-0.3, 0.3)
			m.tuft(Vector3(p.x, TOP + 0.09, p.y), 5, m.rng.randf_range(0.20, 0.38), Kit.TURF_DARK, Color("ead592"), 0.022, 0.7)


# --- Rooms --------------------------------------------------------------------------------------------------------------


static func _at(x: float, z: float) -> Vector3:
	return Vector3(x, FLOOR, z)


static func _hall(m: MeshKit) -> void:
	Kit.rug(m, _at(-0.95, -13.45), Vector2(1.75, 1.15), [HomeKit.GOLD, HomeKit.CORAL, HomeKit.CREAM, HomeKit.SEA, HomeKit.CREAM, HomeKit.CORAL.darkened(0.12), HomeKit.PLUM])
	Kit.table(m, _at(-1.5, -13.5), 0.56, 0.38)
	Kit.stove(m, STOVE, 2.62)
	Kit.firewood(m, _at(-1.50, -15.55))
	Kit.roots(m, _at(1.5, -15.78), TOP - FLOOR)
	Kit.props(m, _at(-0.98, -11.02), _at(0.98, -11.02), 2.0)
	Kit.props(m, _at(-3.02, -16.05), _at(-1.98, -16.05), 2.0)
	Kit.props(m, _at(-3.12, -15.02), _at(-3.12, -13.98), 2.0)
	_bracket(m, _at(-3.18, -12.7), Vector3(1, 0, 0.1), 0.55)
	Kit.lantern(m, _at(-0.0, -11.02) + Vector3(0, 2.0, 0))


## A bent root out of the wall at `foot`, high up, with a lantern on its end.
static func _bracket(m: MeshKit, foot: Vector3, way: Vector3, far: float) -> void:
	var from := foot + Vector3(0, 2.18, 0)
	m.tube([from - way * 0.15, from + way * far * 0.5 + Vector3(0, 0.12, 0), from + way * far + Vector3(0, 0.04, 0)], [0.05, 0.036, 0.022], Kit.ROOT, 6, 6)
	Kit.lantern(m, from + way * far)


static func _bedroom(m: MeshKit) -> void:
	Kit.bed(m, _at(-6.55, -15.02), 0.80)
	Kit.rug(m, _at(-5.35, -14.55), Vector2(0.50, 0.36), [HomeKit.CREAM, HomeKit.SEA, HomeKit.CREAM, HomeKit.SEA.darkened(0.15)])
	Kit.stump(m, _at(-4.5, -13.5))


static func _pantry(m: MeshKit) -> void:
	Kit.shelves(m, _at(-3.0, -22.72), 1.86)
	Kit.basket(m, _at(-0.42, -20.45), 0.36)
	Kit.basket(m, _at(-0.38, -19.62), 0.30, 5)
	# A crock with a lid, and a stool to reach the top shelf.
	HomeKit.turned(m, _at(-4.6, -21.62), [[0.0, 0.0], [0.0, 0.22], [0.10, 0.27], [0.42, 0.29], [0.56, 0.22], [0.60, 0.25], [0.64, 0.24], [0.70, 0.05], [0.76, 0.05], [0.77, 0.0]], func(_u: float, v: float, _p: Vector3) -> Color: return HomeKit.CREAM if v < 0.35 else Kit.PAINT, 16)
	Kit.props(m, _at(-3.0, -17.98), _at(-1.98, -17.98), 2.0)
	m.tube([_at(-1.55, -23.02) + Vector3(0, 2.05, 0), _at(-1.0, -22.86) + Vector3(0, 2.10, 0), _at(-0.45, -22.72) + Vector3(0, 2.05, 0)], [0.03, 0.03, 0.03], Kit.ROOT, 6, 5)
	for i in 3:
		Kit.bunch(m, _at(-1.4 + 0.36 * i, -22.97 + 0.10 * i) + Vector3(0, 2.07, 0), [Color("d9a0c0"), Color("e9c95c"), Color("c9d08a")][i])


static func _last_room(m: MeshKit) -> void:
	Kit.heap(m, _at(6.42, -15.05), 0.62)
	Kit.ledge(m, _at(5.72, -15.86) + Vector3(0, 0.98, 0), 1.05)
	_bracket(m, _at(4.95, -16.02) + Vector3(0, 0.02, 0), Vector3(0.35, 0, 1), 0.36)
	# A box on its side, and what fell out of it.
	m.box(_at(4.42, -13.55) + Vector3(0, 0.20, 0), Vector3(0.52, 0.40, 0.42), Color("9a8468"), Vector3(0, 0.5, 0.0), 0.02)
	m.stuff = "cloth"
	m.ball(_at(4.42, -13.55) + Vector3(0.03, 0.43, 0), Vector3(0.24, 0.07, 0.17), HomeKit.PLUM, 9, 5, 0.15)
	m.stuff = ""


static func _far_room(m: MeshKit) -> void:
	Kit.far_door(m, _at(4.5, -22.99))
	Kit.mound(m, _at(6.62, -21.0), Vector3(0.68, 0.80, 0.92))
	Kit.spade(m, _at(6.30, -21.35) + Vector3(0, 0.55, 0), _at(6.12, -21.55) + Vector3(0, 1.62, 0))
	# Tools stood against the wall at the left.
	Kit.pick(m, _at(2.72, -21.50), _at(2.44, -21.74) + Vector3(0, 1.22, 0))
	Kit.spade(m, _at(2.36, -21.20), _at(2.28, -21.72) + Vector3(0, 1.18, 0))
	Kit.barrow(m, _at(2.62, -19.55), 0.5)
	Kit.props(m, _at(3.98, -18.02), _at(5.02, -18.02), 2.0)
	_bracket(m, _at(3.22, -22.72), Vector3(0.3, 0, 1), 0.36)


# --- The inner door -----------------------------------------------------------------------------------------------------


static func _door(shore: Shore, rooms: Node3D) -> void:
	var up := Burrows.HOLE.y + 0.03
	var m := MeshKit.new(313)
	Kit.pierced(m, Burrows.FRAME, Burrows.ALONG, 0.70, TOP - FLOOR, Burrows.HOLE + Vector2(0.03, 0.03), up, Burrows.SQUARE)
	for side: float in [-0.04, 0.04]:
		Kit.ring(m, Burrows.FRAME + Vector3(0, up, 0) + Vector3(Burrows.ALONG.z, 0, -Burrows.ALONG.x) * side, Burrows.ALONG, Burrows.HOLE + Vector2(0.03, 0.03), 0.045, Kit.TIMBER.lightened(0.10), 28, Burrows.SQUARE)
	Look.lighten_shadow(shore._look.put(m, rooms))
	var d := MeshKit.new(314)
	var half := Burrows.HOLE - Vector2(0.03, 0.03)
	Kit.leaf(d, half, up, Kit.PAINT, Burrows.SQUARE)
	var door := shore._look.put(d, rooms, Burrows.FRAME - Burrows.ALONG * half.x)
	Look.lighten_shadow(door)
	shore.extras.door = door


## What the player can help with: at each of these a heap of earth against the wall, and the hole that is there afterwards.
static func _digs(shore: Shore, rooms: Node3D) -> void:
	shore.extras.digs = []
	for id: String in Burrows.DIGS:
		var foot := shore.at(shore.spot(id)) + Vector3(0, 0, -0.42)
		var heap := MeshKit.new(316)
		Kit.mound(heap, foot + Vector3(0, 0, 0.12), Vector3(0.46, 0.62, 0.34))
		var hole := MeshKit.new(317)
		var round := Vector2(0.36, 0.38)
		hole.tube([foot + Vector3(0, 0.40, 0.045), foot + Vector3(0, 0.40, 0.055)], [round.x, round.x], Color("2a1a12"), 20, 1)
		Kit.ring(hole, foot + Vector3(0, 0.40, 0.07), Vector3.RIGHT, round, 0.05)
		Kit.lantern(hole, foot + Vector3(0.56, 1.02, 0.10))
		var nodes := [shore._look.put(heap, rooms), shore._look.put(hole, rooms)]
		for node: Node3D in nodes:
			Look.lighten_shadow(node)
			node.visible = false
		shore.extras.digs.append(nodes)


# --- The hill -----------------------------------------------------------------------------------------------------------


## The turf over it all: one sheet that comes up out of the ground in front, rounds over, and lies down into the land
## at the back and the sides.
static func _hill(shore: Shore) -> void:
	var m := MeshKit.new(315)
	var side := 8.35
	var back := -24.4
	var left := 12  # Columns of the sheet on that side of the door.
	var nu := 38
	var front := 7
	var nv := front + 16
	var middle := Vector2(WAY_IN.x, WAY_IN.y + UP)
	var place := func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * side
		var k := v * nv
		var near := clampf((side - absf(x)) / 1.6, 0.0, 1.0)
		near = near * near * (3.0 - 2.0 * near)
		var t := minf(k / front, 1.0) * PI / 2.0
		var z := WAY_IN.z + 0.06 - 1.55 * (1.0 - cos(t))
		if k > front:
			z = lerpf(z, back, (k - front) / (nv - front))
		var land := shore.floor_at(x, z) if absf(x) > 8.0 or z < -24.0 else 0.0
		var rim := shore.floor_at(signf(x) * (side + 0.05), z)
		var deep := clampf((z - back) / 3.0, 0.0, 1.0)
		var swell := (0.42 + 0.95 * (deep * deep * (3.0 - 2.0 * deep)) * near * exp(-pow((x + 2.4) / 6.4, 2.0))) * near + 0.05 * sin(x * 1.1 + z * 0.7) * near
		var foot := shore.floor_at(clampf(x, -7.9, 7.9), -7.7) - 0.08
		var y := foot + (TOP + swell - foot) * sin(t) if k < front else TOP + swell * lerpf(0.0, 1.0, clampf((z - back) / 0.9, 0.0, 1.0))
		y = lerpf(rim - 0.04, y, near)
		if z < back + 0.02:
			y = land - 0.05
		return Vector3(x, y, z)
	# A sheet with a hole for the way in, whose edge lies under the brow.
	m.glow = Kit.MATT
	m.stuff = "grass"
	var base := m.points.size()
	var hole := ROUND + 0.30
	var gone := {}
	var grid := []
	for j in nv + 1:
		for i in nu + 1:
			# Closer together towards the middle, where the door is.
			var w := float(i - left) / (left if i < left else nu - left)
			var x := WAY_IN.x + (0.62 * w + 0.38 * w * w * w) * (side + WAY_IN.x * (1.0 if i < left else -1.0))
			grid.append(place.call(0.5 + 0.5 * x / side, float(j) / nv))
	var row := nu + 1
	for k in grid.size():
		var off := Vector2(grid[k].x, grid[k].y) - middle
		if off.length() < hole and grid[k].z > -10.4:
			gone[k] = true
	for k: int in gone:
		var off := Vector2(grid[k].x, grid[k].y) - middle
		var edge: Vector2 = middle + (off.normalized() * (hole - 0.02) if off.y > 0.0 else Vector2(sqrt(hole * hole - off.y * off.y) * (1.0 if off.x >= 0.0 else -1.0), off.y))
		var full := true
		for other: int in [k - 1, k + 1, k - row, k + row, k - row - 1, k - row + 1, k + row - 1, k + row + 1]:
			full = full and (other < 0 or gone.has(other))
		if not full:
			grid[k] = Vector3(edge.x, edge.y, grid[k].z)
	var normals := PackedVector3Array()
	normals.resize(grid.size())
	var tris := PackedInt32Array()
	for j in nv:
		for i in nu:
			var a := j * row + i
			if gone.has(a) and gone.has(a + 1) and gone.has(a + row) and gone.has(a + row + 1):
				continue
			for t: Vector3i in [Vector3i(a, a + 1, a + row), Vector3i(a + 1, a + row + 1, a + row)]:
				var cross: Vector3 = (grid[t.y] - grid[t.x]).cross(grid[t.z] - grid[t.x])
				for each: int in [t.x, t.y, t.z]:
					normals[each] += cross
				tris.append_array([base + t.x, base + t.z, base + t.y])
	for k in grid.size():
		var q: Vector3 = grid[k]
		var n := normals[k].normalized()
		var tone := 0.55 + 0.75 * sin(q.x * 0.9 + 1.0) * cos(q.z * 0.8) + 0.25 * sin(q.x * 2.3 + q.z * 1.7)
		var c := Kit.TURF.lerp(Kit.TURF_DARK, clampf(0.15 + 0.55 * tone, 0.0, 1.0)).lightened(0.10 * smoothstep(4.3, 5.3, q.y))
		var rim := minf(side - absf(q.x), q.z - back) + 0.7 * sin(q.x * 1.7 + 1.0) * sin(q.z * 1.3)
		c = c.lerp(LAND, (1.0 - smoothstep(0.1, 2.6, rim)) * smoothstep(-9.0, -12.0, q.z))
		m._point(q, n if n != Vector3.ZERO else Vector3.UP, c, 0.0)
	m.indices.append_array(tris)
	m.by_hand(base, "grass")
	for k in range(base, m.points.size()):
		m.uvs[k] = Vector2(m.points[k].x, m.points[k].z + m.points[k].y) / 1.2
	m.glow = 0.0
	m.stuff = ""
	Kit.front(m, WAY_IN, ROUND, UP)
	# A lantern on a crook beside the door, and earth that is waiting to be taken away.
	var crook := WAY_IN + Vector3(1.62, 0, 0.18)
	m.tube([crook - Vector3(0, 0.1, 0), crook + Vector3(0, 1.1, 0), crook + Vector3(0.02, 1.62, 0.02), crook + Vector3(0.16, 1.80, 0.06), crook + Vector3(0.32, 1.66, 0.10)], [0.040, 0.034, 0.028, 0.022, 0.018], Kit.ROOT, 7, 14)
	Kit.lantern(m, crook + Vector3(0.32, 1.66, 0.10))
	Kit.mound(m, Vector3(WAY_IN.x + 2.95, shore.floor_at(WAY_IN.x + 2.95, -7.6) + 0.1, WAY_IN.z + 0.42), Vector3(0.52, 0.48, 0.36))
	Kit.chimney(m, Vector3(STOVE.x, _on_top(grid, STOVE.x, STOVE.z - 0.12), STOVE.z - 0.12), 0.72)
	# Grass standing in drifts, thicker where the hill rounds over.
	var rng := m.rng
	for i in 210:
		var q: Vector3 = grid[(1 + rng.randi() % (nv - 2)) * row + 1 + rng.randi() % (nu - 2)] + Vector3(rng.randf_range(-0.2, 0.2), 0, 0)
		if q.y < 2.6 or absf(q.x - WAY_IN.x) < 1.75 and q.z > -9.0 or Vector2(q.x - STOVE.x, q.z - STOVE.z).length() < 0.4 or sin(q.x * 0.9 + 0.5) * cos(q.z * 0.75) < -0.35:
			continue
		m.tuft(q - Vector3(0, 0.05, 0), 5, rng.randf_range(0.26, 0.55), Kit.TURF_DARK, Color("efdc9c"), 0.026, 0.75)
	for i in 90:  # And all along where it meets the land.
		var q := Vector3(-side if i % 3 == 0 else side, 0, back + rng.randf() * 13.5) if i % 3 < 2 else Vector3(rng.randf_range(-side, side), 0, back)
		q += Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
		var out := shore.floor_at(q.x + (0.5 * signf(q.x) if i % 3 < 2 else 0.0), q.z - (0.5 if i % 3 == 2 else 0.0))
		m.tuft(Vector3(q.x, out - 0.04, q.z), 6, rng.randf_range(0.22, 0.50), Kit.TURF_DARK, Color("e2d592"), 0.026, 0.8)
	var node := shore._look.put(m, shore)
	node.name = "turf"
	Look.lighten_shadow(node)
	shore.extras.turf = node
	shore.looks_over(node)
	# Behind, it goes down into the land in a long slope, which is seen from the kite. It is a piece of its own, so that the hill keeps its shape.
	var slope := func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * (side + 2.2 * v)
		var near := smoothstep(0.0, 2.2, side - absf(x))
		var z := back + 0.25 - v * (5.6 + 1.5 * sin(x * 0.55 + 1.0))
		var foot := shore.floor_at(x, z)
		return Vector3(x, lerpf(maxf(lerpf(foot, TOP, near), foot), foot - 0.06, smoothstep(0.0, 1.0, v)), z)
	var behind := MeshKit.new(316)
	behind.glow = Kit.MATT
	behind.stuff = "grass"
	behind.surf(16, 7, slope, func(u: float, v: float, q: Vector3) -> Color:
		return LAND.lerp(Color("b59a4c"), smoothstep(0.1, 0.9, maxf(v, absf(u * 2.0 - 1.0) - 0.15) + 0.15 * sin(q.x * 1.7) * sin(q.z * 1.3))), false, true)
	shore.looks_over(shore._look.put(behind, shore))


static func _on_top(grid: Array, x: float, z: float) -> float:
	var best := INF
	var y := TOP
	for q: Vector3 in grid:
		var off := Vector2(q.x - x, q.z - z).length()
		if off < best:
			best = off
			y = q.y
	return y

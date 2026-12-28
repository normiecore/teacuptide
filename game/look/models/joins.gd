class_name Joins
extends RefCounted
## Fences, walls, hedges and paths that run on into their neighbours. A piece with one of its own kind on any side is not
## drawn as itself but as an end, a straight run, a corner, a tee or a cross: "fence~corner". Everything with "~" in its
## name is drawn here or by its set. Which one it is, and which way round, comes from its neighbours alone. A piece on its
## own looks as it always did, and keeps the turn it was given.
## A gate has one shape, but it lines itself up with whatever stands on its two sides.

const ALONG: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]  ## North, and on round.
const FENCES := ["fence", "low_wall", "picket_fence", "hedge"]
const KINDS := ["fence", "low_wall", "picket_fence", "hedge", "path", "channel_driftwood", "channel_clay", "channel_copper"]
const SHAPES := {"alone": [], "end": [1], "straight": [1, 3], "corner": [0, 1], "tee": [3, 0, 1], "cross": [0, 1, 2, 3]}  ## The sides each reaches, before it is turned. +z is kept free, to sit on.
const N := Vector3(0, 0, -1)
const E := Vector3(1, 0, 0)
const S := Vector3(0, 0, 1)
const W := Vector3(-1, 0, 0)
const WAYS := [N, E, S, W]

const WALL := Color("b8b2a6")
const PALE := Color("d8cbb0")
const ROPE := Color("e2cfa4")
const WHITE := Color("f4ede0")
const LEAF := Color("5c8a49")

var _wet := {}  ## The channels that have water in them, by tile.
var _springs := {}  ## Where water comes from, by tile: [terrace, what it is]. A channel runs up to it.
var _at := {}  ## Tile to [id, uid, turn, terrace], for everything that joins.


## Looks at a home afresh. `out` are things in the hand, which nothing joins.
func read(sim: Sim, out: Dictionary) -> void:
	_at.clear()
	_springs.clear()
	_wet = Workshop.running(sim)
	for item: Dictionary in sim.state.home.items:
		if (item.id in KINDS or item.id == "gate") and not out.has(int(item.uid)):
			var tile := Sim.tile_of(item)
			_at[_spot(item)] = [_kind(item.id), int(item.uid), int(item.turn), sim.terrace_of(tile)]
		elif item.id in Workshop.SOURCES or item.id == Groundwork.WATER:
			if out.has(int(item.uid)):
				continue
			for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
				_springs[cell] = [sim.terrace_of(cell), item.id]


static func joins(id: String) -> bool:
	return id in KINDS or id == "gate"


## What it joins with: channels of any material run into each other.
static func _kind(id: String) -> String:
	return "channel" if Workshop.is_channel(id) else id


## A path or a channel may run under a fence, so those are counted apart.
func _spot(item: Dictionary) -> Vector2i:
	return Sim.tile_of(item) + (Vector2i(1000, 0) if _kind(item.id) in ["path", "channel"] else Vector2i.ZERO)


## The sides of a piece that something joins, as numbers into ALONG.
func _sides(item: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var spot := _spot(item)
	if not _at.has(spot) or _at[spot][1] != int(item.uid):
		return out
	for i in 4:
		var next: Array = _at.get(spot + ALONG[i], [])
		if _at[spot][0] == "channel" and _springs.get(Sim.tile_of(item) + ALONG[i], [""])[0] == _at[spot][3]:
			out.append(i)
		elif not next.is_empty() and next[3] == _at[spot][3] and (next[0] == _at[spot][0] or next[0] == "gate" and _gate_turn(spot + ALONG[i]) % 2 == (i + 1) % 2):
			out.append(i)
	return out


## Whether it is a channel that lies where a pond is now. The water is over it, so none of it is drawn.
func is_sunk(item: Dictionary) -> bool:
	return Workshop.is_channel(item.id) and _springs.has(Sim.tile_of(item))


const MOUTHS := {"small_pond": 0.30, Groundwork.WATER: 0.16, "rain_barrel": 0.18}  ## How far a channel goes on over the edge of these, in metres.


## Where a channel opens into water: {side, as a number into ALONG: how far}.
func mouths(item: Dictionary) -> Dictionary:
	var out := {}
	if Workshop.is_channel(item.id) and not is_sunk(item):
		for i in _sides(item):
			var spring: Array = _springs.get(Sim.tile_of(item) + ALONG[i], ["", ""])
			if MOUTHS.has(spring[1]):
				out[i] = MOUTHS[spring[1]]
	return out


## Which way a gate stands: in line with what is on either side of it.
func _gate_turn(spot: Vector2i) -> int:
	var gate: Array = _at[spot]
	var beside := [0, 0]
	for i in 4:
		var next: Array = _at.get(spot + ALONG[i], [])
		if not next.is_empty() and next[3] == gate[3]:
			beside[(i + 1) % 2] += 1
	if beside[0] == beside[1] or gate[2] % 2 == int(beside[1] > beside[0]):
		return gate[2]
	return (gate[2] + 1) % 4


## [what to draw, how many quarters it is turned].
func shape_of(item: Dictionary) -> Array:
	var out := _shape_of(item)
	if Workshop.is_channel(item.id) and _wet.has(Sim.tile_of(item)) and _at.get(_spot(item), [0, -1])[1] == int(item.uid):
		return [out[0] + ("" if "~" in out[0] else "~alone") + "~wet", out[1]]
	return out


func _shape_of(item: Dictionary) -> Array:
	var turn := int(item.get("turn", 0))
	if item.id == "gate":
		return [item.id, _gate_turn(_spot(item)) if _at.get(_spot(item), [0, -1])[1] == int(item.uid) else turn]
	if item.id not in KINDS:
		return [item.id, turn]
	var on := _sides(item)
	var spot := _spot(item)
	match on.size():
		0: return [item.id, turn]
		1: return [item.id + "~end", posmod(on[0] - 1, 4)]
		3: return [item.id + "~tee", posmod(6 - on[0] - on[1] - on[2] - 2, 4)]
		4: return [item.id + "~cross", posmod(hash(spot), 4)]
	if on[1] - on[0] == 2:
		var way := 1 - on[0]  # 0 along x, 1 along z.
		# A wall is sat on from the side it was turned to. The rest are turned about here and there, so that a run isn't stamped.
		return [item.id + "~straight", turn if turn % 2 == way else way + 2 * (posmod(hash(spot), 2) if item.id != "low_wall" else 0)]
	return [item.id + "~corner", 3 if on == ([0, 3] as Array[int]) else on[0]]


## The dark patches under a piece that has joined others. `at` is where it stands, turned as it is drawn.
static func shade(contact: Contact, at: Transform3D, drawn: String) -> void:
	var kind := drawn.get_slice("~", 0)
	var u: Array = Contact.UNDER.get(kind, [0.60, 0.34, 0.78])
	var sides: Array = SHAPES[drawn.get_slice("~", 1)]
	if kind == "path" or Workshop.is_channel(kind):
		contact.add(at, Vector2(u[0], u[1]), u[2])
		return
	if 1 in sides and 3 in sides:
		contact.add(at, Vector2(0.66, u[1]), u[2])
	for i: int in sides:
		if not (1 in sides and 3 in sides) or i in [0, 2]:
			var middle: Vector3 = WAYS[i] * (0.20 if sides.size() > 1 else 0.04)
			contact.add(at.translated_local(middle), Vector2(u[1], 0.46) if i in [0, 2] else Vector2(0.46 if sides.size() > 1 else 0.58, u[1]), u[2])


# --- Drawing ------------------------------------------------------------------------------------------------------------


static func drawing(drawn: String) -> Callable:
	var kind := drawn.get_slice("~", 0)
	if Workshop.is_channel(kind):
		return FurnitureModels.SETS.workshop.channel.bind(kind.trim_prefix("channel_"), drawn.get_slice("~", 1), drawn.ends_with("~wet"))
	if kind in KINDS:
		return Callable(Joins, "_draw_" + kind).bind(drawn.get_slice("~", 1))
	return Callable(FurnitureModels.script_for(kind), "_" + drawn.replace("~", "_"))


## For tools/improve_meshes.py.
static func make_all() -> void:
	for kind: String in KINDS:
		for shape: String in SHAPES:
			if Workshop.is_channel(kind):
				ObjectModels.get_mesh(kind + "~" + shape + "~wet")
			if shape != "alone":
				ObjectModels.get_mesh(kind + "~" + shape)
		if Workshop.is_channel(kind):
			ObjectModels.get_mesh(kind + "~mouth")
			ObjectModels.get_mesh(kind + "~mouth~wet")


static func _ways(shape: String) -> Array:
	return SHAPES[shape].map(func(i: int) -> Vector3: return WAYS[i])


## Rope from post to post. Posts stand a quarter of the way in, so that they are as far apart along any run.
static func _draw_fence(m: MeshKit, shape: String) -> void:
	var ways := _ways(shape)
	var posts := ways.map(func(way: Vector3) -> Vector3: return way * 0.25)
	if shape == "end":
		posts.append(W * 0.40)
	for i in posts.size():
		m.part(mini(i + 1, 3), "post")
		var p: Vector3 = posts[i]
		m.tube([p, p + Vector3(0.012, 0.58 + m.rng.randf_range(-0.02, 0.02), 0.008)], [0.05, 0.042], m.vary(PALE, 0.02), 6, 1)
		m.ball(p + Vector3(0.01, 0.435, 0), Vector3(0.065, 0.045, 0.065), ROPE, 7, 5)
	m.part(4, "rope")
	var low := 0.335
	var line := func(points: Array) -> void:
		m.tube(points, points.map(func(_p: Vector3) -> float: return 0.022), ROPE, 5, points.size() * 3 - 3)
	var up := Vector3(0, 0.425, 0)
	var middle := Vector3(0, low, 0)
	var edge := func(way: Vector3) -> Vector3: return way * 0.5 + Vector3(0, low, 0)
	match shape:
		"end": line.call([edge.call(E), E * 0.25 + up, Vector3(-0.07, 0.31, 0), W * 0.40 + up, Vector3(-0.47, 0.37, 0)])
		"corner": line.call([edge.call(N), N * 0.25 + up, Vector3(0.09, low, -0.09), E * 0.25 + up, edge.call(E)])
		_:
			line.call([edge.call(W), W * 0.25 + up, middle, E * 0.25 + up, edge.call(E)])
			for way: Vector3 in ways:
				if way.x == 0.0:
					line.call([edge.call(way), way * 0.25 + up, way * 0.02 + middle])
			if shape != "straight":
				m.ball(middle, Vector3(0.05, 0.045, 0.05), ROPE, 7, 5)


## Rounded stones in three rows, fitted together. The joints of the middle row fall between those of the others.
static func _draw_low_wall(m: MeshKit, shape: String) -> void:
	var ways := _ways(shape)
	for row in 3:
		m.part(row, "set")
		var y := 0.08 + row * 0.145
		var deep := 0.165 - 0.012 * row
		var stone := func(at: Vector3, along: Vector3, long: float, n: int) -> void:
			var across := Vector3(absf(along.z), 0, absf(along.x))
			var r := Vector3(absf(along.x), 0, absf(along.z)) * long + across * deep + Vector3(0, 0.099, 0)
			m.ball(at + Vector3(0, y, 0) + across * 0.018 * sin(n * 2.0 + row), r, m.vary(WALL.lerp(Color("cdbb9c"), 0.4 * float((n + row) % 2)), 0.04), 12, 8, 0.04)
		if shape in ["end", "straight"]:
			var xs: Array = [-0.385, -0.13, 0.13, 0.375] if row == 1 else [-0.335, 0.0, 0.335]
			for i in xs.size():
				if shape == "end" and i == 0:
					stone.call(Vector3(-0.355 if row == 1 else -0.315, 0, 0), E, 0.125 if row == 1 else 0.158, i)
				else:
					stone.call(Vector3(xs[i], 0, 0), E, 0.155 if row == 1 else 0.186, i)
			continue
		if row == 1:
			m.ball(Vector3(0, y, 0), Vector3(0.20, 0.095, 0.20), m.vary(WALL, 0.04), 12, 8, 0.04)
		else:
			m.ball(Vector3(0, y, 0), Vector3(0.178, 0.095, 0.178), m.vary(WALL.lerp(Color("cdbb9c"), 0.4 * float(row == 0)), 0.04), 12, 8, 0.05)
		for i in ways.size():
			stone.call(ways[i] * (0.345 if row == 1 else 0.335), ways[i], 0.172 if row == 1 else 0.182, i + 1 - int(row == 1))


## One stone to step on: a rounded, uneven outline with a worn top.
static func flag(m: MeshKit, at: Vector3, size: Vector2, turn: float, color: Color, high := 0.05) -> void:
	var o := m.rng.randf() * TAU
	var spin := Basis(Vector3.UP, turn)
	m.surf(13, 4, func(u: float, v: float) -> Vector3:
		var i := roundi(v * 4.0)
		var a := u * TAU
		var r: float = [1.0, 0.99, 0.90, 0.60, 0.0][i] * (1.0 + 0.055 * sin(a * 2.0 + o) + 0.06 * sin(a * 3.0 + o * 2.0) + 0.025 * sin(a * 5.0 + o))
		return at + spin * Vector3(cos(a) * r * size.x, [-0.02, 0.62, 0.93, 1.0, 1.02][i] * high, sin(a) * r * size.y), func(_u: float, v: float, _p: Vector3) -> Color:
			return color.darkened(0.16 * (1.0 - smoothstep(0.0, 0.4, v))), true)


## Stepping stones, left and right by turns, from whichever side somebody comes. Small ones fill the gaps.
static func _draw_path(m: MeshKit, shape: String) -> void:
	var big := []  # [where, along, half length, half width]
	var small := []  # [where, radius]
	var run := func(points: Array, thin: float) -> void:
		for i in points.size():
			var at: Vector3 = points[i][0]
			var along: Vector3 = points[i][1]
			var side := along.cross(Vector3.UP) * (-1.0 if i % 2 == 0 else 1.0)  # Left, then right.
			big.append([at + side * 0.15, along, 0.205 * (thin if side.dot(N) > 0.0 or side.dot(E) > 0.0 else 1.0), 0.185])
			small.append([at - side * 0.235, 0.075 if i % 3 else 0.06])
	match shape:
		"straight": run.call([-0.375, -0.125, 0.125, 0.375].map(func(x: float) -> Array: return [Vector3(x, 0, 0), E]), 1.0)
		"corner":
			run.call([0.12, 0.38, 0.62, 0.88].map(func(t: float) -> Array:
				var a := t * PI * 0.5
				return [Vector3(0.5 - 0.5 * cos(a), 0, -0.5 + 0.5 * sin(a)), Vector3(sin(a), 0, cos(a))]), 0.78)
			small.remove_at(3)
			small.remove_at(1)
			small.append([Vector3(-0.27, 0, 0.18), 0.07])
		"end":
			big = [[Vector3(0.375, 0, 0.145), E, 0.205, 0.185], [Vector3(0.13, 0, -0.14), E, 0.205, 0.185], [Vector3(-0.115, 0, 0.125), E, 0.19, 0.175], [Vector3(-0.325, 0, -0.07), E, 0.145, 0.135]]
			small = [[Vector3(0.375, 0, -0.235), 0.06], [Vector3(0.12, 0, 0.24), 0.07], [Vector3(-0.37, 0, 0.19), 0.055]]
		_:
			big = [[Vector3(0.015, 0, 0.0) if shape == "cross" else Vector3(0.05, 0, 0.055), E, 0.20, 0.185]]
			small = [[Vector3(0.24, 0, -0.27), 0.065], [Vector3(-0.23, 0, -0.35), 0.06], [Vector3(-0.40, 0, 0.16), 0.075]]
			for way: Vector3 in _ways(shape):
				big.append([way * 0.365 + way.cross(Vector3.UP) * 0.14, way, 0.195, 0.185])
			if shape == "cross":
				small.append_array([[Vector3(0.36, 0, -0.10), 0.055], [Vector3(-0.24, 0, 0.23), 0.06], [Vector3(0.22, 0, 0.38), 0.07]])
			else:
				small.append_array([[Vector3(-0.20, 0, 0.10), 0.075], [Vector3(0.10, 0, 0.33), 0.06]])
	for i in big.size():
		var one: Array = big[i]
		m.part(1 + i * 3 / big.size(), "set")
		flag(m, one[0], Vector2(one[2], one[3]), atan2(-one[1].z, one[1].x) + m.rng.randf_range(-0.22, 0.22), m.vary(Color("c9c1b0").lerp([Color("b9b3a8"), Color("d2c3a4"), Color("c9c1b0")][m.rng.randi() % 3], 0.6), 0.03))
	m.part(4, "set")
	for one: Array in small:
		m.ball(one[0], Vector3(one[1], 0.028, one[1] * 0.85), m.vary(Color("bdb5a6"), 0.04), 8, 4, 0.05)


## One upright of a picket fence, with a rounded top.
static func picket(m: MeshKit, at: Vector3, tall: float, along: Vector3, color: Color, wide := 0.058) -> void:
	var thick := Vector3(absf(along.z), 0, absf(along.x)) * 0.026
	var line := [Vector2(-1, 0.02), Vector2(-1, tall - 0.10), Vector2(-0.72, tall - 0.035), Vector2(0, tall), Vector2(0.72, tall - 0.035), Vector2(1, tall - 0.10), Vector2(1, 0.02)]
	var shade := m.vary(color, 0.012)
	var inside := at + Vector3(0, tall * 0.5, 0)
	var spot := func(i: int, side: float) -> Vector3: return at + along * line[i].x * wide + Vector3(0, line[i].y, 0) + thick * side
	for i in 6:
		m.quad(spot.call(i, 1.0), spot.call(i, -1.0), spot.call(i + 1, -1.0), spot.call(i + 1, 1.0), shade, inside)
	for side: float in [-1.0, 1.0]:
		m.quad(spot.call(0, side), spot.call(1, side), spot.call(5, side), spot.call(6, side), shade, inside)
		m.quad(spot.call(1, side), spot.call(2, side), spot.call(4, side), spot.call(5, side), shade, inside)
		m.quad(spot.call(2, side), spot.call(3, side), spot.call(3, side), spot.call(4, side), shade, inside)


static func picket_post(m: MeshKit, at: Vector3, tall := 0.66) -> void:
	m.box(at + Vector3(0, tall * 0.5, 0), Vector3(0.115, tall, 0.115), WHITE, Vector3.ZERO, 0.003)
	m.box(at + Vector3(0, tall + 0.012, 0), Vector3(0.155, 0.035, 0.155), WHITE, Vector3.ZERO, 0.003)
	m.ball(at + Vector3(0, tall + 0.075, 0), 0.062, WHITE, 10, 7)


static func _draw_picket_fence(m: MeshKit, shape: String) -> void:
	var ways: Array = _ways(shape) if shape != "alone" else []
	var straight := shape in ["alone", "end", "straight"]
	m.part(1, "post")
	if not straight:
		picket_post(m, Vector3.ZERO)
	if shape in ["alone", "end"]:
		picket_post(m, W * 0.425)
	if shape == "alone":
		picket_post(m, E * 0.425)
	m.part(2, "lay")
	for y: float in [0.19, 0.42]:
		if straight:
			m.box(Vector3(0.0 if shape != "end" else 0.04, y, 0), Vector3({"alone": 0.84, "end": 0.92, "straight": 1.0}[shape], 0.065, 0.034), WHITE.darkened(0.03), Vector3.ZERO, 0.0)
		else:
			for way: Vector3 in ways:
				m.box(way * 0.27 + Vector3(0, y, 0), Vector3(0.034, 0.065, 0.034) + way.abs() * (0.46 - 0.034), WHITE.darkened(0.03), Vector3.ZERO, 0.0)
	if straight:
		var xs := [-0.4, -0.2, 0.0, 0.2, 0.4]
		for i in 5:
			if xs[i] < -0.3 and shape != "straight" or xs[i] > 0.3 and shape == "alone":
				continue
			m.part(3 + i / 2, "hang")
			picket(m, Vector3(xs[i], 0, 0), 0.60, E, WHITE)
	else:
		for i in ways.size():
			m.part(3 + i, "hang")
			for far: float in [0.2, 0.4]:
				picket(m, ways[i] * far, 0.60, ways[i], WHITE)


## A length of clipped hedge along `line` (0 to 1, giving where and which way), square with soft shoulders. An end that
## isn't open is rounded off, and an open one is always the same, so that the next piece carries straight on.
static func _hedge_run(m: MeshKit, line: Callable, long: float, open_a: bool, open_b: bool, flowers: int) -> void:
	var tall := 0.70
	var half := 0.285
	var o := m.rng.randf() * 50.0
	var skin := func(t: float, s: float) -> Vector3:  # `s` goes over the top from one foot to the other.
		var near := minf(1.0 if open_a else t, 1.0 if open_b else 1.0 - t) * long
		var k := pow(1.0 - pow(1.0 - clampf(near / 0.20, 0.0, 1.0), 3.0), 1.0 / 3.0)
		var a := (1.0 - s) * PI
		var c := cos(a)
		var up := sin(a)
		var q := pow(pow(absf(c), 4.5) + pow(absf(up), 4.5), -1.0 / 4.5)
		var inner := smoothstep(0.0, 0.16, minf(t, 1.0 - t) * long)  # No bumps where it meets another.
		var bump := 1.0 + inner * (0.030 * sin(t * long * 15.0 + s * 9.0 + o) + 0.026 * sin(s * 23.0 - t * long * 9.0 + o * 2.0))
		var at: Array = line.call(t)
		var side: Vector3 = (at[1] as Vector3).cross(Vector3.UP)
		var low := smoothstep(0.0, 0.14, up)  # Drawn in a little at the foot.
		return at[0] + side * c * q * half * bump * (0.35 + 0.65 * k) * (0.90 + 0.10 * low) + Vector3(0, up * q * tall * bump * (0.82 + 0.18 * k), 0)
	var green := func(at: Vector3) -> Color:
		return m.vary(LEAF.darkened(0.30).lerp(LEAF, smoothstep(0.0, 0.62, at.y)), 0.035)
	m.glow = -1.75
	m.surf(maxi(6, roundi(long * 12.0)), 14, func(u: float, v: float) -> Vector3:
		var t := u if open_a and open_b else (0.5 - 0.5 * cos(u * PI) if not open_a and not open_b else (1.0 - pow(1.0 - u, 1.7) if open_a else pow(u, 1.7)))
		return skin.call(t, v), func(_u: float, _v: float, p: Vector3) -> Color: return green.call(p), false, false)
	for end in 2:
		if [open_a, open_b][end]:
			continue
		var face: Vector3 = (line.call(0.0)[1] as Vector3) * (-1.0 if end == 0 else 1.0)
		m.surf(16, 2, func(u: float, v: float) -> Vector3:
			var rim: Vector3 = skin.call(float(end), u)
			var middle: Vector3 = line.call(float(end))[0] + Vector3(0, 0.28, 0)
			return rim.lerp(middle, v) + face * 0.012 * v, func(_u: float, _v: float, p: Vector3) -> Color: return green.call(p), false, false)
	# Leaves lying over each other all over it, with their tips standing off a little.
	for i in roundi(long * 330.0):
		var t := (i + m.rng.randf()) / roundi(long * 330.0)
		var s := fposmod(i * 0.618034, 1.0)
		var at: Vector3 = skin.call(t, s)
		var out: Vector3 = (at - (line.call(t)[0] as Vector3) - Vector3(0, 0.30, 0))
		out = Vector3(out.x, maxf(0.0, out.y) * 0.8, out.z).normalized()
		var tip := (Vector3(m.rng.randf_range(-1, 1), m.rng.randf_range(-0.9, 0.5), m.rng.randf_range(-1, 1)).slide(out).normalized() + out * 0.35).normalized() * m.rng.randf_range(0.065, 0.095)
		_leaf(m, at + out * 0.006, tip, out, m.vary(LEAF.darkened(0.12).lerp(Color("8db868"), m.rng.randf()).darkened(0.22 * (1.0 - smoothstep(0.0, 0.5, at.y))), 0.03))
	m.glow = 0.0
	for i in flowers:
		var t := (i + m.rng.randf_range(0.25, 0.75)) / flowers
		var s := fposmod(0.17 + i * 0.381 + m.rng.randf_range(-0.03, 0.03), 0.76) + 0.12
		var at: Vector3 = skin.call(lerpf(0.06, 0.94, t), s)
		var out: Vector3 = (at - (line.call(t)[0] as Vector3) - Vector3(0, 0.36, 0)).normalized()
		var petal: Color = [Color("fbf3e6"), Color("f3a9b8")][i % 2]
		var over := out.cross(Vector3(0.3, 0.5, 0.8)).normalized()
		for j in 4:
			m.ball(at + over.rotated(out, j * PI * 0.5) * 0.027 + out * 0.012, 0.024, petal, 5, 3)
		m.ball(at + out * 0.026, 0.017, Color("f2c63d"), 5, 3)


## A small pointed leaf, lit as the hedge behind it is.
static func _leaf(m: MeshKit, at: Vector3, tip: Vector3, out: Vector3, color: Color) -> void:
	var side := tip.cross(out).normalized() * tip.length() * 0.36
	var k := m.points.size()
	for p: Vector3 in [at, at + tip * 0.45 + side, at + tip, at + tip * 0.45 - side]:
		m._point(p, out, color.lightened(0.10) if p == at + tip else color, 0.0)
	m.indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


static func _draw_hedge(m: MeshKit, shape: String) -> void:
	var span := func(from: Vector3, to: Vector3) -> Callable: return func(t: float) -> Array: return [from.lerp(to, t), (to - from).normalized()]
	m.part(1, "shape")
	match shape:
		"alone": _hedge_run(m, span.call(W * 0.44, E * 0.44), 0.92, false, false, 7)
		"end": _hedge_run(m, span.call(W * 0.46, E * 0.5), 0.96, false, true, 6)
		"straight": _hedge_run(m, span.call(W * 0.5, E * 0.5), 1.0, true, true, 6)
		"corner": _hedge_run(m, func(t: float) -> Array:
			var a := t * PI * 0.5
			return [Vector3(0.5 - 0.5 * cos(a), 0, -0.5 + 0.5 * sin(a)), Vector3(sin(a), 0, cos(a))], 0.785, true, true, 6)
		_:
			_hedge_run(m, span.call(W * 0.5, E * 0.5), 1.0, true, true, 4)
			for way: Vector3 in _ways(shape):
				if way.x == 0.0:
					m.part(2, "shape")
					_hedge_run(m, span.call(way * 0.16, way * 0.5), 0.34, true, true, 1)

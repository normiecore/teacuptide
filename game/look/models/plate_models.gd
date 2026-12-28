class_name PlateModels
extends RefCounted
## The painted plates of the mending tray: how one looks whole, how it once broke, and its pieces with their real
## thickness. A plate lies round its own middle with its picture upwards and the top of the picture towards -z.

const IDS := ["crab_tree", "whale_moon", "gulls_teapot", "lighthouse", "wave", "tortoise_town", "octopus_tea", "heron", "lemon_branch", "fox_boat", "kettle_volcano", "own_crab"]
const R := 0.18
const THICK := 0.017
const LIP := 0.055  ## How much of the radius the rounded edge takes.
const STEP := 0.0065  ## How finely edges are drawn.
const HEAP := 5  ## How the ones that lie on the island look broken. On the tray they are laid out as they come.
const PAINTED := Color(0, 0, 0)
const BROKEN := Color(0.5, 0, 0)
const GOLD := Color(1, 0, 0)

static var _paint := {}
static var _lamps := PackedVector4Array()
static var _broken := {}
static var _heaps := {}


static func _shader() -> Shader:
	return load("res://look/shaders/plate.gdshader")


## The glaze with one painting in it. Lamps reach it through light_up().
static func paint(id: String) -> ShaderMaterial:
	if not _paint.has(id):
		var m := ShaderMaterial.new()
		m.shader = _shader()
		if id in IDS:
			m.set_shader_parameter("picture", load("res://look/tex/plates/%s.png" % id))
		m.set_shader_parameter("brush", load("res://look/tex/glaze.png"))
		if not _lamps.is_empty():
			m.set_shader_parameter("lamps", _lamps)
		_paint[id] = m
	return _paint[id]


## The wood they lie on.
static func wood() -> ShaderMaterial:
	if not _paint.has("board"):
		var m := paint("board")
		m.set_shader_parameter("picture", load("res://look/tex/plates/board.png"))
		m.set_shader_parameter("matt", 1.0)
	return _paint.board


## The dark along the edge of a piece that lies on something, `y` high.
static func add_under(p: PackedVector3Array, c: PackedColorArray, i: PackedInt32Array, shape: PackedVector2Array, y: float) -> void:
	var turning := 1.0 if _signed(shape) > 0.0 else -1.0
	var every := PackedVector2Array()  # Half the points do for something so soft.
	for k in range(0, shape.size() - 1, 2):
		every.append(shape[k])
	shape = every
	var first := p.size()
	var n := shape.size()
	for k in n:
		var way := (shape[(k + 1) % n] - shape[(k + n - 1) % n]).normalized().orthogonal() * turning
		for out: Array in [[-0.004, 0.62], [0.003, 0.42], [0.013, 0.0]]:
			var q: Vector2 = shape[k] + way * out[0]
			p.append(Vector3(q.x, y, q.y))
			c.append(Color(0, 0, 0, out[1]))
	for k in n:
		var a := first + k * 3
		var b := first + (k + 1) % n * 3
		for j in 2:
			i.append_array([a + j, b + j, a + j + 1, a + j + 1, b + j, b + j + 1])


static func light_up(lamps: PackedVector4Array) -> void:
	_lamps = lamps
	for m: ShaderMaterial in _paint.values():
		m.set_shader_parameter("lamps", lamps)


# --- Its shape --------------------------------------------------------------------------------------------------------


## Height of the glazed side `s` of the way out from the middle, and of the underside.
static func top(s: float) -> float:
	return _middle(s) + _half(s)


static func under(s: float) -> float:
	return _middle(s) - _half(s)


static func _middle(s: float) -> float:
	return THICK * 0.5 + 0.010 * smoothstep(0.56, 0.74, s) + 0.016 * smoothstep(0.60, 1.05, s)


static func _half(s: float) -> float:
	var q := clampf((s - 1.0 + LIP) / LIP, 0.0, 1.0)
	return THICK * 0.5 * sqrt(1.0 - q * q)


static func _normal(at: Vector2, up: bool) -> Vector3:
	var s := at.length() / R
	var way := at.normalized()
	if s > 0.992:
		return Vector3(way.x, 0.05 if up else -0.05, way.y).normalized()
	var e := 0.004
	var slope := (top(s + e) - top(maxf(s - e, 0.0)) if up else under(s + e) - under(maxf(s - e, 0.0))) / (2.0 * e * R)
	var n := Vector3(-way.x * slope, 1.0, -way.y * slope).normalized()
	return n if up else -n


## Gathers points and triangles for one mesh.
class Sheet:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var shift := Vector3.ZERO

	func add(at: Vector3, normal: Vector3, color: Color, along := Vector2.ZERO) -> int:
		p.append(at + shift)
		n.append(normal)
		uv.append(Vector2(at.x, at.z) / (2.0 * R) + Vector2(0.5, 0.5))
		uv2.append(along)
		c.append(color)
		return p.size() - 1

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if i.is_empty():
			return m
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


# --- How it broke -----------------------------------------------------------------------------------------------------


## The pieces of one plate, the same every time for the same number: {shapes, seams, middles, sizes}. A shape is the
## outline of a piece in place. A seam is {points, sides}: a stretch of crack and the two pieces it lies between.
static func broken(number: int, count: int) -> Dictionary:
	var key := Vector2i(number, count)
	if not _broken.has(key):
		_broken[key] = _break(number, count)
	return _broken[key]


static func _break(number: int, count: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 7919 + 17
	var rim := PackedVector2Array()
	var around := int(TAU * R / STEP)
	for i in around:
		rim.append(Vector2.from_angle(i * TAU / around) * R)
	var shapes: Array[PackedVector2Array] = [rim]
	var cracks: Array[PackedVector2Array] = []
	# Mostly the largest piece breaks next, and a new crack stops at the ones before it, as in real pottery.
	for tries in count * 6:
		if shapes.size() >= count:
			break
		var big := 0
		var most := 0.0
		for i in shapes.size():
			var size := _area(shapes[i]) * rng.randf_range(0.72, 1.28)
			if size > most:
				most = size
				big = i
		var best := []
		var least := INF
		for k in 14:
			var from := _centre(shapes[big]) + Vector2.from_angle(rng.randf() * TAU) * R * (0.22 if shapes.size() == 1 else 0.10) * rng.randf()
			var line := _crack(from, rng.randf() * TAU, rng)
			var parts := _cut(shapes[big], line)
			if parts.size() != 2:
				continue
			var a := _area(parts[0])
			var b := _area(parts[1])
			var bad := absf(absf(a - b) / (a + b) - 0.14) * 0.9 + maxf(_length(parts[0]) / sqrt(a), _length(parts[1]) / sqrt(b)) * 0.34
			if bad < least:
				least = bad
				best = [parts, line]
		if best.is_empty():
			continue
		cracks.append_array(Geometry2D.intersect_polyline_with_polygon(best[1], shapes[big]))
		shapes.remove_at(big)
		shapes.append(best[0][0])
		shapes.append(best[0][1])
	var out := {"shapes": shapes, "seams": _seams(cracks, shapes), "middles": shapes.map(_centre), "sizes": shapes.map(func(s: PackedVector2Array) -> float: return sqrt(_area(s) * 4.0 / PI))}
	return out


## A crack right across: it wanders, and it has small steps in it.
static func _crack(through: Vector2, angle: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var way := Vector2.from_angle(angle)
	var side := way.orthogonal()
	var bow := rng.randf_range(-0.30, 0.30)
	var a := rng.randf() * TAU
	var b := rng.randf() * TAU
	var line := PackedVector2Array()
	var n := int(5.0 * R / STEP)
	var step := 0.0
	for i in n + 1:
		var t := (float(i) / n - 0.5) * 5.0  # In radii.
		step = step * 0.72 + rng.randf_range(-0.011, 0.011)
		var off := bow * t * t * 0.5 + 0.050 * sin(t * 4.3 + a) + 0.022 * sin(t * 10.7 + b) + step
		line.append(through + (way * t + side * (off - 0.050 * sin(a) - 0.022 * sin(b))) * R)
	return line


## Both sides of a line through a shape. Shapes are cut in millimetres, because the cutting rounds off.
static func _cut(shape: PackedVector2Array, line: PackedVector2Array) -> Array[PackedVector2Array]:
	var way := line[-1] - line[0]
	var far := way.orthogonal().normalized() * R * 6.0
	var half := line.duplicate()
	half.append(line[-1] + far)
	half.append(line[0] + far)
	var out: Array[PackedVector2Array] = []
	var big := Transform2D.IDENTITY.scaled(Vector2.ONE * 1000.0)
	for each: Array in [Geometry2D.intersect_polygons(big * shape, big * half), Geometry2D.clip_polygons(big * shape, big * half)]:
		if each.size() != 1:  # A crack that clips a corner off twice makes splinters.
			return []
		out.append(Transform2D.IDENTITY.scaled(Vector2.ONE * 0.001) * (each[0] as PackedVector2Array))
	return out


static func _area(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i in shape.size():
		sum += shape[i].cross(shape[(i + 1) % shape.size()])
	return absf(sum) * 0.5


static func _length(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i in shape.size():
		sum += shape[i].distance_to(shape[(i + 1) % shape.size()])
	return sum


static func _centre(shape: PackedVector2Array) -> Vector2:
	var sum := 0.0
	var at := Vector2.ZERO
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var w := a.cross(b)
		sum += w
		at += (a + b) * w
	return at / (3.0 * sum)


## Each crack in stretches that lie between the same two pieces.
static func _seams(cracks: Array[PackedVector2Array], shapes: Array[PackedVector2Array]) -> Array:
	var out := []
	for crack in cracks:
		var now := {}
		for i in crack.size() - 1:
			var middle := (crack[i] + crack[i + 1]) * 0.5
			var off := (crack[i + 1] - crack[i]).normalized().orthogonal() * 0.0016
			var sides := [_whose(middle + off, shapes), _whose(middle - off, shapes)]
			if sides[0] < 0 or sides[1] < 0 or sides[0] == sides[1]:  # Just at a corner. It belongs to what came before.
				if not now.is_empty():
					now.points.append(crack[i + 1])
				continue
			sides.sort()
			if now.is_empty() or now.sides != sides:
				now = {"points": PackedVector2Array([crack[i]]), "sides": sides}
				out.append(now)
			now.points.append(crack[i + 1])
	return out


static func _whose(at: Vector2, shapes: Array[PackedVector2Array]) -> int:
	for i in shapes.size():
		if Geometry2D.is_point_in_polygon(at, shapes[i]):
			return i
	return -1


# --- Meshes -----------------------------------------------------------------------------------------------------------


## How far a piece has to come down to lie on the board when it is not in its place.
static func drop(shape: PackedVector2Array) -> float:
	var low := INF
	for p in shape:
		low = minf(low, under(minf(p.length() / R, 1.0)))
	return minf(low, under(_centre(shape).length() / R))


## One piece round its own middle, or in its place in the plate when `middle` is zero.
static func add_piece(to: Sheet, shape: PackedVector2Array, middle: Vector2, moved := Vector3.ZERO) -> void:
	var edge := _even(shape)
	var inside := edge.duplicate()
	var n := 0
	for ring: Array in [[0.0, 1], [0.20, 6], [0.40, 11], [0.56, 16], [0.65, 20], [0.74, 24], [0.86, 26], [0.95, 48], [0.975, 60]]:
		for i: int in ring[1]:
			var p: Vector2 = Vector2.from_angle((i + 0.5 * (n % 2)) * TAU / ring[1]) * R * ring[0]
			if Geometry2D.is_point_in_polygon(p, edge) and _gap(p, edge) > STEP * 0.55:
				inside.append(p)
		n += 1
	var tris := Geometry2D.triangulate_delaunay(inside)
	to.shift = moved - Vector3(middle.x, 0, middle.y)
	var first := [0, 0]
	for up in 2:
		first[up] = to.p.size()
		for p in inside:
			var s := minf(p.length() / R, 1.0)
			to.add(Vector3(p.x, top(s) if up else under(s), p.y), _normal(p, up == 1), PAINTED)
	for t in range(0, tris.size(), 3):
		var a := inside[tris[t]]
		var b := inside[tris[t + 1]]
		var c := inside[tris[t + 2]]
		if absf((b - a).cross(c - a)) < 1e-9 or not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, edge):
			continue
		var way := (b - a).cross(c - a) > 0.0
		for up in 2:
			var flip := way == (up == 1)
			to.i.append_array([first[up] + tris[t], first[up] + tris[t + (1 if flip else 2)], first[up] + tris[t + (2 if flip else 1)]])
	var turning := _signed(edge) > 0.0
	for k in edge.size():
		var a := edge[k]
		var b := edge[(k + 1) % edge.size()]
		if minf(a.length(), b.length()) > R * 0.985:
			continue  # The rounded edge closes itself.
		var out := (b - a).orthogonal().normalized() * (1.0 if turning else -1.0)
		var normal := Vector3(out.x, 0, out.y)
		var q := []
		for p: Vector2 in [a, b]:
			var s := minf(p.length() / R, 1.0)
			q.append(to.add(Vector3(p.x, top(s), p.y), normal, BROKEN))
			q.append(to.add(Vector3(p.x, under(s), p.y), normal, BROKEN))
		if turning:
			to.i.append_array([q[0], q[1], q[2], q[2], q[1], q[3]])
		else:
			to.i.append_array([q[0], q[2], q[1], q[2], q[3], q[1]])


static func _signed(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i in shape.size():
		sum += shape[i].cross(shape[(i + 1) % shape.size()])
	return sum


## The same outline with its points spread evenly, so that no splinters are drawn.
static func _even(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in shape.size():
		var p := shape[i]
		if out.is_empty() or p.distance_to(out[-1]) > STEP * 0.35:
			out.append(p)
	if out.size() > 3 and out[-1].distance_to(out[0]) < STEP * 0.35:
		out.remove_at(out.size() - 1)
	return out


static func _gap(at: Vector2, shape: PackedVector2Array) -> float:
	var best := INF
	for i in shape.size():
		best = minf(best, at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, shape[i], shape[(i + 1) % shape.size()])))
	return sqrt(best)


## A run of gold along one seam. UV2 is how far along all the gold that is drawn at once this point lies, and how thick it is.
static func add_gold(to: Sheet, points: PackedVector2Array, from: float, long: float, seed_value: int, coarse := 1, wide := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var a := rng.randf() * TAU
	var line := PackedVector2Array()
	for i in points.size():
		if i % coarse == 0 or i == points.size() - 1:
			line.append(points[i])
	if line.size() < 2:
		return
	to.shift = Vector3.ZERO
	var gone := 0.0
	const ACROSS := 5
	for i in line.size():
		var p := line[i]
		if i:
			gone += p.distance_to(line[i - 1])
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := way.orthogonal()
		var s := minf(p.length() / R, 0.995)
		var thick := (0.0036 + 0.0010 * sin(gone * 160.0 + a) + 0.0006 * sin(gone * 410.0 + a * 2.0)) * wide
		var up := _normal(p, true)
		var middle := Vector3(p.x, top(s) - 0.0004, p.y)
		for k in ACROSS:
			var turn := lerpf(-PI * 0.5, PI * 0.5, k / float(ACROSS - 1))
			var normal := (Vector3(side.x, 0, side.y) * sin(turn) + up * cos(turn)).normalized()
			to.add(middle + (Vector3(side.x, 0, side.y) * sin(turn) + up * cos(turn) * 0.62) * thick, normal, GOLD, Vector2((from + gone) / maxf(long, 0.001), thick))
		if i:
			var k := to.p.size() - ACROSS * 2
			for j in ACROSS - 1:
				to.i.append_array([k + j, k + ACROSS + j, k + j + 1, k + j + 1, k + ACROSS + j, k + ACROSS + j + 1])


## A whole plate drawn simply, mended or not, for standing in the rack. Its gold is a little broader, to be seen from afar.
static func whole(number: int, count: int) -> ArrayMesh:
	var to := Sheet.new()
	const ROUND := 38
	for up in 2:
		var rings := [0.0, 0.56, 0.65, 0.74, 0.975, 1.0] if up else [0.0, 0.56, 0.76, 1.0]
		var first := to.p.size()
		for s: float in rings:
			for i in ROUND + 1:
				var p := Vector2.from_angle(i * TAU / ROUND) * R * s
				to.add(Vector3(p.x, top(s) if up else under(s), p.y), _normal(p, up == 1) if s else Vector3(0, 1 if up else -1, 0), PAINTED)
		for r in rings.size() - 1:
			for i in ROUND:
				var k := first + r * (ROUND + 1) + i
				var q := [k, k + 1, k + ROUND + 1, k + ROUND + 2]
				if up:
					to.i.append_array([q[0], q[2], q[1], q[1], q[2], q[3]])
				else:
					to.i.append_array([q[0], q[1], q[2], q[1], q[3], q[2]])
	for seam: Dictionary in broken(number, count).seams:
		add_gold(to, seam.points, 0.0, 1.0, seam.points.size(), 3, 1.05)
	return to.mesh()


## A broken one as it is found: its largest piece stands out of the ground and the others lie about it, half sunk in. What is
## painted on them can just be made out.
static func heap(id: String) -> ArrayMesh:
	if not _heaps.has(id):
		var is_broken := broken(HEAP, 6)
		var by_size := range(is_broken.shapes.size())
		by_size.sort_custom(func(a: int, b: int) -> bool: return is_broken.sizes[a] > is_broken.sizes[b])
		var all := SurfaceTool.new()
		for k: int in by_size.size():
			var one := Sheet.new()
			add_piece(one, is_broken.shapes[by_size[k]], is_broken.middles[by_size[k]])
			var turn := Basis(Vector3.UP, k * 2.4) * Basis(Vector3.RIGHT, 1.05 if k == 0 else 0.62 if k == 1 else 0.16 + 0.05 * k)
			var out := Vector2.from_angle(0.7 + k * 1.25) * (0.0 if k == 0 else 0.15 + 0.022 * k)
			all.append_from(one.mesh(), 0, Transform3D(turn.scaled(Vector3.ONE * 1.15), Vector3(out.x, 0.075 if k == 0 else 0.045 if k == 1 else 0.018, out.y)))
		_heaps[id] = all.commit()
		_heaps[id].set_meta("paint", paint(id))
	return _heaps[id]


## The same plate held up towards whoever looks, for its picture in the satchel.
static func shown(plate: ArrayMesh) -> ArrayMesh:
	var up := SurfaceTool.new()
	up.append_from(plate, 0, Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(0, R, 0)))
	var out := up.commit()
	out.set_meta("paint", plate.get_meta("paint"))
	return out

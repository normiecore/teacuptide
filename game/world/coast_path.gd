class_name CoastPath
extends RefCounted
## The footpath round the coast, from one landing to the next: where it runs, and how far along it anything is. Seen from
## the sea it is only paint, which tools/make_island.py puts on the land (`path_line` there). This follows the same line, so
## the path somebody walks lies on the one that was always there. Everything is in the island's own space, which is the world's.
##
## `s` is always how far along, in metres, and `u` how far from the middle, towards the sea above 0.
## Another stretch is another entry in STRETCHES, and whatever stands beside it in world/path_side.gd.

const STRETCHES := {"coast_path": ["long_sand", "river_mouth"]}
const GAP := 0.5
const HALF := 1.15  ## Half as wide as the path is.
## Where it leaves and comes to each landing, along it (x) and towards the sea (z), as make_island.py has them.
const LEAVES := {"long_sand": [Vector2(23.7, 1.0), Vector2(27.0, 0.4)]}
const COMES := {"river_mouth": [Vector2(-11.0, -0.1), Vector2(-7.7, 0.5)]}

static var _lines := {}
static var _land := {}  ## Height of the land as drawn, by half metres.


## The whole of a stretch, a point every GAP metres.
static func line(id := "coast_path") -> PackedVector3Array:
	if not _lines.has(id):
		_lines[id] = _course(STRETCHES[id][0], STRETCHES[id][1])
	return _lines[id]


static func _course(from: String, to: String) -> PackedVector3Array:
	var a := Island.landing(from)
	var b := Island.landing(to)
	var out: Array = LEAVES[from].map(func(p: Vector2) -> Vector3: return a * Vector3(p.x, 0, p.y))
	var back: Array = COMES[to].map(func(p: Vector2) -> Vector3: return b * Vector3(p.x, 0, p.y))
	var a0 := atan2(out[1].x, out[1].z)
	var a1 := a0 + fposmod(atan2(back[0].x, back[0].z) - a0, TAU)
	var far0 := Vector2(out[1].x, out[1].z).length()
	var far1 := Vector2(back[0].x, back[0].z).length()
	var want := PackedFloat32Array()
	for k in 60:
		var turn := lerpf(a0, a1, k / 59.0)
		var r := 126.0 + 4.0 * sin(turn * 31.0) + 3.0 * sin(turn * 17.0 + 2.0)
		for i in 20:  # Stay on land.
			if Island.ground(sin(turn) * (r + 5.0), cos(turn) * (r + 5.0)) > 0.6:
				break
			r -= 1.0
		want.append(r)
	var soft := PackedFloat32Array()
	for k in 60:
		var sum := 0.0
		var much := 0.0
		for d in range(-10, 11):
			var w := exp(-d * d / 12.5)
			sum += want[clampi(k + d, 0, 59)] * w
			much += w
		soft.append(sum / much)
	var rough: Array[Vector3] = [out[0]]
	for k in 60:
		var t := k / 59.0
		var turn := lerpf(a0, a1, t)
		var r := lerpf(lerpf(far0, far1, t), soft[k], smoothstep(0.0, 0.14, t) * smoothstep(1.0, 0.86, t))
		rough.append(Vector3(sin(turn), 0, cos(turn)) * r)
	rough.append(back[1])
	var points := PackedVector3Array()
	var left := 0.0
	for k in rough.size() - 1:
		var d := rough[k].distance_to(rough[k + 1])
		while left < d:
			points.append(rough[k].lerp(rough[k + 1], left / d))
			left += GAP
		left -= d
	for n in 6:  # No corners.
		var was := points.duplicate()
		for i in range(1, points.size() - 1):
			points[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) / 4.0
	for i in points.size():  # Level from side to side, on the higher of the two.
		var d := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var over := Vector3(-d.z, 0, d.x) * 0.9
		var p := points[i]
		points[i].y = maxf(ground(p), maxf(ground(p + over), ground(p - over))) + 0.05
	for n in 12:
		var was := points.duplicate()
		for i in range(1, points.size() - 1):
			points[i].y = maxf((was[i - 1].y + was[i].y + was[i + 1].y) / 3.0, was[i].y - 0.03)
	return points


## How high the land is there, as it is drawn once `read` has looked at it.
static func ground(p: Vector3) -> float:
	return ground_of(_land, p)


## The same from what `land_near` has read.
static func ground_of(land: Dictionary, p: Vector3) -> float:
	var x := floori(p.x / GAP)
	var z := floori(p.z / GAP)
	var u := p.x / GAP - x
	var v := p.z / GAP - z
	var a: float = land.get(Vector2i(x, z), NAN)
	var b: float = land.get(Vector2i(x + 1, z), NAN)
	var c: float = land.get(Vector2i(x, z + 1), NAN)
	var d: float = land.get(Vector2i(x + 1, z + 1), NAN)
	var h := lerpf(lerpf(a, b, u), lerpf(c, d, u), v)
	return Island.ground(p.x, p.z) if is_nan(h) else h


## The land is drawn in large triangles, up to half a metre from the table of its heights. That is nothing from the sea and
## a lot underfoot, so this reads the triangles themselves, near the path only. Once, before anything is laid along it.
static func read(island: Node3D, id := "coast_path") -> void:
	if not _land.is_empty():
		return
	_lines.erase(id)
	_land = land_near(island, line(id))
	_lines.erase(id)


static func land_near(island: Node3D, points_: PackedVector3Array) -> Dictionary:
	var near := {}  ## Squares of 4 m that come near it.
	for p: Vector3 in points_:
		for x in range(-2, 3):
			for z in range(-2, 3):
				near[Vector2i(floori(p.x / 4.0) + x, floori(p.z / 4.0) + z)] = true
	var found := {}
	for node: Node in island.find_children("land_*", "MeshInstance3D", true, false):
		var place: Transform3D = (node as MeshInstance3D).global_transform
		for k in (node as MeshInstance3D).mesh.get_surface_count():
			var arrays := (node as MeshInstance3D).mesh.surface_get_arrays(k)
			var points: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, order.size(), 3):
				var a := points[order[i]]
				if near.has(Vector2i(floori(a.x / 4.0), floori(a.z / 4.0))):
					_lay(found, a, points[order[i + 1]], points[order[i + 2]])
	return found


static func _lay(found: Dictionary, a: Vector3, b: Vector3, c: Vector3) -> void:
	var under := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(under) < 0.0001:
		return
	for x in range(ceili(minf(a.x, minf(b.x, c.x)) / GAP), floori(maxf(a.x, maxf(b.x, c.x)) / GAP) + 1):
		for z in range(ceili(minf(a.z, minf(b.z, c.z)) / GAP), floori(maxf(a.z, maxf(b.z, c.z)) / GAP) + 1):
			var u := ((b.z - c.z) * (x * GAP - c.x) + (c.x - b.x) * (z * GAP - c.z)) / under
			var v := ((c.z - a.z) * (x * GAP - c.x) + (a.x - c.x) * (z * GAP - c.z)) / under
			if u >= -0.001 and v >= -0.001 and u + v <= 1.001:
				var at := Vector2i(x, z)
				found[at] = maxf(found.get(at, -99.0), a.y * u + b.y * v + c.y * (1.0 - u - v))


## Whether a path comes within so many metres of it.
static func passes(p: Vector3, far: float, id := "coast_path") -> bool:
	var points := line(id)
	var i := 0
	while i < points.size():
		var away := Vector2(points[i].x - p.x, points[i].z - p.z).length()
		if away < far:
			return true
		i += maxi(1, floori((away - far) / GAP))  # It can't be any nearer before that.
	return false


static func long(id := "coast_path") -> float:
	return (line(id).size() - 1) * GAP


static func at(s: float, u := 0.0, id := "coast_path") -> Vector3:
	var points := line(id)
	var k := clampf(s / GAP, 0.0, points.size() - 1.001)
	var i := int(k)
	var p := points[i].lerp(points[i + 1], k - i)
	if u != 0.0:
		p += across(s, id) * u
		p.y = maxf(p.y, ground(p) + 0.07)
	return p


## Level, and one long: the way it goes,
static func ahead(s: float, id := "coast_path") -> Vector3:
	var d := at(s + 1.5, 0.0, id) - at(s - 1.0, 0.0, id)
	return Vector3(d.x, 0, d.z).normalized()


## and out to sea from it.
static func across(s: float, id := "coast_path") -> Vector3:
	var d := ahead(s, id)
	return Vector3(d.z, 0, -d.x) * (1.0 if Vector3(d.z, 0, -d.x).dot(at(s, 0.0, id)) > 0.0 else -1.0)


## The foot of something that stands beside it.
static func beside(s: float, u: float, id := "coast_path") -> Vector3:
	var p := at(s, u, id)
	p.y = ground(p)
	return p

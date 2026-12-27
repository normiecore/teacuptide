class_name CutUp
extends RefCounted
## Takes what grows all over a place apart into a few pieces that lie together. As one drawing, all of it is drawn in full
## as soon as the camera stands among it, also what is behind the camera and what is far down the beach. In pieces, those
## beside the picture are left out, and each of the others is as simple as its own distance allows.

const PIECE := 4500  ## About as many triangles go in one.
const WORTH := 7000  ## What has fewer stays whole.
const CELL := 4.0  ## Metres. What was drawn by hand for a place is sorted by where it is, this finely.


static func weight(parts: Array) -> int:
	return parts[0][Mesh.ARRAY_INDEX].size() / 3


## `things` are [parts, transform, tint], as Nature has them. Returns them shared out into one list for each piece.
static func share(things: Array) -> Array:
	var spread := []  # [thing, middle, triangles]
	for thing: Array in things:
		for each: Array in ([thing] if weight(thing[0]) < PIECE / 3 else islands(thing[0]).map(func(p: Array) -> Array: return [p, thing[1], thing[2]])):
			var points: PackedVector3Array = each[0][0][Mesh.ARRAY_VERTEX]
			var box := AABB(points[0], Vector3.ZERO)
			for p in points:
				box = box.expand(p)
			spread.append([each, (each[1] as Transform3D) * box.get_center(), weight(each[0])])
	return _halve(spread).map(func(piece: Array) -> Array: return piece.map(func(one: Array) -> Array: return one[0]))


## In two across its longer side, and each of those again, until they are small enough.
static func _halve(some: Array) -> Array:
	var all := 0
	var box := AABB(some[0][1], Vector3.ZERO)
	for one: Array in some:
		all += one[2]
		box = box.expand(one[1])
	if all <= PIECE * 1.4 or some.size() < 2:
		return [some]
	var axis := 0 if box.size.x > box.size.z else 2
	some.sort_custom(func(a: Array, b: Array) -> bool: return a[1][axis] < b[1][axis])
	var first := 0
	var at := 0
	while at < some.size() - 1 and (first < all / 2 or at == 0):
		first += some[at][2]
		at += 1
	return _halve(some.slice(0, at)) + _halve(some.slice(at))


## One mesh, given as Better.parts_of does, as several of those: what hangs together stays together, and what stands within a few
## metres goes in one.
static func islands(parts: Array) -> Array:
	var points: PackedVector3Array = parts[0][Mesh.ARRAY_VERTEX]
	var up := PackedInt32Array()  # Each point to one it hangs together with, and so on up to one that stands for all of them.
	up.resize(points.size())
	var known := {}  # Points at the same place are one, whatever their normals.
	for i in points.size():
		up[i] = known.get_or_add(points[i], i)
	var full: PackedInt32Array = parts[0][Mesh.ARRAY_INDEX]
	for t in range(0, full.size(), 3):
		var a := full[t]
		while up[a] != a:
			up[a] = up[up[a]]
			a = up[a]
		for k in [1, 2]:
			var b := full[t + k]
			while up[b] != b:
				up[b] = up[up[b]]
				b = up[b]
			if a < b:
				up[b] = a
			elif b < a:
				up[a] = b
				a = b
	var cell := PackedInt32Array()  # Which piece each point is in.
	cell.resize(points.size())
	var pieces := {}
	for i in points.size():  # The one that stands for the others always comes before them.
		var top := i
		while up[top] != top:
			top = up[top]
		if top == i:
			cell[i] = pieces.get_or_add(Vector2i((Vector2(points[i].x, points[i].z) / CELL).floor()), pieces.size())
		else:
			cell[i] = cell[top]
	if pieces.size() < 2:
		return [parts]
	var lists := [_sorted(full, cell, pieces.size())]
	var offs: Array = parts[1].keys()
	for off: float in offs:
		lists.append(_sorted(parts[1][off], cell, pieces.size()))
	var out := []
	for k in pieces.size():
		if not lists[0][k].is_empty():
			var simpler := {}
			for j in offs.size():
				simpler[offs[j]] = lists[j + 1][k]
			out.append(_only(parts[0], lists[0][k], simpler))
	return out


static func _sorted(corners: PackedInt32Array, cell: PackedInt32Array, many: int) -> Array:
	var out: Array[PackedInt32Array] = []
	for k in many:
		out.append(PackedInt32Array())
	for t in range(0, corners.size(), 3):
		var to := out[cell[corners[t]]]
		to.append(corners[t])
		to.append(corners[t + 1])
		to.append(corners[t + 2])
	return out


## These corners, with only the points that they or their simpler copies use.
static func _only(from: Array, corners: PackedInt32Array, simpler: Dictionary) -> Array:
	var now := PackedInt32Array()
	now.resize(from[Mesh.ARRAY_VERTEX].size())
	now.fill(-1)
	var used := PackedInt32Array()
	var lists := [corners] + simpler.values()
	for list: PackedInt32Array in lists:
		for i in list.size():
			var p := list[i]
			if now[p] < 0:
				now[p] = used.size()
				used.append(p)
			list[i] = now[p]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot in Mesh.ARRAY_MAX:
		if slot == Mesh.ARRAY_INDEX or from[slot] == null:
			continue
		var each: int = from[slot].size() / now.size()
		var all: Variant = from[slot].duplicate()
		all.resize(used.size() * each)
		for i in used.size():
			for k in each:
				all[i * each + k] = from[slot][used[i] * each + k]
		out[slot] = all
	out[Mesh.ARRAY_INDEX] = lists[0]
	var less := {}
	var offs := simpler.keys()
	for j in offs.size():
		less[offs[j]] = lists[j + 1]
	return [out, less]

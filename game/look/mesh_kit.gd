class_name MeshKit
extends RefCounted
## Small mesh builder. Everything visible in the game is made from these few shapes.
## Colour lives on the vertices, so nearly everything shares one material.
## UV2.x is how much a point sways in the wind, UV2.y is how much it glows at night.
## Each part is made of something: wood, stone, cloth, leaf... (the list is look/stuffs.json). That gives it real grain,
## weave or veins. Set `stuff` before drawing a part, or leave it and the kit guesses from the shape and the colour.

static var seen: Variant = null  ## Set to an array to collect every mesh made, for scripts/improve-meshes.sh.

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var extras := PackedVector2Array()
var uvs := PackedVector2Array()  ## Where each point is on the picture of what it is made of, counted in repeats.
var stuffs := PackedFloat32Array()  ## What each point is made of, as its number in look/stuffs.json.
var indices := PackedInt32Array()
var outline := PackedInt32Array()  ## The corners of the same shapes with every other row and column left out, to throw a shadow with.
var anchors := PackedVector2Array()  ## Where the thing each point belongs to stands. Only for things that get out of the way.
var xf := Transform3D.IDENTITY
var sway := 0.0
var keep_shape := false  ## Round enough already, or drawn far away: the improved copy only adds stored light.
var copies := {}  ## Simpler ways to draw it, made by hand: how far off each says it is to the corners of it. See look/budget.gd.
var glow := 0.0
var stuff := ""  ## What is drawn from here on is made of. Empty lets the kit guess.
var usual := "clay"  ## What the kit takes a part for when it can't tell.
var stuff_at := Callable()  ## For a sheet made of more than one thing: takes (u, v, point) and gives the name. Clear it afterwards.
var ground := NAN  ## Set to the height of the top when drawing ground, so that neighbouring pieces join without a seam.
var rng := RandomNumberGenerator.new()
var first := 0  ## Added to the order of every part, so that several drawings in one go up one after another.
var _outlined := 0  ## How many of the corners the outline has seen.
var _marks := []  ## Where each part begins: first point, order, how.


func _init(seed_value := 1) -> void:
	rng.seed = seed_value


## Everything drawn since the last call is fixed to what stands here, and gets out of the way with it. Ask for it after each thing, and
## draw the whole with Look.tall. With no place it stays whatever happens.
func hangs_on(foot := Vector3(9999, 0, 9999)) -> void:
	var from := anchors.size()
	anchors.resize(points.size())
	for i in range(from, points.size()):
		anchors[i] = Vector2(foot.x, foot.z)


## What is drawn from here on goes in as step `order` when the thing is put together, in the manner of `how`.
func part(order: int, how: String) -> void:
	_marks.append([points.size(), first + order, how])


## The finished mesh cut into the parts marked while drawing, in order: {how, mesh, box}. The improved copy has other
## points than this one, so each separate lump of it goes to the part whose lump has nearly the same bounds.
func split() -> Array:
	var a: Array = Better.parts_of(mesh())[0]
	var mine := _lumps(points, indices)
	var theirs := _lumps(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX])
	for lump: Dictionary in mine:
		for mark: Array in _marks:
			if lump.first >= mark[0]:
				lump.order = mark[1]
				lump.how = mark[2]
	var parts := {}
	for lump: Dictionary in theirs:
		var best := INF
		var home := {}
		for other: Dictionary in mine:
			var off: float = lump.box.position.distance_to(other.box.position) + lump.box.end.distance_to(other.box.end)
			if off < best:
				best = off
				home = other
		if not parts.has(home.order):
			parts[home.order] = {"how": home.how, "triangles": PackedInt32Array(), "box": lump.box}
		parts[home.order].triangles.append_array(lump.triangles)
		parts[home.order].box = parts[home.order].box.merge(lump.box)
	var orders := parts.keys()
	orders.sort()
	return orders.map(func(order: int) -> Dictionary:
		var each: Dictionary = parts[order]
		return {"how": each.how, "box": each.box, "mesh": _only(a, each.triangles)})


## The separate lumps of a mesh: triangles joined through points at the same place.
static func _lumps(p: PackedVector3Array, tris: PackedInt32Array) -> Array:
	var places := {}
	var at := PackedInt32Array()
	at.resize(p.size())
	for i in p.size():
		at[i] = places.get_or_add(Vector3i((p[i] * 2000.0).round()), places.size())
	var root := PackedInt32Array(range(places.size()))
	for i in range(0, tris.size(), 3):
		var one := _top(root, at[tris[i]])
		for j: int in [1, 2]:
			root[_top(root, at[tris[i + j]])] = one
	var out := {}
	for i in range(0, tris.size(), 3):
		var r := _top(root, at[tris[i]])
		if not out.has(r):
			out[r] = {"first": tris[i], "box": AABB(p[tris[i]], Vector3.ZERO), "triangles": PackedInt32Array()}
		for j in 3:
			out[r].triangles.append(tris[i + j])
			out[r].box = out[r].box.expand(p[tris[i + j]])
	return out.values()


static func _top(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i


## The same mesh with only some of its triangles, and only the points they use.
static func _only(a: Array, tris: PackedInt32Array) -> ArrayMesh:
	var new_of := {}
	var keep := PackedInt32Array()
	var out_tris := PackedInt32Array()
	for i in tris:
		if not new_of.has(i):
			new_of[i] = keep.size()
			keep.append(i)
		out_tris.append(new_of[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var from: Variant = a[kind]
		if from == null:  # A copy improved before the kit stored this.
			continue
		var to: Variant = from.duplicate()
		to.resize(keep.size())
		for i in keep.size():
			to[i] = from[keep[i]]
		out[kind] = to
	if a[Mesh.ARRAY_CUSTOM0] != null:
		var made := PackedFloat32Array()
		for i in keep:
			made.append(a[Mesh.ARRAY_CUSTOM0][i * 2])
			made.append(a[Mesh.ARRAY_CUSTOM0][i * 2 + 1])
		out[Mesh.ARRAY_CUSTOM0] = made
	out[Mesh.ARRAY_INDEX] = out_tris
	return Better.build(out, {})


## A sheet bent into any shape. `shape` takes (u, v) and gives a point. `color` is a Color, or takes (u, v, point).
func surf(nu: int, nv: int, shape: Callable, color: Variant, wrap := false, face_out := true, sway_at: Variant = null) -> void:
	var base := points.size()
	var row := nu + 1
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	p.resize(row * (nv + 1))
	n.resize(p.size())
	var middle := Vector3.ZERO
	for j in nv + 1:
		for i in row:
			var at: Vector3 = shape.call(float(i) / nu, float(j) / nv)
			p[j * row + i] = at
			middle += at
	middle /= p.size()
	var tris := PackedInt32Array()
	var volume := 0.0
	tris.resize(nu * nv * 6)
	var used := 0
	for j in nv:
		for i in nu:  # Two triangles, written out one after the other: most of the time the game takes to open is spent here.
			var a := j * row + i
			var b := a + 1
			var c := a + row
			var d := c + 1
			var pb := p[b]
			var pc := p[c]
			var cross := (pc - p[a]).cross(pb - p[a])
			if cross.length_squared() >= 1e-14:
				volume += cross.dot(p[a] - middle)
				n[a] += cross
				n[b] += cross
				n[c] += cross
				tris[used] = a
				tris[used + 1] = b
				tris[used + 2] = c
				used += 3
			cross = (pc - pb).cross(p[d] - pb)
			if cross.length_squared() >= 1e-14:
				volume += cross.dot(pb - middle)
				n[b] += cross
				n[d] += cross
				n[c] += cross
				tris[used] = b
				tris[used + 1] = d
				tris[used + 2] = c
				used += 3
	tris.resize(used)
	var flip := face_out and volume < 0.0
	if not face_out:
		# An open sheet faces up, towards the light. Facing down it would throw its own shadow on itself.
		var up := 0.0
		for each in n:
			up += each.y
		flip = up < 0.0
	if wrap:
		for j in nv + 1:
			var both := n[j * row] + n[j * row + nu]
			n[j * row] = both
			n[j * row + nu] = both
	_room_for(p.size())
	var plain := color is Color
	var one: Color = color if plain else Color.WHITE
	var turn := -1.0 if flip else 1.0
	var tilt := xf.basis
	var k := 0
	for j in nv + 1:
		var v := float(j) / nv
		for i in row:
			var u := float(i) / nu
			var to := base + k
			points[to] = xf * p[k]
			normals[to] = (tilt * (n[k].normalized() * turn)).normalized()
			colors[to] = one if plain else color.call(u, v, p[k])
			extras[to] = Vector2(sway if sway_at == null else sway_at.call(u, v), glow)
			k += 1
	_outline_with_the_rest()
	var from := indices.size()
	indices.resize(from + used)
	var second := 2 if flip else 1
	for t in range(0, used, 3):
		indices[from + t] = base + tris[t]
		indices[from + t + 1] = base + tris[t + second]
		indices[from + t + 2] = base + tris[t + 3 - second]
	_outline_sheet(base, nu, nv, flip)
	_picture(base, "surf" if face_out or wrap else "sheet")
	_lay(base, nu, nv, wrap)
	if stuff_at.is_valid():
		for each in p.size():
			stuffs[base + each] = Stuffs.number(stuff_at.call(float(each % row) / nu, float(each / row) / nv, p[each]))


## Whatever was drawn since the last sheet goes into the outline as it is.
func _outline_with_the_rest() -> void:
	outline.append_array(indices.slice(_outlined))
	_outlined = indices.size()


func _outline_sheet(base: int, nu: int, nv: int, flip: bool) -> void:
	_outlined = indices.size()
	var across := 2 if nu >= 6 else 1
	var down := 2 if nv >= 4 else 1
	for j in range(0, nv, down):
		for i in range(0, nu, across):
			var a := base + j * (nu + 1) + i
			var right := mini(across, nu - i)
			var below := mini(down, nv - j) * (nu + 1)
			for t: Vector3i in [Vector3i(a, a + right, a + below), Vector3i(a + right, a + right + below, a + below)]:
				if (points[t.z] - points[t.x]).cross(points[t.y] - points[t.x]).length_squared() >= 1e-14:
					outline.append_array([t.x, t.z, t.y] if flip else [t.x, t.y, t.z])


## Lays the picture along the two ways a surface runs, at its true size.
func _lay(base: int, nu: int, nv: int, wrap: bool) -> void:
	var about: Dictionary = Stuffs.at(int(stuffs[base]))
	if about.whole:
		for k in range(base, points.size()):
			uvs[k] = Vector2(float((k - base) % (nu + 1)) / nu, float((k - base) / (nu + 1)) / nv)
		return
	if _lay_ground(base, about):
		return
	var row := nu + 1
	var wide := 0.0
	for j in nv + 1:
		var long := 0.0
		var last := points[base + j * row]
		for k in range(base + j * row + 1, base + (j + 1) * row):
			var here := points[k]
			long += last.distance_to(here)
			last = here
		wide = maxf(wide, long)
	var high := 0.0
	for i: int in [0, nu / 3, nu * 2 / 3]:
		var long := 0.0
		var last := points[base + i]
		for k in range(base + row + i, base + (nv + 1) * row, row):
			var here := points[k]
			long += last.distance_to(here)
			last = here
		high = maxf(high, long)
	wide /= float(about.tile)
	high /= float(about.tile)
	if wrap:
		wide = maxf(1.0, roundf(wide))  # A whole number of repeats, so that it meets itself.
	var from := _shift(base)
	var to := base
	for j in nv + 1:
		var down := float(j) / nv * high
		for i in row:
			uvs[to] = from + Vector2(float(i) / nu * wide, down)
			to += 1


## Ground is laid by where it is, seen from above, and carries on down the sides. True if this was ground.
func _lay_ground(base: int, about: Dictionary) -> bool:
	if not about.ground:
		return false
	for k in range(base, points.size()):
		var p := points[k]
		var flat := Vector2(p.x, p.z)
		if not is_nan(ground):
			var side := Vector2(normals[k].x, normals[k].z)
			flat += side.normalized() * minf(side.length() * 1.5, 1.0) * maxf(ground - p.y, 0.0)
		elif absf(normals[k].y) < 0.4:
			flat = Vector2(p.x + p.z, p.y)
		uvs[k] = flat / float(about.tile)
	return true


## Where on its picture a part begins, so that parts of the same stuff don't all look alike. It never touches `rng`.
func _shift(base: int) -> Vector2:
	return Vector2(fposmod(base * 0.6180339, 1.0), fposmod(base * 0.7548777, 1.0))


## Writes down what the points from `base` on are made of.
func _picture(base: int, shape: String) -> void:
	var mean := Vector3.ZERO
	for k in range(base, points.size()):
		var c := colors[k]
		mean += Vector3(c.r, c.g, c.b)
	mean /= maxi(points.size() - base, 1)
	var row := Stuffs.number(stuff if stuff != "" else Stuffs.guess(shape, Color(mean.x, mean.y, mean.z), glow, extras[base].x > 0.0 or extras[-1].x > 0.0, usual))
	for k in range(base, points.size()):
		stuffs[k] = row


## Makes the lists longer by this many points. Whoever asks fills in all but `uvs` and `stuffs`.
func _room_for(more: int) -> void:
	var all := points.size() + more
	points.resize(all)
	normals.resize(all)
	colors.resize(all)
	extras.resize(all)
	uvs.resize(all)
	stuffs.resize(all)


## Call after putting points into the lists by hand, from `base` on: says what they are made of.
func by_hand(base: int, name: String) -> void:
	uvs.resize(points.size())
	stuffs.resize(points.size())
	for k in range(base, points.size()):
		uvs[k] = Vector2(points[k].x + points[k].z, points[k].y)
		stuffs[k] = Stuffs.number(name)


func _point(at: Vector3, normal: Vector3, color: Color, sways: float) -> void:
	points.append(xf * at)
	normals.append((xf.basis * normal).normalized())
	colors.append(color)
	extras.append(Vector2(sways, glow))
	uvs.append(Vector2.ZERO)
	stuffs.append(0.0)


## The same colour, a little lighter or darker, so repeated things do not look stamped.
func vary(color: Color, amount := 0.06) -> Color:
	var d := rng.randf_range(-amount, amount)
	return Color(clampf(color.r + d, 0, 1), clampf(color.g + d, 0, 1), clampf(color.b + d * 0.7, 0, 1))


func ball(at: Vector3, radius: Variant, color: Variant, nu := 12, nv := 8, lumps := 0.0) -> void:
	var r: Vector3 = radius if radius is Vector3 else Vector3.ONE * radius
	var o := rng.randf() * 100.0
	surf(nu, nv, func(a: float, b: float) -> Vector3:
		var d := Vector3(sin(b * PI) * cos(a * TAU), cos(b * PI), sin(b * PI) * sin(a * TAU))
		var k := 1.0 + lumps * (sin(d.x * 5.0 + o) * sin(d.y * 4.0 + o * 2.0) + sin(d.z * 6.0 + o * 3.0) * 0.6)
		return at + d * r * k, color, true)
	var base := points.size() - (nu + 1) * (nv + 1)
	var about: Dictionary = Stuffs.at(int(stuffs[base]))
	if about.along or about.whole or about.ground:
		return
	var from := _shift(base)
	var size := (r.x + r.y + r.z) / 3.0 / float(about.tile)
	for k in range(base, points.size()):  # Laid over it from the top like a cloth, so nothing pinches where you see it.
		var a := float((k - base) % (nu + 1)) / nu * TAU
		uvs[k] = from + Vector2(cos(a), sin(a)) * float((k - base) / (nu + 1)) / nv * PI * size


## A tube through points, with a radius at each point and closed ends.
func tube(path: Array, radii: Array, color: Variant, nu := 8, segments := 0, sway_at: Variant = null) -> void:
	var m := path.size() - 1
	var sg := segments if segments > 0 else m * 3
	var nv := sg + 2  # One extra row at each end closes the tube.
	var along := func(t: float) -> Vector3:
		var x := clampf(t, 0, 1) * m
		var i := mini(int(x), m - 1)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var before: Vector3 = path[i - 1] if i > 0 else a * 2.0 - b
		var after: Vector3 = path[i + 2] if i + 2 <= m else b * 2.0 - a
		return a.cubic_interpolate(b, before, after, x - i)
	surf(nu, nv, func(a: float, b: float) -> Vector3:
		var ring := roundi(b * nv)
		var t := clampf((ring - 1.0) / sg, 0, 1)
		var p: Vector3 = along.call(t)
		var d: Vector3 = (along.call(t + 0.02) - along.call(t - 0.02)).normalized()
		var s := d.cross(Vector3(0.13, 0.2, 0.97) if absf(d.z) < 0.9 else Vector3(1, 0.1, 0)).normalized()
		var x := t * m
		var i := mini(int(x), m - 1)
		var r := lerpf(radii[i], radii[i + 1], smoothstep(0, 1, x - i))
		if ring == 0 or ring == nv:
			r *= 0.02
		return p + (s * cos(a * TAU) + s.cross(d) * sin(a * TAU)) * r, color, true, true, sway_at)


## A straight stick.
func stick(from: Vector3, to: Vector3, radius: float, color: Color, sides := 6) -> void:
	tube([from, to], [radius, radius * 0.88], color, sides, 1)


## A box with slightly uneven corners, so it looks made by hand.
func box(at: Vector3, size: Vector3, color: Color, turn := Vector3.ZERO, wobble := 0.015) -> void:
	var b := Basis.from_euler(turn)
	var q := PackedVector3Array()
	for i in 8:
		var d := Vector3((i & 1) * 2 - 1, (i >> 1 & 1) * 2 - 1, (i >> 2 & 1) * 2 - 1) * 0.5 * size
		q.append(at + b * d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * wobble)
	var shade := vary(color, 0.02)
	var base := points.size()
	for f: Array in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		quad(q[f[0]], q[f[1]], q[f[2]], q[f[3]], shade, at)
	_picture(base, "box")
	var about: Dictionary = Stuffs.at(int(stuffs[base]))
	var from := _shift(base)
	for f in 6:
		var k := base + f * 4
		if _lay_ground(k, about) or about.whole:
			break
		var a := points[k + 1] - points[k]
		var c := points[k + 3] - points[k]
		var turned: bool = about.along and a.length() > c.length()  # Grain runs the long way.
		var wide := a.length() / float(about.tile)
		var high := c.length() / float(about.tile)
		var start := from + Vector2(f * 0.37, f * 0.23)
		for i in 4:
			var u := float(i == 1 or i == 2) * wide
			var v := float(i >= 2) * high
			uvs[k + i] = start + (Vector2(v, u) if turned else Vector2(u, v))


## A flat four-sided face, turned to point away from `inside`.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	var k := points.size()
	var normal := (c - a).cross(b - a).normalized()
	var flip := normal.dot((a + c) * 0.5 - inside) < 0.0
	for p: Vector3 in [a, b, c, d]:
		_point(p, -normal if flip else normal, color, sway)
	if flip:
		indices.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	else:
		indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	_picture(k, "quad")
	var about: Dictionary = Stuffs.at(int(stuffs[k]))
	if _lay_ground(k, about):
		return
	var size := Vector2.ONE if about.whole else Vector2(a.distance_to(b), b.distance_to(c)) / float(about.tile)
	for i in 4:
		uvs[k + i] = Vector2(float(i == 1 or i == 2), float(i >= 2)) * size


## A blade of grass or a leaf: a bent sliver that sways at the tip.
func blade(at: Vector3, d: Vector3, width: float, color: Color, tip: Color, bend := 0.3, sways := 0.12) -> void:
	var k := points.size()
	var s := d.cross(Vector3(rng.randf_range(-1, 1), 0.2, rng.randf_range(-1, 1))).normalized() * width
	var normal := (Vector3.UP * 0.8 + s.cross(d).normalized() * 0.4).normalized()
	var o := Vector3(d.x, 0, d.z) * bend
	var mid := at + d * 0.5 + o * 0.3
	_point(at - s * 0.6, normal, color, 0.0)
	_point(at + s * 0.6, normal, color, 0.0)
	_point(mid - s, normal, color.lerp(tip, 0.5), sways * 0.4)
	_point(mid + s, normal, color.lerp(tip, 0.5), sways * 0.4)
	_point(at + d + o, normal, tip, sways)
	indices.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3, k + 2, k + 4, k + 3])
	_picture(k, "blade")
	var whole: bool = Stuffs.at(int(stuffs[k])).whole
	for i in 5:
		var on: Vector2 = [Vector2(0.2, 0), Vector2(0.8, 0), Vector2(0, 0.5), Vector2(1, 0.5), Vector2(0.5, 1)][i]
		uvs[k + i] = on if whole else on * Vector2(width * 2.0, d.length()) / float(Stuffs.at(int(stuffs[k])).tile)


func tuft(at: Vector3, count: int, height: float, color: Color, tip: Color, width := 0.05, spread := 0.5) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		blade(at + o * height * 0.18 * rng.randf(), (Vector3.UP + o * spread * rng.randf()) * height * rng.randf_range(0.6, 1.1),
				width, color, tip, 0.3, height * 0.2)


func daisy(at: Vector3, radius: float, petal: Color, middle: Color, count := 8) -> void:
	for i in count:
		var a := i * TAU / count
		blade(at, Vector3(cos(a), 0.18, sin(a)) * radius, radius * 0.3, petal, petal.lightened(0.15), 0.0, 0.03)
	ball(at + Vector3(0, 0.02, 0), Vector3(radius * 0.32, radius * 0.22, radius * 0.32), middle, 7, 5)


func mesh() -> ArrayMesh:
	if points.is_empty():
		return ArrayMesh.new()
	if seen != null:  # Any packed array as long as points goes along to tools/improve_meshes.py under its name here.
		seen.append({"points": points, "normals": normals, "colors": colors, "extras": extras, "uvs": uvs, "stuffs": stuffs, "anchors": anchors, "indices": indices, "keep_shape": keep_shape})
	var found := Better.of(points, colors, indices.size())
	if found:
		return found
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = extras
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := PackedFloat32Array()  # What each point is made of, then how hollow the place is, which only the improved copy knows.
	made.resize(points.size() * 2)
	for i in points.size():
		made[i * 2] = stuffs[i]
	arrays[Mesh.ARRAY_CUSTOM0] = made
	if anchors.size() == points.size():
		arrays[Mesh.ARRAY_CUSTOM1] = anchors.to_byte_array().to_float32_array()
	var out := Better.build(arrays, copies)
	_outline_with_the_rest()
	if outline.size() < indices.size() * 0.75:
		out.set_meta("outline", outline)
	return out

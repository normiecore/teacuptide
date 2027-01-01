class_name Figure
extends Rig
## A Rig that is drawn whole, joint by joint, into one MeshKit. Everything goes where it really is when the creature
## stands at rest: feet at y = 0, facing +z, in metres.
##   f.joint("body", Vector3(0, 0.30, 0))              # what is drawn next hangs from here
##   f.kit.ball(Vector3(0, 0.30, 0), 0.2, fur)
##   f.joint("head", Vector3(0, 0.45, 0.12), "body")
##   f.kit.ball(Vector3(0, 0.52, 0.16), 0.1, fur)
##   f.on("body")                                       # back to an earlier joint
##   f.bend("tail", [a, b, c, d], "body")              # joints tail_1, tail_2, tail_3; what follows bends softly along them
##   f.loft([a, b, c, d], [0.05, 0.04, 0.03, 0.01], fur)
##   f.done(look)

const MOST := 16  ## Joints in one creature. The first is always "all", on the ground.
const DARK := Color("241f28")
const GLINT := Color("fffdf4")
const FACE := -2.62  ## Set kit.glow to this for a head, so that a face stays readable in shade.

var kit: MeshKit
var fine := 1  ## How many times finer than usual its fur or feathers are. Small creatures need it.
var _hang: Callable  ## Takes a point and gives what it hangs from: up to two pairs of joint and share.
var _runs := []  ## [first point in the kit, _hang]
var _pieces := []  ## [arrays, _hang, where it goes]


func _init(seed_value := 1) -> void:
	super()
	kit = Clay.new(seed_value)
	joint("all")


# --- Joints -------------------------------------------------------------------------------------------------------


## A place where the creature bends. What is drawn after this hangs from it.
func joint(called: String, hinge := Vector3.ZERO, from := "") -> int:
	if not names.has(called):
		super(called, hinge, from if from != "" else ("all" if names.has("all") else ""))
	on(called)
	return names[called]


## The same for a finished creature, which has nothing more to draw. `from` is the number of the joint it hangs from.
func joint_at(called: String, hinge: Vector3, from: int) -> void:
	super.joint(called, hinge, names.keys()[from] if from >= 0 else "")


## Goes back to an earlier joint: what is drawn after this hangs from it.
func on(called: String) -> void:
	_from_here(_only(names[called]))


func has(called: String) -> bool:
	return names.has(called)


## A row of joints along a path, such as a tail or a neck: `called`_1 at the first point, and so on. The last point is the
## tip. What is drawn after this bends softly along them, and at its start follows the joint it hangs from.
func bend(called: String, path: Array, from := "all") -> void:
	var row := PackedInt32Array([names[from]])
	var up := from
	for i in path.size() - 1:
		var each := "%s_%d" % [called, i + 1]
		joint(each, path[i], up)
		row.append(names[each])
		up = each
	_from_here(_along.bind(path, row))


## What is drawn after this hangs from joint `a`, and from `b` by a share: `how` takes a point and gives 0 to 1.
func share(a: String, b: String, how: Callable) -> void:
	var one: int = names[a]
	var two: int = names[b]
	_from_here(func(p: Vector3) -> PackedVector2Array:
		var k := clampf(how.call(p), 0.0, 1.0)
		return PackedVector2Array([Vector2(one, 1.0 - k), Vector2(two, k)]))


## A finished mesh, hung from the current joint. `at` puts it where it belongs.
func add(ready: Mesh, at := Transform3D.IDENTITY) -> void:
	if ready != null and ready.get_surface_count() > 0:
		_pieces.append([ready.surface_get_arrays(0), _hang, at])


func _from_here(hang: Callable) -> void:
	_hang = hang
	if not _runs.is_empty() and _runs[-1][0] == kit.points.size():
		_runs.pop_back()
	_runs.append([kit.points.size(), hang])


static func _only(i: int) -> Callable:
	var all := PackedVector2Array([Vector2(i, 1.0)])
	return func(_p: Vector3) -> PackedVector2Array: return all


## How far along a path a point is decides which two joints it follows, half each where one ends and the next begins.
static func _along(p: Vector3, path: Array, row: PackedInt32Array) -> PackedVector2Array:
	var best := INF
	var t := 0.0
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var ab: Vector3 = path[i + 1] - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var off := p.distance_squared_to(a + ab * k)
		if off < best:
			best = off
			t = i + k
	var low := clampi(floori(t - 0.5), -1, row.size() - 2)
	var f := clampf(t - 0.5 - low, 0.0, 1.0)
	return PackedVector2Array([Vector2(row[low + 1], 1.0 - f), Vector2(row[mini(low + 2, row.size() - 1)], f)])


# --- Drawing ------------------------------------------------------------------------------------------------------


## A smooth body along a path: a trunk, a neck and head, a tail, a limb. `sizes` has one entry for each point of the path:
## how far it reaches from there, as one number, Vector2(side, up), or Vector3(side, up, down) if the underside differs.
## Both ends are rounded. A colour function gets (u, v, point): u is 0 along the belly, 0.25 and 0.75 at the sides and 0.5
## along the back, and v runs from 0 at the start of the path to 1 at its end. See up_of().
## `side` is which way "to the side" is. For a limb that hangs down, "up" is behind it and u = 0 is its front.
func loft(path: Array, sizes: Array, color: Variant, nu := 14, nv := 0, side := Vector3.RIGHT, cap := 0.9) -> void:
	var m := path.size() - 1
	var rows := nv if nv > 0 else m * (4 if nu > 9 else 3)
	var caps := 3 if nu > 9 else 2
	var whole := rows + caps * 2
	var three: Array = sizes.map(func(s: Variant) -> Vector3: return s if s is Vector3 else (Vector3(s.x, s.y, s.y) if s is Vector2 else Vector3.ONE * float(s)))
	var along := func(t: float, list: Array) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * m
		var i := mini(int(x), m - 1)
		var a: Vector3 = list[i]
		var b: Vector3 = list[i + 1]
		return a.cubic_interpolate(b, list[i - 1] if i > 0 else a * 2.0 - b, list[i + 2] if i + 2 <= m else b * 2.0 - a, x - i)
	var thick := 0.0
	for r: Vector3 in three:
		thick = maxf(thick, (r.x + r.y) * 0.5)
	var was := kit.stuff
	if kit is Clay and (kit as Clay).coat == "feather":
		(kit as Clay)._cover(thick)
	kit.surf(nu, whole, func(u: float, v: float) -> Vector3:
		var row := v * whole
		var t := clampf((row - caps) / rows, 0.0, 1.0)
		var c: Vector3 = along.call(t, path)
		var d: Vector3 = (along.call(t + 0.015, path) - along.call(t - 0.015, path)).normalized()
		var r: Vector3 = (along.call(t, three) as Vector3).max(Vector3.ONE * 0.0005)
		var k := 1.0
		if row < caps or row > whole - caps:
			var a := (row / caps if row < caps else (whole - row) / caps) * PI * 0.5
			k = maxf(sin(a), 0.02)
			c += d * (-1.0 if row < caps else 1.0) * cos(a) * minf(r.x, (r.y + r.z) * 0.5) * cap
		var s := (side - d * side.dot(d)).normalized()
		var n := d.cross(s)
		var up := up_of(u)
		return c + (s * sin(u * TAU) * r.x + n * up * (r.y if up > 0.0 else r.z)) * k, color, true)
	kit.stuff = was


## How far towards the back a place round a loft is: 1 along the back, 0 at the sides and -1 along the belly.
static func up_of(u: float) -> float:
	return -cos(u * TAU)


## A thin sheet with two sides: a spread wing, a fin, an ear, a fan. `shape` takes (u, v), each 0 to 1, and gives a point.
## Seen from below it is the same drawing, so keep it at least a little curved.
func sheet(nu: int, nv: int, shape: Callable, color: Variant) -> void:
	kit.surf(nu, nv, shape, color, false, false)


## A pair of bright eyes on their own joint, so that they blink. `at` is the one on the +x side. `out` is the way it looks.
## A mammal's eye is all dark: leave out `iris`. `pupil` is its share of the iris.
func eyes(at: Vector3, size: float, iris: Variant = null, out := Vector3(0.75, 0.12, 0.62), pupil := 0.66, from := "head") -> void:
	joint("eyes", Vector3(0, at.y, at.z), from)
	var was := kit.glow
	var stuff := kit.stuff
	kit.glow = FACE
	kit.stuff = "eye"
	for s: float in [-1.0, 1.0]:
		var p := Vector3(at.x * s, at.y, at.z)
		var o := Vector3(out.x * s, out.y, out.z).normalized()
		kit.ball(p, size, iris if iris != null else DARK, 8, 5)
		if iris != null:
			kit.ball(p + o * size * (1.06 - 0.45 * pupil), size * pupil * 0.86, DARK, 7, 4)
		kit.ball(p + o * size * 0.88 + Vector3(-0.12 * s, 0.46, 0.0) * size, size * 0.24, GLINT, 4, 3)
	kit.glow = was
	kit.stuff = stuff
	on(from)


# --- Putting it together ------------------------------------------------------------------------------------------


## `reach` is how far a pose may stretch beyond the shape at rest.
func done(look: Look, reach := 0.5) -> void:
	material_override = look.folk
	put_on(_join(), reach)


## Puts on a mesh made by _join(), here or for another of the same kind.
func put_on(ready: Mesh, reach := 0.5) -> void:
	assert(_parent.size() <= MOST)
	mesh = ready
	# Worked out once. Otherwise the engine works it out again from every joint on every frame.
	custom_aabb = mesh.get_aabb().grow(reach) if mesh.get_surface_count() > 0 else AABB()
	RenderingServer.skeleton_allocate_data(_bones, _parent.size())
	if is_inside_tree():
		RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_stirred = true
	show_pose()


## How much room it takes up as it stands right now, without what is put away.
func box_now() -> AABB:
	var a := mesh.surface_get_arrays(0)
	var points_: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var who: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var box := AABB(_bent[who[0]] * points_[0], Vector3.ZERO)
	for i in points_.size():
		var at := Vector3.ZERO
		for k in 2:
			at += _bent[who[i * 4 + k]] * points_[i] * shares[i * 4 + k]
		box = box.expand(at)
	return box


func _join() -> ArrayMesh:
	return mesh_of(arrays())


static func mesh_of(from: Array) -> ArrayMesh:
	return ArrayMesh.new() if from.is_empty() else Better.build(from, {})


## Everything drawn so far, in the order that Mesh.ARRAY_ gives.
func arrays() -> Array:
	var all := []
	if not kit.points.is_empty():
		var drawn := kit.mesh().surface_get_arrays(0)
		all.append([drawn, _runs if drawn[Mesh.ARRAY_VERTEX].size() == kit.points.size() else _nearest(drawn[Mesh.ARRAY_VERTEX]), Transform3D.IDENTITY])
	for piece: Array in _pieces:
		all.append([piece[0], [[0, piece[1]]], piece[2]])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedVector2Array()
	var extras := PackedVector2Array()
	var made := PackedFloat32Array()  # What each point is made of.
	var who := PackedInt32Array()
	var shares := PackedFloat32Array()
	var indices := PackedInt32Array()
	for each: Array in all:
		var a: Array = each[0]
		var at: Transform3D = each[2]
		var base := points.size()
		var own: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var here: PackedVector3Array = at * own
		points.append_array(here)
		normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		colors.append_array(a[Mesh.ARRAY_COLOR])
		extras.append_array(a[Mesh.ARRAY_TEX_UV2])
		if a[Mesh.ARRAY_CUSTOM0] != null:
			made.append_array(a[Mesh.ARRAY_CUSTOM0])
		made.resize(points.size() * 2)
		marks.append_array(a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else Join.marks_of(a))
		var from: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
		if base > 0:
			for i in from.size():
				from[i] += base
		indices.append_array(from)
		var runs: Array = each[1]
		var run := 0
		for i in here.size():
			if fine > 1 and not Stuffs.at(int(made[(base + i) * 2])).whole:
				marks[base + i] *= fine
			while run + 1 < runs.size() and i >= runs[run + 1][0]:
				run += 1
			var hangs: PackedVector2Array = (runs[run][1] as Callable).call(here[i])
			for k in 4:
				var on_: Vector2 = hangs[k] if k < hangs.size() else Vector2.ZERO
				who.append(int(on_.x))
				shares.append(on_.y)
	if points.is_empty():
		return []
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_TEX_UV] = marks
	out[Mesh.ARRAY_TEX_UV2] = extras
	out[Mesh.ARRAY_CUSTOM0] = made
	out[Mesh.ARRAY_BONES] = who
	out[Mesh.ARRAY_WEIGHTS] = shares
	out[Mesh.ARRAY_INDEX] = indices
	return out


## The improved copy of a mesh may have other points than the drawing. Each one hangs from what the nearest drawn point does.
func _nearest(now: PackedVector3Array) -> Array:
	var size := 0.0
	for p in kit.points:
		size = maxf(size, p.length())
	var cell := maxf(size / 14.0, 0.01)
	var grid := {}
	for i in kit.points.size():
		(grid.get_or_add(Vector3i((kit.points[i] / cell).floor()), []) as Array).append(i)
	var out := []
	for i in now.size():
		var at := Vector3i((now[i] / cell).floor())
		var best := INF
		var which := 0
		for ring in range(1, 5):
			for x in range(-ring, ring + 1):
				for y in range(-ring, ring + 1):
					for z in range(-ring, ring + 1):
						for j: int in grid.get(at + Vector3i(x, y, z), []):
							var off := kit.points[j].distance_squared_to(now[i])
							if off < best:
								best = off
								which = j
			if best < INF:
				break
		var run := 0
		while run + 1 < _runs.size() and which >= _runs[run + 1][0]:
			run += 1
		if out.is_empty() or out[-1][1] != _runs[run][1]:
			out.append([i, _runs[run][1]])
	return out


## A kit that knows what a creature is covered with. Its fur, feathers or scales go over the larger parts by themselves, while
## claws, noses, bills and thin legs stay smooth. Set `stuff` to say otherwise, and to "" to go back.
class Clay extends MeshKit:
	var coat := ""
	var bare := 0.0  ## Rounder parts than this are covered.

	func ball(at: Vector3, radius: Variant, color: Variant, nu := 12, nv := 8, lumps := 0.0) -> void:
		var r: Vector3 = radius if radius is Vector3 else Vector3.ONE * radius
		var was := _cover((r.x + r.y + r.z) / 3.0)
		super(at, radius, color, nu, nv, lumps)
		stuff = was

	func tube(path: Array, radii: Array, color: Variant, nu := 8, segments := 0, sway_at: Variant = null) -> void:
		var was := _cover(radii.max())
		super(path, radii, color, nu, segments, sway_at)
		stuff = was

	func surf(nu: int, nv: int, f: Callable, color: Variant, closed := false, weld := true, sway_at: Variant = null) -> void:
		var was := _cover(INF)
		super(nu, nv, f, color, closed, weld, sway_at)
		stuff = was

	## Sets what the next part is made of and gives back what was set before.
	func _cover(thick: float) -> String:
		var was := stuff
		if stuff == "" and coat != "":
			stuff = coat if thick > bare else "smooth"
		return was

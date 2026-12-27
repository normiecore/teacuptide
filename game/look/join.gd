class_name Join
extends RefCounted
## Puts finished meshes together as one, because a phone slows down with the number of separate things more than with
## their detail. Their simpler copies are joined along with them. Where the glaze falls on each is worked out from its
## own shape and stored in UV, unless the part has a UV already, so draw the result with Look.joined.
##   var j := Join.new()
##   j.add(mesh, transform, bone)  # Leave the bone out if nothing in it bends.
##   var whole := j.mesh()
## To make soft joints, change `bones` and `weights` (four a point) before mesh(). Never change the order of the points.

## How far the simpler copies may be from the full shape, in metres. tools/bake.py makes one of each for every model.
## 0.1 and 0.25 are the spare ones of tools/spares.py, which are nearer than that but have lost something.
const STEPS := [0.003, 0.005, 0.009, 0.015, 0.026, 0.045, 0.075, 0.1, 0.13, 0.25]

const FAR_SHADE := 0.3  ## How far off a shadow may be when all of home is in the picture.
const LOW := 0.7  ## And what is lower than this throws none that could be seen from there.

var marked := true  ## Set to false for something drawn with a material that works the glaze out by itself.
var shaded := false  ## Set to true for what Look.lighten_shadow() is used on: the mesh brings a rough one for its shadow.
var least := 0.0  ## Detail finer than this is left out, in metres. For places so full that the finest would never be seen.
var sinks := false  ## Set to true for look.tall: each thing remembers where it stands, to sink there as one.
var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var marks := PackedVector2Array()
var extras := PackedVector2Array()
var stuffs := PackedFloat32Array()  ## CUSTOM0, two a point. Empty when no part has any.
var feet := PackedFloat32Array()  ## CUSTOM1, two a point: where the thing it belongs to stands.
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var corners := PackedInt32Array()
var simpler: Array[PackedInt32Array] = []
var shade := PackedInt32Array()  ## The corners that throw the shadow, if it is `shaded`.


func _init() -> void:
	for step in STEPS:
		simpler.append(PackedInt32Array())


func add(mesh: Mesh, at := Transform3D.IDENTITY, bone := -1) -> void:
	if mesh and mesh.get_surface_count() > 0:
		add_parts(Better.parts_of(mesh), at, bone)


## The same, from arrays that have been read already: what Better.parts_of gives.
func add_parts(parts: Array, at := Transform3D.IDENTITY, bone := -1, tint := Color.WHITE) -> void:
	var a: Array = parts[0]
	var base := points.size()
	_add_points(a, at, bone, tint)
	var kept: Dictionary = parts[1]
	var size := at.basis.get_scale().abs()
	var grown := maxf(size.x, maxf(size.y, size.z))
	var full := _shifted(finest(parts, least / grown), base)
	corners.append_array(full)
	if shaded:
		shade.append_array(_shifted(Better.shade_of(parts), base))
	var last := full
	var offs := kept.keys()
	offs.sort()
	var next := 0
	for i in STEPS.size():
		var best := -1
		while next < offs.size() and offs[next] * grown <= STEPS[i] * 1.05:
			best = next
			next += 1
		if best >= 0:
			last = _shifted(kept[offs[best]], base)
		simpler[i].append_array(last)


## Its points without any corners, for a mesh that is put together anew as the eye moves (world/still_patch.gd). Returns
## [how far off each of its copies is, the corners of each], the finest first, which is the one that leaves out only what is
## finer than `off`.
func add_loose(parts: Array, at := Transform3D.IDENTITY, off := 0.0) -> Array:
	var base := points.size()
	_add_points(parts[0], at, -1, Color.WHITE)
	var size := at.basis.get_scale().abs()
	var grown := maxf(size.x, maxf(size.y, size.z))
	var last := finest(parts, off / grown)
	var far := PackedFloat32Array([0.0])
	var some: Array[PackedInt32Array] = [_shifted(last, base)]
	var offs: Array = parts[1].keys()
	offs.sort()
	for each: float in offs:
		var next: PackedInt32Array = parts[1][each]
		if each * grown > off * 1.05 and next.size() < last.size():
			last = next
			far.append(each * grown)
			some.append(_shifted(next, base))
	return [far, some]


func _add_points(a: Array, at: Transform3D, bone: int, tint: Color) -> void:
	var base := points.size()
	var many: int = a[Mesh.ARRAY_VERTEX].size()
	points.append_array(at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	normals.append_array(_turned(a[Mesh.ARRAY_NORMAL], at.basis))
	colors.append_array(a[Mesh.ARRAY_COLOR] if tint == Color.WHITE else _tinted(a[Mesh.ARRAY_COLOR], tint))
	if marked or a[Mesh.ARRAY_TEX_UV] != null:
		marks.resize(base)  # Nothing for those before it that have none.
		marks.append_array(a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else marks_of(a))
	if sinks:
		if a[Mesh.ARRAY_CUSTOM1] != null and at == Transform3D.IDENTITY:
			feet.append_array(a[Mesh.ARRAY_CUSTOM1])
		else:
			for i in many:
				feet.append(at.origin.x)
				feet.append(at.origin.z)
	if a[Mesh.ARRAY_CUSTOM0] != null:
		stuffs.resize(base * 2)  # Nothing for those before it that have none.
		stuffs.append_array(a[Mesh.ARRAY_CUSTOM0])
	extras.append_array(a[Mesh.ARRAY_TEX_UV2])
	if bone >= 0 or not bones.is_empty():
		var before := bones.size()
		bones.resize(points.size() * 4)
		weights.resize(points.size() * 4)
		for i in range(before / 4, points.size()):
			bones[i * 4] = maxi(bone, 0)
			weights[i * 4] = 1.0


## Only what a part throws its shadow with, for a mesh that does nothing else. Then take shade_arrays().
func add_shade(parts: Array, at := Transform3D.IDENTITY, off := Look.SHADOW_OFF, low := false) -> void:
	var fine := Better.shade_of(parts, off)
	var few := fine
	for each: float in parts[1]:
		if each > off and each <= FAR_SHADE and parts[1][each].size() < few.size():
			few = parts[1][each]
	if low:
		few = PackedInt32Array()
	var a := Better.rough_arrays(parts[0], fine + few)
	var all := _shifted(a[Mesh.ARRAY_INDEX], points.size())
	corners.append_array(all.slice(0, fine.size()))
	shade.append_array(all.slice(fine.size()))
	points.append_array(at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	normals.append_array(_turned(a[Mesh.ARRAY_NORMAL], at.basis))
	extras.append_array(a[Mesh.ARRAY_TEX_UV2])


## And the corners of a rougher one, for when home is far off. See Better.build().
func far_shade() -> Dictionary:
	if shade.size() >= corners.size() * 0.8:
		return {}
	return {FAR_SHADE: shade if not shade.is_empty() else PackedInt32Array([0, 0, 0])}


func shade_arrays() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV2] = extras
	out[Mesh.ARRAY_INDEX] = corners
	return out


## The corners of a part without the detail finer than `off`.
static func finest(parts: Array, off: float) -> PackedInt32Array:
	var best := -1.0
	for each: float in parts[1]:
		if each <= off * 1.05:
			best = maxf(best, each)
	return parts[1][best] if best >= 0.0 else parts[0][Mesh.ARRAY_INDEX]


func is_empty() -> bool:
	return points.is_empty()


## The arrays for one mesh. Change them if you must, then give them to Better.build with copies().
func arrays() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	if not marks.is_empty():
		marks.resize(points.size())
		out[Mesh.ARRAY_TEX_UV] = marks
	if sinks:
		out[Mesh.ARRAY_CUSTOM1] = feet
	out[Mesh.ARRAY_TEX_UV2] = extras
	out[Mesh.ARRAY_INDEX] = corners
	if not stuffs.is_empty():
		stuffs.resize(points.size() * 2)
		out[Mesh.ARRAY_CUSTOM0] = stuffs
	if not bones.is_empty():
		out[Mesh.ARRAY_BONES] = bones
		out[Mesh.ARRAY_WEIGHTS] = weights
	return out


## The simpler copies worth having: each at least a sixth lighter than the one before.
func copies() -> Dictionary:
	var out := {}
	var before := corners.size()
	for i in STEPS.size():
		if simpler[i].size() < before * 0.84 and not simpler[i].is_empty():
			before = simpler[i].size()
			out[STEPS[i]] = simpler[i]
	return out


func mesh() -> ArrayMesh:
	if points.is_empty():
		return ArrayMesh.new()
	var all := arrays()
	var out := Better.build(all, copies())
	if shaded and shade.size() < corners.size():
		out.set_meta("rough", Better.rough(all, shade))
	return out


## Where the glaze falls on each point of a mesh, by its own shape.
static func marks_of(a: Array) -> PackedVector2Array:
	var from: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var out := PackedVector2Array()
	out.resize(from.size())
	for i in from.size():
		out[i] = Vector2(from[i].x + from[i].y * 0.55, from[i].z + from[i].y * 0.83)
	return out


static func _turned(from: PackedVector3Array, by: Basis) -> PackedVector3Array:
	if by.is_equal_approx(Basis.IDENTITY):
		return from
	var out := Transform3D(by.inverse().transposed(), Vector3.ZERO) * from
	if not by.get_scale().is_equal_approx(Vector3.ONE):
		for i in out.size():
			out[i] = out[i].normalized()
	return out


static func _tinted(from: PackedColorArray, by: Color) -> PackedColorArray:
	var out := from.duplicate()
	for i in out.size():
		var c := out[i]
		out[i] = Color(c.r * by.r, c.g * by.g, c.b * by.b, c.a)
	return out


static func _shifted(from: PackedInt32Array, by: int) -> PackedInt32Array:
	if by == 0:
		return from
	var out := from.duplicate()
	for i in out.size():
		out[i] += by
	return out

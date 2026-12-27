class_name Rig
extends MeshInstance3D
## One drawing whose parts move: finished meshes put together into one, on a few joints. A creature or a person is one of these.
## Everything is drawn where it is at rest, in the figure's own space, and each joint says where it hinges. A joint can turn,
## shift and stretch, and it takes the joints that hang from it along. A joint shrunk to nothing hides what is on it.
## Set what you like in a frame and call show_pose() once. Nothing is made while moving.

var names := {}  ## What each joint is called, to its number.
var _parent := PackedInt32Array()
var _hinge := PackedVector3Array()
var _basis: Array[Basis] = []  ## How each is turned.
var _size := PackedVector3Array()  ## How each is stretched, before it is turned.
var _shift := PackedVector3Array()
var _whole := {}  ## Joints placed with a full transform of their own, by number.
var _bent: Array[Transform3D] = []  ## From rest to where each joint's part is now, in the figure's own space.
var least := 0.0  ## Detail finer than this is left out of parts that are moved into place, in metres.
var _bones: RID
var _stirred := true
var _shade: MeshInstance3D  ## Throws its shadow, once lighten_shadow() has been called.
var pieces: Array[MeshInstance3D] = []  ## What it is drawn as, once apart() has been called.


func _init() -> void:
	_bones = RenderingServer.skeleton_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RenderingServer.free_rid(_bones)


func _enter_tree() -> void:
	RenderingServer.instance_attach_skeleton(get_instance(), _bones)  # The node lets go of it whenever it enters the tree.
	_bend_shade.call_deferred()  # It enters the tree after this one.


## For large figures, before wear(): see Look.lighten_shadow().
func lighten_shadow() -> void:
	_shade = Look.lighten_shadow(self)
	_bend_shade()


func _bend_shade() -> void:
	for twin: MeshInstance3D in [_shade] + pieces:
		if twin and twin.is_inside_tree():
			RenderingServer.instance_attach_skeleton(twin.get_instance(), _bones)


## A new joint, hinged at this point of the figure at rest. Name the one it hangs from first.
func joint(called: String, hinge := Vector3.ZERO, from := "") -> int:
	names[called] = _parent.size()
	_parent.append(names[from] if from != "" else -1)
	_hinge.append(hinge)
	_basis.append(Basis.IDENTITY)
	_size.append(Vector3.ONE)
	_shift.append(Vector3.ZERO)
	_bent.append(Transform3D.IDENTITY)
	return names[called]


## What it is made of: a list of [mesh, joint name], or [mesh, joint name, second joint name, how much of the second], where
## the last takes a point at rest and gives 0 to 1. A Transform3D anywhere after the first moves a mesh that was drawn round
## its own middle into place. Can be called again, as when somebody changes clothes.
func wear(parts: Array) -> void:
	var whole := _joined(parts)
	mesh = whole.mesh()
	if _shade:
		_shade.mesh = Look.shade_mesh(mesh)
	RenderingServer.skeleton_allocate_data(_bones, _parent.size())
	_bend_shade()
	if is_inside_tree():
		RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_stirred = true
	show_pose()


## Wears these lists of parts as so many drawings, which still move as one. For something so large that some of it is often
## beside the picture: whoever calls it sets the layers of each of `pieces`. The whole stays in `mesh`, for whoever asks what
## shape it has, and isn't drawn.
func wear_apart(groups: Array) -> void:
	for group: Array in groups:
		var piece := MeshInstance3D.new()
		piece.mesh = _joined(group).mesh()
		piece.material_override = material_override
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.set_meta("no_shadow", true)
		pieces.append(piece)
		add_child(piece)
	layers = 0
	wear(groups.reduce(func(all: Array, group: Array) -> Array: return all + group, []))


func _joined(parts: Array) -> Join:
	var whole := Join.new()  # Keeps the simpler copies that are drawn from far off.
	whole.shaded = _shade != null
	for part: Array in parts:
		if part[0] == null or (part[0] as Mesh).get_surface_count() == 0:
			continue
		var words := part.slice(1).filter(func(w: Variant) -> bool: return not w is Transform3D)
		var to := Transform3D.IDENTITY
		for w: Variant in part.slice(1):
			if w is Transform3D:
				to = w * to
		var base := whole.points.size()
		var first: int = names[words[0]]
		var second: int = names[words[1]] if words.size() > 1 else 0
		whole.least = least if to != Transform3D.IDENTITY else 0.0
		whole.add(part[0], to, first)
		for i in range(base, whole.points.size()):
			var at := whole.points[i]
			var share: float = clampf(words[2].call(at), 0.0, 1.0) if words.size() > 2 else 0.0
			whole.bones[i * 4 + 1] = second
			whole.weights[i * 4] = 1.0 - share
			whole.weights[i * 4 + 1] = share
	return whole


# --- Moving -------------------------------------------------------------------------------------------------------


func turn(i: int, angles: Vector3) -> void:
	aim(i, Basis.from_euler(angles))


## The same for somebody who has worked the whole turning out already.
func aim(i: int, to: Basis) -> void:
	if _basis[i] != to:
		_basis[i] = to
		_stirred = true


func shift(i: int, to: Vector3) -> void:
	if _shift[i] != to:
		_shift[i] = to
		_stirred = true


## Makes what is on a joint longer or thinner, along the axes it was drawn on. Vector3.ZERO hides it.
func stretch(i: int, to: Vector3) -> void:
	if _size[i] != to:
		_size[i] = to
		_stirred = true


## Puts a part exactly here, from the space it was drawn in to the figure's own, whatever it hangs from.
func place(i: int, to: Transform3D) -> void:
	_whole[i] = to
	_stirred = true


## Works out where every part is now and tells the phone's graphics chip.
func show_pose() -> void:
	if not _stirred:
		return
	_stirred = false
	for i in _parent.size():
		var here: Transform3D
		if _whole.has(i):
			here = _whole[i]
		else:
			here = bent(i)
			if _parent[i] >= 0:
				here = _bent[_parent[i]] * here
		_bent[i] = here
		RenderingServer.skeleton_bone_set_transform(_bones, i, here)


## From rest to where this joint's part is now, in the figure's own space.
func of(i: int) -> Transform3D:
	return _bent[i]


## The same as it will be after the next show_pose(), for a joint that hangs from nothing. For limbs that start on another part.
func bent(i: int) -> Transform3D:
	var to := _basis[i] if _size[i] == Vector3.ONE else _basis[i].scaled_local(_size[i])
	return Transform3D(to, _hinge[i] + _shift[i] - to * _hinge[i])


## Where a point of a part at rest is now, in the world.
func spot(i: int, at_rest: Vector3) -> Vector3:
	return global_transform * (_bent[i] * at_rest)


## Every point of it where it is right now, in the figure's own space. For tests, which look for things going through each other.
func points() -> PackedVector3Array:
	var a := mesh.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in p.size():
		var w := weights[i * 4 + 1]
		var at := _bent[bones[i * 4]] * p[i]
		p[i] = at if w <= 0.0 else at.lerp(_bent[bones[i * 4 + 1]] * p[i], w)
	return p


## Which points make up the triangles that belong mostly to these joints, three by three.
func triangles(joints: Array) -> PackedInt32Array:
	var a := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		var v := tris[t]
		if (bones[v * 4] if weights[v * 4] >= 0.5 else bones[v * 4 + 1]) in joints:
			out.append_array([tris[t], tris[t + 1], tris[t + 2]])
	return out

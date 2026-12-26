class_name Crowd
extends Node3D
## Draws many of the same few plants cheaply. Godot picks one simpler copy for a whole joined mesh, by its nearest edge, so
## a row that starts beside the player is drawn in full to its far end. Here each plant gets the copy that its own distance
## allows, and those out of the picture are left out. All that share a shape and a copy are one draw.
##   var c := Crowd.new(look)
##   parent.add_child(c)
##   c.kind("taro 2", Better.parts_of(mesh))  # Once for each shape.
##   c.put("0_3", "taro 2", transform)  # As often as you like, in the space of `c`. The same name again moves or changes it.
##   c.drop("0_3")
## The rest happens by itself in the next frame, or at once with settle().
## A kind with only a few of it is joined with the other such kinds, because a phone also minds the number of draws.

const DOT := 1.0  ## How far off a shape may be, in dots of the picture, times what Budget says.
const CALM := 0.85  ## A plant changes to a simpler copy only when that one is this far below the limit, so that it never flickers.
const WORTH := 1400  ## Triangles that one draw may cost: a phone can do about 180 draws and 260,000 triangles.
const LIGHTER := 0.72  ## A copy is only kept if it is this much of the one before, or it would be a draw for nothing.
const FEW := 3  ## Up to this many of a kind are joined with others.
const PIECE := 12  ## Of those, how many in one joined mesh.
const SHADE_PIECE := 64  ## How many plants throw their shadow as one.
const JUMP := 2.0  ## Metres in one picture: the view was cut and didn't move.
const MOVED := 0.12  ## Metres the camera may move before it is worked out again,
const TURNED := 0.012  ## and how far it may turn. Plants that much outside the picture are drawn already.

static var _shapes := {}  ## Finished copies by kind and by whether they sink, shared by every crowd.

var plants := {}  ## Name: [kind, transform].
var kinds := {}  ## Name: Shape.
var far := false:  ## Seen from the crab's back: drawn once and without shadows, as Look.set_far does it.
	set(on):
		if on == far:
			return
		far = on
		for node: Node in get_children():
			_place(node)
var flat := false  ## It lies on the ground and throws no shadow. Set it before anything is put down.
var repicks := 0  ## How often it was worked out. For tests.
var _look: Look
var _names := []  ## The plants that are drawn from batches, in the order of what follows.
var _of: Array[Batchful] = []  ## For each its kind,
var _at: Array[Transform3D] = []  ## where it stands,
var _mid := PackedVector3Array()  ## its middle,
var _wide := PackedFloat32Array()  ## how far it reaches from there,
var _size := PackedFloat32Array()  ## how large it is beside its model,
var _now := PackedInt32Array()  ## and which copy it has. -1 is out of the picture.
var _drawn := PackedInt32Array()  ## The copy it was last drawn with, which is a finer one when few have the same.
var _batches := {}  ## Kind: Batchful.
var _joined: Array[MeshInstance3D] = []  ## The few of each, and all the shadows.
var _joined_was := {}  ## What each of those was made of, so that only what has changed is made again.
var _dirty := false
var _eye: Camera3D  ## Another camera for a moment. See look_from().
var _eye_dots := 0.0
var _seen_from := Transform3D()
var _seen_lens := Vector2.ZERO


## One kind of plant, as it is drawn: its copies from the finest to the roughest.
class Shape:
	var parts: Array  ## The arrays with only the points that are used, and the copies left in it: for joining.
	var sinks := false
	var offs := PackedFloat32Array()  ## How far each copy is from the true shape, in metres.
	var triangles := PackedInt32Array()
	var copies: Array[ArrayMesh] = []
	var shade: Array  ## The points and corners of its shadow.
	var box: AABB


## The plants of one kind in this crowd: a MultiMesh for each copy.
class Batchful:
	var shape: Shape
	var nodes: Array[MultiMeshInstance3D] = []
	var count := PackedInt32Array()  ## How many have each copy.
	var into := PackedInt32Array()  ## Which copy they are drawn with, when few of them have it.
	var next := PackedInt32Array()
	var slots: Array[PackedInt32Array] = []  ## What stands in each place of each MultiMesh, so that only changes are sent.


func _init(look: Look) -> void:
	_look = look
	process_priority = 100  # After the camera has moved.
	add_to_group("crowd")


# --- What there is ----------------------------------------------------------------------------------------------------


## Makes a shape known: `parts` is what Better.parts_of gives. `sinks` is for what is tall, and goes out of the way when it
## hides the player. Detail finer than `least` metres is left out. The name stands for the same shape in every crowd.
func kind(id: String, parts: Array, sinks := false, least := 0.0) -> void:
	if not kinds.has(id):
		kinds[id] = shape_of(id, parts, sinks, least)


## The same without reading the model again when it is known: `read` is asked for the parts only if it has to be.
func learn(id: String, read: Callable, sinks := false, least := 0.0) -> void:
	if not kinds.has(id):
		var key := _key(id, sinks, least)
		kinds[id] = _shapes[key] if _shapes.has(key) else shape_of(id, read.call(), sinks, least)


## Puts one down, or changes the one of that name.
func put(id: Variant, of_kind: String, at: Transform3D) -> void:
	assert(kinds.has(of_kind), "Tell the crowd what a %s looks like first." % of_kind)
	if plants.has(id) and plants[id][0] == of_kind and plants[id][1] == at:
		return
	plants[id] = [of_kind, at]
	_dirty = true


func drop(id: Variant) -> void:
	if plants.erase(id):
		_dirty = true


func clear() -> void:
	plants.clear()
	_dirty = true


## Does now what would be done in the next frame.
func settle() -> void:
	if _dirty:
		_sort()
	pick()


## How many of a kind are drawn with each copy just now, from the finest. For tests and counting.
func counts(of_kind: String) -> PackedInt32Array:
	return _batches[of_kind].count.duplicate() if _batches.has(of_kind) else PackedInt32Array()


## Which copy a plant has: 0 is the finest, -1 is out of the picture, -2 is joined with others.
func copy_of(id: Variant) -> int:
	var i := _names.find(id)
	return _now[i] if i >= 0 else -2


## Another camera is about to take a picture of the same world, `dots` across. Everything is drawn, as finely as that one
## needs, until this is called with null.
func look_from(camera: Camera3D, dots := 0.0) -> void:
	_eye = camera
	_eye_dots = dots
	if _dirty:
		_sort()
	pick(true)


# --- Sorting it into batches ------------------------------------------------------------------------------------------


static func _key(id: String, sinks: bool, least: float) -> String:
	return "%s %s %.4f" % [id, sinks, least]


static func shape_of(id: String, parts: Array, sinks := false, least := 0.0) -> Shape:
	var key := _key(id, sinks, least)
	if _shapes.has(key):
		return _shapes[key]
	var s := Shape.new()
	s.sinks = sinks
	s.shade = Better.rough_arrays(parts[0], Better.shade_of(parts))
	var whole: Array = parts[0].duplicate()
	if whole[Mesh.ARRAY_TEX_UV] == null:
		whole[Mesh.ARRAY_TEX_UV] = Join.marks_of(whole)
	var last := Join.finest(parts, least)
	s.copies.append(MeshKit._only(whole, last))
	s.offs.append(0.0)
	s.triangles.append(last.size() / 3)
	whole[Mesh.ARRAY_INDEX] = last
	s.parts = [whole, {}]
	var offs: Array = parts[1].keys()
	offs.sort()
	for i in offs.size():
		var corners: PackedInt32Array = parts[1][offs[i]]
		if offs[i] <= least * 1.05 or corners.is_empty() or corners.size() >= last.size():
			continue
		s.parts[1][offs[i]] = corners
		last = corners
		if corners.size() <= s.triangles[-1] * 3 * LIGHTER:
			s.copies.append(MeshKit._only(whole, corners))
			s.offs.append(offs[i])
			s.triangles.append(corners.size() / 3)
	s.box = s.copies[0].get_aabb()
	_shapes[key] = s
	return s


## Something has come or gone. Only the batches and joined meshes that it touches are made again.
func _sort() -> void:
	_dirty = false
	var by := {}
	for id: Variant in plants:
		by.get_or_add(plants[id][0], []).append(id)
	for id: String in _batches.keys():
		if not by.has(id) or by[id].size() <= FEW:
			for node in _batches[id].nodes:
				node.queue_free()
			_batches.erase(id)
	Melt.stop(self)
	var before := {}  # Those that were there keep their copy.
	for i in _names.size():
		before[_names[i]] = _now[i]
	_names.clear()
	_of.clear()
	_at.clear()
	_mid.clear()
	_wide.clear()
	_size.clear()
	_now.clear()
	var box := AABB()
	var few := [[], []]  # Those that stay, and those that sink.
	for id: String in by:
		var shape: Shape = kinds[id]
		if by[id].size() <= FEW:
			few[int(shape.sinks)].append_array(by[id])
			continue
		var b: Batchful = _batches[id] if _batches.has(id) else _batch(id, shape)
		for i in b.nodes.size():
			var many := b.nodes[i].multimesh
			if many.instance_count < by[id].size():
				many.instance_count = by[id].size() + 8
				b.slots[i].resize(many.instance_count)
			b.slots[i].fill(-1)  # The numbers mean other plants now.
		for name: Variant in by[id]:
			var at: Transform3D = plants[name][1]
			var size := at.basis.get_scale().abs()
			_names.append(name)
			_of.append(b)
			_at.append(at)
			_size.append(maxf(size.x, maxf(size.y, size.z)))
			_mid.append(at * shape.box.get_center())
			_wide.append(shape.box.size.length() * 0.5 * _size[-1] + 0.1)  # It sways a little.
			_now.append(before.get(name, -1))
			box = (at * shape.box) if _names.size() == 1 else box.merge(at * shape.box)
	for id: String in _batches:
		for node: MultiMeshInstance3D in _batches[id].nodes:
			node.multimesh.custom_aabb = box.grow(0.5)
	var wanted := {}
	for sinks: int in 2:
		_split(few[sinks], PIECE, "few %d" % sinks, wanted)
		if not flat:
			_split(plants.keys().filter(func(id: Variant) -> bool: return kinds[plants[id][0]].sinks == bool(sinks)), SHADE_PIECE, "shade %d" % sinks, wanted)
	_join_all(wanted)
	_drawn.resize(_names.size())
	_drawn.fill(-1)  # They come at once.
	_seen_lens = Vector2.ZERO  # So that it is worked out again.


func _batch(id: String, shape: Shape) -> Batchful:
	var b := Batchful.new()
	b.shape = shape
	for copy in shape.copies:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = copy
		many.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.name = "%s %d" % [id, b.nodes.size()]
		node.multimesh = many
		node.material_override = _look.tall if shape.sinks else _look.paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.set_meta("no_shadow", true)
		node.visible = false
		add_child(node)
		_place(node)
		b.nodes.append(node)
		b.slots.append(PackedInt32Array())
	b.count.resize(b.nodes.size())
	b.into.resize(b.nodes.size())
	b.next.resize(b.nodes.size())
	_batches[id] = b
	return b


## Shares some plants out among pieces that lie together, so that a piece out of the picture isn't drawn.
func _split(some: Array, most: int, called: String, wanted: Dictionary) -> void:
	if some.is_empty():
		return
	if some.size() > most:
		var low := Vector3.INF
		var high := -Vector3.INF
		for id: Variant in some:
			low = low.min(plants[id][1].origin)
			high = high.max(plants[id][1].origin)
		var axis := Vector3.AXIS_X if high.x - low.x > high.z - low.z else Vector3.AXIS_Z
		some.sort_custom(func(a: Variant, b: Variant) -> bool: return plants[a][1].origin[axis] < plants[b][1].origin[axis])
		_split(some.slice(0, some.size() / 2), most, called + "a", wanted)
		_split(some.slice(some.size() / 2), most, called + "b", wanted)
		return
	wanted[called] = some


func _join_all(wanted: Dictionary) -> void:
	for called: String in _joined_was.keys():
		if not wanted.has(called):
			_joined_was[called][1].queue_free()
			_joined_was.erase(called)
	for called: String in wanted:
		var what := []
		for id: Variant in wanted[called]:
			what.append(plants[id])
		if _joined_was.has(called) and _joined_was[called][0] == what:
			continue
		var shade := called.begins_with("shade")
		var sinks: bool = kinds[what[0][0]].sinks
		if not _joined_was.has(called):
			var node := MeshInstance3D.new()
			node.name = called
			node.material_override = _look.tall if sinks else _look.paint
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.set_meta("shade" if shade else "no_shadow", true)
			add_child(node)
			_joined_was[called] = [what, node]
			_place(node)
		_joined_was[called][0] = what
		_joined_was[called][1].mesh = _shade(what, sinks) if shade else _together(what, sinks)


func _together(what: Array, sinks: bool) -> ArrayMesh:
	var j := Join.new()
	j.sinks = sinks
	for one: Array in what:
		j.add_parts(kinds[one[0]].parts, one[1])
	return j.mesh()


## One rough mesh for all of their shadows. It never changes with the camera, so it can lie still.
func _shade(what: Array, sinks: bool) -> ArrayMesh:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var extras := PackedVector2Array()
	var feet := PackedFloat32Array()
	var corners := PackedInt32Array()
	for one: Array in what:
		var a: Array = kinds[one[0]].shade
		var at: Transform3D = one[1]
		var base := points.size()
		points.append_array(at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		normals.append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		extras.append_array(a[Mesh.ARRAY_TEX_UV2])
		for corner in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			corners.append(base + corner)
		if sinks:
			for i in a[Mesh.ARRAY_VERTEX].size():
				feet.append(at.origin.x)
				feet.append(at.origin.z)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV2] = extras
	out[Mesh.ARRAY_INDEX] = corners
	if sinks:
		out[Mesh.ARRAY_CUSTOM1] = feet
	return Better.build(out, {})


func _place(node: Node) -> void:
	if node is not GeometryInstance3D:
		return
	node.layers = 2 if far else 1
	if node.has_meta("shade"):
		node.visible = not far


# --- Choosing for each plant ------------------------------------------------------------------------------------------


func _process(_dt: float) -> void:
	if _dirty:
		_sort()
	if not _names.is_empty() and is_visible_in_tree():
		pick()


## Which copy to draw: the roughest that is no more than `dots` off, where a metre is `metre` dots wide. It keeps the one it
## has until another is clearly better.
static func level(offs: PackedFloat32Array, metre: float, dots: float, now := -1) -> int:
	var out := 0
	for i in range(1, offs.size()):
		if offs[i] * metre > (dots if i <= now else dots * CALM):
			break
		out = i
	return out


## Gives every plant the copy that suits its place in the picture. Does nothing while the camera stands still.
func pick(anyway := false) -> void:
	var view := _look.stage  # The world's picture. The things in it needn't hang under it.
	var camera := _eye if _eye else view.get_camera_3d()
	if camera == null or _names.is_empty() or not is_inside_tree():
		return
	var across: float = _eye_dots if _eye else float(view.size.x)
	var wide := camera.get_camera_projection().x.x  # One over half the width of the picture a metre away.
	var from := global_transform.affine_inverse() * camera.global_transform
	var lens := Vector2(wide * across * 0.5, DOT * (1.0 if _eye else view.mesh_lod_threshold))
	if not anyway and lens.is_equal_approx(_seen_lens) and from.origin.distance_squared_to(_seen_from.origin) < MOVED * MOVED \
			and from.basis.z.distance_squared_to(_seen_from.basis.z) < TURNED * TURNED and from.basis.x.distance_squared_to(_seen_from.basis.x) < TURNED * TURNED:
		return
	var soft := _eye == null and not anyway and not far and Melt.has_room(1) and from.origin.distance_squared_to(_seen_from.origin) < JUMP * JUMP
	if not soft:
		Melt.stop(self)
	var left := {}  # Kind: by the copy it had, where those stand that get another.
	_seen_from = from
	_seen_lens = lens
	repicks += 1
	for id: String in _batches:
		_batches[id].count.fill(0)
	var eye := from.affine_inverse()
	var high := camera.get_camera_projection().y.y
	var side := sqrt(1.0 + 1.0 / (wide * wide))  # How much further a plant reaches across a slanting edge.
	var top := sqrt(1.0 + 1.0 / (high * high))
	for i in _names.size():
		var p := eye * _mid[i]
		var r := _wide[i]
		var deep := -p.z
		var spare := r + MOVED + TURNED * p.length()
		if _eye == null and (deep < -spare or absf(p.x) > deep / wide + spare * side or absf(p.y) > deep / high + spare * top):
			_now[i] = -1
			continue
		var b := _of[i]
		var l := level(b.shape.offs, _size[i] * lens.x / maxf(deep - r, 0.05), lens.y, _now[i])
		_now[i] = l
		b.count[l] += 1
	for id: String in _batches:
		_gather(_batches[id])
	for i in _names.size():
		if _now[i] < 0:
			_drawn[i] = -1
			continue
		var b := _of[i]
		var l := b.into[_now[i]]
		var had := _drawn[i]
		_drawn[i] = l
		if soft and had >= 0 and had != l:
			if not left.has(b):
				left[b] = {}
			if not left[b].has(had):
				var places: Array[Transform3D] = []
				left[b][had] = places
			left[b][had].append(_at[i])
		var k := b.next[l]
		b.next[l] = k + 1
		if b.slots[l][k] != i:
			b.slots[l][k] = i
			b.nodes[l].multimesh.set_instance_transform(k, _at[i])
	for id: String in _batches:
		var b: Batchful = _batches[id]
		for l in b.nodes.size():
			var many := b.nodes[l].multimesh
			if many.visible_instance_count != b.next[l]:
				many.visible_instance_count = b.next[l]
				b.nodes[l].visible = b.next[l] > 0
	for b: Batchful in left:
		for had: int in left[b]:
			var many: int = left[b][had].size() * b.shape.triangles[had]
			if Melt.has_room(many):
				Melt.many(self, b.shape.copies[had], left[b][had], many, _look, b.shape.sinks)


## A copy that only a few plants have is not worth a draw of its own: they are drawn with the next finer one in use.
static func _gather(b: Batchful) -> void:
	var finer := -1
	for l in b.count.size():
		b.next[l] = 0
		b.into[l] = l
		if b.count[l] == 0:
			continue
		if finer >= 0 and b.count[l] * (b.shape.triangles[finer] - b.shape.triangles[l]) < WORTH:
			b.into[l] = finer
		else:
			finer = l

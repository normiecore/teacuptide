class_name Melt
extends Node3D
## Things lose detail softly. What was drawn a moment ago is drawn once more, just in front of what takes its place, and
## goes away grain by grain. The new one is there from the start and never see-through, so nothing flickers, and it works
## the same whether something gets simpler or finer. Only what changes is drawn twice, and only for a moment.
##   Melt.of(parent, mesh, look, tall)  # In the space of `parent`.
##   Melt.many(parent, mesh, places, look, tall)
##   Melt.turn(node, on, look)          # Shows or hides all of something, wherever it stands.

const SECONDS := 0.3
const DOT := 0.0012  ## A dot of the picture is about a thousandth of its distance wide.
const NEAREST := 1.4  ## Dots that something may lie in front of what takes its place. Any more, and it covers what stands on it or beside it.
const MOST := 20000  ## Triangles that may be melting at one time. What comes on top of that changes at once,
const ALONE := 30000  ## but a full patch of the garden may, when nothing else does.
const FEW := 10  ## Pieces that may be melting at one time, for each is one more thing to draw.

static var going := 0  ## Pieces just now,
static var drawn := 0  ## and their triangles.
static var off := false  ## For counting and comparing.

var _is: GeometryInstance3D
var _triangles := 0
var _gone := 0.0
var _seconds := SECONDS
var _comes := false  ## It is the thing itself, on its way in.
var _paint: Material


## Whether there is room for so many triangles more.
static func has_room(triangles: int) -> bool:
	return not off and triangles > 0 and going < FEW and drawn + triangles <= (ALONE if going == 0 else MOST)


## By which part of its distance something that melts lies in front, when a shape may be `off` dots off. What is rougher than
## that shows through a little sooner, which nobody sees.
static func nearer(off: float) -> float:
	return DOT * minf(off, NEAREST)


## `ground` is for what others stand on. It melts exactly where it lies, or it would hide them for that moment.
static func of(parent: Node3D, mesh: Mesh, triangles: int, look: Look, tall := false, ground := false) -> void:
	var one := MeshInstance3D.new()
	one.mesh = mesh
	if ground:
		one.set_instance_shader_parameter("front", 0.0)
	_start(parent, one, triangles, look, tall)


static func many(parent: Node3D, mesh: Mesh, places: Array[Transform3D], triangles: int, look: Look, tall := false) -> void:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = mesh
	all.instance_count = places.size()
	for i in places.size():
		all.set_instance_transform(i, places[i])
	var one := MultiMeshInstance3D.new()
	one.multimesh = all
	_start(parent, one, triangles, look, tall)


static func _start(parent: Node3D, one: GeometryInstance3D, triangles: int, look: Look, tall: bool) -> void:
	var melt := Melt.new()
	melt._is = one
	melt._triangles = triangles
	one.material_override = look.melting_tall if tall else look.melting
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	one.set_meta("no_shadow", true)
	melt.add_child(one)
	parent.add_child(melt)
	going += 1
	drawn += triangles


## Hides something grain by grain, or lets it come back the same way. `visible` says at once how it will be.
static func turn(node: Node3D, on: bool, look: Look, seconds := SECONDS) -> void:
	if node.visible == on:
		return
	var parts: Array[MeshInstance3D] = []
	for part: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if part is MeshInstance3D and part.mesh and (part.material_override == look.paint or part.has_meta("comes")):
			parts.append(part)
	if on:
		node.visible = true
	for part in parts:
		var many := _triangles_in(part.mesh)
		if part.has_meta("comes"):  # It was still coming.
			part.get_meta("comes")._let_be()
		if not part.is_visible_in_tree() or not has_room(many):
			continue
		if on:
			var melt := Melt.new()
			melt._is = part
			melt._triangles = many
			melt._comes = true
			melt._paint = look.paint
			melt._seconds = seconds
			part.material_override = look.melting
			part.set_instance_shader_parameter("melt", 1.0)
			part.set_meta("comes", melt)
			part.add_child(melt)
			going += 1
			drawn += many
		else:
			var one := MeshInstance3D.new()
			one.mesh = part.mesh
			var beside: Node3D = node.get_parent()
			_start(beside, one, many, look, false)
			var melt: Melt = beside.get_child(-1)
			melt.transform = beside.global_transform.affine_inverse() * part.global_transform
			melt._seconds = seconds
	if not on:
		node.visible = false


static func _triangles_in(mesh: Mesh) -> int:
	var out := 0
	for i in mesh.get_surface_count():
		if mesh is ArrayMesh:
			out += (mesh.surface_get_array_index_len(i) if mesh.surface_get_array_index_len(i) > 0 else mesh.surface_get_array_len(i)) / 3
	return out


## It is all there, and the same as ever.
func _let_be() -> void:
	if _comes and is_instance_valid(_is) and _is.has_meta("comes") and _is.get_meta("comes") == self:
		_is.material_override = _paint
		_is.set_instance_shader_parameter("melt", null)
		_is.remove_meta("comes")
	_comes = false
	if get_parent():
		get_parent().remove_child(self)
	queue_free()


## Those of one parent are gone at once: what they show has moved, or another camera is about to look.
static func stop(parent: Node3D) -> void:
	for each in parent.get_children():
		if each is Melt:
			parent.remove_child(each)
			each.queue_free()


func _process(dt: float) -> void:
	_gone += dt / _seconds
	if _gone >= 1.0:
		if _comes:
			_let_be()
			return
		get_parent().remove_child(self)
		queue_free()
		return
	_is.set_instance_shader_parameter("melt", 1.0 - _gone if _comes else _gone)


func _exit_tree() -> void:
	going -= 1
	drawn -= _triangles

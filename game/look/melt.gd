class_name Melt
extends Node3D
## Things lose detail softly. What was drawn a moment ago is drawn once more, just in front of what takes its place, and
## goes away grain by grain. The new one is there from the start and never see-through, so nothing flickers, and it works
## the same whether something gets simpler or finer. Only what changes is drawn twice, and only for a moment.
##   Melt.of(parent, mesh, look, tall)  # In the space of `parent`.
##   Melt.many(parent, mesh, places, look, tall)

const SECONDS := 0.3
const MOST := 20000  ## Triangles that may be melting at one time. What comes on top of that changes at once,
const ALONE := 30000  ## but a full patch of the garden may, when nothing else does.
const FEW := 10  ## Pieces that may be melting at one time, for each is one more thing to draw.

static var going := 0  ## Pieces just now,
static var drawn := 0  ## and their triangles.
static var off := false  ## For counting and comparing.

var _is: GeometryInstance3D
var _triangles := 0
var _gone := 0.0


## Whether there is room for so many triangles more.
static func has_room(triangles: int) -> bool:
	return not off and triangles > 0 and going < FEW and drawn + triangles <= (ALONE if going == 0 else MOST)


static func of(parent: Node3D, mesh: Mesh, triangles: int, look: Look, tall := false) -> void:
	var one := MeshInstance3D.new()
	one.mesh = mesh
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


## Those of one parent are gone at once: what they show has moved, or another camera is about to look.
static func stop(parent: Node3D) -> void:
	for each in parent.get_children():
		if each is Melt:
			parent.remove_child(each)
			each.queue_free()


func _process(dt: float) -> void:
	_gone += dt / SECONDS
	if _gone >= 1.0:
		get_parent().remove_child(self)
		queue_free()
		return
	_is.set_instance_shader_parameter("melt", _gone)


func _exit_tree() -> void:
	going -= 1
	drawn -= _triangles

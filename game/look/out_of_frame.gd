class_name OutOfFrame
extends Node
## Leaves out large things that are beside the picture. Godot does that by itself, but with a box that lies square to the
## world. Everything at home stands at a slant to that, for the crab faces another way at every landing, so the box round a
## strip of garden is far larger than the strip, and strips that nobody could see were drawn whole. This looks at the box
## that lies along with the thing. It only works while the view moves.
##   look.beside.watch(node)  # Every drawing directly under this node, whatever is put there later.

const MARGIN := 0.3  ## Metres a leaf may sway, and the home move between two looks, beyond the box.
const TURNED := 0.0015  ## Radians the view may turn before it looks again, and metres it may go.
const WENT := 0.04
const AGAIN := 0.25  ## Seconds until it looks again in any case, for what was changed meanwhile.

var _parents: Array[Node3D] = []
var _from := Transform3D(Basis.IDENTITY, Vector3.INF)
var _fov := 0.0
var _wait := 0.0
var _whole := 0


func _init() -> void:
	process_priority = 100  # After the view has been moved for this frame.


func watch(parent: Node3D) -> void:
	_parents.append(parent)


func _process(dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _whole > 0:
		return
	_wait -= dt
	var at := camera.get_camera_transform()
	if _wait > 0.0 and is_equal_approx(_fov, camera.fov) and at.origin.distance_squared_to(_from.origin) < WENT * WENT and at.basis.x.distance_squared_to(_from.basis.x) < TURNED * TURNED and at.basis.y.distance_squared_to(_from.basis.y) < TURNED * TURNED:
		return
	_wait = AGAIN
	_from = at
	_fov = camera.fov
	_look(camera.get_frustum())


func _look(sides: Array[Plane]) -> void:
	for i in range(_parents.size() - 1, -1, -1):
		if not is_instance_valid(_parents[i]):
			_parents.remove_at(i)
			continue
		for node in _parents[i].get_children():
			if node is MeshInstance3D and node.mesh and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and node.is_visible_in_tree():
				RenderingServer.instance_set_visible(node.get_instance(), not is_beside(node.get_aabb(), node.global_transform, sides))


## Draws everything, for a picture taken from somewhere else. Call it with false after that picture.
func show_all(on: bool) -> void:
	_whole = maxi(0, _whole + (1 if on else -1))
	_wait = 0.0
	if on:
		_look([])


func is_off() -> bool:
	return _whole > 0


## Whether a box is wholly beyond one side of the picture.
static func is_beside(box: AABB, to: Transform3D, sides: Array[Plane], margin := MARGIN) -> bool:
	var middle := to * box.get_center()
	var half := box.size * 0.5
	var x := to.basis.x * half.x
	var y := to.basis.y * half.y
	var z := to.basis.z * half.z
	for side in sides:
		var n := side.normal
		if side.distance_to(middle) > absf(n.dot(x)) + absf(n.dot(y)) + absf(n.dot(z)) + margin:
			return true
	return false

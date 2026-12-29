class_name ClearWay
extends RefCounted
## Leaves out of the picture whatever stands between a closer view and what it is of, until the view goes back: things,
## plants, houses, animals and people. For play/close_up.gd and play/pastimes.gd, which call hide() while the old picture still lies
## over the new one, so that nothing is seen to vanish.

const ACROSS := 7  ## Lines from the eye to the picture round the work, from side to side
const DOWN := 9  ## and from top to bottom.
const NEARLY := 0.94  ## How far along them something is still in front.
const LOW := 0.06  ## Metres over the ground. What lies flatter is never in the way.
const EAVES := 0.45  ## How far a house and its open door reach past its squares.
const HIGH := 3.8  ## And how high one storey is with its roof.

var game: Node
var _things: Array[int] = []
var _others: Array[Node3D] = []
var _houses: Array[Node3D] = []


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return not (_things.is_empty() and _others.is_empty() and _houses.is_empty())


## `eye` looks at `at`, both in the world, and `high` metres fit in its picture from top to bottom there. `lift` is how far
## over `at` the middle of the picture is and `floor_` the ground under it. Things with a uid in `keeps` stay, and whoever is in `others` is looked at too.
func hide(eye: Vector3, at: Vector3, high: float, lift: float, floor_: float, keeps: Array, others: Array[Node3D]) -> void:
	var rays := _rays(eye, at, high, lift, floor_)
	for each in others:
		if is_instance_valid(each) and each.is_visible_in_tree() and _meets(CloseUp.room_of(each), eye, rays):
			each.visible = false
			_others.append(each)
	if game.shore:
		return
	var home: Home = game.here_home()
	var far := eye.distance_to(at) + 3.0
	for uid: int in home.things:
		var thing: Node3D = home.things[uid]
		if uid in keeps or not thing.is_visible_in_tree() or thing.global_position.distance_to(at) > far:
			continue
		var room := CloseUp.room_of(thing)
		if room.size.y > LOW and _meets(room, eye, rays):
			home.show_thing(uid, false)
			_things.append(uid)
	if not game.rooms.on():
		_houses = home.houses.in_the_way(home.to_local(at), func(room: AABB) -> bool: return _meets(home.global_transform * room, eye, rays))
		for house in _houses:
			house.visible = false


func bring_back() -> void:
	for uid in _things:
		if game.here_home().things.has(uid):
			game.here_home().show_thing(uid, true)
	_things.clear()
	for each: Array in [_others, _houses]:
		for node: Variant in each:
			if is_instance_valid(node):
				node.visible = true
		each.clear()


## Where lines from the eye through the whole picture end, just before the work. Nothing under the ground, and not what a tray covers.
func _rays(eye: Vector3, at: Vector3, high: float, lift: float, floor_: float) -> PackedVector3Array:
	var shape: Vector2 = game.get_viewport().get_visible_rect().size
	var wide := high * shape.x / shape.y
	var middle := at + Vector3(0, lift, 0)
	var ahead := (middle - eye).normalized()
	var across := ahead.cross(Vector3.UP).normalized()
	var up := across.cross(ahead)
	var out := PackedVector3Array()
	for i in ACROSS:
		for j in DOWN:
			var to := middle + across * wide * (float(i) / (ACROSS - 1) - 0.5) + up * high * (0.5 - float(j) / (DOWN - 1))
			if to.y > floor_ + LOW or j == 0:
				out.append(eye.lerp(to, NEARLY))
	return out


static func _meets(room: AABB, eye: Vector3, rays: PackedVector3Array) -> bool:
	if room.has_point(eye):
		return true
	for to in rays:
		if room.intersects_segment(eye, to):
			return true
	return false

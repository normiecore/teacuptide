class_name ClearSide
extends RefCounted
## Finds the side from which somebody is best seen up close: in front of them, with nothing between, and with nothing large
## beside the view that would fill the picture. For play/close_up.gd.
## What stands about is asked for its real shape, so a post hides less than a house, and one can look in under a branch.
## Shapes take a while to make. learn() makes those round the player one at a time, ahead of any talk.

const SIDES := 24  ## How many it looks from.
const HIGHER := [0.0, 0.2, 0.42]  ## Radians it may look down more steeply, to see over something.
const HIGHEST := [0.6, 0.8]  ## And for something large that the giant crab lies in front of.
const ASIDE := [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.1, -1.1]  ## Radians that work may be seen from beside where the player is.
const ROUND := 9.0  ## Metres from somebody that things matter.
const LEARNS := 6.0  ## And from the player.
const BODY := [[0.0, 0.42, 1.0], [-0.16, 0.34, 0.5], [0.16, 0.34, 0.5], [0.0, 0.1, 0.8], [-0.32, 0.2, 0.7], [0.32, 0.2, 0.7], [0.0, -0.3, 0.4]]  ## Where on them it looks, across and up, and what that is worth: their face the most, and their feet the least.
const EYE := 0.75  ## The giant crab's own eyes, from the middle out, before CrabModel.SIZE.
const LOW := 1.2  ## The view stays this far above the ground, as in View.follow.

var game: Node
var _shapes := {}  ## Mesh to TriangleMesh.
var _of: Node  ## The beach or garden they are from. Let go of with it.
var _learnt := Vector3.INF
var _to_learn: Array[Mesh] = []


func _init(main: Node) -> void:
	game = main


func _place() -> Node3D:
	return game.shore if game.shore else game.home


## One shape a frame, for wherever the player stands still.
func learn() -> void:
	var here: Vector3 = game.person.global_position
	_keep_to(_place())
	if _of == null or game.walker.is_walking() or not game.take_turn():
		return
	if here.distance_to(_learnt) > 2.0:
		_learnt = here
		_to_learn.clear()
		for m in _standing(here, LEARNS, []):
			if not _shapes.has(m.mesh) and m.mesh not in _to_learn:
				_to_learn.append(m.mesh)
	elif not _to_learn.is_empty():
		_shape_of(_to_learn.pop_back())


func _keep_to(place: Node) -> void:
	if place != _of:
		_shapes.clear()
		_to_learn.clear()
		_learnt = Vector3.INF
		_of = place


## `who` has at (their middle, in the world), tall, wide, high (metres in the picture from top to bottom), distance, pitch,
## now (where the view is from), reach (how far it can turn from there without a loss), front (which way they look best, or INF), eases (how far off that is as good), and aside,
## which is where the player stands. Whatever is in `out` is no hindrance. Gives [yaw, pitch].
func best(who: Dictionary, out: Array) -> Array:
	_keep_to(_place())
	var ways := []
	for i in SIDES:
		var yaw: float = who.now + i * TAU / SIDES
		var turned := absf(wrapf(yaw - who.now, -PI, PI))
		var cost := 0.35 * turned
		if turned > who.reach:
			cost += 2.0
		if who.front < INF:
			cost += 1.6 * maxf(0.0, absf(wrapf(yaw - who.front, -PI, PI)) - who.eases)
		if who.aside < INF:  # The player stands there.
			cost += 1.5 * maxf(0.0, 0.5 - absf(wrapf(yaw - who.aside, -PI, PI)))
		for more: float in HIGHER:
			ways.append([cost + 1.4 * more, yaw, who.pitch + more])
	ways.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var near := _shapes_near(who.at, out)
	var least := INF
	var found := [who.now, who.pitch]
	for way: Array in ways:
		if way[0] >= least:  # Nothing that is still to come can be better.
			break
		var cost: float = way[0] + _hindered(who, way[1], way[2], near)
		if cost < least and game.view.sight.is_valid():  # It would go higher by itself, to look over a hill.
			cost += 1.4 * game.view._steeper(who.at, Vector3(sin(way[1]), 0, cos(way[1])), who.distance, way[2])
		if cost < least:
			least = cost
			found = [way[1], way[2]]
	return found


## For something that is worked at or looked into, seen from `front` or as near to it as can be: [yaw, pitch]. Nearly all that
## stands about can be left out of the picture, but not the giant crab, and not the ground of a higher terrace. With `plain`
## neither of its eyes looks on from right behind the work, if that takes only a small step aside. `all` are points that should
## be seen as well as the middle, for something large.
func nearest(at: Vector3, front: float, pitch: float, distance: float, plain := false, all := []) -> Array:
	_keep_to(_place())
	var ways := []
	for off: float in ASIDE:
		for more: float in HIGHER if all.is_empty() else HIGHER + HIGHEST:
			ways.append([0.5 * absf(off) + 1.4 * more, front + off, pitch + more])
	ways.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var crab := _crab()
	var least := INF
	var found := [front, pitch]
	for way: Array in ways:
		if way[0] >= least:
			break
		var out := Vector3(sin(way[1]) * cos(way[2]), sin(way[2]), cos(way[1]) * cos(way[2]))
		var eye := at + out * distance
		var cost: float = way[0]
		if game.shore == null and not game.rooms.on():
			var ground: float = game._floor_under(eye) + LOW
			cost += maxf(0.0, ground - eye.y)
			eye.y = maxf(eye.y, ground)
			if _is_shut(eye, at, crab) or _is_shut(eye, at + Vector3(out.z, 0, -out.x) * 0.3, crab) or _is_shut(eye, at - Vector3(out.z, 0, -out.x) * 0.3, crab):
				cost += 4.0
			for each: Vector3 in all:
				if _is_shut(eye, each, crab):
					cost += 1.5
			if game.home.is_under_ground(eye, at):
				cost += 4.0
			if plain:
				for i in 2:
					var to: Vector3 = game.crab.eye(i) - eye
					cost += 0.4 * maxf(0.0, 1.0 - absf(wrapf(atan2(-to.x, -to.z) - way[1], -PI, PI)) / 0.3)
		if cost < least:
			least = cost
			found = [way[1], way[2]]
	return found


## How far to turn from `yaw` so that whoever looks out from there has so many metres before them: the first of these turns that
## does, or else the one with the most room.
func open_way(eye: Vector3, yaw: float, room: float, turns: Array) -> float:
	_keep_to(_place())
	var near := _shapes_near(eye, [game.person, game.nipper.body])
	var most := -1.0
	var found := 0.0
	for off: float in turns:
		var free := 1.0
		for side: float in [-0.2, 0.0, 0.2]:
			for down: float in [0.0, 0.25]:
				var to := Vector3(-sin(yaw + off + side), -down, -cos(yaw + off + side)) * room
				while free > 0.1 and (_is_shut(eye, eye + to * free, near) or game.shore == null and game.home.covers(eye, eye + to * free)):
					free -= 0.25
		if free > most + 0.01:
			most = free
			found = off
		if free >= 1.0:
			break
	return found


## The giant crab, which can't be left out of any picture.
func _crab() -> Array:
	var near := []
	for part: Array in game.crab.limbs() + [game.crab.head()]:
		near.append([part[1], (part[0] as Transform3D).affine_inverse()])
	var wide: float = EYE * CrabModel.SIZE
	for i in 2:  # They look about, so not by their exact shape.
		near.append([AABB(-Vector3.ONE * wide, Vector3.ONE * wide * 2.0), Transform3D(Basis(), -game.crab.eye(i))])
	return near


func _shapes_near(at: Vector3, out: Array) -> Array:
	var near := []
	for m in _standing(at, ROUND, out):
		var shape := _shape_of(m.mesh)
		if shape:
			near.append([shape, m.global_transform.affine_inverse()])
	return near + _crab()


## How badly what stands about would spoil the view from there.
func _hindered(who: Dictionary, yaw: float, pitch: float, near: Array) -> float:
	var at: Vector3 = who.at
	var eye := at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(who.distance)
	var floor_: float = game._floor_under(eye) + LOW if game.shore else -INF
	var cost := maxf(0.0, floor_ - eye.y)
	eye.y = maxf(eye.y, floor_)
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	for to: Array in BODY:
		if _is_shut(eye, at + across * float(to[0]) * float(who.wide) + Vector3(0, float(to[1]) * float(who.tall), 0), near):
			cost += to[2]
	var side: float = float(who.high) * 0.19
	for to: Vector2 in [Vector2(-side, 0), Vector2(side, 0), Vector2(-side, side * 1.5), Vector2(side, side * 1.5), Vector2(-side, -side), Vector2(side, -side)]:  # And the picture round them, as far as somewhat before them.
		if _is_shut(eye, eye.lerp(at + across * to.x + Vector3(0, to.y, 0), 0.8), near):
			cost += 0.55
	for x: float in [-side, side]:  # Something large right behind them is dull to look at.
		if _is_shut(eye, eye.lerp(at + across * x + Vector3(0, side * 1.4, 0), 1.7), near):
			cost += 0.3
	return cost


## Whether this one thing covers a part of them from there.
func covers(thing: Node3D, who: Dictionary, eye: Vector3) -> bool:
	var near := []
	for m: Node in [thing] + thing.find_children("*", "MeshInstance3D", true, false):
		if m is MeshInstance3D and m.mesh and m.is_visible_in_tree():
			var shape := _shape_of(m.mesh)
			if shape:
				near.append([shape, m.global_transform.affine_inverse()])
	var at: Vector3 = who.at
	var across := Vector3(eye.z - at.z, 0, at.x - eye.x).normalized()
	for x: float in [-0.36, -0.24, -0.12, 0.0, 0.12, 0.24, 0.36]:  # A post is thin.
		for y: float in [0.4, 0.2, -0.05]:
			if _is_shut(eye, at + across * x * float(who.wide) + Vector3(0, y * float(who.tall), 0), near):
				return true
	return false


const PARTS := [Vector2.ZERO, Vector2(0, 0.3), Vector2(0, -0.25), Vector2(-0.35, 0), Vector2(0.35, 0)]  ## Where on somebody small it looks, as parts of their height,
const ENOUGH := 2  ## and how many of these must be free, for them to be made out.


## Whether somebody can be made out from an eye, past whatever solid stands about. `at` is their middle. `things` is from
## solid_round(), for who asks from several places.
func can_see(eye: Vector3, at: Vector3, high: float, things: Array) -> bool:
	var across := Vector3(eye.z - at.z, 0, at.x - eye.x).normalized()
	var free := 0
	for part: Vector2 in PARTS:
		var to := at + (across * part.x + Vector3(0, part.y, 0)) * high
		if not things.any(func(each: Array) -> bool: return _is_in_the_way(each, eye, to)):
			free += 1
	return free >= ENOUGH


## What could hide somebody within so many metres of a point, as [mesh, its way back from the world, its box]. Water, glass and
## mist can be seen through.
func solid_round(at: Vector3, far: float) -> Array:
	_keep_to(_place())
	var out := []
	for m in _standing(at, far, [game.person, game.nipper.body], AABB(at - Vector3.ONE * far, Vector3.ONE * far * 2.0)):
		if not _is_seen_through(m):
			out.append([m.mesh, m.global_transform.affine_inverse(), m.get_aabb()])
	return out


## Its box first: only a shape that may be in the way is made.
func _is_in_the_way(each: Array, eye: Vector3, to: Vector3) -> bool:
	var from_: Vector3 = each[1] * eye
	var to_: Vector3 = each[1] * to
	if not (each[2] as AABB).has_point(from_) and not (each[2] as AABB).intersects_segment(from_, to_):
		return false
	var shape := _shape_of(each[0])
	return shape != null and not shape.intersect_segment(from_, to_).is_empty()


static func _is_seen_through(m: MeshInstance3D) -> bool:
	for i in m.mesh.get_surface_count():
		var made_of := m.get_active_material(i)
		if made_of is BaseMaterial3D and made_of.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
		if made_of is ShaderMaterial and made_of.shader and made_of.shader.code.contains("ALPHA ="):
			return true
	return false


func _is_shut(eye: Vector3, to: Vector3, near: Array) -> bool:
	for each: Array in near:
		var its: Transform3D = each[1]
		if each[0] is AABB:
			if each[0].intersects_segment(its * eye, its * to) or each[0].has_point(its * eye):
				return true
		elif not (each[0] as TriangleMesh).intersect_segment(its * eye, its * to).is_empty():
			return true
	return false


## Everything drawn near there that isn't somebody in `out`.
func _standing(at: Vector3, far: float, out: Array, about := AABB()) -> Array[MeshInstance3D]:
	if not about.has_volume():
		about = AABB(at - Vector3(far, 2.0, far), Vector3(far * 2.0, 8.0, far * 2.0))
	var found: Array[MeshInstance3D] = []
	for m: MeshInstance3D in _of.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and about.intersects(m.global_transform * m.get_aabb()) and not _is_alive(m) \
				and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and not out.any(func(one: Node) -> bool: return one == m or one.is_ancestor_of(m)):
			found.append(m)
	return found


## Whoever walks about has moved on by the next moment, and is left out of the picture if need be.
func _is_alive(m: Node) -> bool:
	while m and m != _of:
		if m is Animal or m is PersonModel or m is NipperModel or m is Critters or m is SmallCrabs or m is Batch:  # And what is drawn joined up is there by itself as well.
			return true
		m = m.get_parent()
	return false


## Of a copy that is thrown away, because a mesh keeps its own for as long as it is there. As in play/crab_meeting.gd.
func _shape_of(mesh: Mesh) -> TriangleMesh:
	if not _shapes.has(mesh):
		_shapes[mesh] = CrabMeeting.shape_of(mesh)
	return _shapes[mesh]

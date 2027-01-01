class_name SceneGaps
extends RefCounted
## Whether any two in a scene go into each other, for tests/scene_view_test.gd and tests/scene_film.gd. It looks at the drawings as
## they are bent at that moment, not at boxes round them. Paws, arms, claws and tails may touch. Heads and bodies may not, and keep GAP between them.

const GAP := 0.06  ## Metres, for somebody of full size.
const MAY_TOUCH := ["arm", "fore", "hand", "claw", "thumb", "feeler", "tail", "leaf", "leg"]
const FACES := ["near", "still"]  ## Ways to look in which every face has to be free in the picture.

static var _kept := {}


## What is wrong in this moment, each as a line to read, or nothing.
static func faults(view: SceneView) -> Array[String]:
	var out: Array[String] = []
	var who: Array = view.actors.keys().filter(func(each: String) -> bool: return not view.now.cast[each].has("scenery"))  # What they sit on and stand in front of.
	var clouds := {}
	for i in who.size():
		for j in range(i + 1, who.size()):
			var a: Node3D = view.actors[who[i]]
			var b: Node3D = view.actors[who[j]]
			if view._strings.has(who[i]) or view._strings.has(who[j]):
				continue
			if not a.is_visible_in_tree() or not b.is_visible_in_tree() or _together(view.now, who[i], who[j]):
				continue
			if not CloseUp.room_of(a).grow(GAP).intersects(CloseUp.room_of(b)):
				continue
			for each: String in [who[i], who[j]]:
				if not clouds.has(each):
					clouds[each] = cloud(view.actors[each])
			var near := nearest(clouds[who[i]], clouds[who[j]])
			if near < GAP:
				out.append("%s and %s are %.3f m apart" % [who[i], who[j], near])
	var s: Dictionary = view.now.shots[view.shot]
	if s.frame in FACES:
		var on: Array = s.on.filter(func(each: String) -> bool: return view.actors[each] is Animal or view.actors[each] is PersonModel)
		for i in on.size():
			for j in range(i + 1, on.size()):
				var both := face_on_screen(view, on[i]).intersection(face_on_screen(view, on[j]))
				if both.size.x > 2.0 and both.size.y > 2.0:
					out.append("the face of %s is over that of %s by %d" % [on[i], on[j], both.size.x])
	return out


## Those who belong together by being held, or because one stands on or in the other: "on" in the cast is a list of those.
static func _together(scene: Dictionary, a: String, b: String) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var on: Variant = scene.cast[pair[0]].get("on")
		if on is Array and pair[1] in on:
			return true
	return b in _with(scene, a) or a in _with(scene, b)


## Whoever holds it at any time in the scene.
static func _with(scene: Dictionary, a: String) -> Array:
	var out := [scene.cast[a].get("with", ""), scene.cast[a].get("sits_on", "")]
	for shot: Dictionary in scene.shots:
		for act: Dictionary in shot.get("acts", []):
			if act.who == a and act.has("with"):
				out.append(act.with)
	return out


## Every point in the world of what may not go into anything.
static func cloud(node: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if not part is MeshInstance3D or part.mesh == null or part.mesh.get_surface_count() == 0 or not part.is_visible_in_tree() or part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if node is SceneGiant and (part == node.crab._limbs or node.crab._limbs.is_ancestor_of(part)):  # Legs and claws may touch.
			continue
		if part is Rig:
			out.append_array(_of(part, func(joint: String) -> bool: return not MAY_TOUCH.any(func(t: String) -> bool: return joint.begins_with(t))))
		else:
			for s in part.mesh.get_surface_count():
				out.append_array(part.global_transform * (part.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return out


static func _of(rig: Rig, wanted: Callable) -> PackedVector3Array:
	var key := "%d %s" % [rig.mesh.get_instance_id(), wanted.get_bound_arguments()]
	if not _kept.has(key):
		var bones: PackedInt32Array = rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
		var joints := rig.names.keys().filter(wanted).map(func(n: String) -> int: return rig.names[n])
		var which := PackedInt32Array()
		for i in bones.size() / 4:
			if bones[i * 4 + (0 if weights[i * 4] >= 0.5 else 1)] in joints:
				which.append(i)
		_kept[key] = which
	var all := rig.points()
	var out := PackedVector3Array()
	for i: int in _kept[key]:
		var at := rig.global_transform * all[i]
		if (all[i] - all[0]).length() < 50.0:
			out.append(at)
	return out


## How close they come, or INF when it is more than GAP.
static func nearest(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var cells := {}
	for p in a:
		var c := Vector3i((p / GAP).floor())
		if not cells.has(c):
			cells[c] = PackedVector3Array()
		cells[c].append(p)
	var best := INF
	for p in b:
		var c := Vector3i((p / GAP).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for q: Vector3 in cells.get(c + Vector3i(x, y, z), PackedVector3Array()):
						best = minf(best, p.distance_to(q))
	return best


## Where a face is in the picture, a little smaller than it is, because round things have empty corners.
static func face_on_screen(view: SceneView, who: String) -> Rect2:
	var node: Node3D = view.actors[who]
	var rig: Rig = node.rig if node is PersonModel else node
	var box := Rect2()
	for p in _of(rig, _is_head.bind("head")):
		if view.game.view.is_position_behind(p):
			continue
		var at: Vector2 = view.game.view.unproject_position(p)
		box = box.expand(at) if box.has_area() else Rect2(at, Vector2.ONE * 0.01)
	return box.grow_individual(-box.size.x * 0.12, -box.size.y * 0.12, -box.size.x * 0.12, -box.size.y * 0.12)


static func _is_head(joint: String, _for: String) -> bool:
	return joint in ["head", "face"]

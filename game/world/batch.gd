class_name Batch
extends Node3D
## Draws many things that are standing still as one, because a phone slows down with the number of separate things
## more than with their detail. While a thing moves, its patch is drawn separately again.
##
## A patch is a square of the home, wherever that has land: one draw for its things and one for their shadow. Those out of
## the picture aren't drawn at all, and in the others every thing is as fine as its own distance asks (world/still_patch.gd).
## Once all is still, the shadows of neighbouring patches are joined again, for a shadow never needs another fineness.
## So what a home costs grows with what is in the picture and near, not with how much land there is.

const SIDE := 5.2  ## How wide and how deep a patch is, in metres. Smaller ones are no lighter, only more to draw.
const CORNER := Vector2(-7.8, 4.0)  ## Where one of them begins: the left, and the edge towards the sea.
const CALM := 1.0  ## Seconds without change before a thing is joined to its patch.
const SOON := 0.05  ## Seconds until what is left of a patch is joined up again without it. Often several things change at once.
const STILL := 0.4  ## Seconds without the eye moving before each is fitted closely to what it sees.
const STEADY := 0.6  ## Metres a second that things may drift before an eye that rests: the crab breathes.
const ROOM := 0.7  ## Metres past the edge of the picture that are drawn as finely as inside it, for an eye that rests.
const ROOM_MOVING := [1.0, 1.6]  ## The same for one that moves, and for one that moves fast, so that nothing comes into the picture before it is ready.
const AHEAD := 0.12  ## Seconds that it should last for.

const AT_ONCE := 1  ## Patches at a time that are fitted only because less or more may be drawn. The others wait their turn, each to melt.
const JUMP := 2.0  ## Metres in one picture: the view was cut and didn't move.
const JUMP_LASTS := 0.5

var _groups := {}  ## By patch, and the ground by its name: {piece, shade, wait, parts, own, job, next, done, more, patch, levels, sight, slack}. `next` is being
## joined up, `job` only fitted to what the eye sees, and with `more` there is something that isn't in it yet.
var _wide := {}  ## Shadows of several patches as one, by the patches: {node, of, job}. What each is of goes on having its own, for when only some fall in the picture.
var _at_rest := false  ## Nothing is left to join.
var _in := {}  ## The patch each thing is in, by uid.
var _loose := {}  ## Things that changed or moved a moment ago, and how many seconds they are still drawn by themselves.
var shades := true  ## Whether anything here throws a shadow. Not on a shell that is only seen from the beach.
var held := {}  ## Things in the hand. They are never joined.
var _look: Look
var _last: StillPatch.Sight
var _still := 0.0
var _jumped := 0.0  ## Seconds in which nothing melts, because the view was somewhere else a moment ago.
var _dot := 0.0  ## Above 0 while another picture is taken than the one on the screen: how large its dots are.


func _init(look: Look) -> void:
	_look = look
	process_priority = 100  # After the view has moved.
	add_to_group("batches")


func _exit_tree() -> void:
	for g: Dictionary in _groups.values():
		_drop(g)
	for w: Dictionary in _wide.values():
		_drop(w)


## Which patch a place at home is in.
static func patch_of(at: Vector3) -> Vector2i:
	return Vector2i(floori((at.x - CORNER.x) / SIDE), floori((CORNER.y - at.z) / SIDE))


func _group(at: Variant) -> Dictionary:
	if not _groups.has(at):
		var piece := MeshInstance3D.new()
		piece.material_override = _look.joined
		piece.visible = false
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		var shade := MeshInstance3D.new()
		shade.material_override = _look.joined
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.set_meta("shade", true)
		add_child(shade)
		_groups[at] = {"piece": piece, "shade": shade, "wait": 0.0, "parts": [], "own": [], "job": {}, "next": {}, "done": true, "patch": null, "levels": PackedByteArray(), "sight": null, "slack": INF, "dark": true, "wide": "", "more": false}
	return _groups[at]


## Something about this thing is about to change, or it is about to move.
func disturb(uid: int) -> void:
	_loose[uid] = CALM
	_at_rest = false
	if _in.has(uid):
		var g: Dictionary = _groups[_in[uid]]
		_in.erase(uid)
		_open(g, SOON)


## Joins these meshes of their own, which belong to no thing: a piece of ground and what grows on it. Call it again when
## any of them has been made anew.
func lay(called: String, ground: Array[MeshInstance3D]) -> void:
	var g := _group(called)
	_open(g)
	g.done = false
	g.own = ground


## Its things are drawn one by one again, for so many seconds.
func _open(g: Dictionary, wait := CALM) -> void:
	g.wait = wait
	_at_rest = false
	_drop(g)
	g.more = false
	if g.wide != "":
		_part(g.wide)
	Melt.stop(g.piece)
	if g.done:
		g.done = false
		g.patch = null
		g.piece.visible = false
		g.piece.mesh = null
		g.shade.mesh = null
		for thing: Variant in g.parts:  # At once, or the whole group would be missing for one frame.
			if is_instance_valid(thing):
				_show_parts(thing, true)
	g.parts = []


## Call every frame. `things` is uid to node, all children of the same parent as this. Returns whether there was
## anything left to do.
func step(dt: float, things: Dictionary) -> bool:
	for uid: int in _loose.keys():
		_loose[uid] -= dt
		if _loose[uid] <= 0.0 or not things.has(uid):
			_loose.erase(uid)
	if _in.size() + _loose.size() < things.size():
		for uid: int in things:
			if not _in.has(uid) and not _loose.has(uid):
				_in[uid] = patch_of(things[uid].position)
				_group(_in[uid]).more = true  # It is drawn by itself, and the rest as it was, until they are joined.
				_at_rest = false
	if _at_rest:
		return false
	for g: Dictionary in _groups.values():
		if not g.done:
			g.wait -= dt
	for at: Variant in _groups:
		var g: Dictionary = _groups[at]
		if g.done and not g.more and g.next.is_empty() or not g.done and g.wait > 0.0:
			continue
		if g.next.is_empty():
			_begin(g, at, things)
		elif WorkerThreadPool.is_task_completed(g.next.task):
			_finish(g)
		return true  # A little each frame, so that joining never shows as a stutter.
	_at_rest = is_joined() and not _widen()
	return not _at_rest


## Whether everything is drawn as one that can be.
func is_joined() -> bool:
	return _loose.is_empty() and _groups.values().all(func(g: Dictionary) -> bool: return g.done and not g.more and g.next.is_empty())


## What has a picture painted on it can't be joined with what has only colours, so it is always drawn by itself.
static func _has_own_paint(part: MeshInstance3D) -> bool:
	return part.mesh != null and part.mesh.has_meta("paint")


func _show_parts(thing: Node3D, on: bool) -> void:
	if thing is MeshInstance3D:  # Ground, with a shadow of its own.
		thing.layers = 1 if on else 0
		var shade := Look.shade_of(thing)
		if shade:
			shade.visible = on
		return
	for part in thing.get_children():
		if part is MeshInstance3D and not _has_own_paint(part):
			part.layers = 1 if on else 0


## The joining itself is done beside the game, so that it never shows as a stutter.
func _begin(g: Dictionary, at: Variant, things: Dictionary) -> void:
	var from := []
	var parts := []
	g.more = false
	for part: MeshInstance3D in g.own:
		parts.append(part)
		if part.mesh.get_surface_count() == 0:  # The long grass of a garden with higher ones all round it.
			continue
		from.append([_asked(part), part.transform, Look.shade_of(part) != null or part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, part.mesh.get_aabb(), 0.25 if Look.shade_of(part) else 0.0])  # As light as Look.lighten_shadow() makes it.
	for uid: int in things if at is Vector2i else {}:
		if _in.get(uid) != at or not things[uid].visible or held.has(uid):
			continue
		parts.append(things[uid])
		for part in things[uid].get_children():
			if part is MeshInstance3D and part.visible and part.mesh and part.mesh.get_surface_count() > 0 and not _has_own_paint(part):
				from.append([_asked(part), things[uid].transform * part.transform, part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, part.mesh.get_aabb(), StillPatch.SHADE_OFF])
	if from.is_empty():
		if g.done:
			_open(g)
		g.done = true
		return
	var sight := _sight(ROOM)
	var made := [null, null]  # The other thread writes here and nowhere else. Two that add to one dictionary at once can break it.
	var job := {"sight": sight, "made": made, "parts": parts}
	job.task = WorkerThreadPool.add_task(func() -> void:
		var read := {}
		for each: Array in from:
			if each[0] is Mesh:
				if not read.has(each[0]):
					read[each[0]] = Better.parts_of(each[0])
				each[0] = read[each[0]]
		var patch := StillPatch.new(from)
		made[1] = patch
		made[0] = patch.pick(sight, PackedByteArray()))
	g.next = job


## Reading the improved copies from their files can wait for the other thread. Anything else has to be asked for here.
static func _asked(part: MeshInstance3D) -> Variant:
	return part.mesh if part.mesh.has_meta("from") else Better.parts_of(part.mesh)


func _drop(g: Dictionary) -> void:
	for each: String in ["job", "next"]:
		if not g.get(each, {}).is_empty():
			WorkerThreadPool.wait_for_task_completion(g[each].task)
			g[each] = {}


func _finish(g: Dictionary) -> void:
	var made: Dictionary = g.next
	WorkerThreadPool.wait_for_task_completion(made.task)
	g.next = {}
	_drop(g)
	if g.wide != "":
		_part(g.wide)
	Melt.stop(g.piece)
	g.job = made
	g.parts = made.parts
	g.patch = made.made[1]
	g.shade.mesh = g.patch.shade if shades else null
	_show(g)
	g.piece.visible = true
	for thing: Node3D in g.parts:
		_show_parts(thing, false)
	g.done = true


# --- Shadows of several patches -------------------------------------------------------------------------------------------


## The patches whose shadows go together: four that meet, or all the ground.
static func _wide_of(at: Variant) -> String:
	return "%d %d" % [floori(at.x / 2.0), floori(at.y / 2.0)] if at is Vector2i else "ground"


## Joins the shadows of patches that are all still, one set at a time. Returns whether there was anything left to do.
func _widen() -> bool:
	if not shades:
		return false
	for key: String in _wide:
		var w: Dictionary = _wide[key]
		if not w.job.is_empty():
			if WorkerThreadPool.is_task_completed(w.job.task):
				WorkerThreadPool.wait_for_task_completion(w.job.task)
				w.node.mesh = w.job.made[0]
				w.job = {}
				_cast(w.of[0])
			return true
	var sets := {}
	for at: Variant in _groups:
		var g: Dictionary = _groups[at]
		if g.wide == "" and g.patch != null and g.patch.shade != null:
			sets.get_or_add(_wide_of(at), []).append(g)
	for key: String in sets:
		if _wide.has(key):  # One was added to those that are joined already.
			_part(key)
			return true
		if sets[key].size() < 2:
			continue
		var node := MeshInstance3D.new()
		node.material_override = _look.joined
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.set_meta("shade", true)
		node.lod_bias = 0.5  # Shown only when all of it is in the picture, so from afar. It is so wide that its near edge would keep it fine.
		node.visible = false
		add_child(node)
		var from: Array = sets[key].map(func(g: Dictionary) -> Array: return [g.patch.shade_arrays, g.patch.far_shade])
		var made := [null]
		var job := {"made": made}
		job.task = WorkerThreadPool.add_task(func() -> void: made[0] = _together(from))
		_wide[key] = {"node": node, "of": sets[key], "job": job}
		for g: Dictionary in sets[key]:
			g.wide = key
		return true
	return false


## Each throws its own shadow again.
func _part(key: String) -> void:
	var w: Dictionary = _wide[key]
	_drop(w)
	_wide.erase(key)
	w.node.queue_free()
	w.node.visible = false
	for g: Dictionary in w.of:
		g.wide = ""
		g.shade.visible = g.dark


## Shows the joined shadow only when all of it falls in the picture, so that it never costs more than those it is made of.
func _cast(g: Dictionary) -> void:
	if g.wide == "" or _wide[g.wide].node.mesh == null:
		g.shade.visible = g.dark
		return
	var w: Dictionary = _wide[g.wide]
	var all: bool = w.of.all(func(each: Dictionary) -> bool: return each.dark)
	w.node.visible = all
	for each: Dictionary in w.of:
		each.shade.visible = each.dark and not all


static func _together(from: Array) -> ArrayMesh:
	var out: Array = from[0][0].duplicate(true)
	var far := PackedInt32Array()
	for i in from.size():
		var first: int = 0 if i == 0 else out[Mesh.ARRAY_VERTEX].size()
		var each: Array = from[i][0]
		if i > 0:
			for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV2]:
				out[slot].append_array(each[slot])
			out[Mesh.ARRAY_INDEX].append_array(Join._shifted(each[Mesh.ARRAY_INDEX], first))
		far.append_array(Join._shifted(from[i][1].get(Join.FAR_SHADE, each[Mesh.ARRAY_INDEX]), first))
	return Better.build(out, {Join.FAR_SHADE: far} if far.size() < out[Mesh.ARRAY_INDEX].size() * 0.8 else {})


# --- As the eye moves ---------------------------------------------------------------------------------------------------


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var now := _sight(ROOM)
	var moved := now.since(_last, AABB(Vector3(-5, 9, -10), Vector3(10, 3, 14)) if _groups.size() < 24 else AABB(Vector3(-10, 8, -16), Vector3(20, 5, 20))) if _last != null else INF
	_jumped = JUMP_LASTS if moved > JUMP else _jumped - dt
	_still = _still + dt if moved < STEADY * dt and now.dot == _last.dot else 0.0
	_last = now
	if _still < STILL:
		now.closely = false
		now.room = clampf(moved / maxf(dt, 0.001) * AHEAD, ROOM_MOVING[0], ROOM_MOVING[1])
		now.ahead_by = now.room * 0.3
	var waiting := _groups.values().filter(func(g: Dictionary) -> bool: return g.job.get("patient", false)).size()
	_look.budget.waits = waiting > 0
	for g: Dictionary in _groups.values():
		if not g.done or g.patch == null:
			continue
		if not g.job.is_empty() and WorkerThreadPool.is_task_completed(g.job.task):
			if g.job.get("patient", false) and _has_to_wait(g.job.made[0]) and _moved_on(g, now) < 1.0:
				continue
			_refit(g)
		var late := _late(g, now)
		if late < 0.5 and (not now.closely or g.sight.closely):
			continue
		if g.job.is_empty() and _jumped <= 0.0 and late < 1.0 and _moved_on(g, now) < 0.5:  # The eye hardly moved: it is only to be simpler or finer.
			_look.budget.waits = true
			if waiting >= AT_ONCE and not Melt.off:
				continue
			waiting += 1
			_fit(g, now, true, true)
			continue
		if g.job.is_empty():
			_fit(g, now, now.closely and not g.sight.closely or absf(now.dot / maxf(g.sight.dot, 0.000001) - 1.0) > 0.05)
		if late >= 1.0:  # It was too quick: better one long frame than something rough in the picture.
			_refit(g)
			if _late(g, now) >= 1.0:  # That one was begun a while ago.
				_fit(g, now)
				_refit(g)


## How much of the way it may go without being put together again the eye has gone: from 0, and 1 is all of it.
func _late(g: Dictionary, now: StillPatch.Sight) -> float:
	var was: StillPatch.Sight = g.sight
	if was.dot == 0.0 or now.dot == 0.0:
		return 0.0 if was.dot == now.dot else 1.0
	var by := (was.dot / now.dot - 1.0) / (StillPatch.LATE - 1.0)  # Another angle of view, or another sharpness of the picture.
	by = minf(by, 0.9) if by >= 0.0 else (0.6 if by < -0.5 else 0.0)  # That can wait for a moment, and too fine for longer.
	return by + _moved_on(g, now)


## Whether what it was can't melt away yet, because too much is melting already.
static func _has_to_wait(out: Dictionary) -> bool:
	return not Melt.off and out.left != null and Melt.going > 0 and not Melt.has_room(out.left_many)


## The part of that which is the eye's own moving.
func _moved_on(g: Dictionary, now: StillPatch.Sight) -> float:
	return 0.0 if g.slack == INF else now.since(g.sight, g.patch.box) / maxf(g.slack, 0.05)


func _fit(g: Dictionary, sight: StillPatch.Sight, closely := true, patient := false) -> void:
	var patch: StillPatch = g.patch
	var was: PackedByteArray = g.levels
	var soft := _jumped <= 0.0 and (Melt.has_room(1) or patient and not Melt.off)
	var by_parts := soft and patient
	var made := [null]
	var job := {"sight": sight, "patient": patient, "made": made}
	job.task = WorkerThreadPool.add_task(func() -> void: made[0] = patch.pick(sight, was, closely, soft, by_parts))
	g.job = job


func _refit(g: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(g.job.task)
	_show(g)


func _show(g: Dictionary) -> void:
	var out: Dictionary = g.job.made[0]
	if out.mesh:
		g.piece.mesh = out.mesh
		if out.left and _jumped <= 0.0 and Melt.has_room(out.left_many):
			Melt.of(g.piece, out.left, out.left_many, _look, false, not g.own.is_empty())
	g.dark = out.dark
	_cast(g)
	g.levels = out.levels
	if out.part:  # The rest of it is still to come, so it asks again.
		g.slack = minf(g.slack, out.slack)
	else:
		g.slack = out.slack
		g.sight = g.job.sight
	g.job = {}


func _sight(room: float) -> StillPatch.Sight:
	var out := StillPatch.Sight.new()
	if not is_inside_tree():
		return out
	var view: Viewport = _look.stage  # The world's own picture, or the one that this home is shown in by itself.
	var eye := view.get_camera_3d()
	if eye == null or eye.get_world_3d() != get_world_3d():
		view = get_viewport()
		eye = view.get_camera_3d()
	if eye == null or eye.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return out  # Nobody to be coarse for.
	var home := global_transform
	var back := home.affine_inverse()
	var at := back * eye.get_camera_transform()
	var high := 2.0 * tan(deg_to_rad(eye.fov) * 0.5)  # A metre away, and so many dots.
	out.dot = _dot if _dot > 0.0 else high / maxf(view.size.y, 1.0) * view.mesh_lod_threshold
	if _dot == 0.0 and view == _look.stage and _look.budget.now > 0.0:  # Straight to where the dial is going, so that each patch changes once.
		out.dot *= _look.budget.goal() / _look.budget.now
	out.eye = at.origin
	out.ahead = -at.basis.z.normalized()
	out.seen = at.affine_inverse()
	out.angle = deg_to_rad(eye.fov)
	out.slant = 1.0 / Vector3(high * 0.5, high * 0.5 * view.size.x / maxf(view.size.y, 1.0), 1.0).length()
	if _dot == 0.0:
		var edges := eye.get_frustum()
		for i: int in [2, 3, 4, 5, 0]:
			out.sides.append(back * edges[i])
	out.room = room
	out.sun = -(back.basis * _look.sun_basis().z).normalized()
	out.up = back.basis.y.normalized()
	out.high = home.origin.y
	return out


## Fits everything to what the eye sees now, at once.
func settle() -> void:
	_jumped = JUMP_LASTS
	for g: Dictionary in _groups.values():
		Melt.stop(g.piece)
	var now := _sight(ROOM)
	var some := _groups.values().filter(func(g: Dictionary) -> bool: return g.done and g.patch != null)
	for g: Dictionary in some:
		_drop(g)
		_fit(g, now)
	for g: Dictionary in some:
		_refit(g)


## Before a picture is taken of the world with another camera: how large one of its dots is a metre away. Everything is
## made ready for that, out of the usual picture too. After it, 0.
func suit(dot: float) -> void:
	_dot = dot
	settle()

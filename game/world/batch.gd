class_name Batch
extends Node3D
## Draws many things that are standing still as one, because a phone slows down with the number of separate things
## more than with their detail. While a thing moves, its group is drawn separately again.
## A group is a strip of the home from side to side, so that those further off can be drawn from their simpler copies.

const GROUPS := 6
const FRONT := 2.0  ## Where the first strip ends, towards the sea.
const DEEP := 2.6  ## How deep each strip is.
const FULL := 8000  ## Triangles in a strip, above which what is finer than a few millimetres is left out of it.
const MOST_PIECES := 4  ## A strip fuller than that is drawn in pieces from side to side, each as simply as its own distance allows.
const EASY := 0.5  ## How finely such a strip is drawn. 1 is to the nearest pixel of a small screen.
const SHADE_OFF := 0.075  ## How far the shape of a shadow may be from its thing, in metres.
const CALM := 1.0  ## Seconds without change before a group is joined up.

var _groups: Array[Dictionary] = []
var _in := {}  ## The group each thing is in, by uid.
var held := {}  ## Things in the hand. They are never joined.


func _init(look: Look) -> void:
	for i in GROUPS:
		var pieces: Array[MeshInstance3D] = []
		for k in MOST_PIECES:
			var piece := MeshInstance3D.new()
			piece.material_override = look.joined
			piece.visible = false
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(piece)
			pieces.append(piece)
		var shade := MeshInstance3D.new()  # One for the whole strip, so that its shadow is one draw.
		shade.material_override = look.joined
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.set_meta("shade", true)
		add_child(shade)
		_groups.append({"pieces": pieces, "shade": shade, "wait": 0.0, "parts": [], "job": {}, "done": false})


func _exit_tree() -> void:
	for g in _groups:
		_drop(g)


## Something about this thing is about to change, or it is about to move.
func disturb(uid: int) -> void:
	if _in.has(uid):
		_open(_groups[_in[uid]])
		_in.erase(uid)


## Which strip a place at home is in.
static func strip(z: float) -> int:
	return clampi(ceili((FRONT - z) / DEEP), 0, GROUPS - 1)


## Its things are drawn one by one again, until it has been calm for a while.
func _open(g: Dictionary) -> void:
	g.wait = CALM
	_drop(g)
	if g.done:
		g.done = false
		for piece: MeshInstance3D in g.pieces:
			piece.visible = false
			piece.mesh = null
		g.shade.mesh = null
		for thing: Variant in g.parts:  # At once, or the whole group would be missing for one frame.
			if is_instance_valid(thing):
				_show_parts(thing, true)
	g.parts = []


## Call every frame. `things` is uid to node, all children of the same parent as this. Returns whether there was
## anything left to do.
func step(dt: float, things: Dictionary) -> bool:
	if _in.size() < things.size():
		for uid: int in things:
			if not _in.has(uid):
				_in[uid] = strip(things[uid].position.z)
				_open(_groups[_in[uid]])
	for i in GROUPS:
		var g := _groups[i]
		if g.done:
			continue
		if g.wait == CALM:
			for uid: int in things:
				if _in.get(uid, -1) == i:
					_show_parts(things[uid], true)
		g.wait -= dt
	for i in GROUPS:
		var g := _groups[i]
		if g.done or g.wait > 0.0:
			continue
		if g.job.is_empty():
			_begin(g, i, things)
		elif WorkerThreadPool.is_task_completed(g.job.task):
			_finish(g)
		return true  # A little each frame, so that joining never shows as a stutter.
	return _groups.any(func(g: Dictionary) -> bool: return not g.done)


## What has a picture painted on it can't be joined with what has only colours, so it is always drawn by itself.
static func _has_own_paint(part: MeshInstance3D) -> bool:
	return part.mesh != null and part.mesh.has_meta("paint")


func _show_parts(thing: Node3D, on: bool) -> void:
	for part in thing.get_children():
		if part is MeshInstance3D and not _has_own_paint(part):
			part.layers = 1 if on else 0


## The joining itself is done beside the game, so that it never shows as a stutter.
func _begin(g: Dictionary, i: int, things: Dictionary) -> void:
	var from := []
	for uid: int in things:
		if _in.get(uid, -1) != i or not things[uid].visible or held.has(uid):
			continue
		g.parts.append(things[uid])
		for part in things[uid].get_children():
			if part is MeshInstance3D and part.visible and part.mesh and part.mesh.get_surface_count() > 0 and not _has_own_paint(part):
				# Reading the improved copies from their files can wait for the other thread. Anything else has to be asked for here.
				from.append([part.mesh if part.mesh.has_meta("from") else Better.parts_of(part.mesh), things[uid].transform * part.transform, part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])
	if from.is_empty():
		g.done = true
		return
	var joins: Array[Join] = []
	for k in MOST_PIECES:
		joins.append(Join.new())
	var shade := Join.new()
	g.job = {"joins": joins, "shade": shade, "task": WorkerThreadPool.add_task(func() -> void:
		var read := {}
		for each: Array in from:
			if each[0] is Mesh:
				if not read.has(each[0]):
					read[each[0]] = Better.parts_of(each[0])
				each[0] = read[each[0]]
			if each[2]:
				shade.add_shade(each[0], each[1], SHADE_OFF)
		_share(from, joins)
		for join in joins:
			join.copies())}


## Shares the things of a strip out among as many pieces as it needs, from left to right.
static func _share(from: Array, joins: Array[Join]) -> void:
	var off := 0.0
	var many := 0
	for finer: float in [0.0, Join.STEPS[0], Join.STEPS[1]]:  # Any more, and thin stems go missing from close to.
		off = finer
		many = 0
		for each: Array in from:
			many += Join.finest(each[0], off).size() / 3
		if many <= FULL:
			break
	var count := clampi(ceili(float(many) / FULL), 1, MOST_PIECES)
	from.sort_custom(func(a: Array, b: Array) -> bool: return a[1].origin.x < b[1].origin.x)
	var so_far := 0
	for each: Array in from:
		var join := joins[mini(so_far * count / maxi(many, 1), count - 1)]
		join.least = off
		join.add_parts(each[0], each[1])
		so_far += Join.finest(each[0], off).size() / 3


func _drop(g: Dictionary) -> void:
	if not g.job.is_empty():
		WorkerThreadPool.wait_for_task_completion(g.job.task)
		g.job = {}


func _finish(g: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(g.job.task)
	for k in MOST_PIECES:
		if not g.job.joins[k].is_empty():
			g.pieces[k].mesh = g.job.joins[k].mesh()
			g.pieces[k].lod_bias = EASY if g.job.joins[k].least > 0.0 else 1.0
			g.pieces[k].visible = true
	if not g.job.shade.is_empty():
		g.shade.mesh = Better.build(g.job.shade.shade_arrays(), {})
	for thing: Node3D in g.parts:
		_show_parts(thing, false)
	g.job = {}
	g.done = true

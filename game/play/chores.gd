class_name Chores
extends Node
## Things the player's person does with their hands, one after another: putting together what was made, sowing,
## watering and picking. The rules have already happened when a build or a sowing starts, so none of this makes anyone
## wait: a touch hurries it, and if the player goes elsewhere the pieces carry on by themselves.

## `kind` is build, sow, water or pick. `id` is what it is done to.
signal began(kind: String, id: String)
signal finished(kind: String, id: String)

## Seconds each kind of piece takes. See ObjectModels.pieces for what they are.
const TAKES := {"post": 0.62, "lay": 0.36, "set": 0.38, "rope": 0.52, "drape": 0.55, "hang": 0.17, "shape": 0.85, "light": 0.40,
	"dig": 0.34, "sprout": 0.36, "pat": 0.26}
const REST := 0.07  ## Between pieces.
const HURRY := 2.3  ## How much faster a piece goes in when touched.
const TUNE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]  ## Each piece plays the next note, so a finished thing has a small tune.

var game: Node
var jobs: Array[Dictionary] = []
var _errand := -1  ## The walk this last sent the person on. If it is not the newest, the player wants them elsewhere.


func _init(main: Node) -> void:
	game = main


## What the person does while a piece of this kind goes in.
static func action_for(how: String) -> String:
	return {"dig": "dig", "sprout": "pat", "pat": "pat", "shape": "pat", "rope": "tie", "drape": "tie", "hang": "tie"}.get(how, "hammer")


func busy() -> bool:
	return not jobs.is_empty()


## Whether this thing is still being put together or planted.
func has(uid: int) -> bool:
	return not _job(uid).is_empty()


func _job(uid: int) -> Dictionary:
	for job in jobs:
		if job.uid == uid and job.has("pieces"):
			return job
	return {}


# --- Starting -----------------------------------------------------------------------------------------------------


## A thing has just landed. Its materials spill out where it will stand.
func build(thing: Dictionary) -> void:
	var before := 0
	for item: Dictionary in game.sim.state.home.items:
		before += int(item.id == thing.id)
	# The first of its kind is taken slowly enough to follow. By the fourth, hands know what they are doing.
	var job := _open("build", thing, ObjectModels.pieces(game.home.drawn(thing)), 0.8 if before <= 1 else (1.0 if before < 4 else 1.3))
	var size: Vector2 = Vector2(game.content.size_of(thing.id, 0)) * 0.5
	var cost: Dictionary = game.content.objects[Hanging.of(thing.id)].cost
	var stuff := []
	for m: String in cost:
		for i in int(cost[m]):
			stuff.append(m)
	for i in stuff.size():
		var node := Node3D.new()
		job.node.add_child(node)
		game.look.put_mesh(Scenery.pickup(stuff[i]).mesh(), node)
		var a := i * TAU / stuff.size() + 0.7
		var at := Vector3(cos(a) * maxf(0.24, size.x - 0.26), 0.0, sin(a) * maxf(0.24, size.y - 0.26))
		node.rotation.y = a * 2.0
		node.scale = Vector3.ONE * 0.05
		var t := node.create_tween()
		t.tween_method(func(k: float) -> void: node.position = at * k + Vector3(0, 0.75 * sin(k * PI), 0), 0.0, 1.0, 0.30 + 0.03 * i)
		t.parallel().tween_property(node, "scale", Vector3.ONE * 0.8, 0.25)
		job.heap.append([node, at])
	game.sound.effect("place", 1.3, 0.5)


func sow(plant: Dictionary) -> void:
	var parts := PlantModels.pieces(plant.id)
	var job := _open("sow", plant, [{"how": "dig"}, {"how": "dig"}, {"how": "sprout"}, {"how": "pat"}, {"how": "pat"}], 1.0)
	job.soil = _hang(job.node, parts[0], Vector3.ZERO)
	job.soil.scale = Vector3.ONE * 0.01
	job.sprout = _hang(job.node, parts[1], Vector3.ZERO)
	_lay_by(job, 0.0)


func _open(kind: String, thing: Dictionary, pieces: Array, pace: float) -> Dictionary:
	var uid := int(thing.uid)
	var node: Node3D = game.home.things[uid]
	for part in node.get_children():
		if part.has_meta("bed"):  # What is being laid goes over it.
			continue
		if part is MeshInstance3D:
			part.visible = false
			part.set_instance_shader_parameter("ghost", 0.0)
		elif part.has_meta("stays"):  # It moves once the thing is finished.
			part.visible = false
	game.home.rising[uid] = true
	game.home.hold(uid, true)
	var job := {"kind": kind, "uid": uid, "id": thing.id, "node": node, "pieces": pieces, "made": [], "heap": [],
		"at": 0, "t": 0.0, "rest": 0.35, "pace": pace, "owed": 0, "alone": false, "state": "call", "strikes": 0}
	jobs.append(job)
	began.emit(kind, thing.id)
	return job


func is_tending(uid: int) -> bool:
	return jobs.any(func(job: Dictionary) -> bool: return job.uid == uid and not job.has("pieces"))


## Water or pick. Several can be asked for in a row and are done in that order.
func tend(plant: Dictionary, kind: String) -> void:
	for job in jobs:
		if job.uid == int(plant.uid) and job.kind == kind:
			return
	jobs.append({"kind": kind, "uid": int(plant.uid), "id": plant.id, "alone": false, "state": "call", "t": 0.0})
	began.emit(kind, plant.id)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if jobs.is_empty():
		return
	if _errand >= 0 and _errand != game.walker.errand:
		_let_be()
	var with_person := false
	for job: Dictionary in jobs.duplicate():
		if job.has("pieces") and not _still_there(job):
			_close(job)
			continue
		if job.alone:
			_put_together(job, dt, false)
			continue
		var here := not with_person
		with_person = true
		if here:
			_attend(job, dt)
		if job in jobs and job.has("pieces") and (job.owed > 0 or (here and job.state == "work")):
			_put_together(job, dt, here and job.state == "work")
	if jobs.is_empty():
		_errand = -1


func _still_there(job: Dictionary) -> bool:
	return is_instance_valid(job.node) and game.home.things.get(job.uid) == job.node


## The player has sent the person somewhere else. What was started finishes by itself, and the rest is forgotten.
func _let_be() -> void:
	_errand = -1
	for job: Dictionary in jobs.duplicate():
		if job.has("pieces"):
			job.alone = true
		else:
			jobs.erase(job)


func _attend(job: Dictionary, dt: float) -> void:
	var walker: Walker = game.walker
	match job.state:
		"call":
			if walker.is_walking() and _errand >= 0:  # Still stepping out of the way of something.
				return
			if not job.has("pieces") and has(job.uid):  # Not in the ground yet.
				return
			var thing: Dictionary = game.sim.by_uid(job.uid)
			if thing.is_empty():
				jobs.erase(job)
				return
			job.state = "walk"
			var tiles: Array[Vector2i] = [Sim.tile_of(thing)]
			if not thing.has("stage"):
				tiles = game.sim.cells(thing.id, tiles[0], int(thing.turn))
			walker.go(tiles, true, _arrive.bind(job))
			_errand = walker.errand
		"tend":
			job.t -= dt
			if job.t <= 0.0:
				jobs.erase(job)
				finished.emit(job.kind, job.id)


func _arrive(job: Dictionary) -> void:
	if job.has("pieces"):
		job.state = "work"
		return
	job.state = "tend"
	var plant: Dictionary = game.sim.by_uid(job.uid)
	if plant.is_empty():
		return
	if job.kind == "pick" and game.sim.has_gift(plant, game.clock.now()):
		job.t = 0.6
		game._pick(plant)
	elif job.kind == "water" and game.sim.can_care(plant):
		job.t = 1.25
		game._water(plant)


## Something was set down where the person stands. They step off it and then carry on.
func step_aside(to: Vector2i) -> void:
	game.walker.go([to] as Array[Vector2i], false)
	if busy() and _errand >= 0:
		_errand = game.walker.errand
		for job in jobs:
			if job.state in ["walk", "work"]:
				job.state = "call"


# --- Helping ------------------------------------------------------------------------------------------------------


## A touch on something unfinished puts its next piece in at once. Returns whether there was anything to help with.
func help(uid: int) -> bool:
	var job := _job(uid)
	if job.is_empty():
		return false
	job.owed = mini(job.owed + 1, job.pieces.size() - job.at)
	job.rest = 0.0
	game.sim.mark_seen("helped")
	return true


## Straight to the end, for when it is about to be lifted.
func finish_now(uid: int) -> void:
	var job := _job(uid)
	if not job.is_empty():
		_close(job)


func finish_all() -> void:
	for job: Dictionary in jobs.duplicate():
		if job.has("pieces"):
			_close(job)
	jobs.clear()
	_errand = -1


# --- Piece by piece -----------------------------------------------------------------------------------------------


func _put_together(job: Dictionary, dt: float, person: bool) -> void:
	dt *= job.pace * (HURRY if job.owed > 0 else 1.0)
	job.rest -= dt
	if job.rest > 0.0:
		return
	if job.at >= job.pieces.size():
		_close(job, true)
		return
	var piece: Dictionary = job.pieces[job.at]
	if job.t == 0.0:
		_begin(job, piece)
	job.t = minf(1.0, job.t + dt / TAKES[piece.how])
	if person:
		game.person.action = action_for(piece.how)
	_pose(job, piece, job.t, person)
	if job.t >= 1.0:
		job.at += 1
		job.t = 0.0
		job.strikes = 0
		job.owed = maxi(0, job.owed - 1)
		job.rest = REST if job.at < job.pieces.size() else 0.10


## One part of a thing, hung so that it can grow or turn about `pivot`. The mesh keeps its own coordinates, because
## the glaze pattern follows them and must not jump when the finished thing takes over.
func _hang(node: Node3D, mesh: Mesh, pivot: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.position = pivot
	node.add_child(holder)
	game.look.put_mesh(mesh, holder, -pivot)
	return holder


func _begin(job: Dictionary, piece: Dictionary) -> void:
	if job.kind != "build":
		return
	var low: Vector3 = piece.box.position
	var high: Vector3 = piece.box.end
	var middle := (low + high) * 0.5
	job.pivot = {"rope": Vector3(low.x, middle.y, middle.z), "drape": Vector3(middle.x, high.y, high.z), "hang": middle, "light": middle}.get(piece.how, Vector3(middle.x, low.y, middle.z))
	var dye := FurnitureModels.dye_of(game.sim.by_uid(job.uid))
	job.now = _hang(job.node, piece.mesh if dye == "" else ObjectModels._dyed(piece.mesh, job.id, dye), job.pivot)
	job.made.append(job.now)
	# It comes out of the heap, which runs out as the last piece goes in.
	job.from = Vector3(0, 0.2, 0)
	var left := floori(job.heap.size() * (1.0 - (job.at + 1.0) / job.pieces.size()) + 0.01)
	for i in job.heap.size():
		var node: Node3D = job.heap[i][0]
		if i >= left and node.visible and not node.has_meta("used"):
			node.set_meta("used", true)
			job.from = job.heap[i][1]
			var t := node.create_tween()
			t.tween_property(node, "scale", Vector3.ONE * 0.02, 0.16).set_ease(Tween.EASE_IN)
			t.tween_callback(node.hide)
	if piece.how in ["rope", "drape"]:
		game.sound.effect("rope" if piece.how == "rope" else "cloth", randf_range(0.94, 1.06), 0.7)


func _pose(job: Dictionary, piece: Dictionary, t: float, person: bool) -> void:
	if job.kind == "sow":
		_pose_sowing(job, piece, t, person)
		return
	var part: Node3D = job.now
	var pivot: Vector3 = job.pivot
	match piece.how:
		"post":
			# Up out of the heap, stood in place, then two knocks into the ground.
			var fly := smoothstep(0.0, 0.42, t)
			var down := 0.26 if t < 0.62 else (0.12 if t < 0.94 else 0.0)
			part.position = job.from.lerp(pivot, fly) + Vector3(0, 0.55 * sin(fly * PI) + down * fly, 0)
			part.rotation.z = 1.2 * (1.0 - fly)
			part.scale = Vector3.ONE * lerpf(0.4, 1.0, fly)
			_strike_at(job, t, [0.62, 0.94], "knock", 1.0, person)
		"lay", "set":
			var k := t * t * (3.0 - 2.0 * t)
			part.position = job.from.lerp(pivot, k) + Vector3(0, 0.62 * sin(k * PI) + 0.05 * (1.0 - k), 0)
			part.rotation = Vector3(0.5, 0, 0.35) * (1.0 - k)
			part.scale = Vector3.ONE * lerpf(0.4, 1.0, minf(1.0, k * 1.6))
			_strike_at(job, t, [1.0], "place", 1.15 if piece.how == "lay" else 0.72, person)
		"rope":
			part.scale = Vector3(maxf(0.02, 1.0 - pow(1.0 - t, 2.2)), 1, 1)
			_strike_at(job, t, [1.0], "", 1.0, person)
		"drape":
			var k := 1.0 - pow(1.0 - t, 2.5) + 0.10 * sin(t * PI) * t
			part.scale = Vector3(1, maxf(0.03, k), maxf(0.03, k))
			_strike_at(job, t, [0.75], "", 1.0, person)
		"hang", "light":
			var k := 1.0 + 2.7 * pow(t - 1.0, 3.0) + 1.7 * pow(t - 1.0, 2.0)
			part.scale = Vector3.ONE * maxf(0.02, k)
			_strike_at(job, t, [0.6], "tap", 1.1, person)
		"shape":
			# Pressed up out of a flat lump in three pushes.
			var up := 0.30 + 0.32 * smoothstep(0.18, 0.32, t) + 0.23 * smoothstep(0.50, 0.64, t) + 0.15 * smoothstep(0.82, 0.96, t)
			var grow := smoothstep(0.0, 0.14, t)
			part.scale = Vector3(1.0 + 0.45 * (1.0 - up), up, 1.0 + 0.45 * (1.0 - up)) * maxf(0.02, grow)
			part.rotation.y = 2.4 * (1.0 - t) * (1.0 - t)
			_strike_at(job, t, [0.20, 0.52, 0.84], "clay", 0.9, person)


## The moments a piece is hit home. Each answers with a sound, a note, and a small jolt.
func _strike_at(job: Dictionary, t: float, when: Array, what: String, pitch: float, person: bool) -> void:
	while job.strikes < when.size() and t >= when[job.strikes]:
		var last: bool = job.strikes == when.size() - 1
		var hurried: bool = job.owed > 0
		job.strikes += 1
		if what != "":
			game.sound.effect(what, pitch * (1.0 + 0.07 * job.strikes) * randf_range(0.97, 1.03), 0.85 if hurried else 0.65)
		if last:
			game.sound.effect("note", pow(2.0, TUNE[job.at % TUNE.size()] / 12.0), 0.34)
			game.buzz(0.35 if hurried else 0.15)
		if job.kind == "build":
			var node: Node3D = job.node
			var hard := 0.05 if hurried else 0.03
			node.scale = Vector3(1.0 + hard, 1.0 - hard, 1.0 + hard)
			game.home.move(job.uid).tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			if what in ["knock", "place"] and last:
				game.hands.puff(node.to_global(Vector3(job.pivot.x, 0.0, job.pivot.z)), 0.35)
		if person:
			game.person.strike = 1.0


## Where the seedling waits while its hole is dug.
func _lay_by(job: Dictionary, k: float) -> void:
	job.sprout.position = Vector3(0.36, 0.0, 0.22) * (1.0 - k) + Vector3(0, 0.55 * sin(k * PI), 0)
	job.sprout.rotation = Vector3(0, 0, -0.7) * (1.0 - k)


func _pose_sowing(job: Dictionary, piece: Dictionary, t: float, person: bool) -> void:
	match piece.how:
		"dig":
			var was := 0.01 if job.at == 0 else 0.6
			job.soil.scale = Vector3(1, 1, 1) * lerpf(was, 0.6 if job.at == 0 else 1.12, smoothstep(0.35, 0.85, t))
			if t >= 0.4 and job.strikes == 0:
				game.hands.puff(job.node.global_position, 0.4)
			_strike_at(job, t, [0.4], "scoop", 0.95 + 0.12 * job.at, person)
		"sprout":
			_lay_by(job, smoothstep(0.0, 1.0, t))
			_strike_at(job, t, [1.0], "plant", 1.05, person)
		"pat":
			var push := sin(t * PI)
			job.soil.scale = Vector3(1.0 + 0.10 * push, 1.0 - 0.45 * push, 1.0 + 0.10 * push)
			job.sprout.scale = Vector3(1.0 + 0.06 * push, 1.0 - 0.14 * push, 1.0 + 0.06 * push)
			_strike_at(job, t, [0.4], "clay", 1.15, person)


# --- Done ---------------------------------------------------------------------------------------------------------


## The finished thing takes the place of its pieces.
func _close(job: Dictionary, proudly := false) -> void:
	jobs.erase(job)
	var uid: int = job.uid
	game.home.rising.erase(uid)
	if _still_there(job):
		var node: Node3D = job.node
		for part in node.get_children():
			if part is MeshInstance3D or part.has_meta("stays"):
				part.visible = true
			else:
				part.queue_free()
		node.scale = Vector3.ONE
		game.home.hold(uid, false)
		if proudly:
			game.home.pop(uid, 0.12 if job.kind == "build" else 0.2)
			game.hands.puff(node.global_position, 0.8 if job.kind == "build" else 0.4)
			game.sound.effect("make" if job.kind == "build" else "grow", 1.0, 0.7)
			game.buzz(0.5)
			if not job.alone and job.state == "work" and game.person.action in ["hammer", "tie", "pat", "dig"]:
				game.person.action = ""
			if job.kind == "build" or game.arrange._is_new(uid):
				game.hands.keep_warm(uid)
	elif game.home.things.has(uid):
		game.home.hold(uid, false)
	else:
		game.home.release(uid)
	game.sim.mark_seen("built" if job.kind == "build" else "sown")
	finished.emit(job.kind, job.id)

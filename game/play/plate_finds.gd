class_name PlateFinds
extends Node
## The broken plate that lies somewhere at the landing where the crab rests, until it is in the satchel. Which ones there are,
## where each lies and what becomes of it is in core/plates.gd. Nothing says where it is: it glints now and then, like
## anything else that can be picked up, and it waits for ever.

const EVERY := 0.5
const OUT := 0.30  ## How far from the middle of its tile it lies, so that nobody stands on it.
const HIGH := 0.10  ## Its middle, for a finger.
const BESIDE := [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]
const BENCH := "workbench"
const BY_NOW := 14.0  ## Seconds in which they are through the door to it, or something else was wanted.

var game: Node
var _node: Node3D
var _id := ""
var _tile := Vector2i(-99, 0)
var _beach: Shore
var _look_in := 0.0
var _busy := false
var _bench_in := 0.0  ## Above nothing while they are on their way to a bench behind a door.


func _init(main: Node) -> void:
	game = main


## A new visit, or another home.
func begin() -> void:
	_clear()
	_look_in = 0.0
	_busy = false


func step(dt: float) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = EVERY
		_look_over()
	_catch_light()
	_go_on(dt)


## In a room there is nothing to find, but there may be a bench.
func step_indoors(dt: float) -> void:
	_go_on(dt)


func _clear() -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_id = ""
	_tile = Vector2i(-99, 0)


## The first of them that can be walked to today: some lie further in than anybody has been yet.
func _look_over() -> void:
	var sim: Sim = game.sim
	if _busy or sim.is_walking() or game.is_coming_in():
		return
	var land: Shore = null if game.together.away.on() else game.ashore.land()
	var next := ""
	if land:
		for id: String in Plates.here(sim):
			if stands(land, id).x > -90:
				next = id
				break
	if next == _id and (next == "" or _beach == land and is_instance_valid(_node)):
		return
	_clear()
	if next != "":
		_lay(land, next, stands(land, next))


## Its own tile, or one beside it when something has come to stand there. Far from everything if none can be walked to.
func stands(land: Shore, id: String) -> Vector2i:
	var own := Vector2i(Plates.ASHORE[id][1], Plates.ASHORE[id][2])
	for by: Vector2i in BESIDE:
		if land.can_walk(own + by) and game.tides.tile() != own + by:
			return own + by
	return Vector2i(-99, 0)


func _lay(land: Shore, id: String, at: Vector2i) -> void:
	_beach = land
	_id = id
	_tile = at
	_node = Node3D.new()
	land.add_child(_node)
	_node.position = land.at(at) + Vector3(Plates.ASHORE[id][3], 0, Plates.ASHORE[id][4]) * OUT
	_node.rotation.y = 0.5 + _tile.x
	Gather.edge(game.look.put_mesh(PlateModels.heap(id), _node), game.look)
	var star := Shore._star()
	star.name = "star"
	star.position = Vector3(0, 0.42, 0)
	star.visible = false
	_node.add_child(star)
	if land.is_far:
		for part: GeometryInstance3D in _node.find_children("*", "GeometryInstance3D", true, false):
			game.look.set_far(part)


func _catch_light() -> void:
	if not is_instance_valid(_node):
		return
	var star: Node3D = _node.get_node("star")
	var s := (fposmod(game.time() + 2.1, 5.2) - 1.1) / 0.85
	star.visible = not _busy and s > 0.0 and s < 1.0
	star.scale = Vector3.ONE * maxf(0.01, sin(clampf(s, 0.0, 1.0) * PI) * 0.8)


## Where to stand for it, or far from everything.
func tile() -> Vector2i:
	return _tile if is_instance_valid(_node) else Vector2i(-99, 0)


## How far a touch is from it, or INF when it is too far or there is nothing.
func gap(at: Vector2) -> float:
	if not is_instance_valid(_node) or _busy or game.shore == null or game.sim.walked_in == Burrows.PLACE or game.together.away.on():
		return INF
	var there: Vector3 = _node.global_position + Vector3(0, HIGH, 0)
	if there.distance_to(game.person.global_position) > CloseUp.FAR:
		return INF
	var away: float = game.screen_gap(there, at)
	return away if away < game.REACH else INF


func tap_ashore(at: Vector2) -> bool:
	if gap(at) == INF:
		return false
	game.sound.play("tap")
	game.walker.go([_tile] as Array[Vector2i], false, _reach)
	return true


func _reach() -> void:
	if _busy or not is_instance_valid(_node) or game.shore != _beach:
		return
	_busy = true
	var way: Vector3 = _node.global_position - game.person.global_position
	game.person.rotation.y = atan2(way.x, way.z) - game.shore.rotation.y
	game.person.action = "pick"
	await get_tree().create_timer(0.45).timeout
	if game.person.action == "pick":
		game.person.action = ""
	_busy = false
	if not is_instance_valid(_node) or game.shore != _beach or not Plates.find(game.sim, _id):
		return
	game.sound.play("pick")
	game.sound.effect("clink", 0.5, 0.9)
	var node := _node
	_node = null
	_clear()
	node.get_node("star").queue_free()
	game.into_satchel(node, node.queue_free)
	if game.sim.seen("plate_found"):
		game.hud.got(game.words.plates.name)
	else:
		game.sim.mark_seen("plate_found")
		game.nipper.say(game.words.plates.found)
	game.save()


# --- At home ----------------------------------------------------------------------------------------------------------


func can_be_mended() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.PROW] and not game.together.away.on() and Rooms.items(game.sim).any(func(i: Dictionary) -> bool: return i.id == BENCH)


func to_mend() -> void:
	game.hud.cloth.open = false
	if game.travel.seated:
		game.travel.leave()
	to_a_bench()


## Over to a workbench with it: the one that is here, or else the one they have behind another door, and through that door. With
## none at all it says so, and opens the satchel where one is, or where one is made.
func to_a_bench() -> void:
	_bench_in = 0.0
	if _at_the_bench():
		return
	if game.rooms.on():
		var house := Rooms.house_with(game.sim, BENCH)
		if int(house.get("room", -1)) == Loft.below(game.rooms.number()):
			_bench_in = BY_NOW
			game.rooms.climb()
			return
		if not _is_out_there() and not house.has("uid"):
			_no_bench_here(house)
			return
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME or _at_the_bench():
			return
	var behind := Rooms.house_with(game.sim, BENCH)
	if behind.has("uid"):
		_bench_in = BY_NOW
		game.stories.go_in(behind)
	else:
		_no_bench_here(behind)


func _is_out_there() -> bool:
	return Rooms.garden(game.sim).items.any(func(i: Dictionary) -> bool: return i.id == BENCH)


func _at_the_bench() -> bool:
	var bench: Dictionary = game.furniture.sets.craft.flowers.bench()
	if not bench.is_empty():
		game.furniture.sets.craft.go_and_make(int(bench.uid), "plate", "")
	return not bench.is_empty()


func _no_bench_here(packed: Dictionary) -> void:
	if not packed.is_empty():  # It stands in a house that was put away with all that is in it.
		game.satchel.open("", packed.id)
		game.nipper.say(game.words.plates.bench_packed.format({"house": (game.content.name_of(packed.id) as String).to_lower()}))
		return
	var has: bool = game.sim.stored_count(BENCH) > 0
	if has or Patterns.knows(game.sim, BENCH):
		game.satchel.open("" if has else "making", BENCH)
	game.nipper.say(no_bench())


## Inside the house with the bench, on whichever floor it is. A touch on anything else meanwhile lets it be.
func _go_on(dt: float) -> void:
	if _bench_in <= 0.0:
		return
	_bench_in -= dt
	if not game.rooms.on() or game.mode != game.Mode.HOME or game.rooms.is_turning() or game.walker.is_walking():
		return
	if _at_the_bench():
		_bench_in = 0.0
	elif int(Rooms.house_with(game.sim, BENCH).get("room", -1)) == Loft.below(game.rooms.number()):
		game.rooms.climb()
	else:
		_bench_in = 0.0


## What to say to somebody with a broken plate and no bench at home. Never that one can be made to somebody who has one.
func no_bench() -> String:
	return game.words.plates["bench_in_bag" if game.sim.stored_count(BENCH) > 0 else "bench" if Patterns.knows(game.sim, BENCH) else "bench_later"]


## What somebody hears who has nothing left to mend: where there may be more, never where exactly.
func none_left() -> String:
	var left := Plates.to_find(game.sim)
	if left.is_empty():
		return game.words.plates.all if Plates.waiting(game.sim).is_empty() else ""
	var place: String = Plates.ASHORE[left[0]][0]
	return game.words.plates.none.format({"place": (game.content.places[place].name as String).replace("The ", "the ")})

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

var game: Node
var _node: Node3D
var _id := ""
var _tile := Vector2i(-99, 0)
var _beach: Shore
var _look_in := 0.0
var _busy := false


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
	return game.mode in [game.Mode.HOME, game.Mode.PROW] and not game.together.away.on() and not game.rooms.on() and not _place().is_empty()


## The tray in the garden, or else a workbench.
func _place() -> Dictionary:
	var bench := {}
	for item: Dictionary in game.sim.state.home.items:
		if item.id == Plates.TRAY:
			return item
		if item.id == BENCH:
			bench = item
	return bench


## Over there with it, as a touch on it does.
func to_mend() -> void:
	game.hud.cloth.open = false
	if game.travel.seated:
		game.travel.leave()
	var place := _place()
	if place.get("id") == Plates.TRAY:
		game.pastimes.use(place)
	elif not place.is_empty():
		game.uses.touch(place, game.hands.finger)


## What somebody hears who has nothing left to mend: where there may be more, never where exactly.
func none_left() -> String:
	var left := Plates.to_find(game.sim)
	if left.is_empty():
		return game.words.plates.all if Plates.waiting(game.sim).is_empty() else ""
	var place: String = Plates.ASHORE[left[0]][0]
	return game.words.plates.none.format({"place": (game.content.places[place].name as String).replace("The ", "the ")})

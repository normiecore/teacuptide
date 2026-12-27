class_name OutdoorPlay
extends RefCounted
## The player's own things on cleared ground ashore: how they are drawn, and what a touch does (core/outdoors.gd). play/wild.gd
## finds the touch and draws the buttons. A touch does what the thing is for, as at home, and what else can be done lies beside it.

const SPLASH := 1.1
const EASY := 0.5  ## They stand among many other things, so they turn into their simpler copies sooner than at home.
const SEEN := 30.0  ## Metres. From further away they would be specks.

const FRONT := 0.92  ## How far in front of a hamper the middle of its cloth is.
const SLOPE := 0.4  ## A cloth lies well enough over one step of the ground, and nobody minds sitting a little higher.
const COMES_AFTER := 3.5  ## Seconds that the player has sat there before somebody comes over.

const ROUND_IT := [Vector2.ZERO, Vector2(0.09, 0.09), Vector2(-0.09, 0.09), Vector2(0.09, -0.09), Vector2(-0.09, -0.09)]

const Hamper := preload("res://look/models/home/hamper.gd")

var game: Node
var _by := []  ## The hamper the player sits by, as [Shore, spot].
var _sat := 0.0
var _asked := false


func _init(main: Node) -> void:
	game = main


# --- How they look ------------------------------------------------------------------------------------------------


func lay_out(area: Shore) -> void:
	var here := Outdoors.at(game.sim, area.place)
	area.own_seats.clear()
	area.own_lamps.clear()
	var cloths := []
	for id: String in here:
		var it: Dictionary = here[id]
		var node := Node3D.new()
		area._stands_there.add_child(node)
		node.set_meta("own", true)
		node.position = area.at(area.spot(id))
		node.rotation.y = _yaw(it)
		area.patch_tiles[area.spot(id)] = true
		_draw(node, it, area, id)
		if has_cloth(area, id):
			cloths.append(node.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, FRONT)))
		for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			part.lod_bias = EASY
			part.visibility_range_end = SEEN
			Look.lighten_shadow(part).visibility_range_end = SEEN
		if Outdoors.SEATS.has(it.id):
			var seat: Array = Outdoors.SEATS[it.id]
			area.own_seats.append(Haunts.seat(seat[0], node.transform * (seat[1] as Vector3), node.rotation.y + seat[2]).merged({"own": id}))
		var lamp := ObjectModels.lamp_point(it.id)
		if lamp != Vector3.INF and game.sim.is_on(it):
			var at: Vector3 = node.transform * lamp
			area.own_lamps.append(Vector4(at.x, at.y, at.z, ObjectModels.lamp_strength(it.id)))
	area.press_under(cloths, Hamper.WIDE * 0.5 + Vector2.ONE * 0.04)
	game.wildlife.new_seats(area)


## On a friend's beach nothing of the player's stands about. It is laid out again when they are back.
func take_in(area: Shore) -> void:
	if not area._stands_there:
		return  # Not laid out yet.
	for node: Node in area._stands_there.get_children():
		if node.has_meta("own"):
			node.queue_free()
	area.own_seats.clear()
	area.own_lamps.clear()
	area.press_under([], Vector2.ZERO)
	game.wildlife.new_seats(area)
	game.wild.company.part()


static func _yaw(it: Dictionary) -> float:
	return int(it.get("turn", 0)) * PI * 0.5


func _draw(node: Node3D, it: Dictionary, area: Shore = null, id := "") -> void:
	if area and Outdoors.use(it) == Outdoors.PICNIC and has_cloth(area, id):
		_spread(node, it, area)
		return
	var shown := ObjectModels.shown_as(it.id, game.sim.is_on(it))
	game.look.put_mesh(ObjectModels.get_mesh(FurnitureModels.drawn(it, game.sim, shown) if game.content.objects.has(it.id) else "unknown", FurnitureModels.dye_of(it)), node)
	if FurnitureModels.has(it.id):
		FurnitureModels.furnish(node, it, game.look, game.sim)
	if it.get("holds") != null:
		Home.lay_on(node, it, game.look)


## The seats of the player's own that somebody is on: an animal, or somebody with a name.
func is_taken(area: Shore, id: String) -> bool:
	return game.wildlife.sits_on(area, id) or game.whereabouts.sits_on(area.place, area.own_seats.filter(func(s: Dictionary) -> bool: return s.own == id))


# --- A touch ------------------------------------------------------------------------------------------------------


## The player stands beside it. What it is for happens, unless there is more than one thing that could be meant.
func touched(area: Shore, id: String) -> void:
	var it := Outdoors.thing(game.sim, area.place, id)
	match Outdoors.use(it):
		Outdoors.SEAT:
			if is_taken(area, id):
				game.hud.say(game.words.wild.taken, 3.5)
				return
			var seat := ObjectModels.seat(it.id)
			var turned := Basis(Vector3.UP, _yaw(it))
			game.walker.take_seat(Transform3D(turned * Basis(Vector3.UP, seat[1]), area.at(area.spot(id)) + turned * (seat[0] as Vector3)), seat[2])
		Outdoors.LAMP:
			game.sound.effect("lamp_on" if game.sim.switch(it) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.ashore._lay_out(area)
			game.save()
		Outdoors.WATER:
			_splash(area, id)
		Outdoors.PICNIC:
			_picnic(area, id, it)


# --- A picnic -----------------------------------------------------------------------------------------------------


## The four ways a thing can be turned, as the tile in front of it.
static func _ahead(turn: int) -> Vector2i:
	return [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][posmod(turn, 4)]


## The tile the cloth of an open hamper lies on.
func cloth_tile(area: Shore, id: String) -> Vector2i:
	return area.spot(id) + _ahead(int(Outdoors.thing(game.sim, area.place, id).get("turn", 0)))


func has_cloth(area: Shore, id: String) -> bool:
	var it := Outdoors.thing(game.sim, area.place, id)
	return Outdoors.use(it) == Outdoors.PICNIC and game.sim.is_on(it) and _is_level(area, id, cloth_tile(area, id))


## Where a touch on it would be, in the world, or Vector3.INF without one.
func cloth_middle(area: Shore, id: String) -> Vector3:
	return area.to_global(area.at(cloth_tile(area, id)) + Vector3(0, 0.05, 0)) if has_cloth(area, id) else Vector3.INF


## Open, level ground where nothing stands or could be planted. Whoever happens to stand there will move on.
func _is_level(area: Shore, id: String, tile: Vector2i) -> bool:
	return (area.can_walk(tile) or area.people.keys().any(func(who: String) -> bool: return area.spot(who) == tile)) and absf(area.at(tile).y - area.at(area.spot(id)).y) < SLOPE \
			and not Wild.gone_at(game.sim, area.place).any(func(other: String) -> bool: return area.spot(other) == tile)


## Which way to turn it so that there is room for the cloth, and for most people round it. -1 if there is none.
func _best_way(area: Shore, id: String) -> int:
	var best := -1
	var most := 0.0
	for turn in 4:
		var tile := area.spot(id) + _ahead(turn)
		if not _is_level(area, id, tile) or not area.can_walk(tile):
			continue
		var room := float(_seats_by(area, id, tile).size()) + (0.6 if turn == 0 else 0.0) - 0.1 * Vector2(tile - game.walker.tile).length() - 4.0 * absf(area.at(tile).y - area.at(area.spot(id)).y)  # Rather level, and open to the sea.
		if best < 0 or room > most:
			most = room
			best = turn
	return best


## The tiles round it that somebody can sit down on.
func _seats_by(area: Shore, id: String, tile: Vector2i) -> Array:
	var out := []
	for x in range(-1, 2):
		for y in range(-1, 2):
			var t := tile + Vector2i(x, y)
			if t != tile and t != area.spot(id) and area.can_walk(t) and absf(area.at(t).y - area.at(tile).y) < SLOPE:
				out.append(t)
	return out


## The hamper and its cloth in one, and the dish on it.
func _spread(node: Node3D, it: Dictionary, area: Shore) -> void:
	var high := func(x: float, z: float) -> float:  # Of the highest ground just round it, so that none of it comes through between two points.
		var most := -INF
		for off: Vector2 in ROUND_IT:
			var at := node.transform * Vector3(x + off.x, 0, z + off.y)
			most = maxf(most, area.floor_at(at.x, at.z))
		return most - node.position.y
	game.look.put_mesh(Hamper.spread(it, FurnitureModels.dye_of(it), high, FRONT), node)
	if it.get("holds") != null and it.holds.get("kind") == "dish":
		game.look.put_mesh(FoodModels.bowl(it.holds.id), node, Vector3(0, high.call(0.0, FRONT) + 0.03, FRONT))


## Opens it if it is shut, and sits down by it.
func _picnic(area: Shore, id: String, it: Dictionary) -> void:
	if not game.sim.is_on(it):
		var way := _best_way(area, id)
		it.turn = way if way >= 0 else int(it.get("turn", 0))
		game.sim.switch(it)
		game.sound.effect("cloth", 1.0, 1.0)
		game.buzz(0.2)
		game.ashore._lay_out(area)
		game.save()
		if has_cloth(area, id) and not game.sim.seen("told:picnic"):
			game.sim.mark_seen("told:picnic")
			game.hud.say(game.words.wild.picnic, 6.0)
		elif not has_cloth(area, id):
			game.hud.say(game.words.wild.no_cloth, 4.5)
	sit_by(area, id)


## Down on the ground at the side of the cloth, or beside the hamper where there was no room for one.
func sit_by(area: Shore, id: String) -> void:
	var tile := cloth_tile(area, id) if has_cloth(area, id) else area.spot(id)
	var seats := _seats_by(area, id, tile).filter(func(t: Vector2i) -> bool: return not game.whereabouts.tiles_at(area.place).has(t))
	if seats.is_empty():
		return
	var ahead := Vector2(_ahead(int(Outdoors.thing(game.sim, area.place, id).get("turn", 0))))
	var cost := func(t: Vector2i) -> float: return Vector2(t - game.walker.tile).length() + (0.0 if absf(Vector2(t - tile).dot(ahead)) < 0.1 else 0.7) + 2.0 * hides(area, tile, t)
	seats.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return cost.call(a) < cost.call(b))
	game.walker.go([seats[0]] as Array[Vector2i], false, func() -> void:
		if not is_instance_valid(area) or Outdoors.use(Outdoors.thing(game.sim, area.place, id)) != Outdoors.PICNIC:
			return
		var at := area.at(seats[0])
		var way := area.at(tile) - at
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), game.wild.company.ground(area, at + way.limit_length(0.12))), "floor")
		_by = [area, id]
		_sat = 0.0
		_asked = false)


## How much somebody on tile `t` would be in front of what lies on another, from where it is looked at: 0 to 1.
func hides(area: Shore, tile: Vector2i, t: Vector2i) -> float:
	var eye := area.to_local(game.view.global_position) - area.at(tile)
	return maxf(0.0, Vector2(eye.x, eye.z).normalized().dot(Vector2(t - tile).normalized()) - 0.3) / 0.7


## Whether the player sits by this one.
func is_by(area: Shore, id: String) -> bool:
	return not _by.is_empty() and _by[0] == area and _by[1] == id and game.walker.is_seated()


## Once they have sat there for a moment, somebody may come over, once for each time they sit down.
func step(dt: float) -> void:
	if _by.is_empty():
		return
	if not is_instance_valid(_by[0]) or game.shore == null or not game.walker.is_seated():
		_by = []
		return
	_sat += dt
	if _sat < COMES_AFTER or _asked or not has_cloth(_by[0], _by[1]) or game.close.is_on() or game.hud.cloth.open:
		return
	_asked = true
	var area: Shore = _by[0]
	var id: String = _by[1]
	game.wild.company.invite(area, cloth_tile(area, id), func() -> bool: return Outdoors.thing(game.sim, area.place, id).get("holds") != null)


func _splash(area: Shore, id: String) -> void:
	game.person.action = "splash"
	game.sound.play("water")
	game.drip(area.to_global(area.at(area.spot(id)) + Vector3(0, 0.25 if Outdoors.thing(game.sim, area.place, id).id == "water_bowl" else 0.85, 0)))
	await game.get_tree().create_timer(SPLASH).timeout
	if game.person.action == "splash":
		game.person.action = ""


## What lies beside it, as play/wild.gd names them.
func offers(area: Shore, id: String) -> Array:
	var it := Outdoors.thing(game.sim, area.place, id)
	var out := []
	match Outdoors.use(it):
		Outdoors.TABLE:
			if it.get("holds") == null:
				out = ["lay"] if not could_lay(it).is_empty() else []
			else:
				out = ["eat", "take"] if it.holds.kind == "dish" else ["take"]
		Outdoors.PICNIC:
			if it.get("holds") != null:
				out = ["eat", "take"]
			elif has_cloth(area, id) and not could_lay(it).is_empty():
				out = ["lay"]
		Outdoors.POT:
			out = ["plant"] if not Wild.could_plant(game.sim, area.place, id).is_empty() else []
	return out + (["turn"] if Outdoors.use(it) in [Outdoors.SEAT, Outdoors.TABLE] else []) + ["stow"]


## Everything that could lie on a table: [[kind, id], ...]. On the cloth of a picnic it is only what can be eaten.
func could_lay(on: Dictionary) -> Array:
	var bag: Dictionary = game.sim.state.bag
	var dishes: Array = game.sim.state.kitchen.dishes.keys().map(func(id: String) -> Array: return ["dish", id])
	return dishes if Outdoors.use(on) == Outdoors.PICNIC else dishes \
			+ bag.gifts.keys().filter(func(id: String) -> bool: return int(bag.gifts[id]) > 0).map(func(id: String) -> Array: return ["gift", id]) \
			+ bag.keepsakes.map(func(id: String) -> Array: return ["keepsake", id])


## One of the buttons. Returns what undoes it, if that can be undone.
func act(kind: String, area: Shore, id: String) -> Dictionary:
	var it := Outdoors.thing(game.sim, area.place, id)
	if kind in ["turn", "stow"] and Outdoors.use(it) == Outdoors.SEAT:
		if is_taken(area, id):
			game.hud.say(game.words.wild.taken, 3.5)
			return {}
		game.walker.get_up()
	if kind == "stow" and Outdoors.use(it) == Outdoors.PICNIC:
		if is_by(area, id):
			game.walker.get_up()
		_by = []
		game.wild.company.thank()
	var step := {}
	match kind:
		"turn": Outdoors.turn(game.sim, area.place, id)
		"take": Placing.take_held(game.sim, it)
		"eat": game.cooking.eat(Placing.take_held(game.sim, it).get("id", ""))
		"stow":
			step = Outdoors.stow(game.sim, area.place, id, game.clock.now())
			_fly_in(area, id, step)
	game.sound.effect("tap", 1.1, 0.7)
	return step


func _fly_in(area: Shore, id: String, step: Dictionary) -> void:
	if step.is_empty():
		return
	var flying := Node3D.new()
	game.add_child(flying)
	_draw(flying, step.stowed)
	flying.global_position = area.to_global(area.at(area.spot(id)))
	game.into_satchel(flying, flying.queue_free)
	game.hud.got(game.content.name_of(step.stowed.id))

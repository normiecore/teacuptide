class_name OutdoorPlay
extends RefCounted
## The player's own things on cleared ground ashore: how they are drawn, and what a touch does (core/outdoors.gd). play/wild.gd
## finds the touch and draws the buttons. A touch does what the thing is for, as at home, and what else can be done lies beside it.

const SPLASH := 1.1
const EASY := 0.5  ## They stand among many other things, so they turn into their simpler copies sooner than at home.
const SEEN := 30.0  ## Metres. From further away they would be specks.

var game: Node


func _init(main: Node) -> void:
	game = main


# --- How they look ------------------------------------------------------------------------------------------------


func lay_out(area: Shore) -> void:
	var here := Outdoors.at(game.sim, area.place)
	area.own_seats.clear()
	area.own_lamps.clear()
	for id: String in here:
		var it: Dictionary = here[id]
		var node := Node3D.new()
		area._stands_there.add_child(node)
		node.set_meta("own", true)
		node.position = area.at(area.spot(id))
		node.rotation.y = _yaw(it)
		area.patch_tiles[area.spot(id)] = true
		_draw(node, it)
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
	game.wildlife.new_seats(area)


static func _yaw(it: Dictionary) -> float:
	return int(it.get("turn", 0)) * PI * 0.5


func _draw(node: Node3D, it: Dictionary) -> void:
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
				out = ["lay"] if not could_lay().is_empty() else []
			else:
				out = ["eat", "take"] if it.holds.kind == "dish" else ["take"]
		Outdoors.POT:
			out = ["plant"] if not Wild.could_plant(game.sim, area.place, id).is_empty() else []
	return out + (["turn"] if Outdoors.use(it) in [Outdoors.SEAT, Outdoors.TABLE] else []) + ["stow"]


## Everything that could lie on a table: [[kind, id], ...].
func could_lay() -> Array:
	var bag: Dictionary = game.sim.state.bag
	return game.sim.state.kitchen.dishes.keys().map(func(id: String) -> Array: return ["dish", id]) \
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

class_name HomeShelves
extends HomeSet
## For a set with furniture that has places to put things: dishes and picked things (core/holds.gd) or keepsakes
## (core/shelf.gd). A touch on something there asks what to do with it, and a touch anywhere else on it lays out what could go there.

var _for := -1  ## The thing something is being chosen for.


func slots_of(_id: String) -> Array:
	return []


## What to say: a key for each of choose, none, full and no.
func words_for(_id: String) -> Dictionary:
	return {}


## A sound that may not have been recorded yet, or one that will do instead.
func sound(wanted: String, instead: String, pitch: float, loud: float, usual := 1.0) -> void:
	var there: bool = game.sound.has_method("has") and game.sound.call("has", wanted)
	game.sound.effect(wanted if there else instead, usual if there else pitch, loud)


static func room(thing: Dictionary) -> int:
	return Shelf.room(thing) if Shelf.room(thing) > 0 else Holds.ROOM.get(thing.id, 0)


## What stands in place `i`: {kind, id}, or {}.
static func at_place(thing: Dictionary, i: int) -> Dictionary:
	if i < 0:
		return {}
	if Shelf.room(thing) > 0:
		return {"kind": "keepsake", "id": Shelf.shows(thing)[i]} if i < Shelf.shows(thing).size() else {}
	var on := Holds.on(thing)
	return on[i] if i < on.size() and on[i] != null else {}


static func how_many(thing: Dictionary) -> int:
	return Shelf.shows(thing).size() if Shelf.room(thing) > 0 else Holds.count(thing)


## The place nearest a touch, and how far off it is.
func place_at(thing: Dictionary, at: Vector2) -> int:
	var node := node_of(thing)
	var best := -1
	var near := 60.0
	var places := slots_of(thing.id)
	for i in places.size():
		var gap: float = game.screen_gap(node.global_transform * (places[i] + Vector3(0, 0.12 if thing.id not in ["drying_rack", Bunches.ID] else -0.25, 0)), at)
		if gap < near:
			near = gap
			best = i
	return best


func touch_places(thing: Dictionary, at: Vector2) -> void:
	var place := place_at(thing, at)
	if room(thing) == 1 or how_many(thing) == room(thing) and place < 0:
		place = 0
	if at_place(thing, place).is_empty():
		go_to(thing, func() -> void: choose(thing), false)
		return
	ask_about(thing, place)


## What can be done with what stands in a place: eaten, if it is a dish, or taken off, or something put beside it.
func ask_about(thing: Dictionary, place: int) -> void:
	var was := at_place(thing, place)
	var then := func(what: Callable) -> Callable:
		return go_to.bind(thing, func() -> void:
			if at_place(still(thing), place) == was:
				what.call(), false)
	var offers := []
	if was.kind == "dish":
		offers.append(["eat", then.call(take.bind(thing, place))])
	offers.append(["take", then.call(take_off.bind(thing, place))])
	if how_many(thing) < room(thing) and not _choices(thing).is_empty():
		offers.append(["add", then.call(choose.bind(thing))])
	game.arrange.ask(thing, offers)


## Lays out what could go on it, or says why there is nothing to lay out.
func choose(thing: Dictionary) -> void:
	_for = int(thing.uid)
	var words := words_for(thing.id)
	if how_many(thing) >= room(thing):
		say(words.full)
		return
	if _choices(thing).is_empty():
		say(words.none if how_many(thing) == 0 else words.get("rest", words.none))
		return
	lay_out()
	say(words.choose)


func _choices(thing: Dictionary) -> Array:
	var out := []
	var sim: Sim = game.sim
	if Shelf.room(thing) > 0:
		return (sim.state.bag.keepsakes + Plates.at_tray(sim)).filter(func(id: String) -> bool: return Shelf.fits(thing, id)).map(func(id: String) -> Array: return ["keepsake", id])
	for id: String in sim.state.kitchen.dishes:
		out.append(["dish", id])
	for id: String in sim.state.bag.gifts:
		if int(sim.state.bag.gifts[id]) > 0:
			out.append(["gift", id])
	return out.filter(func(each: Array) -> bool: return Holds.fits(thing, each[0], each[1]))


func fill(cloth: Cloth) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.is_empty():
		return
	for each: Array in _choices(thing):
		match each[0]:
			"dish": game.satchel.add_dish(each[1])
			"gift": game.satchel.add_gift(each[1])
			"keepsake": game.furniture.sets.dining.add_find(cloth, each[1])


## Another can go up as long as there is room and something to put there, so the cloth stays until it is done.
func act(choice: Dictionary) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.is_empty() or not put(thing, choice.kind, choice.id) or how_many(thing) >= room(thing) or _choices(thing).is_empty():
		game.hud.cloth.open = false
		return
	game.satchel.fill()


func put(thing: Dictionary, kind: String, id: String) -> bool:
	if Shelf.room(thing) > 0:
		if kind == "keepsake":
			game.furniture.sets.dining.off_the_tray(id)
		if kind != "keepsake" or not Shelf.put(game.sim, thing, id):
			return false
	elif Holds.put(game.sim, thing, kind, id, game.clock.now()) < 0:
		return false
	game.home.refresh()
	game.hands.thud(thing.id, 0.7)
	used(thing)
	was_put(thing, kind, id)
	return true


func was_put(_thing: Dictionary, _kind: String, _id: String) -> void:
	pass


## Off its place and into the satchel, or into the mouth if it is a dish.
func take(thing: Dictionary, i: int) -> void:
	var node := node_of(thing)
	var from: Vector3 = node.global_transform * (slots_of(thing.id)[i] as Vector3)
	var was := at_place(thing, i)
	if was.get("kind") == "dish" and game.cooking.mouth_full():
		return
	if Shelf.room(thing) > 0:
		Shelf.take(game.sim, thing, i)
	else:
		Holds.take(game.sim, thing, i)
	game.home.refresh()
	game.sound.play("pick")
	if was.kind == "dish":
		game.cooking.eat(was.id)
		return
	_fly_off(was, from)


## Off its place and into the satchel, a dish too.
func take_off(thing: Dictionary, i: int) -> void:
	var was := at_place(thing, i)
	if was.get("kind") != "dish":
		take(thing, i)
		return
	Holds.take(game.sim, thing, i)
	game.home.refresh()
	game.sound.play("pick")
	_fly_off(was, node_of(thing).global_transform * (slots_of(thing.id)[i] as Vector3))


func _fly_off(was: Dictionary, from: Vector3) -> void:
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(FoodModels.bowl(was.id) if was.kind == "dish" else FoodModels.keepsake(was.id) if was.kind == "keepsake" else preload("res://look/models/home/kitchen.gd").upright(was.id) if was.id in Holds.STEMS else preload("res://look/models/home/kitchen.gd").bunch(was.id, false) if Dried.is_fruit(was.id) else PlantModels.gift(was.id), flying)
	flying.global_position = from
	game.into_satchel(flying, flying.queue_free)


## What was laid out by mistake need not be eaten: all of it goes back at one touch. It comes first, as at the fire: behind a
## dozen dishes nobody would see it.
func offer_back(cloth: Cloth, thing: Dictionary) -> void:
	var n := how_many(thing)
	if n > 0:
		cloth.things.push_front({"kind": "back", "id": "back", "picture": game.hud.thumbs.get("satchel"), "under": "all %d" % n if n > 1 else "just one", "name": "Take back"})


func give_back(thing: Dictionary) -> void:
	Holds.clear(game.sim, thing)
	game.home.refresh()
	game.sound.play("pick")
	game.hud.bump()
	game.hud.cloth.open = false


## Let go over it out of the satchel.
func takes(thing: Dictionary, how: String, id: String) -> bool:
	if room(thing) == 0 or how_many(thing) >= room(thing):
		return false
	return how == "keepsake" and Shelf.fits(thing, id) if Shelf.room(thing) > 0 else Holds.fits(thing, how, id)


func given(thing: Dictionary, how: String, id: String) -> bool:
	if room(thing) == 0 or how not in ["dish", "gift", "keepsake"]:
		return false
	var fits := Shelf.fits(thing, id) and how == "keepsake" if Shelf.room(thing) > 0 else Holds.fits(thing, how, id)
	if fits and how_many(thing) < room(thing):
		return put(thing, how, id)
	say(words_for(thing.id)["full" if fits else "no"])
	game.hud.bump()  # Back into the satchel it goes.
	return true

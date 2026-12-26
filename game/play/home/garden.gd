extends HomeSet
## garden: what these things do when they are touched. See HomeSet. Birds and bees are in garden_life.gd.

const Models := preload("res://look/models/home/garden.gd")
const Life := preload("res://play/home/garden_life.gd")
const BATH := 22.0  ## Seconds the birds stay in the bath.
const REACH := 2  ## Tiles a dip from the barrel goes, each way.
const FLOURISH := 1.1  ## Seconds it takes to water everything, however much there is.

const MORE := ["", "One", "Two", "Three", "Four", "Five", "Six"]

var life: Node
var _for := -1  ## The thing something is being chosen for on the cloth.
var _slot := 0
var _crows := []
var _hives := []
var _look_again := 0.0


func _ready() -> void:
	life = Life.new()
	life.game = game
	add_child(life)


func new_home() -> void:
	life.new_home()
	_crows = []
	_hives = []
	_jars = {}
	_look_again = 0.0


func touch(thing: Dictionary, at: Vector2) -> bool:
	if game.content.is_planter(thing.id):
		if thing.id == "glasshouse_frame":
			go_to(thing, _lid.bind(thing))
			return true
		return _seeds_for(thing)
	match thing.id:
		"rain_barrel": _walk_to(thing, _dip.bind(thing))
		"bird_bath": go_to(thing, _bath.bind(thing))
		"trellis": _walk_to(thing, _ask_flower.bind(thing))
		"flower_stand": _touch_stand(thing, at)
		"scarecrow": _touch_crow(thing, at)
		"beehive": _walk_to(thing, _hive.bind(thing))
		Heap.ID: _touch_heap(thing)
		_: return false
	return true


## Everything that has to be watched is counted once a second. Without any of it, this costs nothing.
func step(dt: float) -> void:
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_crows = _all("scarecrow")
		_hives = []
		for hive: Dictionary in _all("beehive"):
			var flowers := Models.flowers_near(hive, game.sim)
			_hives.append({"uid": hive.uid, "flowers": flowers.slice(0, 6)})
			var last := str(Models.own(hive, "honey", ""))
			if flowers.size() >= 2 and last == "":  # They have just moved in.
				_note(hive, "honey", Models.today(game.sim))
			elif Models.honey_waits(hive, game.sim) and not _jars.has(int(hive.uid)):
				_jars[int(hive.uid)] = true
				game.home.refresh()
	life.step(dt, _crows, _hives, game.light_now() != "night")


var _jars := {}  ## Hives whose jar has been put out.


## go_to(), for what has only been used once something has come of it.
func _walk_to(thing: Dictionary, then: Callable) -> void:
	game.walker.go(game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)), true, func() -> void:
		if not still(thing).is_empty() and node_of(thing):
			then.call())


func _all(id: String) -> Array:
	return game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id and game.home.things.has(int(i.uid)))


## Like keep(), but nothing has to be drawn again.
func _note(thing: Dictionary, key: String, value: Variant) -> void:
	if thing.get("look") == null:
		thing.look = {}
	thing.look[key] = value
	game.sim.dirty = true


## Something small flies between a thing and the satchel, or out of a hand.
func _fly_home(mesh: Mesh, from: Vector3, big := 1.0) -> void:
	var node := Node3D.new()
	game.add_child(node)
	game.look.put_mesh(mesh, node, Vector3.ZERO, false)
	node.scale = Vector3.ONE * big
	node.global_position = from
	game.into_satchel(node, node.queue_free)
	game.sound.play("pick")


## A sound of its own where the game has it, and otherwise one that is near enough.
func _sound(wanted: String, instead: String, pitch := 1.0) -> void:
	var there: bool = game.sound.has(wanted)
	game.sound.effect(wanted if there else instead, pitch, 0.8)


# --- Planters -----------------------------------------------------------------------------------------------------------


## Room for a seed, and a seed to put there: the satchel opens.
func _seeds_for(thing: Dictionary) -> bool:
	var room: bool = game.sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)).any(func(t: Vector2i) -> bool: return game.sim.plant_at(t).is_empty())
	if not room or not game.uses.has_to_plant():
		return false
	game.satchel.open()
	game.satchel.into = int(thing.uid)
	say("seed_here")
	return true


func _lid(frame: Dictionary) -> void:
	var tall := Models.outgrown(frame, game.sim)
	if not tall.is_empty():
		say("too_tall", 4.0, {"plant": game.content.name_of(tall.id).to_lower()})
		game.home.pop(int(frame.uid), 0.05, false)
		return
	var up := Models.lid_is_up(frame, game.sim)
	gesture("pat", 0.35)
	keep(frame, "lid", "down" if up else "up")
	if game.uses.has_soil(frame) and not game.sim.seen("said:frame"):  # The lid is all that a touch does, so what it is for has to be said.
		game.sim.mark_seen("said:frame")
		say("frame_soil", 6.0)
	var lid := part_of(frame, "lid")
	if lid == null:
		return
	var to := lid.rotation.x
	lid.rotation.x = Models.LID_OPEN if up else 0.0
	var t := lid.create_tween()
	if up:
		t.tween_property(lid, "rotation:x", to, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(lid, "rotation:x", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if up:
		game.sound.effect("knock", 1.25, 0.7)
		game.buzz(0.25)
	else:
		_sound("creak", "rope", 0.95)


# --- Water --------------------------------------------------------------------------------------------------------------


## Dips once, then swings the water over everything near by that wants it.
func _dip(barrel: Dictionary) -> void:
	var at := Sim.tile_of(barrel)
	var dry: Array = game.sim.state.home.plants.filter(func(p: Dictionary) -> bool:
		var off := Sim.tile_of(p) - at
		return maxi(absi(off.x), absi(off.y)) <= REACH and game.sim.can_care(p))
	var person: PersonModel = game.person
	var middle: Vector3 = node_of(barrel).position
	person.action = "splash"
	_sound("splash", "water")
	game.drip(node_of(barrel).global_position + Vector3(0, 0.95, 0))
	var called: int = game.walker.errand
	await get_tree().create_timer(0.35).timeout
	if dry.is_empty():
		if person.action == "splash":
			person.action = ""
		say("barrel_none", 2.6)
		return
	# Round the barrel in order, like the hand of a clock.
	dry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var p: Vector3 = game.home.rest_of(a).origin - middle
		var q: Vector3 = game.home.rest_of(b).origin - middle
		return atan2(p.x, p.z) < atan2(q.x, q.z))
	used(barrel)
	if person.action == "splash":
		person.action = "water"
	for i in dry.size():
		var plant := still(dry[i])
		if not plant.is_empty() and game.sim.care(plant, game.clock.now()):
			var to: Vector3 = node_of(plant).position
			if game.walker.errand == called and not game.walker.is_walking():  # The water lands even if they have walked off.
				person.rotation.y = atan2(to.x - person.position.x, to.z - person.position.z)
			game.home.refresh()
			game.home.pop(int(plant.uid), 0.20)
			game.drip(node_of(plant).global_position)
			game.sound.effect("water" if i % 2 == 0 else "grow", 1.0 + 0.05 * i, 0.7)
		await get_tree().create_timer(minf(0.26, FLOURISH / dry.size())).timeout
	if person.action == "water" and game.walker.errand == called:
		person.action = ""
	if not game.sim.seen("said:barrel"):
		game.sim.mark_seen("said:barrel")
		say("barrel_all")


## For the tin bath, which is no part of the garden set but has the same callers.
func birds_to(bath: Dictionary) -> void:
	if game.light_now() != "night":
		life.bathe(bath, BATH)


func _bath(bath: Dictionary) -> void:
	gesture("splash", 0.9)
	_sound("splash", "water")
	game.drip(node_of(bath).global_position + Vector3(0, 0.8, 0))
	game.home.pop(int(bath.uid), 0.06, false)
	if game.light_now() == "night":
		say("bath_night", 3.0)
		return
	life.bathe(bath, BATH)
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		game.sound.effect("chirp", 1.5, 0.5)


# --- Flowers ------------------------------------------------------------------------------------------------------------


## Picked flowers in the satchel that something here can hold.
func _picked() -> Array:
	return game.sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return Models.blooms(id) and int(game.sim.state.bag.gifts[id]) > 0)


func _return_flower(id: String) -> void:
	game.sim.state.bag.gifts[id] = int(game.sim.state.bag.gifts.get(id, 0)) + 1
	game.sim.dirty = true


func _ask_flower(thing: Dictionary) -> void:
	if _picked().is_empty():
		if thing.id == "trellis" and Models.climber(thing) != "":
			say("grown_trellis", 4.0, {"flowers": game.content.plants[Models.climber(thing)].gift})
		else:
			say("bare_trellis" if thing.id == "trellis" else "no_flowers")
		return
	_for = int(thing.uid)
	lay_out()


## The vine becomes whatever it is given. The flower it copied before comes back.
func _climb(trellis: Dictionary, id: String) -> void:
	var before := Models.climber(trellis)
	if before == id:
		game.hud.bump()
		say("grown_trellis", 4.0, {"flowers": game.content.plants[id].gift})
		return
	if not game.sim.give_away(id):
		return
	if before != "":
		_return_flower(before)
	used(trellis)
	keep(trellis, "flower", id)
	game.home.pop(int(trellis.uid), 0.12)
	game.sound.play("grow")
	game.buzz(0.25)
	game.hands.puff(node_of(trellis).global_position, 0.6)


## A touch on a flower asks about that one. Anywhere else, there is one to choose for the nearest empty jar.
func _touch_stand(stand: Dictionary, at: Vector2) -> void:
	var near := _jar_near(stand, [at])
	var on := Models.flowers_in(stand)
	if on[near] == "" and _picked().is_empty() and on.any(func(id: String) -> bool: return id != ""):
		near = _jar_near(stand, [at], true)  # Nothing to put in, so it is one of the others they want.
	if on[near] == "":
		_fill_jar(stand, near)
		return
	var offers := [["take", _empty_jar.bind(stand, near)]]
	if "" in on and not _picked().is_empty():
		offers.append(["add", _fill_jar.bind(stand, on.find(""))])
	game.arrange.ask(stand, offers)


func _fill_jar(stand: Dictionary, jar: int) -> void:
	_walk_to(stand, func() -> void:
		_slot = jar
		_ask_flower(stand))


func _empty_jar(stand: Dictionary, near: int) -> void:
	_walk_to(stand, func() -> void:
		var on := Models.flowers_in(stand)
		if on[near] == "":
			return
		var id: String = on[near]
		on[near] = ""
		_return_flower(id)
		_fly_home(Models.bunch(id), node_of(stand).global_transform * Models.JARS[near], 1.4)
		_keep_flowers(stand, on))


## The jar nearest a place on the screen, or of those with something in them.
func _jar_near(stand: Dictionary, at: Array, holding := false) -> int:
	var best := 0
	var near := INF
	var on := Models.flowers_in(stand)
	for i in 5:
		if holding and on[i] == "":
			continue
		for each: Vector2 in at:
			var gap: float = game.screen_gap(node_of(stand).global_transform * (Models.JARS[i] + Vector3(0, 0.05, 0)), each)
			if gap < near:
				near = gap
				best = i
	return best


func _stand_in(stand: Dictionary, jar: int, id: String) -> void:
	var on := Models.flowers_in(stand)
	if on[jar] != "":
		jar = on.find("")
	if jar < 0:
		game.hud.bump()
		say("stand_full")
		return
	if not game.sim.give_away(id):
		return
	on[jar] = id
	used(stand)
	_keep_flowers(stand, on)
	game.home.pop(int(stand.uid), 0.05, false)
	game.sound.effect("place", 1.4, 0.6)
	game.buzz(0.2)


## An empty stand has nothing of its own, so that it lies with the others in the satchel.
func _keep_flowers(stand: Dictionary, on: Array) -> void:
	if on.any(func(id: String) -> bool: return id != ""):
		keep(stand, "flowers", on)
	else:
		if stand.get("look") != null:
			stand.look.erase("flowers")
		game.sim.dirty = true
		game.home.refresh()


func takes(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id == Heap.ID:
		return how == "gift" and Heap.has_room(thing)
	return how == "gift" and Models.blooms(id) and (thing.id == "trellis" and Models.climber(thing) != id or thing.id == "flower_stand" and "" in Models.flowers_in(thing))


func given(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id == Heap.ID and how == "gift":
		_heap_up(thing, id)
		return true
	if thing.id not in ["trellis", "flower_stand"] or how != "gift":
		return false
	if not Models.blooms(id):
		game.hud.bump()
		say("not_flower", 3.0)
		return true
	if thing.id == "trellis":
		_climb(thing, id)
		return true
	_stand_in(thing, _jar_near(thing, [game.hands.finger - Vector2(0, Hands.ABOVE * 0.6)]), id)
	return true


# --- The leaf heap ------------------------------------------------------------------------------------------------------


func _spare_pickings() -> Array:
	return game.sim.state.bag.gifts.keys().filter(func(id: String) -> bool: return int(game.sim.state.bag.gifts[id]) > 0)


## With soil in it there is something to choose. Without, there is only one thing to do.
func _touch_heap(heap: Dictionary) -> void:
	var can_add: bool = Heap.has_room(heap) and not _spare_pickings().is_empty()
	var offers := []
	if not Heap.hungry(game.sim, heap).is_empty():
		offers.append(["spread", _spread.bind(heap)])
	if can_add:
		offers.append(["add", _walk_to.bind(heap, _ask_pickings.bind(heap))])
	if Heap.soil(heap) > 0 and not offers.is_empty():
		game.arrange.ask(heap, offers)
	elif can_add:
		_walk_to(heap, _ask_pickings.bind(heap))
	else:
		_walk_to(heap, func() -> void: say("heap_no_plants" if Heap.soil(heap) > 0 else "heap_none"))


func _ask_pickings(heap: Dictionary) -> void:
	_for = int(heap.uid)
	lay_out()


func _heap_up(heap: Dictionary, id: String) -> void:
	var n := Heap.put(game.sim, heap, id)
	if n == 0:
		game.hud.bump()
		say("heap_none" if Heap.has_room(heap) else "heap_full")
		return
	used(heap)
	gesture("pick", 0.5)
	_sound("rustle", "place", 0.9)
	game.buzz(0.2)
	game.home.refresh()
	game.home.pop(int(heap.uid), 0.08, false)
	var left := Heap.TAKES - Heap.holds(heap)
	if Heap.holds(heap) == 0:
		say("heap_ready", 6.0)
	elif left == 1:
		say("heap_one")
	else:
		say("heap_some", 4.0, {"n": MORE[left]})
	game.arrange.changed(heap, func() -> void:
		if Heap.take_back(game.sim, heap, id, n):
			game.hud.hush()
			game.sound.play("pick")
			game.home.refresh()
		else:
			game.hud.say(game.words.hints.undo_not, 4.0))


## Dark soil goes in round one plant. The person walks there with it.
func feed(plant: Dictionary) -> void:
	game.walker.go([Sim.tile_of(plant)] as Array[Vector2i], true, func() -> void:
		var heap := Heap.ready(game.sim, Sim.tile_of(plant))
		if still(plant).is_empty() or heap.is_empty() or not Heap.feed(game.sim, heap, plant):
			return
		gesture("dig", 0.7)
		_dug_in([plant])
		say("fed", 5.0)
		game.arrange.changed(plant, _take_soil_back.bind(heap, [plant])))


## As many plants as there is soil for, the nearest first.
func _spread(heap: Dictionary) -> void:
	_walk_to(heap, func() -> void:
		var fed := Heap.hungry(game.sim, heap).filter(func(p: Dictionary) -> bool: return Heap.feed(game.sim, heap, p))
		if fed.is_empty():
			return
		gesture("dig", 0.9)
		_dug_in(fed)
		say("fed" if fed.size() == 1 else "fed_all", 5.0)
		game.arrange.changed(heap, _take_soil_back.bind(heap, fed)))


func _dug_in(plants: Array) -> void:
	_sound("dig", "place")
	game.buzz(0.25)
	game.home.refresh()
	for plant: Dictionary in plants:
		game.home.pop(int(plant.uid), 0.14)


func _take_soil_back(heap: Dictionary, plants: Array) -> void:
	var back := plants.filter(func(p: Dictionary) -> bool: return not still(heap).is_empty() and not still(p).is_empty() and Heap.unfeed(game.sim, heap, p))
	if back.size() < plants.size():
		game.hud.say(game.words.hints.undo_not, 4.0)
	else:
		game.hud.hush()
	game.sound.play("pick")
	game.home.refresh()


# --- The scarecrow -----------------------------------------------------------------------------------------------------


const PLACES := {"head": 1.66, "neck": 1.10, "body": 0.86}  ## How high up it each kind of clothes is.


## A touch on something it has on asks about that. Anywhere else, there is something to choose for it.
func _touch_crow(crow: Dictionary, at: Vector2) -> void:
	var near := ""
	var gap := INF
	for slot: String in PLACES:
		var off: float = game.screen_gap(node_of(crow).global_transform * Vector3(0, PLACES[slot], 0), at)
		if off < gap:
			gap = off
			near = slot
	var on := {}
	for item: Dictionary in Wardrobe.on_scarecrow(game.sim, int(crow.uid)):
		on[Wardrobe.about(item.id).slot] = item
	var wanted: String = near
	if not on.has(near) and near in ["neck", "body"]:  # They are nearly the same place.
		wanted = "body" if near == "neck" else "neck"
	if not on.has(wanted) and not on.is_empty() and _spare().is_empty():
		wanted = on.keys()[0]
	if not on.has(wanted):
		_dress_crow(crow)
		return
	var item: Dictionary = on[wanted]
	var offers := [["take", _walk_to.bind(crow, func() -> void:
		if Wardrobe.on_scarecrow(game.sim, int(crow.uid)).has(item):
			_take_back(crow, item))]]
	if not _spare().is_empty():
		offers.append(["add", _dress_crow.bind(crow)])
	game.arrange.ask(crow, offers)


func _dress_crow(crow: Dictionary) -> void:
	_walk_to(crow, func() -> void:
		if _spare().is_empty():
			say("no_clothes")
			return
		_for = int(crow.uid)
		lay_out())


func _take_back(crow: Dictionary, item: Dictionary) -> void:
	var look := Wardrobe.look_of(item)
	Wardrobe.take_off(game.sim, int(item.uid))
	gesture("tie", 0.35)
	game.home.refresh()
	game.home.pop(int(crow.uid), 0.08, false)
	game.sound.effect("cloth", 1.05, 0.8)
	_fly_home(ClothesModels.hung(look.id, look.dye), node_of(crow).global_position + Vector3(0, 1.2, 0))


## Clothes nobody has on that would fit it. It has no feet.
func _spare() -> Array:
	return Wardrobe.items(game.sim).filter(func(i: Dictionary) -> bool: return i.at in ["basket", "line"] and Wardrobe.about(i.id).slot not in ["feet", Linen.SLOT])


# --- The hive ----------------------------------------------------------------------------------------------------------


func _hive(hive: Dictionary) -> void:
	if Models.honey_waits(hive, game.sim):
		gesture("pick", 0.4)
		var from: Vector3 = node_of(hive).global_transform * Models.JAR_AT
		used(hive)
		Kitchen.give_bowl(game.sim, "honey")
		_jars.erase(int(hive.uid))
		keep(hive, "honey", Models.today(game.sim) if Models.has_bees(hive, game.sim) else "")
		_fly_home(Models.honey_jar(), from, 1.5)
		say("honey", 3.4)
	elif not Models.has_bees(hive, game.sim):
		say("hive_empty", 4.5)
	else:
		if str(Models.own(hive, "honey", "")) == "":
			_note(hive, "honey", Models.today(game.sim))
		used(hive)
		say("hive_done" if game.sim.seen("said:hive") else "hive_new", 4.0)
		game.sim.mark_seen("said:hive")


# --- The cloth ----------------------------------------------------------------------------------------------------------


func fill(cloth: Cloth) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.is_empty():
		return
	if thing.id == "scarecrow":
		for item: Dictionary in _spare():
			var look := Wardrobe.look_of(item)
			cloth.things.append({"kind": "lend", "id": str(int(item.uid)), "picture": game.dressing.picture(look.id, look.dye),
				"under": "on the line" if item.at == "line" else "in the basket", "name": Dressing.short_name(Wardrobe.about(item.id).name)})
		return
	for id: String in _spare_pickings() if thing.id == Heap.ID else _picked():
		game.satchel.add_gift(id)


func act(choice: Dictionary) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	game.hud.cloth.open = false
	if thing.is_empty() or node_of(thing) == null:
		return
	match thing.id:
		"trellis": _climb(thing, choice.id)
		"flower_stand": _stand_in(thing, _slot, choice.id)
		Heap.ID: _heap_up(thing, choice.id)
		"scarecrow":
			if lend(thing, int(choice.id)):
				gesture("tie", 0.4)


## Something from the basket or a line goes on it, chosen from the tray or let go over it.
func lend(crow: Dictionary, uid: int) -> bool:
	if not Wardrobe.lend(game.sim, uid, int(crow.uid)):
		return false
	used(crow)
	game.home.refresh()
	game.home.pop(int(crow.uid), 0.10)
	game.sound.effect("cloth", 0.95, 0.9)
	return true


## Flowers in jars and a jar not yet taken go back first. What a trellis grows, it keeps. Clothes come off in Wardrobe.
func put_away(thing: Dictionary) -> void:
	match thing.id:
		"flower_stand":
			for id: String in Models.flowers_in(thing):
				if id != "":
					_return_flower(id)
			_keep_flowers(thing, ["", "", "", "", ""])
		"beehive":
			if Models.honey_waits(thing, game.sim):
				Kitchen.give_bowl(game.sim, "honey")
				_note(thing, "honey", Models.today(game.sim))

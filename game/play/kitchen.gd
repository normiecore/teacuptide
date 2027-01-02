class_name Cooking
extends Node
## The fire and what is made on it: lighting it, choosing what goes in, a few seconds of stirring, and eating.
## The rules are in core/kitchen.gd.

const TAKES := 4.0  ## Seconds a pot takes, less for each touch.
const HURRY := 0.8
const SEAT_NEAR := 4.6  ## Metres to a seat worth walking to with a bowl.
const CUP_FOR := 75.0  ## Seconds a cup is held and sipped from. Getting up from a seat ends it sooner.
const FIRST_SIP := 2.6  ## And after how many of them it is said what it does.
const SHOWN := 12  ## Old recipes on the cloth at once, the ones that can be made now first.
const CUP_SIZE := 0.62
const HUM := [0, 4, 7, 4, 9, 7]

var game: Node
var pot: Array[String] = []  ## What has been put in and not yet cooked.
var pinch := false  ## Salt goes in the next pot. It is only used up once that is cooked.
var jam := false  ## Whether what goes in is for jam: three fruit, and something to keep it in.
var _own_jar := false  ## Whether that went into a jar of the player's.
var _fire := -1  ## The fire being cooked on.
var _left := 0.0  ## Seconds of cooking still to go, or 0.
var _dish := ""
var _new := false
var _puffs: Array[MeshInstance3D] = []
var _time := 0.0
var _bites := 0.0  ## Seconds of eating still to go.
var _cup_left := 0.0  ## Seconds that the cup in the hand still lasts.
var _cup: Node3D  ## It, as the person holds it. Whoever takes something else into that hand has put it down.
var _cup_sat := false
var _eating := ""
var _first_meal := false
var _begun := ""  ## What the meal has begun, of Kitchen.GOODS.
var _then := Callable()  ## What happens once it is eaten.
var _hum := 14.0
var _notes: Array[float] = []


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for i in 6:
		var m := MeshKit.new(i)
		m.ball(Vector3.ZERO, 0.075, Color("f4efe2"), 7, 5, 0.1)
		_puffs.append(game.look.put(m, game, Vector3.ZERO, false))
		_puffs[-1].visible = false


func busy() -> bool:
	return _left > 0.0


## Whether it is a bread oven they are at, which bakes some things a fire can't.
func _at_oven() -> bool:
	return game.sim.by_uid(_fire).get("id") == "bread_oven"


## The top of the pot, the kettle on the stove or the mouth of the oven, and where the steam comes out, in the garden's own space.
func _pot_at() -> Vector3:
	var node: Node3D = game.home.things[_fire]
	return node.position + node.basis.orthonormalized() * (preload("res://look/models/home/kitchen.gd").MOUTH if _at_oven() else _top())


func _steam_at() -> Vector3:
	var node: Node3D = game.home.things[_fire]
	return node.global_position + node.global_basis.orthonormalized() * (preload("res://look/models/home/kitchen.gd").CHIMNEY if _at_oven() else _top())


func _top() -> Vector3:
	return preload("res://look/models/home/indoors.gd").KETTLE if game.sim.by_uid(_fire).get("id") == "stove" else Vector3(0, 0.66, 0)


## The home is being changed for another. Nothing on the fire or in the hand goes along.
func stop() -> void:
	_left = 0.0
	_bites = 0.0
	_cup_left = 0.0
	game.person.sipping = false
	_then = Callable()
	leave_pot()
	game.person.hold_bowl(game.look, null)


## Nothing is in it any more, and it is for anything again.
func leave_pot() -> void:
	pot.clear()
	jam = false
	pinch = false


# --- The fire ---------------------------------------------------------------------------------------------------------


func touch_fire(fire: Dictionary) -> void:
	if busy():
		hurry()
		return
	game.walker.go(game.sim.cells(fire.id, Sim.tile_of(fire), int(fire.turn)), true, func() -> void:
		if game.sim.by_uid(int(fire.uid)).is_empty():
			return
		_fire = int(fire.uid)
		if game.sim.is_on(fire):
			if not game.together.sharing_pot():
				leave_pot()
			game.satchel.open("cooking")
			if Kitchen.larder(game.sim).is_empty() and Kitchen.sea(game.sim).is_empty():
				game.hud.say(game.words.home.no_food, 4.5)
		else:
			_switch(fire))


## Somewhere at home to cook, a lit one first, or {}.
func a_fire() -> Dictionary:
	var fires: Array = game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["fire_ring", "stove", "bread_oven"] and game.home.things.has(int(i.uid)))
	for fire: Dictionary in fires:
		if game.sim.is_on(fire):
			return fire
	return fires[0] if not fires.is_empty() else {}


## Goes to the fire with one thing out of the satchel, lights it if need be, and puts that in the pot.
func start_with(id: String) -> void:
	var fire := a_fire()
	if fire.is_empty() or busy():
		return
	var uid := int(fire.uid)
	game.walker.go(game.sim.cells(fire.id, Sim.tile_of(fire), int(fire.turn)), true, func() -> void:
		var there: Dictionary = game.sim.by_uid(uid)
		if there.is_empty() or busy():
			return
		if not game.sim.is_on(there):
			_switch(there)
		_fire = uid
		if not game.together.sharing_pot():  # Begun meanwhile.
			leave_pot()
		game.satchel.open("cooking")
		if game.hud.cloth.open and id in Kitchen.larder(game.sim, _at_oven()) + Kitchen.sea(game.sim) and pot.size() < Kitchen.MOST:
			pot.append(id)
			game.satchel.fill())


func _switch(fire: Dictionary) -> void:
	var on: bool = game.sim.switch(fire)
	game.home.refresh()
	game.sound.effect("match" if on else "water", 1.0 if on else 0.8, 0.7)
	game.buzz(0.2)
	if on:
		game.sound.effect("grow", 0.5, 0.6)
		if fire.id == "stove":  # Somebody who has cooked on a fire may not think of a stove as one.
			game.sim.mark_seen("fire_lit")
			if not game.sim.seen("told:stove_cooks"):
				game.sim.mark_seen("told:stove_cooks")
				game.hud.say(game.content.said.indoors.stove, 4.0)
		elif not game.sim.seen("fire_lit"):
			game.sim.mark_seen("fire_lit")
			game.hud.say(game.words.home.fire_lit if fire.id == "fire_ring" else game.content.said.kitchen.oven_lit, 4.0)


## What could go in, then what it has made before, then how to put the fire out.
func fill(cloth: Cloth) -> void:
	var sim: Sim = game.sim
	var thumbs: Dictionary = game.hud.thumbs
	if not pot.is_empty() and not game.together.sharing_pot():  # What a friend has put in is for everybody's bowl.
		cloth.things.append({"kind": "empty", "id": "empty", "picture": thumbs.get("satchel"), "under": "%d in the %s" % [pot.size(), "oven" if _at_oven() else "pot"], "name": "Take it back"})
	elif jam:
		cloth.things.append({"kind": "empty", "id": "empty", "picture": thumbs.get("fire_ring"), "under": "", "name": game.words.jam.leave})
	if pot.size() < Kitchen.MOST:
		for id: String in Kitchen.larder(sim, _at_oven() and not game.together.sharing_pot()):
			var left := Kitchen.held(sim, id) - pot.count(id)
			if Kitchen.is_jam(id):
				if left > 0:
					cloth.things.append({"kind": "food", "id": id, "picture": picture(id), "under": "%d jars" % left if left > 1 else "1 jar", "name": Kitchen.about(id).name})
				continue
			if left > 0 and (not jam or Kitchen.is_fruit(sim.content, id)):
				cloth.things.append({"kind": "food", "id": id, "picture": thumbs.get("gift:" + id), "under": "%d picked" % left, "name": "Ginger" if id == "ginger" else game.content.plants[id].gift.left(1).to_upper() + game.content.plants[id].gift.substr(1)})
		if not jam and not game.together.sharing_pot():
			for id: String in Kitchen.sea(sim):
				var left := Kitchen.held(sim, id) - pot.count(id)
				if left > 0:
					cloth.things.append({"kind": "food", "id": id, "picture": thumbs.get(id), "under": ("%d caught" if id == Fishing.FOR_POT else "%d gathered") % left, "name": Sayings.capital(_word(id))})
	var salt := int(sim.state.bag.materials.get(Salt.ID, 0))
	if salt > 0 and not jam and not game.together.sharing_pot():
		cloth.things.append({"kind": "pinch", "id": "pinch", "picture": thumbs.get(Salt.ID), "under": game.words.meal.salt_in if pinch else "%d in the satchel" % salt, "name": game.words.meal.salt})
	if pot.is_empty() and not jam:
		_add_jam(cloth)
		var fresh := Kitchen.untried(sim, _at_oven())
		if not fresh.is_empty() and sim.seen("cooked"):
			cloth.things.append({"kind": "new", "id": "new", "picture": picture(fresh[0]) if Kitchen.is_jam(fresh[0]) else thumbs.get("gift:" + fresh[0]), "under": " + ".join(fresh.map(_word)), "name": "Try new"})
		cloth.things.append_array(_recipes())
		cloth.things.append({"kind": "out", "id": "out", "picture": thumbs.get("fire_ring"), "under": "", "name": "Put it out"})


## Jam lies there once somebody has cooked, has the fruit for it or has made some before, and knows of something to keep it in.
func _add_jam(cloth: Cloth) -> void:
	var sim: Sim = game.sim
	if _at_oven() or game.together.sharing_pot() or not sim.seen("cooked"):
		return
	var made := Kitchen.known(sim).filter(func(id: String) -> bool: return Kitchen.about(id).has("jam"))
	var keeps := Kitchen.kept_in(sim)
	var enough := Kitchen.fruit(sim) >= int(Kitchen.JAM.fruit)
	if made.is_empty() and not enough or keeps == "" and "glass" not in Materials.shown(sim):
		return
	var says: Dictionary = game.words.jam
	var glass: String = says.glass % int(Kitchen.JAM.glass)
	var thing := {"kind": "jam", "id": "jam", "picture": picture("jam_red" if made.is_empty() else made[0]), "name": says.name,
		"under": (says.price as String).format({"n": int(Kitchen.JAM.fruit), "what": says.own if keeps == Kitchen.JAR else glass})}
	if not enough:
		thing.short = says.fruit % int(Kitchen.JAM.fruit)
	elif keeps == "":
		thing.short = glass
		thing.from = "glass"
	cloth.things.append(thing)


## The button over the tray, once there is something in the pot. It names a dish that has been made before.
func offer() -> Dictionary:
	if jam:
		return {"says": game.words.jam.says[mini(pot.size(), 2)], "short": true}
	if pot.is_empty():
		return {}
	var known := Kitchen.dish_from(pot, _at_oven())
	var called: String = Kitchen.about(known).name.to_lower() if game.sim.state.kitchen.recipes_utc.has(known) else "it"
	return {"says": ("Bake " if _at_oven() else "Cook ") + called}


## What has been made before: the ones there is enough for, newest first, then a few that need something.
func _recipes() -> Array:
	var sim: Sim = game.sim
	var ready := []
	var later := []
	var known: Array = sim.state.kitchen.recipes_utc.keys()
	known.sort_custom(func(a: String, b: String) -> bool: return float(sim.state.kitchen.recipes_utc[a]) > float(sim.state.kitchen.recipes_utc[b]))
	for dish: String in known:
		var about := Kitchen.about(dish)
		if about.from.is_empty() or Kitchen.dish_from(about.from, _at_oven()) != dish:
			continue
		var missing: Array = about.from.filter(func(id: String) -> bool: return Kitchen.held(sim, id) < 1)
		var thing := {"kind": "recipe", "id": dish, "name": Satchel.SHORT_NAMES.get(about.name, about.name), "under": " + ".join(about.from.map(_word))}
		if missing.is_empty():
			ready.append(thing)
		else:
			thing.short = Content.listed(missing.map(_word))
			later.append(thing)
	var out := (ready + later).slice(0, SHOWN)
	for thing: Dictionary in out:
		thing.picture = picture(thing.id)
	return out


## A dish's picture, painted the first time it is asked for.
func picture(dish: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has("dish:" + dish) and not pictures.is_empty():
		_paint(dish)
	return pictures.get("dish:" + dish)


func _paint(dish: String) -> void:
	await Thumbs.add_dish(game.hud.thumbs, game.look, self, dish)
	if game.hud.cloth.open and (game.satchel.mode in ["", "cooking", "shelf"] or game.satchel.mode.begins_with("home:")):
		game.satchel.fill()


# --- The recipes ------------------------------------------------------------------------------------------------------


func open_page() -> void:
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	var page := RecipePage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
	page.stand_among(game.satchel.shelf(), "recipes")


func is_baked(dish: String) -> bool:
	return Kitchen.about(dish).get("oven", false)


## What goes in it, and where.
func made_from(dish: String) -> String:
	var from: Array = Kitchen.about(dish).from
	if Kitchen.about(dish).has("jam"):  # Of these, only what has been picked here.
		var some: Array = Kitchen.about(dish).jam.filter(func(id: String) -> bool: return UsesOf.has_had(game.sim, id))
		return (game.words.recipes.jam as String).format({"what": Content.listed((some if not some.is_empty() else Kitchen.about(dish).jam.slice(0, 1)).map(_word), "or")})
	if Kitchen.about(dish).has("sea"):
		return game.words.recipes.sea
	if from.is_empty():
		return game.words.recipes.get("islands_%d" % int(Kitchen.about(dish).get("islands", 0)), game.words.recipes.any)
	return Sayings.capital(game.words.recipes["oven" if is_baked(dish) else "pot"].format({"what": Content.listed(from.map(_word))}))


## The nearest fire here that makes this dish, lit ones first, or {}.
func _fire_for(dish: String) -> Dictionary:
	var best := {}
	var least := INF
	for item: Dictionary in game.sim.state.home.items:
		if item.id not in ["fire_ring", "stove", "bread_oven"] or not game.home.things.has(int(item.uid)) \
				or Kitchen.dish_from(Kitchen.about(dish).from, item.id == "bread_oven") != dish:
			continue
		var gap: float = game.home.things[int(item.uid)].position.distance_to(game.person.position) + (0.0 if game.sim.is_on(item) else 100.0)
		if gap < least:
			least = gap
			best = item
	return best


## Why it can't be made again from here now, and what would help, or "" if it can.
func why_not(dish: String) -> String:
	var says: Dictionary = game.words.recipes
	var from: Array = Kitchen.about(dish).from
	if from.is_empty():
		return says.mix
	if game.shore or game.together.away.on() or game.travel.seated:
		return says.home
	if busy() or game.together.sharing_pot():
		return says.busy
	var missing := from.filter(func(id: String) -> bool: return Kitchen.held(game.sim, id) < 1)
	if not missing.is_empty():
		return says.short.format({"what": Content.listed(missing.map(_word))})
	if _fire_for(dish).is_empty():
		return _fire_elsewhere(["bread_oven"] if is_baked(dish) else ["fire_ring", "stove"])
	return ""


## Where one of these is, if not here: in the garden, in a room or in the satchel. Only without any does one have to be built.
func _fire_elsewhere(any_of: Array) -> String:
	var says: Dictionary = game.words.recipes
	for place: Array in [["elsewhere", Rooms.garden(game.sim).items], ["indoors", Rooms.items(game.sim)], ["in_bag", game.sim.state.bag.stored_items]]:
		for thing: Dictionary in place[1]:
			if thing.id in any_of:
				return says[place[0]].format({"what": game.content.name_of(thing.id).to_lower()})
	return says.needs_oven if "bread_oven" in any_of else says.fire


## Goes to the fire, lights it if it is out, and makes the dish.
func again(dish: String) -> void:
	if why_not(dish) != "":
		return
	var fire := _fire_for(dish)
	game.walker.go(game.sim.cells(fire.id, Sim.tile_of(fire), int(fire.turn)), true, func() -> void:
		if game.sim.by_uid(int(fire.uid)).is_empty() or busy():
			return
		var why := why_not(dish)
		if why != "":  # Some of it was given away on the way there. What is left would make something else.
			game.hud.say(why, 4.0)
			return
		_fire = int(fire.uid)
		if not game.sim.is_on(fire):
			_switch(fire)
		pot.assign(Kitchen.things_for(game.sim, Kitchen.about(dish).from))
		for i in pot.size():
			_toss(pot[i], i)
		start())


## What picking a plant gives, in one word.
func _word(id: String) -> String:
	return Kitchen.word_for(game.content, id)


func act(thing: Dictionary) -> void:
	match thing.kind:
		"food":
			pot.append(thing.id)
			_toss(thing.id, pot.size())
			game.satchel.fill()
			if pot.size() >= Kitchen.MOST:
				start(true, game.satchel.many)
		"jam":
			jam = true
			game.satchel.fill()
			game.hud.say(game.words.jam.choose, 4.0)
		"recipe":
			pot.assign(Kitchen.things_for(game.sim, Kitchen.about(thing.id).from))
			for i in pot.size():
				_toss(pot[i], i)
			start()
		"new":
			pot.assign(Kitchen.untried(game.sim, _at_oven()))
			for i in pot.size():
				_toss(pot[i], i)
			start()
		"pinch":
			pinch = not pinch
			game.sound.effect("rustle", 1.5, 0.5)
			if pinch and not game.sim.seen("told:pinch"):
				game.sim.mark_seen("told:pinch")
				game.hud.say(game.words.meal.pinch, 4.0)
			game.satchel.fill()
		"empty":
			if pot.is_empty():
				jam = false
			pot.clear()
			pinch = false
			game.satchel.fill()
		"out":
			game.hud.cloth.open = false
			var fire: Dictionary = game.sim.by_uid(_fire)
			if not fire.is_empty() and game.sim.is_on(fire):
				_switch(fire)


## Something hops from the hand into the pot.
func _toss(id: String, turn: int, by: PersonModel = null) -> void:
	if not game.home.things.has(_fire):
		return
	var node := Node3D.new()
	game.home.add_child(node)
	var drawn: ArrayMesh = FoodModels.bowl(id) if Kitchen.is_jam(id) else PatchModels.gift(id) if id in Materials.SEA else PlantModels.gift(id)
	var mesh: MeshInstance3D = game.look.put_mesh(drawn, node)
	mesh.position.y = -drawn.get_aabb().get_center().y
	var to := _pot_at()
	var from: Vector3 = (by if by else game.person).position + Vector3(0, 0.9, 0)
	var t := node.create_tween()
	t.tween_method(func(k: float) -> void:
		node.position = from.lerp(to, k) + Vector3(0, 0.7 * sin(k * PI), 0)
		node.scale = Vector3.ONE * lerpf(0.6, 0.25, k), 0.0, 1.0, 0.38 + 0.08 * (turn % 3))
	t.tween_callback(func() -> void:
		node.queue_free()
		game.sound.effect("plop", 1.2, 0.5)
		game.buzz(0.12)
		game.home.pop(_fire, 0.05, false))


## How many times over there is enough picked for what is in the pot. With a friend at it, once.
func most() -> int:
	if pot.is_empty() or jam or game.together.sharing_pot():
		return 1
	return pot.map(func(id: String) -> int: return Kitchen.held(game.sim, id) / pot.count(id)).min()


## `times` cooks the same again and again in one go.
func start(by_hand := true, times := 1) -> void:
	if jam and pot.size() < int(Kitchen.JAM.fruit):
		game.hud.say(game.words.jam.choose, 4.0)
		return
	game.hud.cloth.open = false
	var there: Array[String] = []  # What was put in may have been given away since.
	for id: String in pot:
		if there.count(id) < Kitchen.held(game.sim, id):
			there.append(id)
	pot = there
	var known: int = game.sim.state.kitchen.recipes_utc.size()
	pinch = pinch and not jam and not game.together.sharing_pot()
	_own_jar = jam and Kitchen.kept_in(game.sim) == Kitchen.JAR
	_dish = Kitchen.make_jam(game.sim, pot, game.clock.now()) if jam else Kitchen.cook(game.sim, pot, game.clock.now(), _at_oven(), pinch)
	for i in 0 if jam else times - 1:
		Kitchen.cook(game.sim, pot, game.clock.now(), _at_oven(), pinch)
	leave_pot()
	if _dish == "":
		return
	if _at_oven():  # It has done what it is for, so Nipper need not suggest it any more.
		game.sim.mark_seen("used:bread_oven")
	_new = game.sim.state.kitchen.recipes_utc.size() > known
	_left = TAKES
	if by_hand:
		game.satchel.linger = 9.0
		game.person.action = "stir"


## A touch while it cooks. Returns whether there was anything to hurry.
func hurry() -> bool:
	if not busy():
		return false
	_left = maxf(0.05, _left - HURRY)
	game.home.pop(_fire, 0.07, false)
	game.sound.effect("water", 1.3, 0.6)
	return true


## Whether this thing is the pot now cooking.
func is_on(thing: Dictionary) -> bool:
	return busy() and not thing.is_empty() and int(thing.uid) == _fire


func step(dt: float) -> void:
	_time += dt
	_step_pot(dt)
	_step_cup(dt)
	if _bites > 0.0:
		_bites -= dt
		if _bites <= 0.0:
			_finish_eating()
	_step_sign()
	_step_hum(dt)


## The bowl on the satchel shows the last meal. One eaten before that was written down shows as pot luck.
func _step_sign() -> void:
	var left := Kitchen.left(game.sim, game.clock.now()) if _bites <= 0.0 else 0.0
	var sign: MealSign = game.hud.meal
	if left > 0.0:
		if sign.left <= 0.0 or left > sign.left:
			sign.pop()
		sign.picture = picture(_last())
	sign.left = left


func _last() -> String:
	var last: Variant = game.sim.state.kitchen.get("last", "")
	return last if last is String and Kitchen.dishes().has(last) else "pot_luck"


## The bowl on the satchel was touched.
func tell() -> void:
	game.sound.effect("tap", 1.0, 0.5)
	game.hud.meal.pop()
	game.hud.say(_what_it_does(), 5.0, "", true)


## What the last meal does and until when, and in a few words whatever an earlier one still does.
func _what_it_does() -> String:
	var says: Dictionary = game.words.meal
	var now: float = game.clock.now()
	var good: Variant = game.sim.state.kitchen.get("last_good", "")
	if not good is String or not good in Kitchen.GOODS:  # Eaten before kinds of dishes differed.
		good = "any"
	var until := Guide.meal_lasts(Kitchen.hours(game.sim, now), GameClock.hour_of(now))
	var line: String = "%s. %s" % [Kitchen.about(_last()).name, says[good].format({"until": until})]
	var still := Kitchen.GOODS.filter(func(other: String) -> bool: return other != good and Kitchen.does(game.sim, other, now))
	return line if still.is_empty() else line + " " + says.still.format({"what": Content.listed(still.map(func(other: String) -> String: return says.short[other]))})


## What a dish would do, for whoever hasn't eaten it yet.
func would_do(dish: String) -> String:
	return (game.words.meal[Kitchen.about(dish).good] as String).format({"until": game.words.meal.hours})


func _step_pot(dt: float) -> void:
	var there: bool = game.home.things.has(_fire)
	for i in _puffs.size():
		_puffs[i].visible = busy() and there
		if _puffs[i].visible:
			var t := fposmod(_time * 0.75 + i / 6.0, 1.0)
			_puffs[i].global_position = _steam_at() + Vector3(0.12 * sin(i * 2.4 + t * 2.0), 1.1 * t, 0.12 * cos(i * 2.4 + t * 2.0))
			_puffs[i].scale = Vector3.ONE * maxf(0.01, sin(t * PI) * (0.7 + 0.5 * t))
	if not busy():
		return
	_left -= dt
	game.sound.keep("sizzle" if _at_oven() else "boil", 0.5)
	if _left <= 0.0:
		_left = 0.0
		_serve()


func _serve() -> void:
	game.satchel.linger = 2.5
	var person: PersonModel = game.person
	var stayed := person.action == "stir"
	if stayed:
		person.action = ""
	game.together.served(_dish)
	for i in 3:
		_notes_in(0.11 * i, [0, 4, 7][i], 0.6)
	if game.home.things.has(_fire):
		var node := Node3D.new()
		game.add_child(node)
		game.look.put_mesh(FoodModels.bowl(_dish), node)
		node.global_position = game.home.to_global(_pot_at()) + Vector3(0, 0.04, 0)
		node.scale = Vector3.ONE * 0.3
		var t := node.create_tween()
		t.tween_property(node, "position:y", node.position.y + 0.75, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(node, "scale", Vector3.ONE * 2.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.8)
		t.tween_callback(func() -> void: game.into_satchel(node, node.queue_free))
	var line: String = Kitchen.about(_dish).name + "."
	if not game.sim.seen("ate"):
		line += " " + game.words.home.eat_it
	elif _new:
		line += " " + Kitchen.about(_dish).get("say", "")
	if _own_jar:
		line += " " + game.words.jam.jar_back
	game.hud.say(line, 4.5 if _new or _own_jar or not game.sim.seen("ate") else 2.4)


# --- Eating -----------------------------------------------------------------------------------------------------------


## Finds somewhere to sit if there is somewhere near, then eats.
func eat(dish: String) -> void:
	if mouth_full() or Kitchen.bowls(game.sim, dish) < 1:
		return
	game.hud.cloth.open = false
	if game.furniture.sets.dining.bring(dish):
		return
	var seat := {} if game.shore or game.travel.seated or game.person.action in PersonModel.SITS else _seat_near()
	if seat.is_empty():
		if game.walker.is_walking():
			game.walker.stop()
		_tuck_in(dish)
	else:
		game.uses.sit(seat, _tuck_in.bind(dish))


func _seat_near() -> Dictionary:
	var best := {}
	var near := SEAT_NEAR
	for item: Dictionary in game.here_sim().state.home.items:
		if (Sizes.kind(item.id) in ["bench", "tarp_shelter", "rug", "flat_stone", "feast_table"] or FurnitureModels.has(item.id) and ObjectModels.is_seat(item.id) and ObjectModels.seat(item.id)[2] != "lie") \
				and game.here_sim().terrace_of(Sim.tile_of(item)) == game.here_sim().terrace_of(game.walker.tile):
			var gap: float = game.here_home().things[int(item.uid)].position.distance_to(game.person.position)
			if gap < near and game.uses.can_sit(item):
				near = gap
				best = item
	return best


func _tuck_in(dish: String) -> void:
	if _bites > 0.0 or not Kitchen.take_bowl(game.sim, dish):
		return
	if is_drink(dish):
		_sip_at(dish)
	else:
		begin(dish, FoodModels.bowl(dish))


static func is_drink(dish: String) -> bool:
	return Kitchen.about(dish).get("good", "") == "drink"


## Something to drink in the satchel, or "". What was taken away from a café goes first.
func to_drink() -> String:
	var all: Array = game.sim.state.kitchen.dishes.keys().filter(is_drink)
	var away := all.filter(func(id: String) -> bool: return id in Cafe.drinks())
	return away[0] if not away.is_empty() else all[0] if not all.is_empty() else ""


## Whether there is something to drink, and a hand free for it.
func may_sip() -> bool:
	return _bites <= 0.0 and game.person._bowl == null and not game.person.cup and to_drink() != ""


## A drink isn't gone in three bites. It stays in the hand, with a sip now and then, for as long as they sit there.
func _sip_at(dish: String) -> void:
	_take_in(dish)
	_then = Callable()
	hold_cup(game.look, game.person, dish)
	_cup = game.person._bowl
	_cup_left = CUP_FOR
	_cup_sat = game.person.action in PersonModel.SITS
	game.sound.effect("cup", 1.1, 0.4)


static func hold_cup(look: Look, person: PersonModel, dish: String) -> void:
	person.hold_bowl(look, FoodModels.bowl(dish))
	(person._bowl.get_child(0) as Node3D).transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * CUP_SIZE), Vector3.ZERO)
	person.sipping = true


## What is in the hand for friends to see: a dish being eaten, or a cup.
func in_hand() -> String:
	return _eating if _bites > 0.0 or _cup_left > 0.0 else ""


func _step_cup(dt: float) -> void:
	if _cup_left <= 0.0:
		return
	_cup_left -= dt
	var mine: bool = is_instance_valid(_cup) and game.person._bowl == _cup
	var sits: bool = game.person.action in PersonModel.SITS
	if mine and _cup_left > 0.0 and (sits or not _cup_sat):
		_cup_sat = _cup_sat or sits
		if _cup_left < CUP_FOR - FIRST_SIP:
			_tell_good()
		return
	_cup_left = 0.0
	_cup = null
	if mine:
		game.person.sipping = false
		_finish_eating()


func is_eating() -> bool:
	return _bites > 0.0


## Whether they are still eating the last one, and says so. Ask before anything else is taken off a shelf to be eaten.
func mouth_full() -> bool:
	if is_eating():
		game.furniture.sets.dining.say("busy", 2.4)
	return is_eating()


## Eats something that is no longer in the satchel, holding `held`: the bowl, or a spoon at a table.
func begin(dish: String, held: Mesh, then := Callable()) -> void:
	_take_in(dish)
	_then = then
	_bites = 2.6
	game.person.sipping = false
	game.person.hold_bowl(game.look, held)
	game.person.eating = 1.0
	game.munch(4, 1.0, 0.45)


func _take_in(dish: String) -> void:
	_cup_left = 0.0
	_eating = dish
	_first_meal = not game.sim.seen("ate")
	_begun = Kitchen.eaten(game.sim, game.clock.now(), dish)  # With the bowl gone it has done its good, even if the game ends before the last bite.


## They got up before the last bite.
func enough() -> void:
	_bites = 0.0
	_finish_eating()


func _finish_eating() -> void:
	game.person.hold_bowl(game.look, null)
	if _then.is_valid():
		_then.call()
	_then = Callable()
	game.dressing.refresh()
	for i in 4:
		_notes_in(0.16 * i, [7, 9, 12, 16][i], 0.35)
	_hum = 9.0
	_tell_good()


## What it has done for them, once.
func _tell_good() -> void:
	if _first_meal:
		game.hud.say(game.words.home.ate, 5.0)
	elif _begun != "" and (not game.sim.seen("good:" + _begun) or _last() == "pot_luck"):  # Once for each kind. After that the bowl says it.
		game.sim.mark_seen("good:" + _begun)
		game.hud.say(_what_it_does(), 5.0)
	if _begun == "sweet":
		game.wildlife.crumbs()
	_begun = ""
	_first_meal = false


## Someone who has eaten hums to themselves now and then.
func _step_hum(dt: float) -> void:
	if not _notes.is_empty():
		_notes[0] -= dt
		while not _notes.is_empty() and _notes[0] <= 0.0:
			game.sound.effect("note", _notes[1], _notes[2])
			_notes = _notes.slice(3)
	_hum -= dt
	if _hum <= 0.0:
		_hum = randf_range(24.0, 45.0)
		if Kitchen.is_fed(game.sim, game.clock.now()) and game.mode in [game.Mode.HOME, game.Mode.SHORE] and not game.hud.is_open():
			var from: int = [0, 5, -5].pick_random()
			for i in HUM.size():
				_notes_in(0.0 if i == 0 else 0.34, HUM[i] + from, 0.13)


## Adds a note this long after the one before it.
func _notes_in(after: float, note: int, loud: float) -> void:
	_notes.append_array([after, pow(2.0, note / 12.0), loud])


## Once a second: a lit fire warms whoever is near it, for a while after they leave, too.
func tick() -> void:
	if game.shore or game.travel.seated:
		return
	for item: Dictionary in game.sim.state.home.items:
		if item.id in ["fire_ring", "stove", "bread_oven"] and game.sim.is_on(item) and game.home.things.has(int(item.uid)) \
				and game.home.things[int(item.uid)].position.distance_to(game.person.position) < 2.4:
			Kitchen.warm_up(game.sim, game.clock.now(), Purpose.warmth(game.sim, game.walker.tile))
			return

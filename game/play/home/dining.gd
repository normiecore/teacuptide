extends HomeShelves
## Eating at a table: a touch on it lays out the dishes, each goes to a place somebody can sit at, and one button sits down
## to it. What is served in the player's own bowls and plates finds its own way back to the dish cupboard. The rules are in
## core/meals.gd.

const Models := preload("res://look/models/home/dining.gd")
const KEEPS := ["pantry", "kitchen_counter"]  ## Where else in the room there may be a dish.
const LOOKED_AT := 2.4  ## Seconds an empty bowl stays before it goes back.
const FLIES := 0.55

var _meal := {}  ## What the player is eating: {uid, place, sat}, the last once they have sat down.
var _look_again := 0.0
var _alone := 0  ## How many times it has been said that a chair would help.
var _own := false
var _clearing := 0  ## Empty bowls on their way back.


func new_home() -> void:
	_meal = {}
	_look_again = 0.0


func finish() -> void:
	_meal = {}
	_sweep()


func slots_of(id: String) -> Array:
	return Models.SLOTS.get(id, [])


func words_for(id: String) -> Dictionary:
	if id == "dish_cupboard":
		return {"choose": "cupboard_choose", "none": "cupboard_none", "full": "cupboard_full", "no": "cupboard_no", "rest": "cupboard_rest"}
	return {"choose": "table_choose", "none": "table_none", "full": "table_full", "no": "table_no", "rest": "table_rest"}


func touch(thing: Dictionary, at: Vector2) -> bool:
	match thing.id:
		"dining_chair":
			var here := Meals.place_of(game.sim, thing)
			if not here.is_empty():
				_tuck_in(here[0], here[1])
			sit(thing)
		"dining_table": _touch_table(thing, at)
		"dish_cupboard": touch_places(thing, at)
		_: return false
	return true


# --- The table --------------------------------------------------------------------------------------------------------


func _touch_table(table: Dictionary, at: Vector2) -> void:
	var place := place_at(table, at)
	var dish := Meals.dish_at(table, place)
	if not dish.is_empty():
		var offers := [["eat", eat_at.bind(table, place)], ["take", func() -> void:
			go_to(table, func() -> void:
				if Meals.dish_at(still(table), place) == dish:
					take_off(still(table), place), false)]]
		if how_many(table) < room(table) and not _choices(table).is_empty():
			offers.append(["add", choose.bind(table)])
		game.arrange.ask(table, offers)
	elif _sits_at(table) >= 0:  # Without getting up.
		choose(table)
	else:
		go_to(table, func() -> void: choose(still(table)), false)


## The place the player is sitting at, or -1.
func _sits_at(table: Dictionary) -> int:
	for place in Holds.ROOM[Meals.TABLE]:
		var chair := Meals.chair_at(game.sim, table, place)
		if not chair.is_empty() and is_on(chair) and game.person.position.distance_to(node_of(chair).position) < 0.6:
			return place
	return -1


## Where the next dish goes: before the player if they sit here, then where there is a chair, the nearest first. The far side
## of the table counts as nearer than it is, because whoever sits there can be seen eating.
func next_place(table: Dictionary) -> int:
	var on := Holds.on(table)
	var mine := _sits_at(table)
	var best := -1
	var least := INF
	for place in on.size():
		if on[place] != null:
			continue
		var tile := Meals.seat_tile(game.sim, table, place)
		var gap: float = Vector2(tile - game.walker.tile).length() + (0.0 if place == mine else 10.0 if not Meals.chair_at(game.sim, table, place).is_empty() else 100.0) \
				+ (3.0 if Meals.side(game.sim, table, place).y > 0 else 0.0)
		if gap < least:
			least = gap
			best = place
	return best


func put(thing: Dictionary, kind: String, id: String) -> bool:
	if thing.id != Meals.TABLE:
		return super(thing, kind, id)
	var place := next_place(thing)
	if place < 0 or kind != "dish" or Kitchen.bowls(game.sim, id) < 1 and not _fetch(id):
		return false
	if Holds.put(game.sim, thing, kind, id, game.clock.now(), place) < 0:
		return false
	Meals.serve(game.sim, thing, place)
	if place != _sits_at(thing):  # Not from under them.
		_tuck_in(thing, place)
	game.home.refresh()
	game.hands.thud(thing.id, 0.7)
	return true


## Dishes on the shelves in the same room: {id: how many}.
func larder() -> Dictionary:
	var out := {}
	for item: Dictionary in game.sim.state.home.items:
		if item.id in KEEPS:
			for each: Variant in Holds.on(item):
				if each != null and each.kind == "dish":
					out[each.id] = int(out.get(each.id, 0)) + 1
	return out


func _fetch(dish: String) -> bool:
	for item: Dictionary in game.sim.state.home.items:
		if item.id in KEEPS:
			var i := Holds.on(item).find_custom(func(each: Variant) -> bool: return each != null and each.kind == "dish" and each.id == dish)
			if i >= 0:
				Holds.take(game.sim, item, i)
				return true
	return false


## The chair turns to the table. Returns whether it had to.
func _tuck_in(table: Dictionary, place: int) -> bool:
	if game.together.away.on() or not Meals.tuck_in(game.sim, table, place):
		return false
	game.home.refresh()
	return true


# --- What can be chosen -----------------------------------------------------------------------------------------------


func _choices(thing: Dictionary) -> Array:
	if thing.id == Meals.TABLE:
		var out := super(thing)
		for id: String in larder():
			if ["dish", id] not in out:
				out.append(["dish", id])
		return out
	return ware_choices(true)


## Bowls and plates to put away: in the satchel, and mended ones still at the tray.
func ware_choices(bowls: bool) -> Array:
	var out := []
	for id: String in game.sim.state.bag.keepsakes:
		if Plates.is_one(id):
			out.append(["keepsake", id])
	if bowls:
		for each: Array in Meals.in_satchel(game.sim):
			out.append(["thing", each[1].id, each[0], each[1]])
	for id: String in Plates.at_tray(game.sim):
		out.append(["mended", id])
	return out


func choose(thing: Dictionary) -> void:
	if thing.is_empty():
		return
	if thing.id == Meals.TABLE and _next_dish(thing) >= 0:  # Laid already, so there is something to sit down to whatever else there is.
		_for = int(thing.uid)
		lay_out()
		say("table_full" if how_many(thing) >= room(thing) else "table_rest" if _choices(thing).is_empty() else "table_choose")
		return
	super(thing)


func fill(cloth: Cloth) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.is_empty():
		return
	if thing.id != Meals.TABLE:
		add_ware(cloth, ware_choices(true))
		return
	var laid := range(room(thing)).any(func(p: int) -> bool: return not Meals.dish_at(thing, p).is_empty())
	if how_many(thing) >= room(thing):
		if laid:
			offer_back(cloth, thing)
		return
	var put_by := larder()
	for each: Array in _choices(thing):
		game.satchel.add_dish(each[1])
		if Kitchen.bowls(game.sim, each[1]) < 1:
			cloth.things[-1].under = "%d %s" % [put_by[each[1]], line("larder")]
	if laid:
		offer_back(cloth, thing)


func add_ware(cloth: Cloth, choices: Array) -> void:
	for each: Array in choices:
		if each[0] == "thing":
			var dye := FurnitureModels.dye_of(each[3])
			cloth.things.append({"kind": "thing", "id": each[1], "key": each[2], "picture": game.satchel.picture_of(each[1], dye), "paint": each[1] if dye == "" else each[1] + ":" + dye, "under": line("wheel"), "name": game.content.name_of(each[1])})
		else:
			game.satchel.add_keepsake(each[1])
			cloth.things[-1].kind = each[0]
			if each[0] == "mended":
				cloth.things[-1].under = line("tray")


func act(choice: Dictionary) -> void:
	var thing: Dictionary = game.sim.by_uid(_for)
	if thing.is_empty():
		game.hud.cloth.open = false
	elif choice.kind == "back":
		give_back(thing)
	elif thing.id == Meals.TABLE:  # It stays open, because there is the button to press.
		if not put(thing, "dish", choice.id):
			say("table_full")
		game.satchel.fill()
	else:
		put_ware(thing, choice)
		if how_many(thing) >= room(thing) or _choices(thing).is_empty():
			game.hud.cloth.open = false
		else:
			game.satchel.fill()


## Into the cupboard or the rack, straight off the mending tray if it is still there.
func put_ware(thing: Dictionary, choice: Dictionary) -> bool:
	if choice.kind == "mended":
		if not Plates.take(game.sim, choice.id):
			return false
		for each: Node in game.pastimes.get_children():
			if each.has_method("gone"):
				each.gone(choice.id)
		if not game.sim.seen("plate_out"):
			game.sim.mark_seen("plate_out")
			say("plate", 5.0)
	return put(thing, "keepsake" if choice.kind == "mended" else choice.kind, choice.get("key", choice.id))


## The button over the tray: {} or what it says.
func offer() -> Dictionary:
	var thing: Dictionary = game.sim.by_uid(_for)
	return {"says": line("eat")} if thing.get("id", "") == Meals.TABLE and _next_dish(thing) >= 0 else {}


func press() -> void:
	var table: Dictionary = game.sim.by_uid(_for)
	game.hud.cloth.open = false
	if table.get("id", "") == Meals.TABLE:
		eat_at(table, _next_dish(table))


## The dish to sit down to: the one before them, one with a chair, or any.
func _next_dish(table: Dictionary) -> int:
	var laid := range(Holds.ROOM[Meals.TABLE]).filter(func(p: int) -> bool: return not Meals.dish_at(table, p).is_empty())
	if laid.is_empty() or _sits_at(table) in laid:
		return -1 if laid.is_empty() else _sits_at(table)
	var with_chair := laid.filter(func(p: int) -> bool: return _free_chair(table, p))
	return (with_chair if not with_chair.is_empty() else laid)[0]


func _free_chair(table: Dictionary, place: int) -> bool:
	var chair := Meals.chair_at(game.sim, table, place)
	return not chair.is_empty() and (is_on(chair) or game.uses.can_sit(chair))


# --- Sitting down to it -----------------------------------------------------------------------------------------------


## Out of the satchel and onto a table near by with a chair to spare. Returns whether there was one.
func bring(dish: String) -> bool:
	if game.shore or game.together.away.on():
		return false
	for table: Dictionary in Meals.tables(game.sim):
		if node_of(table) == null or node_of(table).position.distance_to(game.person.position) > Cooking.SEAT_NEAR or game.sim.terrace_of(Sim.tile_of(table)) != game.sim.terrace_of(game.walker.tile):
			continue
		var place := next_place(table)
		if place >= 0 and _free_chair(table, place) and put(table, "dish", dish):
			eat_at(table, place)
			return true
	return false


func eat_at(table: Dictionary, place: int) -> void:
	if game.cooking.mouth_full():
		return
	var dish := Meals.dish_at(table, place)
	if dish.is_empty():
		return
	game.hud.cloth.open = false
	if _free_chair(table, place):
		var turned := _tuck_in(table, place)
		var chair := Meals.chair_at(game.sim, table, place)
		used(chair)
		if is_on(chair) and not turned:
			_begin(int(table.uid), place)
		else:
			game.uses.sit(chair, _begin.bind(int(table.uid), place))
		return
	go_to(table, func() -> void:
		var now := still(table)
		if Meals.dish_at(now, place).is_empty():
			return
		Meals.clear_place(game.sim, now, place)
		game.home.refresh()
		game.cooking.begin(dish.id, FoodModels.bowl(dish.id))
		if _alone < 2 and Meals.chair_at(game.sim, now, place).is_empty():
			_alone += 1
			say("no_chair", 5.0))


func _begin(uid: int, place: int) -> void:
	var table: Dictionary = game.sim.by_uid(uid)
	var dish := Meals.dish_at(table, place) if not table.is_empty() else {}
	if dish.is_empty() or game.cooking.is_eating():
		return
	_own = not Meals.ware_of(game.sim, dish).is_empty()
	Meals.mark(game.sim, table, place, 1)
	_meal = {"uid": uid, "place": place, "sat": false}
	used(table)
	game.cooking.begin(dish.id, Models.spoon(), _eaten.bind(uid, place))


func _eaten(uid: int, place: int) -> void:
	_meal = {}
	if _own and not game.sim.seen("own_ware"):
		game.sim.mark_seen("own_ware")
		say("own", 4.0)
	empty(uid, place)


## The bowl stands empty for a moment, and then goes back to the cupboard it came from.
func empty(uid: int, place: int) -> void:
	_clearing += 1
	await _clear_away(uid, place)
	_clearing -= 1


func _clear_away(uid: int, place: int) -> void:
	var table: Dictionary = game.sim.by_uid(uid)
	if table.is_empty():
		return
	Meals.mark(game.sim, table, place, 2)
	game.home.refresh()
	var here: int = game.homes
	await get_tree().create_timer(LOOKED_AT).timeout
	table = game.sim.by_uid(uid)
	if here != game.homes or table.is_empty() or node_of(table) == null or Holds.on(table)[place] == null or int(Holds.on(table)[place].get("done", 0)) != 2:
		return
	var dish: Dictionary = Holds.on(table)[place]
	var ware := Meals.ware_of(game.sim, dish)
	var cupboard: Dictionary = game.sim.by_uid(int(dish.ware[0])) if not ware.is_empty() else {}
	if not cupboard.is_empty() and node_of(cupboard) != null and not game.view.still:
		Meals.mark(game.sim, table, place, 3)
		game.home.refresh()
		await _fly(ware, node_of(table).global_transform * (Models.SLOTS.dining_table[place] as Vector3), node_of(cupboard).global_transform * (Models.SLOTS.dish_cupboard[int(dish.ware[1])] as Vector3))
		table = game.sim.by_uid(uid)
		if here != game.homes or table.is_empty():
			return
	Meals.clear_place(game.sim, table, place)
	game.home.refresh()


func _fly(ware: Dictionary, from: Vector3, to: Vector3) -> void:
	var node := Node3D.new()
	game.add_child(node)
	var mesh := FoodModels.keepsake(ware.id) if ware.kind == "keepsake" else Models.bowl_of(ware)
	game.look.put_mesh(mesh, node, Vector3.ZERO, false).scale = Vector3.ONE * (0.38 / maxf(mesh.get_aabb().get_longest_axis_size(), 0.01))
	node.global_position = from
	var t := node.create_tween()
	t.tween_method(func(k: float) -> void: node.global_position = from.lerp(to, k) + Vector3(0, 0.55 * sin(k * PI), 0), 0.0, 1.0, FLIES).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(FLIES).timeout
	if is_instance_valid(node):
		node.queue_free()
	sound("bowl", "place_clay", 1.2, 0.5, 1.15)


## Once a second: whoever got up in the middle has had enough, and what was eaten in another room is cleared away.
func step(dt: float) -> void:
	if not _meal.is_empty() and game.cooking.is_eating():
		var sits: bool = game.person.action in PersonModel.SITS
		if _meal.sat and not sits:
			game.cooking.enough()
		elif sits:
			_meal.sat = true
	_look_again -= dt
	if _look_again > 0.0:
		return
	_look_again = 1.0
	if _meal.is_empty() and _clearing == 0:
		_sweep()


func _sweep() -> void:
	if game.sim != null and Meals.sweep(game.sim) and game.home != null:
		game.home.refresh()


# --- The cupboard -----------------------------------------------------------------------------------------------------


func take(thing: Dictionary, i: int) -> void:
	if i in Meals.out_of(game.sim, thing):
		say("out", 3.0)
		return
	super(thing, i)


# --- For whoever comes in to eat ------------------------------------------------------------------------------------


## Dishes laid where the player isn't sitting, for a guest: [{table, place, dish, seat, at, yaw}]. `seat` is the chair's uid
## or -1, `at` where the dish is and `yaw` the way somebody there would face, in the home's own space.
func guest_places() -> Array:
	var out := []
	for table: Dictionary in Meals.tables(game.sim):
		var node := node_of(table)
		if node == null:
			continue
		var mine := _sits_at(table)
		for place in Holds.ROOM[Meals.TABLE]:
			var dish := Meals.dish_at(table, place)
			if dish.is_empty() or place == mine:
				continue
			var chair := Meals.chair_at(game.sim, table, place)
			var side := Meals.side(game.sim, table, place)
			out.append({"table": int(table.uid), "place": place, "dish": dish.id, "seat": int(chair.uid) if not chair.is_empty() else -1,
				"tile": Meals.seat_tile(game.sim, table, place), "at": node.transform * (Models.SLOTS.dining_table[place] as Vector3), "yaw": atan2(-side.x, -side.y)})
	return out


## A guest has eaten what was laid there. Nobody else can have it now.
func guest_ate(table_uid: int, place: int) -> bool:
	var table: Dictionary = game.sim.by_uid(table_uid)
	if table.is_empty() or Meals.dish_at(table, place).is_empty():
		return false
	empty(table_uid, place)
	return true

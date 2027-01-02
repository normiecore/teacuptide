class_name Shelf
extends RefCounted
## A keepsake shelf holds up to six finds, two on each board, a cabinet eight, and a few other things some too. Saved on the thing itself as
## `shows`, and handed back when it is put away. On some of them each find has a place the player chose: `spots`, a list as
## long as `shows`. Without it, or when it makes no sense, they stand in order, as in homes from before there was one.
## A shelf, a cabinet and a table also take what somebody made on the wheel: `pots`, a list of {at: the place, thing: the pot, whole}.
## A build from before that carries it along, and nothing is lost. A table takes them beside its first place, and there `at` is
## counted without that one, as in `spots`.
## A table has one place for a dish, a flower or a find (`holds`, see Sim.set_on) and these for finds beside it.

const ROOM := 4
const CHEST := "captains_chest"  ## The one with a lid. What is in it is drawn only while that is open.
const TABLES := ["table", "long_table"]  ## What a dish or a flower can lie on, in a first place of its own.
const ROOMS := {"keepsake_shelf": 6, "low_shelf": 8, "tall_shelf": 8, "wide_shelf": 12, "cabinet": 8, "narrow_cabinet": 4, "one_wall_shelf": 2, "three_wall_shelf": 6, "old_case": ROOM, "plate_rack": ROOM, "table": 3, "long_table": 6, "low_table": 3, "hung_keepsake_shelf": ROOM, CHEST: 8}
const CHOSEN := ["narrow_cabinet", "one_wall_shelf", "three_wall_shelf", "keepsake_shelf", "low_shelf", "tall_shelf", "wide_shelf", "cabinet", "table", "long_table", "low_table", "hung_keepsake_shelf", CHEST]  ## Where the player chooses the place. See play/shelf_view.gd.

const FLAT := ["table", "long_table", "low_table"]  ## Seen from above, with nothing over it.
const POTS_ON := FLAT + ["narrow_cabinet", "one_wall_shelf", "three_wall_shelf", "keepsake_shelf", "low_shelf", "tall_shelf", "wide_shelf", "cabinet", "hung_keepsake_shelf", CHEST]
const CLAY := ["clay_pot", "clay_vase", "clay_bowl", "clay_plate", "clay_nest", "clay_cup", "clay_jug", "clay_jar", "clay_teapot", Bouquets.ID]  ## What stands on a shelf, and a bouquet with it. A great jar, a fountain and tiles don't.
const FINDS := ["washed_bottle", "washed_jar", "washed_tin", "diver_helmet", "copper_kettle", "ship_lamp", "clockwork_crab",
	"diver_boots", "sea_globe", "musical_box", "weather_glass", "concertina", "ship_compass", "washed_radio"]  ## What the sea brought and was mended (core/sea_finds.gd). They stand there just as pots do.

const LATER := ["glass_garden", "soap", "tune_box", "tea_box", "humming_shell", "tile_island"]  ## Made from something else, and stood there the same way.


static var open_chest := -1  ## The uid of the chest somebody is looking into. Never saved: play/home/inlay.gd shuts it again.


static func is_shut(item: Dictionary) -> bool:
	return item.get("id") == CHEST and int(item.get("uid", -1)) != open_chest


## How many finds a thing has places for. None, for most things.
static func room(item: Dictionary) -> int:
	return ROOMS.get(item.get("id"), 0)


static func shows(item: Dictionary) -> Array:
	return item.get("shows", [])


## The place each find stands in, in the order of `shows`.
static func spots(item: Dictionary) -> Array:
	var many := shows(item).size()
	var out := []
	var kept: Variant = item.get("spots") if item.get("id") in CHOSEN else null
	if kept is Array and kept.size() == many:
		for spot: Variant in kept:
			if (spot is int or spot is float) and int(spot) >= 0 and int(spot) < room(item) and int(spot) not in out:
				out.append(int(spot))
	return out if out.size() == many else range(many)


## What was made on the wheel and stands here, by place. A find that was put where one stood by an older build comes first.
static func pots(item: Dictionary) -> Dictionary:
	var out := {}
	if item.get("id") not in POTS_ON or not item.get("pots") is Array:
		return out
	var taken := spots(item)
	for each: Variant in item.pots:
		if is_pot(each) and int(each.at) in range(room(item)) and int(each.at) not in taken and not out.has(int(each.at)):
			out[int(each.at)] = each.thing
	return out


static func is_pot(each: Variant) -> bool:
	return each is Dictionary and (each.get("at") is int or each.get("at") is float) and each.get("thing") is Dictionary and each.thing.get("id") in CLAY + FINDS + LATER


## Whether this thing in the satchel can stand on a shelf. A nest with an egg in it is somebody's.
static func is_for_show(thing: Dictionary) -> bool:
	return thing.get("id") in CLAY + FINDS + LATER and not is_same(thing.get("egg"), true)


## The satchel's own, one of each look: [key, the pot].
static func pots_in_satchel(sim: Sim) -> Array:
	var out := {}
	for thing: Dictionary in sim.state.bag.stored_items:
		if is_for_show(thing):
			out[Sim.look_key(thing)] = thing
	return out.keys().map(func(key: String) -> Array: return [key, out[key]])


## Out of the satchel, by the key of its look, and into a place.
static func _put_pot(sim: Sim, item: Dictionary, key: String, place: int) -> bool:
	var stored: Array = sim.state.bag.stored_items
	for i in range(stored.size() - 1, -1, -1):
		if is_for_show(stored[i]) and Sim.look_key(stored[i]) == key:
			var thing: Dictionary = stored.pop_at(i)
			thing.erase("fresh")
			ClayThings.stands(sim, thing)
			item.pots = item.get("pots", []) + [{"at": place, "thing": thing}]
			sim.dirty = true
			return true
	return false


## All of them that `goes` says yes to, back into the satchel. Returns how many.
static func _pots_back(sim: Sim, item: Dictionary, goes: Callable) -> int:
	if not item.get("pots") is Array:
		return 0
	var left := []
	var many := 0
	for each: Variant in item.pots:
		if is_pot(each) and goes.call(each):
			if each.thing.id == ClayThings.CUP and ClayThings.is_full(each.thing):  # Nobody carries tea in a satchel.
				ClayThings.fill(sim, each.thing, false)
			sim.state.bag.stored_items.append(each.thing)
			many += 1
		else:
			left.append(each)
	item.pots = left
	if left.is_empty():
		item.erase("pots")
	sim.dirty = true
	return many


static func fits(item: Dictionary, id: String) -> bool:
	return room(item) > 0 and (item.id != "plate_rack" or id.begins_with("plate:"))


## Into place `spot`, or the first that is free.
static func put(sim: Sim, item: Dictionary, id: String, spot := -1) -> bool:
	if not fits(item, id) or id not in sim.state.bag.keepsakes or shows(item).size() + pots(item).size() >= room(item):
		return false
	var held := spots(item)
	var taken := held + pots(item).keys()
	if spot < 0 or spot >= room(item) or spot in taken:
		spot = range(room(item)).filter(func(i: int) -> bool: return i not in taken)[0]
	sim.state.bag.keepsakes.erase(id)
	_keep(sim, item, shows(item) + [id], held + [spot])
	return true


## One of them back into the satchel. Returns which, or "".
static func take(sim: Sim, item: Dictionary, i: int) -> String:
	if i < 0 or i >= shows(item).size():
		return ""
	var left := shows(item).duplicate()
	var where := spots(item)
	var id: String = left.pop_at(i)
	where.remove_at(i)
	sim.state.bag.keepsakes.append(id)
	_keep(sim, item, left, where)
	return id


static func _keep(sim: Sim, item: Dictionary, all: Array, where: Array) -> void:
	item.shows = all
	item.spots = where
	if all.is_empty():
		item.erase("shows")
	if item.id not in CHOSEN or where == range(where.size()):
		item.erase("spots")
	sim.dirty = true


## A shelf on a wall has fewer places than the same one on the floor. What no longer fits goes into the satchel. Returns how
## many that were.
static func fit_in(sim: Sim, item: Dictionary) -> int:
	if room(item) == 0:
		return 0
	var many := maxi(shows(item).size() - room(item), 0)
	if many > 0:
		sim.state.bag.keepsakes.append_array(shows(item).slice(room(item)))
		_keep(sim, item, shows(item).slice(0, room(item)), range(room(item)))
	if item.has("pots"):
		var stay := pots(item)
		many += _pots_back(sim, item, func(each: Dictionary) -> bool: return not is_same(stay.get(int(each.at)), each.thing))
	return many


static func clear(sim: Sim, item: Dictionary) -> void:
	sim.state.bag.keepsakes.append_array(shows(item))
	item.erase("shows")
	item.erase("spots")
	_pots_back(sim, item, func(_each: Dictionary) -> bool: return true)


## How large a find is drawn there: never so large that it reaches into the next place or through the board above.
static func scale_of(item: Dictionary, size: Vector3) -> float:
	var most := [0.7, 0.34, 0.5] if item.id in TABLES else [0.70, 0.33, 0.34] if item.id == CHEST else [0.85, 0.40, 0.38]
	return minf(most[0], minf(most[1] / maxf(maxf(size.x, size.z), 0.01), most[2] / maxf(size.y, 0.01)))


const LEANS := 0.20


## A mended plate stands on its edge, a little back, so that its picture is seen. On a table it lies flat.
static func stand_plate(item: Dictionary, at: Vector3, box: AABB) -> Transform3D:
	if item.id in FLAT + [CHEST]:
		return stand(item, at, box, true)
	var wide := maxf(box.size.x, box.size.z)
	var big := scale_of(item, Vector3(wide, wide, box.size.y))
	var turn := Basis(Vector3.RIGHT, PI * 0.5 - LEANS)
	return Transform3D(turn.scaled(Vector3.ONE * big), at + Vector3(0, wide * 0.5 * cos(LEANS) * big, 0))


const CLAY_BIG := {"clay_cup": 0.52, "clay_teapot": 0.60}  ## So large on a table, where a spout may reach out over its place. By their boxes alone a cup would be as large as the teapot beside it.


const BACKS := {"keepsake_shelf": -0.10, "low_shelf": -0.10, "tall_shelf": -0.10, "wide_shelf": -0.10, "cabinet": -0.17, "narrow_cabinet": -0.17, "one_wall_shelf": -0.385, "three_wall_shelf": -0.385, "hung_keepsake_shelf": -0.385}  ## Where the back of it is, which nothing reaches into.


## How something with this box stands in a place: as large as it may be, on the board, and as far forward as it needs to be.
static func stand(item: Dictionary, at: Vector3, box: AABB, on_board := false, clay := "") -> Transform3D:
	var big := scale_of(item, box.size)
	if CLAY_BIG.has(clay):
		big = CLAY_BIG[clay] if item.id in TABLES + ["low_table"] else minf(big, CLAY_BIG[clay])
	if on_board:
		at.y -= box.position.y * big
	at.z = maxf(at.z, BACKS.get(item.id, -INF) - box.position.z * big)
	return Transform3D(Basis.from_scale(Vector3.ONE * big), at)


## The same for a pot. What is arranged in it may reach out over its neighbours, or everything would be tiny, but never
## through the board above.
static func stand_pot(item: Dictionary, at: Vector3, box: AABB, pot: Dictionary) -> Transform3D:
	if not Arranging.holds_any(pot):
		return stand(item, at, box, true, pot.id)
	var wide := Bouquets.RIM.y
	var high := Bouquets.RIM.x
	if not Bouquets.is_one(pot):
		var rings: Array = Pottery.tidy(pot.look).rings
		wide = Pottery.widest(rings) * Pottery.GROWS
		high = Pottery.height(rings) * Pottery.GROWS
	var flat: bool = item.id in FLAT
	var big := minf(0.62, minf(0.19 / wide, (0.5 if flat else 0.44) / (high if flat else box.size.y)))
	at.z = maxf(at.z, BACKS.get(item.id, -INF) + wide * big)
	return Transform3D(Basis.from_scale(Vector3.ONE * big), at)


# --- By place, for whatever the player chooses the place on -------------------------------------------------------


## All the places, in the thing's own space. A table's first is the one for a dish.
static func places(item: Dictionary) -> Array:
	if item.get("id") not in CHOSEN:
		return []
	return ([ObjectModels.plate(item.id)] if item.id in TABLES else []) + ObjectModels.shelf(item.id)


## What is in a place: {kind, id}, or {}. A pot is a "stored" and comes with the `thing` itself.
static func at(item: Dictionary, place: int) -> Dictionary:
	if item.get("id") in TABLES:
		if place == 0:
			return item.holds if item.get("holds") != null else {}
		place -= 1
	if item.has("pots") and pots(item).has(place):
		var pot: Dictionary = pots(item)[place]
		return {"kind": "stored", "id": pot.id, "thing": pot}
	var i := spots(item).find(place)
	return {"kind": "keepsake", "id": shows(item)[i]} if i >= 0 else {}


## Whether this could go there now.
static func takes(item: Dictionary, place: int, kind: String) -> bool:
	return place >= 0 and place < places(item).size() and at(item, place).is_empty() and (kind == "keepsake" or item.id in TABLES and place == 0 and kind != "stored" or kind == "stored" and item.id in POTS_ON and (place > 0 or item.id not in TABLES))


## The first place this could go, or -1.
static func first_free(item: Dictionary, kind: String) -> int:
	for place in places(item).size():
		if takes(item, place, kind):
			return place
	return -1


## `id` is what it is called, and for a pot the key of its look (Sim.look_key).
static func set_at(sim: Sim, item: Dictionary, place: int, kind: String, id: String) -> bool:
	if not takes(item, place, kind):
		return false
	if kind == "stored":
		return _put_pot(sim, item, id, place - int(item.id in TABLES))
	if item.id in TABLES:
		return sim.set_on(item, kind, id) if place == 0 else put(sim, item, id, place - 1)
	return put(sim, item, id, place)


## Back into the satchel. Returns {kind, id}, or {}.
static func take_at(sim: Sim, item: Dictionary, place: int) -> Dictionary:
	var was := at(item, place)
	if was.is_empty():
		return {}
	if item.id in TABLES and place == 0:
		return sim.take_held(item)
	if was.kind == "stored":
		_pots_back(sim, item, func(each: Dictionary) -> bool: return is_same(each.thing, was.thing))
		return was
	take(sim, item, spots(item).find(place - int(item.id in TABLES)))
	return was

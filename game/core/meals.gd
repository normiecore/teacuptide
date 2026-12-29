class_name Meals
extends RefCounted
## Eating at a dining table. The table has two, four or six places, first those on the near side and then those across from them, each with the tile in front of it for somebody to sit on. A dish
## lies in a place as anything does that core/holds.gd keeps: {kind, id, t}, and here also
##   ware  [uid of a dish cupboard, place in it]: what of the player's own it is served on. It still belongs to that cupboard.
##   done  1 once somebody has begun on it, 2 when it is empty, 3 on its way back. Then the dish has done its good.
## Nothing has to be washed or carried back, and with nothing of their own on the table there is always a plain bowl.

const TABLE := "dining_table"
const TABLES := ["dining_table", "round_table", "long_dining_table", "tiled_table"]  ## Its sizes: for four, for two, and for six. And the one with tiles in its top, for four.
const CUPBOARD := "dish_cupboard"
const CHAIRS := ["dining_chair", "hoop_chair", "log_stool", "armchair"]  ## What stands high enough to eat from there.
const WARE := ["clay_bowl", "clay_plate", "clay_cup"]  ## Off the potter's wheel. Mended plates go in too.
const ON_PLATES := ["parcels", "skewers", "squares", "chips", "loaf", "cake", "honey", "jam"]  ## Shapes of food that lie on a plate.
const IN_CUPS := ["tea", "drink"]


## What sort of thing a dish is served in: plate, bowl or cup.
static func served_in(dish: String) -> String:
	var form: String = Kitchen.about(dish).get("form", "bowl")
	return "plate" if form in ON_PLATES else "cup" if form in IN_CUPS else "bowl"


static func tables(sim: Sim) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in TABLES)


## The dish in a place, or {}. One that has been begun on is no longer there to be had.
static func dish_at(table: Dictionary, place: int) -> Dictionary:
	var on := Holds.on(table)
	return on[place] if place >= 0 and place < on.size() and on[place] != null and on[place].kind == "dish" and not on[place].has("done") else {}


# --- Where to sit -----------------------------------------------------------------------------------------------------


## The step from the table towards whoever sits at a place, and the tile they sit on.
static func side(sim: Sim, table: Dictionary, place: int) -> Vector2i:
	var cells := sim.own_cells(TABLE, Sim.tile_of(table), int(table.turn))  # Which way it lies is the same for all of them.
	var along := cells[1] - cells[0]
	return Vector2i(-along.y, along.x) * (1 if place < across(table) else -1)


## How many sit beside each other at it.
static func across(table: Dictionary) -> int:
	return Holds.ROOM[table.id] / 2


static func cell(sim: Sim, table: Dictionary, place: int) -> Vector2i:
	return sim.own_cells(table.id, Sim.tile_of(table), int(table.turn))[place % across(table)]


static func seat_tile(sim: Sim, table: Dictionary, place: int) -> Vector2i:
	return cell(sim, table, place) + side(sim, table, place)


## What there is to sit on at a place, or {}.
static func chair_at(sim: Sim, table: Dictionary, place: int) -> Dictionary:
	var to := seat_tile(sim, table, place)
	if sim.terrace_of(to) != sim.terrace_of(cell(sim, table, place)) or not House.can_cross(sim, cell(sim, table, place), side(sim, table, place)):
		return {}  # Up a step, or on the other side of a wall.
	var there := sim.item_at(to)
	return there if there.get("id", "") in CHAIRS else {}


## The table and place a chair belongs to: [table, place], or [].
static func place_of(sim: Sim, chair: Dictionary) -> Array:
	for table: Dictionary in tables(sim):
		for place in Holds.ROOM[table.id]:
			var there := chair_at(sim, table, place)
			if not there.is_empty() and int(there.uid) == int(chair.uid):
				return [table, place]
	return []


## Turned to face the table. Returns whether it had to move.
static func tuck_in(sim: Sim, table: Dictionary, place: int) -> bool:
	var chair := chair_at(sim, table, place)
	if chair.is_empty():
		return false
	var way := Vector2i(0, 1)
	for turn in 4:
		if way == -side(sim, table, place):
			if int(chair.turn) == turn:
				return false
			chair.turn = turn
			sim.dirty = true
			return true
		way = Vector2i(-way.y, way.x)
	return false


# --- What it is served on ---------------------------------------------------------------------------------------------


static func is_ware(kind: String, id: String) -> bool:
	return kind == "keepsake" and Plates.is_one(id) or kind == "thing" and id in WARE


## The satchel's own bowls and plates from the wheel, one of each look: [key, the thing].
static func in_satchel(sim: Sim) -> Array:
	var out := {}
	for thing: Dictionary in sim.state.bag.stored_items:
		if thing.id in WARE:
			out[Sim.look_key(thing)] = thing
	return out.keys().map(func(key: String) -> Array: return [key, out[key]])


## The piece of the player's own that a dish lies on, or {} for a plain one.
static func ware_of(sim: Sim, dish: Variant) -> Dictionary:
	if not dish is Dictionary or not dish.get("ware") is Array or dish.ware.size() != 2 or not dish.ware.all(func(n: Variant) -> bool: return n is int or n is float):
		return {}
	for item: Dictionary in sim.state.home.items:
		if item.id == CUPBOARD and int(item.uid) == int(dish.ware[0]):
			var on := Holds.on(item)
			var i := int(dish.ware[1])
			return on[i] if i >= 0 and i < on.size() and on[i] != null and is_ware(on[i].kind, on[i].id) else {}
	return {}


static var poured := []  ## Cups that are out for tea, as in `ware`. Never saved: play/tea_table.gd puts them back.


## Which places of a cupboard are bare because what belongs there is on a table.
static func out_of(sim: Sim, cupboard: Dictionary) -> Array:
	var out := poured.filter(func(c: Array) -> bool: return c[0] == int(cupboard.uid)).map(func(c: Array) -> int: return c[1])
	for table: Dictionary in tables(sim):
		for dish: Variant in Holds.on(table):
			if not ware_of(sim, dish).is_empty() and int(dish.ware[0]) == int(cupboard.uid):
				out.append(int(dish.ware[1]))
	return out


## Looks out something of the player's own for the dish in a place: a bowl for soup, a plate for cake, and a plate under
## the bowl if there is no better one. A cup needs nothing.
static func serve(sim: Sim, table: Dictionary, place: int) -> void:
	var dish := dish_at(table, place)
	if dish.is_empty():
		return
	var wanted := served_in(dish.id)
	if wanted == "cup":
		return
	var found := free_ware(sim, wanted)
	if found.is_empty() and wanted == "bowl":
		found = free_ware(sim, "plate")
	if not found.is_empty():
		dish.ware = found
		sim.dirty = true


## The first bowl, plate or cup of the player's own that stands in a cupboard and isn't out on a table: [uid of the cupboard,
## its place there], as in a dish's `ware`, or [].
static func free_ware(sim: Sim, wanted: String) -> Array:
	for cupboard: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == CUPBOARD):
		var gone := out_of(sim, cupboard)
		var on := Holds.on(cupboard)
		for i in on.size():
			if on[i] == null or i in gone or not is_ware(on[i].kind, on[i].id) or on[i].get("item") is Dictionary and Arranging.holds_any(on[i].item):
				continue
			if {"clay_bowl": "bowl", "clay_cup": "cup"}.get(on[i].id, "plate") == wanted:
				return [int(cupboard.uid), i]
	return []


# --- Clearing away ----------------------------------------------------------------------------------------------------


static func mark(sim: Sim, table: Dictionary, place: int, done: int) -> void:
	var on := Holds.on(table)
	if place >= 0 and place < on.size() and on[place] != null:
		on[place].done = done
		sim.dirty = true


static func clear_place(sim: Sim, table: Dictionary, place: int) -> void:
	var on := Holds.on(table)
	if place >= 0 and place < on.size():
		on[place] = null
		Holds._keep(sim, table, on)


## Whatever was eaten when the game was closed is cleared away. Returns whether there was any.
static func sweep(sim: Sim) -> bool:
	var any := false
	for table: Dictionary in tables(sim):
		var on := Holds.on(table)
		for place in on.size():
			if on[place] != null and on[place].has("done"):
				clear_place(sim, table, place)
				any = true
	return any


# --- Bowls from the wheel, in and out of a cupboard -------------------------------------------------------------------


## Out of the satchel by the key of its look (Sim.look_key), or by its id. Returns it, or {}.
static func take_stored(sim: Sim, key: String) -> Dictionary:
	var stored: Array = sim.state.bag.stored_items
	for i in range(stored.size() - 1, -1, -1):
		if stored[i].id in Shelf.CLAY and (stored[i].id == key or Sim.look_key(stored[i]) == key):
			return stored.pop_at(i)
	return {}


## The bowls that lie in a thing, for Undo.
static func bowls_in(thing: Dictionary) -> Array:
	return Holds.on(thing).filter(func(each: Variant) -> bool: return each is Dictionary and each.kind == "thing" and each.get("item") is Dictionary).map(func(each: Dictionary) -> Dictionary: return each.item)


## Out of the satchel again, all of these or none.
static func take_all(sim: Sim, bowls: Array) -> bool:
	var got := []
	for bowl: Dictionary in bowls:
		var one := take_stored(sim, Sim.look_key(ClayThings.emptied(bowl)))
		if one.is_empty():
			sim.state.bag.stored_items.append_array(got)
			return false
		got.append(one)
	return true


## What friends are told of something that lies here, or null. See Friends._tidy_look.
static func tidy(on: Dictionary) -> Variant:
	if on.get("kind") == "keepsake":
		return {"kind": "keepsake", "id": on.id, "t": 0.0} if Plates.is_one(on.get("id")) else null
	if on.get("kind") == "thing" and on.get("id") is String and on.id in WARE:
		var look: Variant = on.item.get("look") if on.get("item") is Dictionary else null
		return {"kind": "thing", "id": on.id, "t": 0.0, "item": {"id": on.id, "look": Pottery.tidy(look)}}
	return null

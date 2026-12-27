class_name Tea
extends RefCounted
## What goes in a teapot and what comes of it. Any mix makes a tea, and none is better than another. What can go in is in
## data/tea.json. A leaf or flower that has dried on a rack stays hanging there until it goes in the pot, so
## nothing dried is ever carried about. Each thing in the pot is one picked thing, however many cups are poured.
##
## A leaf in the pot is {"id", "dry"}. A blend is known by what is in it, fresh or dried, in any order: "ginger+taro".
##
## Two things come late. Tea can be poured cold, which does for watering what greens do. And what a pot leaves behind
## colours cloth: the wet leaves lie in the sewing basket, one of each kind, until they are used.
## Saved in state.tea as {"n": different blends ever poured, "blends": {blend: when it was first poured}, "kept": [blends to make again], "told": {what has been said once: true}, "wet": [leaves left over to dye with]}.

const MOST := 3  ## Things in the pot at once.
const REMEMBERED := 60  ## Blends kept in the save. The oldest go first, and n goes on counting.
const KEPT := 12
const POTS := ["tea_tray", ClayThings.TEAPOT]  ## What can stand in the middle of a dining table to pour from. Kept whole on it as look.tea.
## What opens at how many different blends. Nothing that was possible before there was any blending waits for a number.
const OPENS := {"two": 1, "three": 4, "keep": 8, "cold": 14, "dye": 22}
## What of that there is in the game so far. Nobody is told about the rest.
const BUILT := ["two", "three", "keep", "cold", "dye"]
const WET := "wet:"  ## Before the id of a plant among the dyes when it has been in a pot.

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tea.json"))


static func ensure(sim: Sim) -> void:
	if not sim.state.get("tea") is Dictionary:
		sim.state.tea = {"n": 0, "blends": {}, "kept": [], "told": {}}


static func of(sim: Sim) -> Dictionary:
	ensure(sim)
	return sim.state.tea


static func can_go_in(id: String) -> bool:
	return _data.in.has(id)


## The blend that these make. Two of the same are one.
static func blend(leaves: Array) -> String:
	var ids := {}
	for leaf: Dictionary in leaves:
		ids[leaf.id] = true
	var all := ids.keys()
	all.sort()
	return "+".join(all)


static func parts(of_blend: String) -> Array:
	return Array(of_blend.split("+", false))


## Whether a blend has this in it, whatever else there is.
static func has(of_blend: String, id: String) -> bool:
	return id in parts(of_blend)


static func is_blend(what: Variant) -> bool:
	return what is String and what != "" and parts(what).size() <= MOST and parts(what).all(can_go_in)


static func name_of(of_blend: String, cold := false) -> String:
	if cold and of_blend != "":
		var plain := name_of(of_blend)
		return "Cold " + plain[0].to_lower() + plain.substr(1)
	var all := parts(of_blend)
	if all.is_empty():
		return "Hot water"
	var own := _own_name(all)
	return own if own != "" else Sayings.capital(Content.listed(all.map(word)) + " tea")


## Whether it has a name of its own, and not only those of what is in it.
static func is_named(of_blend: String) -> bool:
	return _own_name(parts(of_blend)) != ""


static func _own_name(all: Array) -> String:
	for one: Dictionary in _data.named:
		if one.in.size() == all.size() and one.in.all(func(id: String) -> bool: return id in all):
			return one.name
	return ""


## What a plant is called in the name of a blend.
static func word(id: String) -> String:
	return _data.in.get(id, {}).get("word", id)


## The colour of the water with these in it. Dried ones make it deeper, and cold it is paler. With nothing in it, it is
## water.
static func color(leaves: Array, cold := false) -> Color:
	var out := Color("dfeeee")
	if leaves.is_empty():
		return out
	var sum := Vector3.ZERO
	var dry := 0
	for leaf: Dictionary in leaves:
		var c := Color(_data.in.get(leaf.id, {}).get("color", "b9793a"))
		sum += Vector3(c.r, c.g, c.b)
		dry += 1 if leaf.get("dry", false) else 0
	sum /= leaves.size()
	return Color(sum.x, sum.y, sum.z).darkened(0.28 * dry / leaves.size()).lightened(0.22 if cold else 0.0)


# --- What there is to put in -------------------------------------------------------------------------------------------


## Everything that could go in now, as [{"id", "dry", "many"}], dried first and then the picked ones. What already lies in
## the pot is taken off the count.
static func larder(sim: Sim, now: float, pot := []) -> Array:
	var out := []
	for dry: bool in [true, false]:
		var many: Dictionary = hanging(sim, now) if dry else sim.state.bag.gifts
		for id: String in _data.in:
			var left := int(many.get(id, 0)) - pot.filter(func(l: Dictionary) -> bool: return l.id == id and l.get("dry", false) == dry).size()
			if left > 0:
				out.append({"id": id, "dry": dry, "many": left})
	return out


## How many of each hang dry in this home, whichever room they are in: {id: how many}.
static func hanging(sim: Sim, now: float) -> Dictionary:
	var out := {}
	for thing: Dictionary in Rooms.items(sim):
		if _dries(thing):
			for each: Variant in Holds.on(thing):
				if each != null and can_go_in(each.id) and Holds.is_dry(each, now):
					out[each.id] = int(out.get(each.id, 0)) + 1
	return out


static func _dries(thing: Dictionary) -> bool:
	return thing.get("id", "") == "drying_rack"


## How many things may go in the pot.
static func room(sim: Sim) -> int:
	return 3 if opened(sim, "three") else 2 if opened(sim, "two") else 1


static func opened(sim: Sim, what: String) -> bool:
	return int(of(sim).n) >= OPENS[what]


## What opens next, as [what, how many more different blends], or [] when there is nothing left.
static func next(sim: Sim) -> Array:
	for what: String in OPENS:
		if not opened(sim, what):
			return [what, OPENS[what] - int(of(sim).n)]
	return []


# --- Pouring --------------------------------------------------------------------------------------------------------------


## Takes what is in the pot out of the satchel and off the racks, all of it or nothing. Returns whether it was there.
static func use(sim: Sim, leaves: Array, now: float) -> bool:
	if leaves.size() > MOST or not leaves.all(func(l: Dictionary) -> bool: return can_go_in(l.id)):
		return false
	var have := hanging(sim, now)
	for leaf: Dictionary in leaves:
		var many := leaves.filter(func(l: Dictionary) -> bool: return l.id == leaf.id and l.get("dry", false) == leaf.get("dry", false)).size()
		if int((have if leaf.get("dry", false) else sim.state.bag.gifts).get(leaf.id, 0)) < many:
			return false
	for leaf: Dictionary in leaves:
		if leaf.get("dry", false):
			_take_down(sim, leaf.id, now)
		else:
			sim.give_away(leaf.id)
	sim.dirty = true
	return true


static func _take_down(sim: Sim, id: String, now: float) -> void:
	for thing: Dictionary in Rooms.items(sim):
		if _dries(thing):
			var on := Holds.on(thing)
			for i in on.size():
				if on[i] != null and on[i].id == id and Holds.is_dry(on[i], now):
					on[i] = null
					Holds._keep(sim, thing, on)
					return


## The wet leaves go on the heap in the garden, if there is one with room: what a pot held counts as one picked thing.
## Returns whether they did.
static func to_heap(sim: Sim) -> bool:
	for thing: Dictionary in Rooms.items(sim):
		if thing.id == Heap.ID and Heap.has_room(thing):
			Heap.fill_one(sim, thing)
			return true
	return false


## What was in the pot is left to dye with, if it has colour enough.
static func leave(sim: Sim, leaves: Array) -> void:
	if not opened(sim, "dye"):
		return
	for leaf: Dictionary in leaves:
		_put_by(sim, leaf.id)


static func _put_by(sim: Sim, id: String) -> void:
	var left: Array = of(sim).get_or_add("wet", [])
	if Wardrobe.dyes().has(id) and id not in left:
		left.append(id)
		sim.dirty = true


## The wet leaves there are to dye with, by the ids of their plants.
static func wet(sim: Sim) -> Array:
	return of(sim).get("wet", []).filter(func(id: String) -> bool: return Wardrobe.dyes().has(id))


## The plant of one of the dyes, whether it is picked or was in a pot.
static func plant_of(dye: String) -> String:
	return dye.trim_prefix(WET)


## Uses up one of them, out of the satchel or of what the pot left. Returns whether it was there.
static func use_dye(sim: Sim, dye: String) -> bool:
	if not dye.begins_with(WET):
		return sim.give_away(dye)
	if plant_of(dye) not in wet(sim):
		return false
	of(sim).wet.erase(plant_of(dye))
	sim.dirty = true
	return true


## Puts it back where it came from.
static func give_back(sim: Sim, dye: String) -> void:
	if dye.begins_with(WET):
		_put_by(sim, plant_of(dye))
	else:
		sim.state.bag.gifts[dye] = int(sim.state.bag.gifts.get(dye, 0)) + 1
		sim.dirty = true


## A pot of it has been poured. Returns what has opened with it, or "".
static func poured(sim: Sim, of_blend: String, now: float) -> String:
	var tea := of(sim)
	if not is_blend(of_blend) or tea.blends.has(of_blend):
		return ""
	tea.n = int(tea.n) + 1
	tea.blends[of_blend] = now
	while tea.blends.size() > REMEMBERED:
		var oldest := ""
		for each: String in tea.blends:
			if each not in tea.kept and (oldest == "" or float(tea.blends[each]) < float(tea.blends[oldest])):
				oldest = each
		tea.blends.erase(oldest)
	sim.dirty = true
	for what: String in OPENS:
		if OPENS[what] == tea.n:
			return what
	return ""


## Keeps a blend to make again, or lets it go. Returns whether it is kept now.
static func keep(sim: Sim, of_blend: String) -> bool:
	var tea := of(sim)
	sim.dirty = true
	if of_blend in tea.kept:
		tea.kept.erase(of_blend)
		return false
	if not is_blend(of_blend) or not opened(sim, "keep") or tea.kept.size() >= KEPT:
		return false
	tea.kept.append(of_blend)
	return true


## The leaves for a blend out of what there is, dried ones first, or [] if something is missing.
static func again(sim: Sim, of_blend: String, now: float) -> Array:
	var out := []
	var have := larder(sim, now)
	for id: String in parts(of_blend):
		var i := have.find_custom(func(l: Dictionary) -> bool: return l.id == id)
		if i < 0:
			return []
		out.append({"id": id, "dry": have[i].dry})
	return out


# --- The pot on a table ---------------------------------------------------------------------------------------------------


static func is_pot(item: Dictionary) -> bool:
	return item.get("id", "") in POTS


## The pot that stands on a dining table, or {}.
static func pot_on(table: Dictionary) -> Dictionary:
	var look: Variant = table.get("look")
	return look.tea if table.get("id", "") in Meals.TABLES and look is Dictionary and look.get("tea") is Dictionary and is_pot(look.tea) else {}


## Whether something is where a pot would stand. A later build may know pots that this one doesn't.
static func has_pot(table: Dictionary) -> bool:
	return table.get("look") is Dictionary and table.look.has("tea")


## The pots that could be put on a table: those in the satchel, one of each look, then those standing in the same room.
static func pots(sim: Sim) -> Array:
	var out := {}
	for pot: Dictionary in sim.state.bag.stored_items:
		if is_pot(pot):
			out[Sim.look_key(pot)] = pot
	return out.values() + sim.state.home.items.filter(is_pot)


## Out of the satchel, or from where it stands, and onto the table.
static func put_pot(sim: Sim, table: Dictionary, pot: Dictionary) -> bool:
	if table.get("id", "") not in Meals.TABLES or has_pot(table) or not is_pot(pot):
		return false
	if pot.has("uid"):
		if not is_same(sim.by_uid(int(pot.uid)), pot):
			return false
		sim.put_away(pot)
		pot = sim.state.bag.stored_items[-1]
	var one := take_stored(sim, pot)
	if one.is_empty():
		return false
	one.erase("fresh")
	if not table.get("look") is Dictionary:
		table.look = {}
	table.look.tea = one
	sim.dirty = true
	return true


## Back into the satchel. Returns the pot, or {}.
static func take_pot(sim: Sim, table: Dictionary) -> Dictionary:
	if table.get("id", "") not in Meals.TABLES or not has_pot(table):
		return {}
	var pot: Variant = table.look.tea
	table.look.erase("tea")
	if table.look.is_empty():  # Empty, it is just like any other of its kind again.
		table.erase("look")
	sim.dirty = true
	if not pot is Dictionary or not pot.get("id") is String:
		return {}
	sim.state.bag.stored_items.append(pot)
	return pot


## The player's own cups from the wheel that stand in the cupboards here and aren't out: [[uid of the cupboard, place], the cup].
static func own_cups(sim: Sim) -> Array:
	var out := []
	for cupboard: Dictionary in sim.state.home.items:
		if cupboard.id != Meals.CUPBOARD:
			continue
		var gone := Meals.out_of(sim, cupboard)
		var on := Holds.on(cupboard)
		for i in on.size():
			if i not in gone and on[i] != null and on[i].id == ClayThings.CUP and Meals.is_ware(on[i].kind, on[i].id):
				out.append([[int(cupboard.uid), i], on[i]])
	return out


## One that looks like this out of the satchel, or {}.
static func take_stored(sim: Sim, pot: Dictionary) -> Dictionary:
	var stored: Array = sim.state.bag.stored_items
	for i in range(stored.size() - 1, -1, -1):
		if stored[i].id == pot.get("id") and Sim.look_key(stored[i]) == Sim.look_key(pot):
			sim.dirty = true
			return stored.pop_at(i)
	return {}


## The save_version a home needs for the pots on its tables, in any room. Builds that know of none would lose the pot when
## the table is put away.
static func since(state: Dictionary) -> int:
	var rooms: Array = state.rooms.values() if state.get("rooms") is Dictionary else []
	for home: Variant in [state.home] + rooms:
		if home is Dictionary and home.get("items") is Array and home.items.any(func(i: Variant) -> bool: return i is Dictionary and i.get("id") is String and i.id in Meals.TABLES and i.get("look") is Dictionary and i.look.has("tea")):
			return 8
	return 1


## Fills in what is missing and drops what is broken. Blends of a newer build are left as they are.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	if not state.has("tea"):
		return
	if not state.tea is Dictionary:
		said.append("tea")
		state.erase("tea")
		return
	var usual := {"n": 0, "blends": {}, "kept": [], "told": {}}
	for part: String in usual:
		var it: Variant = state.tea.get(part)
		if not (Mend.is_number(it) and float(it) >= 0.0 if part == "n" else typeof(it) == typeof(usual[part])):
			said.append("tea." + part)
			state.tea[part] = usual[part]
	for id: Variant in state.tea.blends.keys():
		if not id is String or not Mend.is_number(state.tea.blends[id]):
			said.append("tea.blends")
			state.tea.blends.erase(id)
	if state.tea.kept.any(func(id: Variant) -> bool: return not id is String):
		said.append("tea.kept")
		state.tea.kept = state.tea.kept.filter(func(id: Variant) -> bool: return id is String)
	if state.tea.has("wet") and not (state.tea.wet is Array and state.tea.wet.all(func(id: Variant) -> bool: return id is String)):
		said.append("tea.wet")
		state.tea.wet = state.tea.wet.filter(func(id: Variant) -> bool: return id is String) if state.tea.wet is Array else []
	state.tea.n = maxi(int(state.tea.n), state.tea.blends.size())

class_name MakeSpace
extends RefCounted
## Room in a full garden. A plant can be lifted into the satchel, pot of earth and all, and set down again exactly as it
## was. When something large is set down where things already stand, they shuffle aside to the nearest place that will
## have them, and whatever has nowhere to go waits in the satchel. Nothing is ever lost.

const LARGE := 6  ## Tiles. Anything at least this large may be set down on top of what is there. Smaller things have to be out of room first.
const WAITS := ["stage_ready_utc", "gift_ready_utc"]


static func ensure(sim: Sim) -> void:
	if not sim.state.bag.get("potted") is Array:
		sim.state.bag.potted = []


# --- Plants in the satchel ----------------------------------------------------------------------------------------


## Whatever it was waiting for waits with it, so no time in the satchel counts for or against it.
static func lift_out(sim: Sim, plant: Dictionary, now: float) -> void:
	sim.state.home.plants.erase(plant)
	var kept := plant.duplicate()
	for key: String in ["uid", "tile", "spot"]:
		kept.erase(key)
	for key: String in WAITS:
		if kept.get(key) != null:
			kept[key] = roundf(maxf(0.0, float(kept[key]) - now))  # Whole seconds, as they are saved.
	sim.state.bag.potted.append(kept)
	sim.dirty = true


## The most grown of a kind comes out first.
static func next_potted(sim: Sim, id: String) -> Dictionary:
	var best := {}
	for plant: Dictionary in sim.state.bag.potted:
		if plant.id == id and (best.is_empty() or int(plant.stage) > int(best.stage)):
			best = plant
	return best


static func potted(sim: Sim, id: String) -> int:
	return sim.state.bag.potted.filter(func(p: Dictionary) -> bool: return p.id == id).size()


static func set_down(sim: Sim, id: String, tile: Vector2i, now: float) -> Dictionary:
	var plant := next_potted(sim, id)
	if plant.is_empty() or not sim.can_plant(tile, -1, id):
		return {}
	return _set_down(sim, plant, tile, now)


## This very one goes back to where it was dug up, if it is still in the satchel and there is still room.
static func could_put_back(sim: Sim, plant: Dictionary, tile: Vector2i) -> bool:
	return sim.state.bag.potted.any(func(p: Dictionary) -> bool: return is_same(p, plant)) and sim.can_plant(tile)


static func put_back(sim: Sim, plant: Dictionary, tile: Vector2i, now: float) -> bool:
	if not could_put_back(sim, plant, tile):
		return false
	return not _set_down(sim, plant, tile, now).is_empty()


static func _set_down(sim: Sim, plant: Dictionary, tile: Vector2i, now: float) -> Dictionary:
	var bag: Array = sim.state.bag.potted  # Two may be alike in everything, so this very one is looked for.
	bag.remove_at(bag.find_custom(func(p: Dictionary) -> bool: return is_same(p, plant)))
	for key: String in WAITS:
		if plant.get(key) != null:
			plant[key] = now + float(plant[key])
	plant.merge({"uid": sim._uid(), "tile": [tile.x, tile.y]})
	Arranging.make_way(sim, tile)
	sim.state.home.plants.append(plant)
	GardenBed.settle(sim)
	sim.dirty = true
	return plant


# --- Shuffling aside ----------------------------------------------------------------------------------------------


static func is_large(sim: Sim, id: String) -> bool:
	return _tiles(sim, id) >= LARGE


static func _tiles(sim: Sim, id: String) -> int:
	var size := sim.content.size_of(id, 0)
	return size.x * size.y


## Whether it could go here if what stands here made way. Things being built, and presents not yet opened, stay put.
static func would_fit(sim: Sim, id: String, tile: Vector2i, turn: int) -> bool:
	if sim.content.layer_of(id) != Content.SOLID or _tiles(sim, id) < 2:
		return false
	var level := sim.terrace_of(tile)
	if Content.ROOM_RECTS.has(level) and House.is_too_big(id):  # Nothing makes way for a house in a house.
		return false
	for cell: Vector2i in sim.cells(id, tile, turn):
		if level == "" or sim.terrace_of(cell) != level or not sim.takes(id, cell):
			return false
		var there := sim.item_at(cell)
		if not there.is_empty() and (Sites.is_site(there.id) or there.id in [Friends.PARCEL, Bond.SHELL] or is_large(sim, there.id)):
			return false
	return true


## What would have to make way, edging and things first and then the plants that stand in the ground.
static func in_the_way(sim: Sim, id: String, tile: Vector2i, turn: int) -> Array:
	var out := []
	var cells := sim.cells(id, tile, turn)
	out.append_array(Rims.under(sim, cells))
	var held := []
	for cell: Vector2i in cells:
		var there := sim.item_at(cell)
		if not there.is_empty() and not there in out:
			out.append(there)
			if sim.content.is_planter(there.id):
				held.append_array(sim.cells(there.id, Sim.tile_of(there), int(there.turn)))
	for cell: Vector2i in cells:
		var plant := sim.plant_at(cell)
		if not plant.is_empty() and cell not in held:
			out.append(plant)
	return out


## Clears the ground for it. Returns {moved: [uid], stowed: [id], was: [{thing, tile, turn, plant, stowed}]}, where `was` is
## for `undo`. `emptied` is called with each thing that is about to go into the satchel.
static func clear(sim: Sim, id: String, tile: Vector2i, turn: int, now: float, emptied := Callable()) -> Dictionary:
	var out := {"moved": [], "stowed": [], "was": []}
	if not would_fit(sim, id, tile, turn):
		return out
	var cells := sim.cells(id, tile, turn)
	var in_hand := sim.next_stored(id)
	for thing: Dictionary in in_the_way(sim, id, tile, turn):
		var plant := thing.has("stage")
		var to: Variant = _nearest(sim, thing, cells) if sim.content.layer_of(thing.id) == Content.SOLID else null  # Edging was laid just there and nowhere else.
		var was := {"thing": thing, "tile": Sim.tile_of(thing), "turn": 0 if plant else int(thing.turn), "plant": plant, "stowed": false}
		if to != null and sim.move_thing(thing, to, 0 if plant else int(thing.turn)):
			out.moved.append(int(thing.uid))
			out.was.append(was)
			continue
		out.stowed.append(thing.id)
		if plant:
			lift_out(sim, thing, now)
			out.was.append(was.merged({"thing": sim.state.bag.potted[-1], "stowed": true}, true))
			continue
		if sim.content.is_planter(thing.id):  # A pot goes away without its plant.
			for cell: Vector2i in sim.cells(thing.id, Sim.tile_of(thing), int(thing.turn)):
				for held: Dictionary in sim.plants_at(cell):
					out.stowed.append(held.id)
					lift_out(sim, held, now)
					out.was.append({"thing": sim.state.bag.potted[-1], "tile": cell, "turn": 0, "plant": true, "stowed": true})
		var full: Dictionary = thing.duplicate(true)
		var before := _small_things(sim)
		if emptied.is_valid():
			emptied.call(thing)
		sim.put_away(thing)
		out.was.append(was.merged({"thing": sim.state.bag.stored_items[-1], "stowed": true, "full": full, "held": _since(before, _small_things(sim))}, true))
	if not in_hand.is_empty():  # Still the next one out, even if another of its kind has just gone in.
		var stored: Array = sim.state.bag.stored_items
		for i in stored.size():
			if is_same(stored[i], in_hand):  # This very one. erase() would take any that is just like it.
				stored.append(stored.pop_at(i))
				break
	return out


## The large thing goes back into the satchel, and all that made way for it goes back to where it was. Whatever has been
## moved or used since then stays where it is now.
static func undo(sim: Sim, large: Dictionary, was: Array, now: float) -> void:
	sim.put_away(large)
	var left := was.duplicate()
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.plant) < int(b.plant))  # A pot before its plant.
	for go in was.size():  # One may be standing where another belongs, so whoever can goes first.
		var rest := left.filter(func(w: Dictionary) -> bool: return not _goes_back(sim, w, now))
		if rest.is_empty() or rest.size() == left.size():
			return
		left = rest


static func _goes_back(sim: Sim, was: Dictionary, now: float) -> bool:
	var thing: Dictionary = was.thing
	if not was.stowed:
		return is_same(sim.by_uid(int(thing.uid)), thing) and sim.move_thing(thing, was.tile, was.turn)
	var bag: Array = sim.state.bag.potted if was.plant else sim.state.bag.stored_items
	var at := bag.find_custom(func(t: Dictionary) -> bool: return is_same(t, thing))
	if at < 0 or not (sim.can_plant(was.tile, -1, thing.id) if was.plant else sim.can_place(thing.id, was.tile, was.turn)):
		return false
	bag.append(bag.pop_at(at))  # The last of a kind comes out first.
	if was.plant:
		return not _set_down(sim, thing, was.tile, now).is_empty()
	var back := sim.place_stored(thing.id, was.tile, was.turn, now)
	if not back.is_empty():
		_fill_again(sim, back, was)
	return not back.is_empty()


## How many there are in the satchel of all that may lie on a thing or stand in it: {[kind, id]: n}.
static func _small_things(sim: Sim) -> Dictionary:
	var out := {}
	for id: String in sim.state.bag.gifts:
		out[["gift", id]] = int(sim.state.bag.gifts[id])
	for id: String in sim.state.kitchen.dishes:
		out[["dish", id]] = int(sim.state.kitchen.dishes[id])
	for id: String in sim.state.bag.keepsakes:
		out[["keepsake", id]] = out.get(["keepsake", id], 0) + 1
	return out


static func _since(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for what: Array in after:
		if after[what] > before.get(what, 0):
			out[what] = after[what] - before.get(what, 0)
	return out


## What it held goes back to where it was on it, if all of that is still in the satchel.
static func _fill_again(sim: Sim, thing: Dictionary, was: Dictionary) -> void:
	var have := _small_things(sim)
	var bowls := Meals.bowls_in(was.full)
	var pots := Shelf.pots(was.full).values()
	var tea := Tea.pot_on(was.full)
	if was.held.is_empty() and bowls.is_empty() and pots.is_empty() and tea.is_empty() or was.held.keys().any(func(what: Array) -> bool: return have.get(what, 0) < was.held[what]) or not Meals.take_all(sim, bowls + pots):
		return
	for what: Array in was.held:
		for i in was.held[what]:
			match what[0]:
				"gift": sim.give_away(what[1])
				"dish": Kitchen.take_bowl(sim, what[1])
				"keepsake": sim.state.bag.keepsakes.erase(what[1])
	for part: String in ["holds", "shows", "spots", "pots", "look"]:
		if was.full.has(part):
			thing[part] = was.full[part]
	if not tea.is_empty() and Tea.take_stored(sim, tea).is_empty():  # Used elsewhere since. The rest goes back without it.
		thing.look = thing.look.duplicate()
		thing.look.erase("tea")
		if thing.look.is_empty():
			thing.erase("look")
	sim.dirty = true


static func _nearest(sim: Sim, thing: Dictionary, but_not: Array[Vector2i]) -> Variant:
	var from := Sim.tile_of(thing)
	var plant := thing.has("stage")
	var turn := 0 if plant else int(thing.turn)
	var best: Variant = null
	var gap := INF
	for level: String in sim.levels():
		if level.begins_with("above_") != House.is_up(from):  # It stays on its own floor.
			continue
		for to in sim.tiles_of(level):
			var far := Vector2(to - from).length() + (0.0 if level == sim.terrace_of(from) else 3.0)
			if far >= gap:
				continue
			var on: Array[Vector2i] = [to]
			if not plant:
				on = sim.cells(thing.id, to, turn)
			if on.any(func(c: Vector2i) -> bool: return c in but_not):
				continue
			if sim.can_plant(to, int(thing.uid), thing.id) if plant else sim.can_place(thing.id, to, turn, int(thing.uid)):
				gap = far
				best = to
	return best

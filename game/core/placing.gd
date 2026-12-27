class_name Placing
extends RefCounted
## Making things and putting them down: what may stand where, what comes out of the satchel, and what goes back into it.
## Asked through Sim, which has a short way to each. What is asked many times a frame, such as item_at, stays there.


## Whether somebody can walk through a thing here: under the middle of an arch or a string of lanterns.
static func goes_under(sim: Sim, item: Dictionary, tile: Vector2i) -> bool:
	if item.get("id", "") == "gate":
		return item.get("look") != null and int(item.look.get("open", 0)) != 0
	var under: Array = sim.content.objects.get(item.get("id", ""), {}).get("under", [])
	if not under.is_empty():
		return float(sim.own_cells(item.id, Sim.tile_of(item), int(item.turn)).find(tile)) in under
	return item.get("id", "") in ["driftwood_arch", "lantern_string"] and tile == sim.cells(item.id, Sim.tile_of(item), int(item.turn))[1]


## Where a thing can stand turned this way: with its middle as near as can be to `about`, on the same level, at most
## `reach` tiles off. Where it stands now wins a tie. Null if there is nowhere.
static func room_turned(sim: Sim, thing: Dictionary, turn: int, about: Vector2, reach: float) -> Variant:
	var uid := int(thing.uid)
	var own := Sim.tile_of(thing)
	var size := sim.content.size_of(thing.id, turn)
	if size.x == size.y or sim.content.layer_of(thing.id) in [Content.LAND, Content.RIM]:  # It covers the same ground whichever way it faces.
		return own if sim.can_place(thing.id, own, turn, uid) else null
	var best: Variant = null
	var least := reach + 0.01
	for to: Vector2i in [own] + sim.tiles_of(sim.terrace_of(own)):
		var gap := (Vector2(to) + Vector2(size - Vector2i.ONE) * 0.5).distance_to(about)
		if gap < least - 0.001 and sim.can_place(thing.id, to, turn, uid):
			least = gap
			best = to
	return best


## What grew in a pot can't stay on a rug or on floorboards without the pot. It waits in the satchel.
static func _off_the_rug(sim: Sim, plant: Dictionary) -> void:
	if not plant.is_empty() and not sim.can_plant(Sim.tile_of(plant), int(plant.uid), plant.id):
		MakeSpace.lift_out(sim, plant, sim.state.last_seen_utc)


static func can_make(sim: Sim, id: String, other: Variant = null) -> bool:
	if sim.content.objects[id].get("found", false) or not Patterns.knows(sim, id):
		return false
	return Either.can(sim, id, other) and Layered.can(sim, id) and Dried.can(sim, id)


## Turns materials into something in the bag, ready to place. `for_other` says for which of two prices, if it matters.
static func make(sim: Sim, id: String, for_other: Variant = null) -> bool:
	if not can_make(sim, id, for_other) and not Sites.can_begin(sim, id):
		return false
	var other: bool = Either.is_other(sim, id) if for_other == null else for_other and not Either.second(sim.content, id).is_empty()
	var cost := Either.of(sim.content, id, other)
	for material: String in cost:
		sim.state.bag.materials[material] = int(sim.state.bag.materials[material]) - int(cost[material])
	Patterns.shown(sim, id)
	for i in int(sim.content.objects[id].get("gives", 1)):
		var item := {"id": id, "from_place": _source_of(sim, cost), "skin": null, "fresh": true}
		if other:
			item.other = true
		if Weaving.is_of(cost):
			item.woven = Weaving.colours(sim)
		Layered.put_in(sim, item, sim.state.get("wanted_parts", {}).get(id, []))
		Dried.put_in(sim, item)
		if id == TuneBox.ID and HomeTune.has(sim):
			TuneBox.learn(sim, item)
		sim.state.bag.stored_items.append(item)
	sim.state.get("wanted_parts", {}).erase(id)
	sim.dirty = true
	return true


## Undo a make that was never placed, so changing your mind costs nothing.
static func unmake(sim: Sim, id: String) -> void:
	id = Hanging.of(id)
	var gives := int(sim.content.objects[id].get("gives", 1))
	var last := next_stored(sim, id)
	var other: bool = last.get("other", false)
	var stored: Array = sim.state.bag.stored_items
	var same := range(stored.size()).filter(func(i: int) -> bool: return stored[i].id == id and stored[i].get("other", false) == other)
	if last.is_empty() or same.size() < gives:
		return
	var back := Either.paid(sim.content, last)
	for i in gives:  # Those made of the same, and never one of the other kind that lies among them.
		var gone: Dictionary = stored.pop_at(same.pop_back())
		Layered.give_back(sim, gone)
		Dried.give_back(sim, gone)
	for material: String in back:
		sim.state.bag.materials[material] = int(sim.state.bag.materials.get(material, 0)) + int(back[material])
	sim.dirty = true


static func _source_of(sim: Sim, cost: Dictionary) -> String:
	if cost.is_empty():
		return sim.state.crab.place
	var main: String = cost.keys().reduce(func(a: String, b: String) -> String: return a if cost[a] >= cost[b] else b)
	return sim.state.bag.material_sources.get(main, sim.state.crab.place)


static func stored_count(sim: Sim, id: String) -> int:
	id = Hanging.of(id)
	return sim.state.bag.stored_items.filter(func(item: Dictionary) -> bool: return item.id == id).size()


## Whether the next one out of the bag has only ever been materials, and still has to be put together.
static func is_fresh(sim: Sim, id: String) -> bool:
	for i in range(sim.state.bag.stored_items.size() - 1, -1, -1):
		if sim.state.bag.stored_items[i].id == id:
			return sim.state.bag.stored_items[i].get("fresh", false)
	return false


## The next one out of the satchel will be one that looks like this.
static func pick_stored(sim: Sim, key: String) -> Dictionary:
	var stored: Array = sim.state.bag.stored_items
	for i in range(stored.size() - 1, -1, -1):
		if Sim.look_key(stored[i]) == key:
			stored.append(stored.pop_at(i))
			return stored[-1]
	return {}


## The one that would come out next.
static func next_stored(sim: Sim, id: String) -> Dictionary:
	for i in range(sim.state.bag.stored_items.size() - 1, -1, -1):
		if sim.state.bag.stored_items[i].id == id:
			return sim.state.bag.stored_items[i]
	return {}


static func _take_stored(sim: Sim, id: String) -> Dictionary:
	id = Hanging.of(id)
	for i in range(sim.state.bag.stored_items.size() - 1, -1, -1):
		if sim.state.bag.stored_items[i].id == id:
			return sim.state.bag.stored_items.pop_at(i)
	return {}


static func place_stored(sim: Sim, id: String, tile: Vector2i, turn: int, now: float) -> Dictionary:
	if stored_count(sim, id) < 1 or not sim.can_place(id, tile, turn):
		return {}
	var item := _take_stored(sim, id)
	item.id = id
	item.erase("fresh")
	if id == Land.SEED:  # It goes into boards that lie there already.
		sim.was_made(id, now)
		return Land.sow(sim, tile, now)
	if item.get("memory") == "here_before":
		sim.mark_seen("unpacked")
	item.merge({"uid": sim._uid(), "tile": [tile.x, tile.y], "turn": turn})
	item.merge({"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null})
	ClayThings.stands(sim, item)
	if id == "feeder" and item.get("look") is Dictionary:
		item.look.eats_utc = null  # Nobody could come to it in the satchel.
	sim.state.home.items.append(item)
	if Sizes.kind(id) == "washing_line":
		Wardrobe.line_placed(sim, int(item.uid), now)
	if not Sites.is_site(id):
		sim.was_made(id, now, item.memory != "here_before")
	sim.dirty = true
	_check_terraces(sim, now)
	return item


## Something stands in the garden that has been made. The first of each is written down.
static func was_made(sim: Sim, id: String, now: float, by_hand: bool) -> void:
	id = Hanging.of(id)
	if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "made" and e.id == id):
		sim._event("made", id, now)
	if sim.content.objects.get(id, {}).get("cost", {}).has("planks"):
		sim.mark_seen(Refine.USED)
	if by_hand:
		sim.mark_seen("made")
	sim.dirty = true


static func move_thing(sim: Sim, thing: Dictionary, tile: Vector2i, turn: int) -> bool:
	var uid := int(thing.uid)
	if thing.has("stage"):
		if not sim.can_plant(tile, uid, thing.id):
			return false
		Arranging.make_way(sim, tile)
	else:
		if not sim.can_place(thing.id, tile, turn, uid):
			return false
		if sim.content.is_planter(thing.id):
			var was := sim.own_cells(thing.id, Sim.tile_of(thing), int(thing.turn))
			var held := was.map(sim.plant_at)
			var to := sim.own_cells(thing.id, tile, turn)
			for i in was.size():
				if not held[i].is_empty():
					held[i].tile = [to[i].x, to[i].y]
		thing.turn = turn
	thing.tile = [tile.x, tile.y]
	Land.forget()
	sim.dirty = true
	return true


## Back into the bag whole, remembering where it came from.
static func put_away(sim: Sim, item: Dictionary, from: Dictionary) -> void:
	if item.has("stage"):
		return
	if Sites.is_site(item.id):
		Sites.give_back(sim, item, from)
		return
	if item.id == Bond.SHELL:
		Bond.take(sim, item)
		return
	take_held(sim, item)
	Shelf.clear(sim, item)
	Holds.clear(sim, item)
	Tea.take_pot(sim, item)
	Refine.clear(sim, item)
	Salt.clear(sim, item)
	Wardrobe.line_put_away(sim, int(item.uid))
	Blankets.thing_put_away(sim, int(item.uid))
	from.items.erase(item)
	if Groundwork.is_drawn(item):
		Groundwork.hand_back(sim.state, item)
		sim.dirty = true
		return
	if item.id == Land.LAWN:
		Land.lift(sim, item)
		return
	if sim.content.is_planter(item.id):
		for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
			_off_the_rug(sim, sim.plant_at(cell))
	var kept := item.duplicate()
	for key: String in ["uid", "tile", "turn", "on"]:
		kept.erase(key)
	kept.id = Hanging.of(kept.id)
	if kept.id == ClayThings.CUP and ClayThings.is_full(kept):
		ClayThings.fill(sim, kept, false)
	sim.state.bag.stored_items.append(kept)
	sim.dirty = true


## Lanterns start lit and fires start out.
static func is_on(sim: Sim, item: Dictionary) -> bool:
	if item.id == Visits.HALF:
		return sim.shells_glow
	if item.id == GuestBook.BOOK:  # It lies open while there is something new in it.
		return GuestBook.is_new(sim)
	return item.get("on", item.id != "fire_ring" and FurnitureModels.fact("STARTS_OFF", item.id) != true)


static func switch(sim: Sim, item: Dictionary) -> bool:
	item.on = not is_on(sim, item)
	sim.dirty = true
	return item.on


## Sets one dish, picked thing or keepsake down on a table. `kind` is dish, gift or keepsake.
static func set_on(sim: Sim, table: Dictionary, kind: String, id: String) -> bool:
	if table.get("holds") != null:
		return false
	match kind:
		"dish":
			if not Kitchen.take_bowl(sim, id):
				return false
		"gift":
			if not sim.give_away(id):
				return false
		"keepsake":
			if id not in sim.state.bag.keepsakes:
				return false
			sim.state.bag.keepsakes.erase(id)
	table.holds = {"kind": kind, "id": id}
	sim.dirty = true
	return true


## Takes whatever a table holds back into the satchel. Returns {kind, id} or nothing.
static func take_held(sim: Sim, table: Dictionary) -> Dictionary:
	if table.get("holds") == null:
		return {}
	var held: Dictionary = table.holds
	table.erase("holds")
	match held.kind:
		"dish": Kitchen.give_bowl(sim, held.id)
		"gift": sim.state.bag.gifts[held.id] = int(sim.state.bag.gifts.get(held.id, 0)) + 1
		"keepsake": sim.state.bag.keepsakes.append(held.id)
	sim.dirty = true
	return held


static func things_placed(sim: Sim) -> int:
	var count := float(Rooms.plants(sim).size())
	for item: Dictionary in Rooms.items(sim):
		if item.id in [Friends.PARCEL, Bond.SHELL, Carry.PILE] or Sites.is_site(item.id) or sim.content.layer_of(item.id) in [Content.LAND, Content.RIM, Content.SURFACE, Content.HOUSE]:
			continue
		count += 1.0 / sim.content.objects.get(item.id, {}).get("gives", 1)
	return int(count + 0.01)


static func _check_terraces(sim: Sim, now: float) -> void:
	if Rooms.is_inside(sim):
		return
	for id: String in sim.content.terraces:
		var opens: Variant = sim.content.terraces[id].opens
		if id in sim.state.home.terraces or opens == null or opens.has("wants"):  # Those grow as a ledge first (core/ledge.gd).
			continue
		if things_placed(sim) >= opens.things_placed:
			sim.state.home.terraces.append(id)
			sim._event("terrace", id, now)
			sim.happened.emit("terrace", id)

class_name Sites
extends RefCounted
## Something large, begun before there is enough to finish it. It is staked out in the garden and goes up a piece at a
## time as things are put into it, for as many days or months as anybody likes. Which things can be begun this way say
## "big" in data/content.json, and each gets a second entry called site_<id>. What has gone in is saved on the site itself
## as `given`, and comes back whole if the site is put away. What has more than one stage goes on in core/stages.gd.

const MARK := "site_"


static func is_site(id: String) -> bool:
	return id.begins_with(MARK)


## What it will be.
static func of(id: String) -> String:
	return id.trim_prefix(MARK)


## A second entry for everything large.
static func add_to(objects: Dictionary) -> void:
	Stages.prepare(objects)
	for id: String in objects.keys():
		if objects[id].get("big", false):
			objects[MARK + id] = {"id": MARK + id, "name": objects[id].name, "phase": objects[id].phase, "found": true, "cost": {}, "tags": ["site"], "size": objects[id].get("size", [1, 1])}
			var size: Array = objects[MARK + id].size
			ObjectModels._sizes[MARK + id] = Vector2i(int(size[0]), int(size[1]))


static func standing(sim: Sim) -> Dictionary:
	for item: Dictionary in Rooms.items(sim):
		if is_site(item.id):
			return item
	return {}


## One at a time, so the garden is never full of string. Not for someone who has hardly begun.
static func can_begin(sim: Sim, id: String) -> bool:
	return is_site(id) and sim.content.objects.has(id) and Patterns.knows(sim, of(id)) and sim.things_placed() >= 6 and not sim.can_make(of(id)) \
			and standing(sim).is_empty() and not sim.state.bag.stored_items.any(func(i: Dictionary) -> bool: return is_site(i.id))


## What it still wants, as {material: how many}.
static func wants(sim: Sim, site: Dictionary) -> Dictionary:
	var out := {}
	var cost: Dictionary = sim.content.objects.get(of(site.id), {}).get("cost", {})
	for m: String in cost:
		var left := int(cost[m]) - int(site.get("given", {}).get(m, 0))
		if left > 0:
			out[m] = left
	return out


## How much of it has gone in, from 0 to 1.
static func share(content: Content, site: Dictionary) -> float:
	var cost: Dictionary = content.objects.get(of(site.id), {}).get("cost", {})
	var whole: int = cost.values().reduce(func(a: int, n: Variant) -> int: return a + int(n), 0)
	var got: int = site.get("given", {}).values().reduce(func(a: int, n: Variant) -> int: return a + int(n), 0)
	return clampf(got / maxf(1.0, whole), 0.0, 1.0)


## Puts in whatever the satchel has that it still wants. Returns what went in. With the last of it, it is finished, and
## is the thing itself from then on.
static func put_in(sim: Sim, site: Dictionary, now: float) -> Dictionary:
	var went := {}
	var still := wants(sim, site)
	for m: String in still:
		var n := mini(int(still[m]), Carry.at_hand(sim, m))
		if n > 0:
			went[m] = n
			sim.state.bag.materials[m] = int(sim.state.bag.materials[m]) - n
			site.get_or_add("given", {})[m] = int(site.get("given", {}).get(m, 0)) + n
	if not went.is_empty():
		sim.dirty = true
	if wants(sim, site).is_empty():
		site.id = of(site.id)
		site.erase("given")
		site.placed_utc = now
		site.placed_at = sim.state.crab.place
		sim.was_made(site.id, now)
	return went


## Changing your mind costs nothing. Everything that went in comes back.
static func give_back(sim: Sim, site: Dictionary, from: Dictionary) -> void:
	for m: String in site.get("given", {}):
		sim.state.bag.materials[m] = int(sim.state.bag.materials.get(m, 0)) + int(site.given[m])
	from.items.erase(site)
	sim.dirty = true


## What a friend's phone says has gone in, no more than there is room for.
static func tidy(content: Content, site: Dictionary, given: Variant) -> Dictionary:
	var out := {}
	var cost: Dictionary = content.objects.get(of(site.id), {}).get("cost", {})
	for m: String in cost:
		if given is Dictionary and (given.get(m) is int or given.get(m) is float):
			out[m] = clampi(int(given[m]), 0, int(cost[m]))
	return out

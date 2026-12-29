class_name Dried
extends RefCounted
## Fruit hung up to dry, and what is made of it. It dries on a drying rack in a day, as flowers do (core/holds.gd), and
## stays hanging there until it is used, so nothing dried is ever carried about. A pot of tea takes it from there
## (core/tea.gd), and so does a garland. Which fruits went into a garland is kept in its look.dried, in their order along it.

const FRUITS := ["starfruit", "lychee", "mango", "fig", "banana", "papaya", "finger_lime", "quince"]  ## What dries well. Coconuts don't, and nobody eats pandanus that hasn't been cooked.
const RACK := "drying_rack"
const IN := {"fruit_garland": 3}  ## How many dried fruits each thing takes.
const HAD := "dried_fruit"  ## Seen, once there has been some.


static func is_fruit(id: String) -> bool:
	return id in FRUITS


## Every dried fruit hanging on a rack in this home, whichever room it is in, as [rack, place, id].
static func hanging(sim: Sim) -> Array:
	var out := []
	for rack: Dictionary in Rooms.items(sim):
		if rack.get("id") == RACK:
			var on := Holds.on(rack)
			for i in on.size():
				if on[i] != null and is_fruit(on[i].id) and Holds.is_dry(on[i], sim.state.last_seen_utc):
					out.append([rack, i, on[i].id])
	return out


## The ones it would take now: as many kinds as there are, so that no two garlands need be alike. [] if there are too few.
static func picked(sim: Sim, id: String) -> Array:
	var left := hanging(sim)
	var out := []
	if left.size() < need(id):
		return out
	while out.size() < need(id):
		var had := out.map(func(p: Array) -> String: return p[2])
		left.sort_custom(func(a: Array, b: Array) -> bool:
			var n := had.count(a[2]) - had.count(b[2])
			return n < 0 if n != 0 else FRUITS.find(a[2]) < FRUITS.find(b[2]))
		out.append(left.pop_front())
	return out


static func need(id: String) -> int:
	return IN.get(id, 0)


## How many more have to dry before it can be made.
static func short(sim: Sim, id: String) -> int:
	return maxi(0, need(id) - hanging(sim).size()) if IN.has(id) else 0


static func can(sim: Sim, id: String) -> bool:
	return short(sim, id) == 0


## Off the racks and onto the thing. Call it only when can() says so.
static func put_in(sim: Sim, item: Dictionary) -> void:
	if not IN.has(item.id):
		return
	var some := picked(sim, item.id)
	for each: Array in some:
		var on := Holds.on(each[0])
		on[each[1]] = null
		Holds._keep(sim, each[0], on)
	item.look = {"dried": some.map(func(p: Array) -> String: return p[2])}


## Taken apart: back onto a rack, as dry as it was, or into the satchel as picked fruit when every peg is taken.
static func give_back(sim: Sim, item: Dictionary) -> void:
	if not IN.has(item.get("id", "")):
		return
	for id: String in on(item):
		if not _hang(sim, id):
			sim.state.bag.gifts[id] = int(sim.state.bag.gifts.get(id, 0)) + 1
	item.erase("look")
	sim.dirty = true


static func _hang(sim: Sim, id: String) -> bool:
	for rack: Dictionary in Rooms.items(sim):
		if rack.get("id") == RACK:
			var all := Holds.on(rack)
			var free := all.find(null)
			if free >= 0:
				all[free] = {"kind": "gift", "id": id, "t": float(sim.state.last_seen_utc) - Holds.DRIES_IN}
				Holds._keep(sim, rack, all)
				return true
	return false


## What a thing is hung with, never more than it takes and only what is known.
static func on(item: Dictionary) -> Array:
	return tidy(item.look.get("dried")) if item.get("look") is Dictionary else []


static func tidy(from: Variant) -> Array:
	return from.filter(func(id: Variant) -> bool: return id is String and is_fruit(id)).slice(0, 3) if from is Array else []

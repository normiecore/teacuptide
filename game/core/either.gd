class_name Either
extends RefCounted
## A thing with two prices. Beside its `cost` it can have `or`, a whole second price in the data, for the material it would
## really be made of: shells for a shell lamp, sandstone for a wall. The first price always works. The second is only spoken of
## once what it takes has been found. Whoever could pay either way is asked with a small button, and that is kept in
## state.either as {thing: true} until they change it. A thing made for the second price carries `other`, so that
## taking it back returns what was really paid, and so that it can look like what it is made of.
## Clothes have it as well (data/clothes.json), and so has each layer of a garment made of several things (core/tailoring.gd).


static func ensure(state: Dictionary) -> void:
	if not state.has("either"):
		state.either = {}


## What the data says of it: a thing to make, a garment, or one layer of a garment such as "winter_coat.lining".
static func about(content: Content, id: String) -> Dictionary:
	if content.objects.has(id):
		return content.objects[id]
	return Tailoring.layers(id.get_slice(".", 0)).get(id.get_slice(".", 1), {}) if "." in id else Wardrobe.garments().get(id, {})


static func second(content: Content, id: String) -> Dictionary:
	return about(content, id).get("or", {})


## Whether they have ever had everything the second price takes.
static func is_known(sim: Sim, id: String) -> bool:
	var other := second(sim.content, id)
	return not other.is_empty() and other.keys().all(func(m: String) -> bool: return Tailoring.is_known(sim, m))


## Whether it would be made for the second price now: when it was chosen or the first can't be paid, and it can be.
static func is_other(sim: Sim, id: String) -> bool:
	var other := second(sim.content, id)
	if other.is_empty() or not can_pay(sim, other):
		return false
	return sim.state.get("either", {}).get(id, false) == true or not can_pay(sim, about(sim.content, id).cost)


## Whether it can be made: for either price, or only for the second or the first when `other` says which.
static func can(sim: Sim, id: String, other: Variant = null) -> bool:
	return can_pay(sim, price(sim, id) if other == null else of(sim.content, id, other))


## One of its prices.
static func of(content: Content, id: String, other: bool) -> Dictionary:
	var second_one := second(content, id)
	return second_one if other and not second_one.is_empty() else about(content, id).get("cost", {})


## What it takes now.
static func price(sim: Sim, id: String) -> Dictionary:
	return second(sim.content, id) if is_other(sim, id) else about(sim.content, id).cost


static func can_pay(sim: Sim, cost: Dictionary) -> bool:
	return cost.keys().all(func(m: String) -> bool: return Tailoring.at_hand(sim, m) >= int(cost[m]))


## The price they could choose instead, or nothing if there is no choice.
static func instead(sim: Sim, id: String) -> Dictionary:
	var other := second(sim.content, id)
	if other.is_empty() or not can_pay(sim, other) or not can_pay(sim, about(sim.content, id).cost):
		return {}
	return about(sim.content, id).cost if is_other(sim, id) else other


static func swap(sim: Sim, id: String) -> void:
	ensure(sim.state)
	if is_other(sim, id):
		sim.state.either.erase(id)
	else:
		sim.state.either[id] = true
	sim.dirty = true


## What a thing that has been made was made of.
static func paid(content: Content, item: Dictionary) -> Dictionary:
	return of(content, Hanging.of(item.id), is_same(item.get("other"), true))

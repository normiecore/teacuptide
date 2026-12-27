class_name Twist
extends RefCounted
## Plumes of silver grass and the fronds of a nest fern do as long grass, one for one, for somebody who is short of it. Only when
## they choose to: from the satchel, a handful at a time, or beside something that wants just that much more.

const FROM := ["silver_grass", "nest_fern"]
const HANDFUL := 5


## How many there are to twist, of one or of both.
static func spare(sim: Sim, id := "") -> int:
	return FROM.reduce(func(sum: int, f: String) -> int: return sum + (int(sim.state.bag.gifts.get(f, 0)) if id in ["", f] else 0), 0)


## How many it takes to have enough, where long grass is all that is `short` ({material: how many}). 0 if that won't do it.
static func enough_for(sim: Sim, short: Dictionary) -> int:
	return int(short.fibre) if short.size() == 1 and short.has("fibre") and spare(sim) >= int(short.fibre) else 0


## So many of them become long grass, from whichever there is most of. False, and nothing is used, if there are fewer.
static func into_grass(sim: Sim, n: int, id := "") -> bool:
	if n < 1 or spare(sim, id) < n:
		return false
	var gifts: Dictionary = sim.state.bag.gifts
	for i in n:
		var most: String = id if id != "" else FROM.reduce(func(a: String, b: String) -> String: return b if int(gifts.get(b, 0)) > int(gifts.get(a, 0)) else a)
		Growing.give_away(sim, most)
	sim.state.bag.materials.fibre = int(sim.state.bag.materials.get("fibre", 0)) + n
	sim.dirty = true
	return true

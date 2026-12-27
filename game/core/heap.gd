class_name Heap
extends RefCounted
## The leaf heap in the garden. Whatever has been picked and isn't needed can go in. So many make a barrow of dark soil, which is
## dug in round a plant, and the next few times that plant is picked it gives one more. Nothing in it spoils or waits.
## Saved: `holds` and `soil` in the look of the heap, and `rich` on a plant.

const ID := "leaf_heap"
const TAKES := 6  ## Pickings to a barrow of soil.
const MOST := 6  ## Barrows it keeps.
const TIMES := 3  ## How often a plant gives one more.


static func _of(heap: Dictionary, key: String, most: int) -> int:
	var look: Variant = heap.get("look")
	var n: Variant = look.get(key) if look is Dictionary else null
	return clampi(int(n), 0, most) if n is int or n is float else 0


## What lies in it on the way to the next barrow.
static func holds(heap: Dictionary) -> int:
	return _of(heap, "holds", TAKES - 1)


## Barrows of soil that are ready.
static func soil(heap: Dictionary) -> int:
	return _of(heap, "soil", MOST)


static func _fill(sim: Sim, heap: Dictionary, pickings: int) -> void:
	if not heap.get("look") is Dictionary:
		heap.look = {}
	heap.look.merge({"holds": pickings % TAKES, "soil": pickings / TAKES}, true)
	sim.dirty = true


## All that is in it, counted in pickings.
static func _all(heap: Dictionary) -> int:
	return soil(heap) * TAKES + holds(heap)


static func has_room(heap: Dictionary) -> bool:
	return soil(heap) < MOST


## Puts in as much of something picked as the barrow that is being filled still needs. Returns how many went in.
static func put(sim: Sim, heap: Dictionary, id: String) -> int:
	if not has_room(heap):
		return 0
	var n := mini(int(sim.state.bag.gifts.get(id, 0)), TAKES - holds(heap))
	for i in n:
		sim.give_away(id)
	if n > 0:
		_fill(sim, heap, _all(heap) + n)
	return n


## One more goes in that never was in the satchel.
static func fill_one(sim: Sim, heap: Dictionary) -> void:
	_fill(sim, heap, _all(heap) + 1)


## The last handful comes out again. False if its soil has been used since.
static func take_back(sim: Sim, heap: Dictionary, id: String, n: int) -> bool:
	if _all(heap) < n:
		return false
	_fill(sim, heap, _all(heap) - n)
	sim.state.bag.gifts[id] = int(sim.state.bag.gifts.get(id, 0)) + n
	return true


## A handful out of a barrow that is ready, as much as one picking makes. False if there is none.
static func handful(sim: Sim, heap: Dictionary) -> bool:
	if soil(heap) < 1:
		return false
	_fill(sim, heap, _all(heap) - 1)
	return true


## How many more times a plant gives one more.
static func richness(plant: Dictionary) -> int:
	var n: Variant = plant.get("rich")
	return clampi(int(n), 0, TIMES) if n is int or n is float else 0


## The heap with soil that stands nearest to a place, or {}.
static func ready(sim: Sim, near: Vector2i) -> Dictionary:
	var best := {}
	for item: Dictionary in sim.state.home.items:
		if item.id == ID and soil(item) > 0 and (best.is_empty() or (Sim.tile_of(item) - near).length_squared() < (Sim.tile_of(best) - near).length_squared()):
			best = item
	return best


static func can_feed(sim: Sim, plant: Dictionary) -> bool:
	return sim.content.plants.has(plant.id) and richness(plant) == 0


## The plants a heap has soil for, the nearest first, and those that bear already before the young ones.
static func hungry(sim: Sim, heap: Dictionary) -> Array:
	var at := Sim.tile_of(heap)
	var out: Array = sim.state.home.plants.filter(func(p: Dictionary) -> bool: return can_feed(sim, p))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sim.is_grown(a) != sim.is_grown(b):
			return sim.is_grown(a)
		var p := (Sim.tile_of(a) - at).length_squared()
		var q := (Sim.tile_of(b) - at).length_squared()
		return p < q if p != q else int(a.uid) < int(b.uid))
	return out.slice(0, soil(heap))


static func feed(sim: Sim, heap: Dictionary, plant: Dictionary) -> bool:
	if soil(heap) < 1 or not can_feed(sim, plant):
		return false
	_fill(sim, heap, _all(heap) - TAKES)
	plant.rich = TIMES
	sim.dirty = true
	return true


## The soil goes back on the heap, if nothing has been picked with its help yet.
static func unfeed(sim: Sim, heap: Dictionary, plant: Dictionary) -> bool:
	if richness(plant) != TIMES or not has_room(heap):
		return false
	plant.erase("rich")
	_fill(sim, heap, _all(heap) + TAKES)
	return true


## A plant is picked: whether it gives one more, which uses some of its soil up.
static func more(plant: Dictionary) -> int:
	var left := richness(plant)
	if left == 0:
		return 0
	if left == 1:
		plant.erase("rich")
	else:
		plant.rich = left - 1
	return 1

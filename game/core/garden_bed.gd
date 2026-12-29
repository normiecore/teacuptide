class_name GardenBed
extends RefCounted
## Low beds edged with boards, in several shapes (core/sizes.gd), with the tag "bed". Two plants stand on each of their
## tiles, where open ground and other pots have room for one. Which of the two places a plant has is its `spot`, 0 or 1,
## and only a plant in such a bed has one. Trees stay in the ground.

const EACH := 2  ## Plants on a tile.
const OFF := 0.25  ## How far from the middle of its tile each of them stands, both ways: so all in a bed are as far from each other.


static func is_one(content: Content, id: String) -> bool:
	return "bed" in content.objects.get(id, {}).get("tags", [])


## How many plants one tile of this has room for.
static func each(content: Content, item: Dictionary) -> int:
	return EACH if is_one(content, item.get("id", "")) else 1


static func refuses(content: Content, item: Dictionary, plant_id: String) -> bool:
	return is_one(content, item.get("id", "")) and "tree" in content.plants.get(plant_id, {}).get("tags", [])


## Whether a pot or a bed still has room for something to grow.
static func has_room(sim: Sim, pot: Dictionary) -> bool:
	var most := each(sim.content, pot)
	return UnderGlass.beds(sim, pot).any(func(t: Vector2i) -> bool: return sim.plants_at(t).size() < most)


## Where in its tile a plant stands, seen from the middle.
static func off(sim: Sim, plant: Dictionary) -> Vector3:
	if not plant.has("spot"):
		return Vector3.ZERO
	var by := OFF if int(plant.spot) == 1 else -OFF
	return Basis(Vector3.UP, -int(sim.item_at(Sim.tile_of(plant)).get("turn", 0)) * PI * 0.5) * Vector3(by, 0, by)


static func plants_on(sim: Sim, item: Dictionary) -> Array:
	var on := UnderGlass.beds(sim, item)
	return sim.state.home.plants.filter(func(p: Dictionary) -> bool: return Sim.tile_of(p) in on)


## Gives every plant that stands in such a bed a place of its own there, and takes it from any that doesn't. Call it
## whenever plants have come or moved.
static func settle(sim: Sim) -> void:
	var beds := {}
	for item: Dictionary in sim.state.home.items:
		if is_one(sim.content, item.id):
			for tile: Vector2i in UnderGlass.beds(sim, item):
				beds[tile] = [null, null]
	var left := []
	for plant: Dictionary in sim.state.home.plants:
		var here: Variant = beds.get(Sim.tile_of(plant))
		if here == null:
			plant.erase("spot")
		elif Mend.is_number(plant.get("spot")) and int(plant.spot) in [0, 1] and here[int(plant.spot)] == null:
			plant.spot = int(plant.spot)
			here[plant.spot] = plant
		else:
			left.append(plant)
	for plant: Dictionary in left:
		var here: Array = beds[Sim.tile_of(plant)]
		plant.spot = maxi(0, here.find(null))
		here[plant.spot] = plant


## The bed has another shape now, and these grew in it: each stays where it was if that is still bed, or goes to the free
## place nearest to it. `first` is {uid: [tile, spot]} for those that belong somewhere else. What finds no room goes into
## the satchel as it is. Returns those, as [[plant in the satchel, tile, spot], ...].
static func fit_in(sim: Sim, item: Dictionary, plants: Array, first := {}) -> Array:
	var free := []
	for tile: Vector2i in UnderGlass.beds(sim, item):
		for spot in EACH:
			free.append([tile, spot])
	var left := []
	for plant: Dictionary in plants:
		var to: Array = first.get(int(plant.uid), [Sim.tile_of(plant), int(plant.get("spot", 0))])
		if to in free:
			_stand(plant, to)
			free.erase(to)
		else:
			left.append(plant)
	var out := []
	for plant: Dictionary in left:
		var from := Sim.tile_of(plant)
		if free.is_empty():
			var was := [from, int(plant.get("spot", 0))]
			MakeSpace.lift_out(sim, plant, sim.state.last_seen_utc)
			out.append([sim.state.bag.potted[-1]] + was)
			continue
		free.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] - from).length_squared() * 2 + a[1] < (b[0] - from).length_squared() * 2 + b[1])
		_stand(plant, free.pop_front())
	return out


static func _stand(plant: Dictionary, to: Array) -> void:
	plant.tile = [to[0].x, to[0].y]
	plant.spot = to[1]

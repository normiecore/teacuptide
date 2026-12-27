class_name Growing
extends RefCounted
## Seeds, water, and what a grown plant gives. Asked through Sim, which has a short way to each.


static func _stage_seconds(sim: Sim, id: String) -> float:
	return sim.content.plants.get(id, {}).get("grow_hours", 24.0) * Sim.HOUR / sim.content.rules.growth_stages  # One from a later build waits a day.


static func _add_plant(sim: Sim, id: String, tile: Vector2i, from: String, now: float) -> Dictionary:
	var plant := {"uid": sim._uid(), "id": id, "tile": [tile.x, tile.y], "planted_utc": now, "from_place": from,
		"stage": 0, "stage_ready_utc": now + _stage_seconds(sim, id) * Workshop.haste(sim, tile, {}, id), "cared_this_stage": false, "gift_ready_utc": null}
	sim.state.home.plants.append(plant)
	return plant


static func plant_seed(sim: Sim, id: String, tile: Vector2i, now: float) -> Dictionary:
	if int(sim.state.bag.seeds.get(id, 0)) < 1 or not sim.can_plant(tile, -1, id):
		return {}
	sim.state.bag.seeds[id] = int(sim.state.bag.seeds[id]) - 1
	if sim.state.bag.seeds[id] == 0:
		sim.state.bag.seeds.erase(id)
	Arranging.make_way(sim, tile)
	var plant := _add_plant(sim, id, tile, sim.state.bag.seed_sources.get(id, sim.state.crab.place), now)
	if sim.is_first_visit():
		plant.stage_ready_utc = minf(plant.stage_ready_utc, now + sim.content.rules.first_visit.sprout_seconds)
	sim.mark_seen("planted")
	sim._check_terraces(now)
	return plant


## A seed that was sown by mistake is a seed again. Only until it has come up.
static func unplant(sim: Sim, plant: Dictionary) -> bool:
	if int(plant.get("stage", 1)) != 0:
		return false
	sim.state.home.plants.erase(plant)
	sim.state.bag.seeds[plant.id] = int(sim.state.bag.seeds.get(plant.id, 0)) + 1
	sim.dirty = true
	return true


## Water a plant. Works once per stage and takes a quarter off what is left of it, a third after a meal, or half after greens.
static func care(sim: Sim, plant: Dictionary, now: float) -> bool:
	if not sim.can_care(plant):
		return false
	plant.cared_this_stage = true
	if plant.stage_ready_utc == null:  # The first seedling, which has been waiting for this.
		plant.stage = 1
		plant.stage_ready_utc = now + 75.0
	else:
		var left: float = maxf(0.0, plant.stage_ready_utc - now)
		plant.stage_ready_utc = now + left * (1.0 - Kitchen.care(sim, now))
	sim.mark_seen("water")
	sim.dirty = true
	return true


## Pick what a grown plant is offering, and one more where bees come and one under a round window. Returns {gift, seed, n, more, crossed} or nothing, and with it
## what `unpick` needs: `was` and `until`, when it bore and when it will again, and `bloom`, since when the new sort's was open.
static func pick(sim: Sim, plant: Dictionary, now: float) -> Dictionary:
	if not sim.has_gift(plant, now):
		return {}
	var bag: Dictionary = sim.state.bag
	var rich := Heap.richness(plant)
	var n := int(sim.content.rules.harvest_gives.gift) + int(Links.has_bees(sim, plant)) + int(plant in Links.by_a_lamp(sim)) + UnderGlass.more(sim, plant) + Heap.more(plant)
	bag.gifts[plant.id] = int(bag.gifts.get(plant.id, 0)) + n
	var more: Dictionary = Cuttings.GIVES.get(plant.id, {})
	for m: String in more:
		bag.materials[m] = int(bag.materials.get(m, 0)) + int(more[m])
	var seed_given: bool = int(bag.seeds.get(plant.id, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
	if seed_given:
		bag.seeds[plant.id] = int(bag.seeds.get(plant.id, 0)) + int(sim.content.rules.harvest_gives.seed)
		bag.seed_sources[plant.id] = plant.from_place
	Colours.learn(sim, plant.id)
	var was := float(plant.gift_ready_utc)
	var blooms: Dictionary = sim.state.crosses.duplicate()
	var crossed := Crosses.take(sim, plant, now)
	plant.gift_ready_utc = now + sim.content.plants[plant.id].bear_hours * Sim.HOUR * Workshop.haste(sim, Sim.tile_of(plant), plant)
	sim.mark_seen("picked")
	sim.dirty = true
	return {"gift": plant.id, "seed": seed_given, "n": n, "more": more, "crossed": crossed, "was": was, "until": plant.gift_ready_utc, "bloom": blooms.get(crossed, 0.0), "rich": rich}


## What was just picked goes back on the plant, all of it or nothing. `got` is what `pick` returned. False if some of it has
## been used since, or the plant is no longer as it was left. A colour once learnt stays known.
static func unpick(sim: Sim, plant: Dictionary, got: Dictionary) -> bool:
	if plant.is_empty() or got.is_empty() or plant.get("id") != got.gift or plant.get("gift_ready_utc") != got.until:
		return false
	var bag: Dictionary = sim.state.bag
	var seeds := {}
	if got.seed:
		seeds[got.gift] = 1
	if got.crossed != "":
		seeds[got.crossed] = int(seeds.get(got.crossed, 0)) + 1
	if int(bag.gifts.get(got.gift, 0)) < int(got.n) or seeds.keys().any(func(id: String) -> bool: return int(bag.seeds.get(id, 0)) < seeds[id]) \
			or got.more.keys().any(func(m: String) -> bool: return int(bag.materials.get(m, 0)) < int(got.more[m])):
		return false
	for m: String in got.more:
		bag.materials[m] = int(bag.materials[m]) - int(got.more[m])
	_take_from(bag.gifts, got.gift, int(got.n))
	for id: String in seeds:
		_take_from(bag.seeds, id, seeds[id])
	if got.crossed != "":
		sim.state.crosses[got.crossed] = got.bloom
	plant.gift_ready_utc = got.was
	if int(got.get("rich", 0)) > 0:
		plant.rich = int(got.rich)
	sim.dirty = true
	return true


static func _take_from(what: Dictionary, id: String, n: int) -> void:
	what[id] = int(what[id]) - n
	if what[id] == 0:
		what.erase(id)


## One picked thing leaves the satchel.
static func give_away(sim: Sim, plant_id: String) -> bool:
	var gifts: Dictionary = sim.state.bag.gifts
	if int(gifts.get(plant_id, 0)) < 1:
		return false
	gifts[plant_id] = int(gifts[plant_id]) - 1
	if gifts[plant_id] == 0:
		gifts.erase(plant_id)
	sim.dirty = true
	return true


static func give_gift(sim: Sim, plant_id: String) -> bool:
	if not give_away(sim, plant_id):
		return false
	sim.state.crab.gifts = int(sim.state.crab.gifts) + 1
	sim.dirty = true
	return true


## A bowl of something, which counts as a present like any other.
static func give_dish(sim: Sim, dish: String) -> bool:
	if not Kitchen.take_bowl(sim, dish):
		return false
	sim.state.crab.gifts = int(sim.state.crab.gifts) + 1
	sim.crabs.saw("dishes", dish)
	return true


## Whether this plant's soil needs nobody: a channel runs past it, or a tree stands over it.
static func _is_damp(sim: Sim, plant: Dictionary, wet: Dictionary, trees: Array) -> bool:
	return wet.has(Sim.tile_of(plant)) or Shade.over(sim, trees, Sim.tile_of(plant))


static func _advance_plants(sim: Sim, now: float) -> void:
	var wet := Workshop.watered(sim)
	var trees := Shade.trees(sim)
	var outdoors: int = Rooms.garden(sim).plants.size()  # These come first. A room has the same squares, and neither channels nor trees.
	var i := -1
	for plant: Dictionary in Rooms.plants(sim):
		i += 1
		if not sim.content.plants.has(plant.id):
			continue
		while not sim.is_grown(plant) and plant.stage_ready_utc != null and plant.stage_ready_utc <= now:
			var at: float = plant.stage_ready_utc
			plant.stage = int(plant.stage) + 1
			plant.cared_this_stage = false
			sim.dirty = true
			if sim.is_grown(plant):
				plant.stage_ready_utc = null
				plant.gift_ready_utc = at
				if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "grown" and e.id == plant.id):
					sim._event("grown", plant.id, at)
				sim.happened.emit("grown", str(plant.uid))
			else:
				plant.stage_ready_utc = at + _stage_seconds(sim, plant.id) * Workshop.haste(sim, Sim.tile_of(plant), plant)
				if i < outdoors and _is_damp(sim, plant, wet, trees):  # Watered the moment it can be, also while nobody was here.
					Workshop.soak(sim, plant, at)
				sim.happened.emit("stage", str(plant.uid))
		if i < outdoors and sim.can_care(plant) and _is_damp(sim, plant, wet, trees):
			Workshop.soak(sim, plant, now)
